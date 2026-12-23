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

    private func draft(name: String = "Kitap Evi", ownerEmail: String = "") -> VenueDraft {
        var draft = VenueDraft()
        draft.name = name
        draft.district = "Beşiktaş"
        draft.tableCount = 4
        draft.ownerEmail = ownerEmail
        return draft
    }

    // MARK: - Roles

    @Test("Cihazdaki ilk hesap yönetici olur, sonraki hesaplar kullanıcı")
    func firstAccountIsAdmin() async throws {
        let auth = makeAuth()
        #expect(try await auth.signUp(TestAuth.validForm()).role == .admin)
        auth.signOut()
        #expect(try await auth.signUp(TestAuth.validForm(email: "ali@ornek.com")).role == .user)
    }

    @Test("Rollerden önce açılmış hesaplarda en eski hesap yönetici yapılır")
    func ensureAdminPromotesOldest() async throws {
        let auth = makeAuth()
        let oldest = try await auth.signUp(TestAuth.validForm())
        auth.signOut()
        _ = try await auth.signUp(TestAuth.validForm(email: "ali@ornek.com"))

        // Eski sürümden gelen veriyi taklit et: hiç yönetici yok.
        let accounts = SwiftDataAccountRepository(context: context)
        try accounts.setRole(.user, of: oldest.id)
        try accounts.ensureAdminExists()
        #expect(try accounts.account(id: oldest.id)?.role == .admin)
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
        _ = try await auth.signUp(TestAuth.validForm())
        auth.signOut()
        let owner = try await auth.signUp(TestAuth.validForm(email: "sahip@ornek.com"))
        auth.signOut()
        _ = try await auth.signIn(email: "ayse@ornek.com", password: "Masa2026!")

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
        _ = try await auth.signUp(TestAuth.validForm())
        auth.signOut()
        let owner = try await auth.signUp(TestAuth.validForm(email: "sahip@ornek.com"))
        auth.signOut()
        _ = try await auth.signIn(email: "ayse@ornek.com", password: "Masa2026!")

        let store = makeStore()
        let service = makeService(store, makeReservations(store))
        try await service.assignOwner(email: "sahip@ornek.com", to: "satir-arasi")
        #expect(try store.ownerId(of: "satir-arasi") == owner.id)
        await #expect(throws: ManagementError.ownerNotFound) { try await service.assignOwner(email: "yok@ornek.com", to: "satir-arasi") }
    }

    @Test("Kullanıcı rolündeki hesap yönetim işlemlerini yapamaz")
    func userIsNotAuthorized() async throws {
        let auth = makeAuth()
        _ = try await auth.signUp(TestAuth.validForm())
        auth.signOut()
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
