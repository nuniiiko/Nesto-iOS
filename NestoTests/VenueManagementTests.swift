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
            simulator: OccupancySimulator()
        )
    }

    private func makeService(_ store: SwiftDataVenueRepository, _ reservations: SwiftDataReservationRepository) -> VenueManagementService {
        VenueManagementService(accounts: SwiftDataAccountRepository(context: context), venues: store, reservations: reservations, session: session)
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
        _ = try await auth.signIn(email: AdminAccount.email, password: Self.adminPassword)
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
        _ = try await auth.signIn(email: "sahip@ornek.com", password: "Masa2026!")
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
