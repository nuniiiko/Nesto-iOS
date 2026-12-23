//
//  VenueManagementTests.swift
//  NestoTests
//

import Foundation
import SwiftData
import Testing
@testable import Nesto

/// Roller (yönetici, işletme sahibi, kullanıcı), mekânların veritabanında saklanması ve yönetim işlemleri.
@Suite("Roller ve yönetim paneli")
struct VenueManagementTests {

    // MARK: - Fixture

    private let container = PersistenceController.makeContainer(inMemory: true)
    private let session = TestAuth.session()
    private let credentials = InMemoryCredentialStore()
    /// Yönetim servisinin saati; testte ileri alınabilir.
    private let clock = TestNow()

    private var context: ModelContext { container.mainContext }

    private func makeAuth() -> AuthService {
        AuthService(
            accounts: SwiftDataAccountRepository(context: context),
            credentials: credentials,
            session: session,
            hasher: PasswordHasher(iterations: 1_000),
            appleState: FakeAppleIDState(),
            reminderScheduler: SpyReminderScheduler(),
            now: { TestClock.date(10) }
        )
    }

    private func makeStore() -> SwiftDataVenueRepository {
        let store = SwiftDataVenueRepository(context: context, now: { TestClock.date(10) })
        store.seedIfNeeded(SampleVenues.all)
        return store
    }

    private func makeReservations(_ store: SwiftDataVenueRepository) -> SwiftDataReservationRepository {
        SwiftDataReservationRepository(
            context: context,
            session: session,
            venueProvider: { (try? store.allVenues()) ?? [] },
            removedVenueProvider: { (try? store.removedVenues()) ?? [] },
            simulator: OccupancySimulator()
        )
    }

    private func makeService(_ store: SwiftDataVenueRepository, _ reservations: SwiftDataReservationRepository) -> VenueManagementService {
        VenueManagementService(accounts: SwiftDataAccountRepository(context: context), venues: store, reservations: reservations, session: session, now: { clock.date })
    }

    /// Testte gerçek yönetici şifresi kullanılmaz: aynı hesap, testin bildiği bir şifreyle hazırlanır.
    private static let adminPassword = "Yonetim2026!"

    private func prepareAdmin() throws {
        try AuthService.prepareAdminAccount(
            accounts: SwiftDataAccountRepository(context: context),
            credentials: credentials,
            account: AdminAccount.account(createdAt: TestClock.date(9)),
            passwordHash: try PasswordHasher(iterations: 1_000).makeHash(for: Self.adminPassword)
        )
    }

    private func signInAsAdmin(_ auth: AuthService) async throws {
        try prepareAdmin()
        _ = try await auth.signIn(email: AdminAccount.email, password: Self.adminPassword, portal: .admin)
    }

    private func draft(name: String = "Kitap Evi", ownerEmail: String = "") -> VenueDraft {
        var draft = VenueDraft()
        draft.name = name
        draft.district = "Beşiktaş"
        draft.tableCount = 4
        draft.ownerEmail = ownerEmail
        return draft
    }

    // MARK: - Roles

    @Test("Yönetici kodda tanımlı hesaptır; kayıt olan herkes kullanıcıdır")
    func fixedAdminAccount() async throws {
        let auth = makeAuth()
        try await signInAsAdmin(auth)
        #expect(auth.currentAccount?.id == AdminAccount.id)
        #expect(auth.currentAccount?.role == .admin)
        auth.signOut()

        // Cihazdaki ilk kayıt bile yönetici olmaz.
        #expect(try await auth.signUp(TestAuth.validForm()).role == .user)
        auth.signOut()
        // Yöneticinin e-postasıyla yeni hesap açılamaz.
        await #expect(throws: AuthError.emailInUse) { try await auth.signUp(TestAuth.validForm(email: AdminAccount.email)) }
    }

    @Test("Eski sürümde yönetici olan hesaplar geri alınır; mekân sahibi olan işletme sahibi olur")
    func previousAdminsAreDemoted() async throws {
        let auth = makeAuth()
        let ayse = try await auth.signUp(TestAuth.validForm())
        auth.signOut()
        let ali = try await auth.signUp(TestAuth.validForm(email: "ali@ornek.com"))
        auth.signOut()

        // Önceki sürümü taklit et: iki hesap da yönetici, Ali bir mekânın sahibi.
        let accounts = SwiftDataAccountRepository(context: context)
        try accounts.setRole(.admin, of: ayse.id)
        try accounts.setRole(.admin, of: ali.id)
        try makeStore().setOwner(ali.id, of: "satir-arasi")

        try prepareAdmin()
        try prepareAdmin()
        #expect(try accounts.account(id: ayse.id)?.role == .user)
        #expect(try accounts.account(id: ali.id)?.role == .owner)
        #expect(try accounts.account(id: AdminAccount.id)?.role == .admin)
        #expect(try context.fetch(FetchDescriptor<AccountRecord>()).filter { $0.role == .admin }.count == 1)
    }

    @Test("Kodda yönetici şifresi değil, yalnızca özeti vardır")
    func adminPasswordIsHashed() {
        let stored = AdminAccount.passwordHash
        #expect(stored.iterations == PasswordHasher.recommendedIterations)
        #expect(stored.salt.count == 16)
        #expect(stored.hash.count == 32)
    }

    // MARK: - Venue Storage

    @Test("Örnek mekânlar veritabanına bir kez ve eksiksiz yazılır")
    func seedsSampleVenues() throws {
        let store = makeStore()
        store.seedIfNeeded(SampleVenues.all)
        let stored = try store.allVenues()
        #expect(stored.map(\.venue.id) == SampleVenues.all.map(\.venue.id))
        // JSON'a yazılıp okunan masalar, saatler ve görseller koddakiyle aynı.
        #expect(stored == SampleVenues.all)
    }

    // MARK: - Admin

    @Test("Yönetici firma ekler; sahibi işletme sahibi olur, yeni mekân rezerve edilebilir ve sahibin panelinde görünür")
    func adminAddsVenue() async throws {
        let auth = makeAuth()
        let owner = try await auth.signUp(TestAuth.validForm(email: "sahip@ornek.com"))
        auth.signOut()
        try await signInAsAdmin(auth)

        let store = makeStore()
        let reservations = makeReservations(store)
        let service = makeService(store, reservations)

        let item = try await service.addVenue(draft(ownerEmail: "Sahip@Ornek.com"))
        #expect(item.venue.id == "kitap-evi")
        #expect(item.venue.checkInCode == "NESTO-KITAP")
        #expect(item.tables.count == 4)
        #expect(try store.ownerId(of: item.venue.id) == owner.id)
        #expect(try SwiftDataAccountRepository(context: context).account(id: owner.id)?.role == .owner)
        #expect(try await service.managedVenues().first { $0.id == "kitap-evi" }?.ownerEmail == "sahip@ornek.com")

        // Yöneticinin eklediği mekânda bugün boş bir saate rezervasyon yapılabilir.
        let open = try #require(Availability.hours(item.venue.hours, on: TestClock.tuesday))
        let busy = try await reservations.busyIntervals(for: item, on: TestClock.tuesday, excluding: nil)
        let slot = try #require(item.tables.lazy.compactMap { table -> (VenueTable, Int)? in
            let ranges = busy.filter { $0.tableId == table.id }.map(\.range)
            return Availability.startOptions(open: open, busy: ranges, earliest: 10 * 60).first.map { (table, $0) }
        }.first)
        let start = VenueClock.instant(of: LocalTime(dateKey: TestClock.tuesday, minutes: slot.1), offsetMinutes: 180)
        let created = try await reservations.create(
            NewReservation(venueId: item.venue.id, tableId: slot.0.id, startsAt: start, endsAt: start.addingTimeInterval(30 * 60)),
            now: TestClock.date(10)
        )
        #expect(created.venueName == "Kitap Evi")

        // Yeni firmada örnek doluluk yoktur; yalnızca gerçek rezervasyon masayı doldurur.
        #expect(busy.isEmpty)
        let busyAfter = try await reservations.busyIntervals(for: item, on: TestClock.tuesday, excluding: nil)
        #expect(busyAfter.map(\.tableId) == [slot.0.id])
        // Örnek mekânlarda örnek doluluk sürer.
        let sample = try #require(SampleVenues.all.first)
        #expect(try await !reservations.busyIntervals(for: sample, on: TestClock.tuesday, excluding: nil).isEmpty)

        // Sahip kendi mekânının bugünkü rezervasyonunu görür (kimin yaptığını değil).
        auth.signOut()
        _ = try await auth.signIn(email: "sahip@ornek.com", password: "Masa2026!", portal: .owner)
        let owned = try await service.ownedVenues(now: TestClock.date(10))
        #expect(owned.map(\.id) == ["kitap-evi"])
        #expect(owned.first?.today.map(\.id) == [created.id])
        // İşletme sahibi firma ekleyemez.
        await #expect(throws: ManagementError.notAuthorized) { try await service.addVenue(draft(name: "Başka")) }
    }

    @Test("Var olan mekâna sahip atanır; kayıtlı olmayan e-posta reddedilir")
    func assignOwner() async throws {
        let auth = makeAuth()
        let owner = try await auth.signUp(TestAuth.validForm(email: "sahip@ornek.com"))
        auth.signOut()
        try await signInAsAdmin(auth)

        let store = makeStore()
        let service = makeService(store, makeReservations(store))
        try await service.assignOwner(email: "sahip@ornek.com", to: "satir-arasi")
        #expect(try store.ownerId(of: "satir-arasi") == owner.id)
        await #expect(throws: ManagementError.ownerNotFound) { try await service.assignOwner(email: "yok@ornek.com", to: "satir-arasi") }
    }

    @Test("Kullanıcı rolündeki hesap yönetim işlemlerini yapamaz")
    func userIsNotAuthorized() async throws {
        let auth = makeAuth()
        try prepareAdmin()
        _ = try await auth.signUp(TestAuth.validForm(email: "ali@ornek.com"))

        let store = makeStore()
        let service = makeService(store, makeReservations(store))
        await #expect(throws: ManagementError.notAuthorized) { try await service.addVenue(draft()) }
        await #expect(throws: ManagementError.notAuthorized) { try await service.managedVenues() }
        await #expect(throws: ManagementError.notAuthorized) { try await service.ownedVenues(now: TestClock.date(10)) }
        #expect(try store.allVenues().count == SampleVenues.all.count)
    }

    // MARK: - Portals and Tabs

    @Test("Her hesap yalnızca kendi rolünün girişinden girer; yanlış şifrede hesabın türü söylenmez")
    func portals() async throws {
        let auth = makeAuth()
        try prepareAdmin()
        _ = try await auth.signUp(TestAuth.validForm())
        auth.signOut()

        await #expect(throws: AuthError.wrongPortal(.user)) {
            try await auth.signIn(email: "ayse@ornek.com", password: "Masa2026!", portal: .owner)
        }
        await #expect(throws: AuthError.wrongPortal(.admin)) {
            try await auth.signIn(email: AdminAccount.email, password: Self.adminPassword, portal: .user)
        }
        await #expect(throws: AuthError.invalidCredentials) {
            try await auth.signIn(email: AdminAccount.email, password: "Yanlis2026!", portal: .user)
        }
        #expect(auth.currentAccount == nil)
        #expect(session.accountId == nil)
        #expect(try await auth.signIn(email: AdminAccount.email, password: Self.adminPassword, portal: .admin).role == .admin)
    }

    @Test("Masa ayırtma sekmelerini yalnızca kullanıcı görür")
    func tabsByRole() {
        #expect(MainTab.visible(for: .user) == [.home, .discover, .reservations, .profile])
        #expect(MainTab.visible(for: .owner) == [.management, .profile])
        #expect(MainTab.visible(for: .admin) == [.management, .profile])
    }

    // MARK: - Editing and Deleting

    /// "Kitap Evi" firmasını sahibiyle kurar, bir kullanıcının bugün 14:00–15:00 rezervasyonunu ekler.
    /// Dönüşte kullanıcı (`ayse@ornek.com`) oturumdadır.
    private func makeBookedVenue() async throws -> (auth: AuthService, store: SwiftDataVenueRepository, reservations: SwiftDataReservationRepository, service: VenueManagementService, item: VenueWithTables, booking: ReservationDetails) {
        let auth = makeAuth()
        for email in ["sahip@ornek.com", "ayse@ornek.com"] {
            _ = try await auth.signUp(TestAuth.validForm(email: email))
            auth.signOut()
        }
        try await signInAsAdmin(auth)
        let store = makeStore()
        let reservations = makeReservations(store)
        let service = makeService(store, reservations)
        let item = try await service.addVenue(draft(ownerEmail: "sahip@ornek.com"))
        auth.signOut()

        _ = try await auth.signIn(email: "ayse@ornek.com", password: "Masa2026!", portal: .user)
        let booking = try await reservations.create(
            NewReservation(venueId: item.venue.id, tableId: item.tables[0].id, startsAt: TestClock.date(14), endsAt: TestClock.date(15)),
            now: TestClock.date(10)
        )
        return (auth, store, reservations, service, item, booking)
    }

    @Test("Düzenleme masaları, giriş kodunu ve istenirse günlere göre saatleri korur")
    func editKeepsIdentity() async throws {
        let auth = makeAuth()
        try await signInAsAdmin(auth)
        let store = makeStore()
        let service = makeService(store, makeReservations(store))
        let original = try #require(SampleVenues.all.first)

        // Hiçbir şey değiştirmeden kaydetmek mekânı değiştirmez.
        try await service.updateVenue(original.venue.id, with: VenueDraft(editing: original))
        #expect(try store.allVenues().first == original)

        var form = VenueDraft(editing: original)
        form.name = "Yeni Ad"
        form.keepsCurrentHours = false
        form.openHour = 8
        form.closeHour = 20
        try await service.updateVenue(original.venue.id, with: form)
        let edited = try #require(try store.allVenues().first)
        #expect(edited.venue.name == "Yeni Ad")
        #expect(edited.venue.hours == Array(repeating: MinuteRange(start: 480, end: 1200), count: 7))
        #expect(edited.venue.id == original.venue.id)
        #expect(edited.venue.checkInCode == original.venue.checkInCode)
        #expect(edited.venue.photos == original.venue.photos)
        #expect(edited.tables == original.tables)

        form.name = " "
        await #expect(throws: ManagementError.invalidDraft("Firma adı en az iki karakter olmalı.")) {
            try await service.updateVenue(original.venue.id, with: form)
        }
    }

    @Test("Yeni saatler alınmış rezervasyonu dışarıda bırakamaz")
    func hoursMustCoverReservations() async throws {
        let setup = try await makeBookedVenue()
        setup.auth.signOut()
        _ = try await setup.auth.signIn(email: "sahip@ornek.com", password: "Masa2026!", portal: .owner)

        var form = VenueDraft(editing: setup.item)
        form.keepsCurrentHours = false
        form.openHour = 9
        form.closeHour = 14
        await #expect(throws: ManagementError.hoursExcludeReservations(count: 1)) {
            try await setup.service.updateVenue(setup.item.venue.id, with: form)
        }
        form.closeHour = 15
        try await setup.service.updateVenue(setup.item.venue.id, with: form)
        #expect(try setup.store.allVenues().last?.venue.hours.first == MinuteRange(start: 540, end: 900))
    }

    @Test("Sahip yalnızca kendi firmasını yönetir; kullanıcı hiçbirini yönetemez")
    func manageAuthorization() async throws {
        let setup = try await makeBookedVenue()
        let form = VenueDraft(editing: setup.item)
        await #expect(throws: ManagementError.notAuthorized) { try await setup.service.updateVenue(setup.item.venue.id, with: form) }
        await #expect(throws: ManagementError.notAuthorized) { try await setup.service.deleteVenue(setup.item.venue.id) }

        setup.auth.signOut()
        _ = try await setup.auth.signIn(email: "sahip@ornek.com", password: "Masa2026!", portal: .owner)
        await #expect(throws: ManagementError.notAuthorized) { try await setup.service.updateVenue("satir-arasi", with: form) }
        await #expect(throws: ManagementError.notAuthorized) { try await setup.service.deleteVenue("satir-arasi") }
        #expect(try setup.store.allVenues().count == SampleVenues.all.count + 1)
    }

    @Test("Rezervasyonu olan firma silinemez; silinince geçmiş durur ve sahip kullanıcıya döner")
    func deleteVenue() async throws {
        let setup = try await makeBookedVenue()
        let venueId = setup.item.venue.id
        setup.auth.signOut()
        _ = try await setup.auth.signIn(email: "sahip@ornek.com", password: "Masa2026!", portal: .owner)
        await #expect(throws: ManagementError.venueInUse(count: 1)) { try await setup.service.deleteVenue(venueId) }

        // Kullanıcı gelmedi; saat geçince rezervasyon silmeye engel olmaz.
        clock.date = TestClock.date(16)
        try await setup.service.deleteVenue(venueId)
        #expect(try setup.store.allVenues().contains { $0.venue.id == venueId } == false)
        #expect(try await setup.store.venue(id: venueId) == nil)
        #expect(setup.auth.currentAccount?.role == .owner)
        setup.auth.refreshAccount()
        #expect(setup.auth.currentAccount?.role == .user)

        // Rezervasyonu yapan kişi geçmişinde firmanın adını görmeyi sürdürür ama yeniden ayırtamaz.
        setup.auth.signOut()
        _ = try await setup.auth.signIn(email: "ayse@ornek.com", password: "Masa2026!", portal: .user)
        let history = try await setup.reservations.reservations(now: clock.date)
        #expect(history.map(\.id) == [setup.booking.id])
        #expect(history.first?.venueName == "Kitap Evi")
        await #expect(throws: RepositoryError.notFound) {
            try await setup.reservations.create(
                NewReservation(venueId: venueId, tableId: setup.item.tables[0].id, startsAt: TestClock.date(18), endsAt: TestClock.date(19)),
                now: clock.date
            )
        }

        // Aynı adla açılan yeni firma eskisinin kimliğini ve giriş kodunu almaz.
        setup.auth.signOut()
        try await signInAsAdmin(setup.auth)
        let again = try await setup.service.addVenue(draft())
        #expect(again.venue.id == "kitap-evi-2")
        #expect(again.venue.checkInCode == "NESTO-KITAP2")
    }

    @Test("Silinen örnek mekân sonraki açılışta geri gelmez")
    func deletedSampleStaysDeleted() async throws {
        let auth = makeAuth()
        try await signInAsAdmin(auth)
        let store = makeStore()
        try await makeService(store, makeReservations(store)).deleteVenue("satir-arasi")
        let reopened = makeStore()
        #expect(try reopened.allVenues().count == SampleVenues.all.count - 1)
        #expect(try reopened.removedVenues().map(\.venue.id) == ["satir-arasi"])
    }

    // MARK: - Ownership

    @Test("Sahip değişince başka firması kalmayan eski sahip kullanıcıya döner")
    func previousOwnerIsDemoted() async throws {
        let setup = try await makeBookedVenue()
        let accounts = SwiftDataAccountRepository(context: context)
        setup.auth.signOut()
        _ = try await setup.auth.signUp(TestAuth.validForm(email: "yeni@ornek.com"))
        setup.auth.signOut()
        try await signInAsAdmin(setup.auth)
        let venueId = setup.item.venue.id

        // İki firması varken birini kaybeden sahip, sahip kalır.
        try await setup.service.assignOwner(email: "sahip@ornek.com", to: "satir-arasi")
        try await setup.service.assignOwner(email: "yeni@ornek.com", to: venueId)
        #expect(try accounts.account(email: "sahip@ornek.com")?.role == .owner)
        #expect(try accounts.account(email: "yeni@ornek.com")?.role == .owner)
        try await setup.service.assignOwner(email: "yeni@ornek.com", to: "satir-arasi")
        #expect(try accounts.account(email: "sahip@ornek.com")?.role == .user)

        // Aynı kişiyi yeniden atamak rolünü düşürmez.
        try await setup.service.assignOwner(email: "yeni@ornek.com", to: venueId)
        #expect(try accounts.account(email: "yeni@ornek.com")?.role == .owner)

        // Önceki sürümden firmasız kalmış sahip, açılışta kullanıcıya döner.
        try accounts.setRole(.owner, of: try #require(try accounts.account(email: "sahip@ornek.com")).id)
        try prepareAdmin()
        #expect(try accounts.account(email: "sahip@ornek.com")?.role == .user)
        #expect(try accounts.account(email: "yeni@ornek.com")?.role == .owner)
    }

    @Test("Açık rezervasyonu olan kullanıcı sahip yapılamaz")
    func ownerCannotHaveReservations() async throws {
        let setup = try await makeBookedVenue()
        setup.auth.signOut()
        try await signInAsAdmin(setup.auth)
        await #expect(throws: ManagementError.ownerHasReservations) {
            try await setup.service.assignOwner(email: "ayse@ornek.com", to: "satir-arasi")
        }
        await #expect(throws: ManagementError.ownerHasReservations) {
            try await setup.service.addVenue(draft(name: "Başka", ownerEmail: "ayse@ornek.com"))
        }
        #expect(try setup.store.ownerId(of: "satir-arasi") == nil)
        #expect(try setup.store.allVenues().count == SampleVenues.all.count + 1)

        clock.date = TestClock.date(16)
        try await setup.service.assignOwner(email: "ayse@ornek.com", to: "satir-arasi")
        #expect(try SwiftDataAccountRepository(context: context).account(email: "ayse@ornek.com")?.role == .owner)
    }

    // MARK: - Draft

    @Test("Firma formu kuralları, benzersiz kimlik ve giriş kodu")
    func draftRules() {
        var form = VenueDraft()
        #expect(form.validationError == "Firma adı en az iki karakter olmalı.")
        form.name = "Satır Arası"
        form.district = "Moda"
        #expect(form.validationError == nil)
        form.closeHour = 9
        #expect(form.validationError == "Kapanış saati açılış saatinden sonra olmalı.")
        form.closeHour = 22
        form.ownerEmail = "yanlis"
        #expect(form.validationError == "Sahip e-postası geçerli değil.")
        form.ownerEmail = ""

        let item = VenueFactory.make(from: form, existingIds: ["satir-arasi"], existingCodes: ["NESTO-SATIR"])
        #expect(item.venue.id == "satir-arasi-2")
        #expect(item.venue.checkInCode == "NESTO-SATIR2")
        #expect(VenueFactory.slug(for: "Çay & Kitap Şişli") == "cay-kitap-sisli")
    }
}
