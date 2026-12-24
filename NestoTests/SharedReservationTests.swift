//
//  SharedReservationTests.swift
//  NestoTests
//

import Foundation
import SwiftData
import Testing
@testable import Nesto

/// İki telefonun ortak rezervasyon tablosu. Supabase yerine aynı kuralı uygulayan bellek içi bir tablo kullanılır.
@Suite("Telefonlar arası ortak rezervasyon")
struct SharedReservationTests {

    // MARK: - Fixture

    private let table = InMemorySharedStore()
    private let venue: VenueWithTables = {
        var draft = VenueDraft()
        draft.name = "Ortak Kitaplık"
        draft.district = "Kadıköy"
        draft.tableCount = 2
        return VenueFactory.make(from: draft, existingIds: [], existingCodes: [])
    }()

    /// Telefonların veritabanları test boyunca bellekte kalsın diye tutulur.
    private let containers = ContainerBag()

    /// Ayrı veritabanı ve ayrı oturumla bir telefon.
    private func makePhone(_ accountId: String) -> SwiftDataReservationRepository {
        let container = PersistenceController.makeContainer(inMemory: true)
        containers.items.append(container)
        return SwiftDataReservationRepository(
            context: container.mainContext,
            session: TestAuth.session(accountId: accountId),
            venues: [venue],
            simulator: OccupancySimulator(),
            shared: table,
            clock: { TestClock.date(10) }
        )
    }

    private func request(hour: Int, table index: Int = 0) -> NewReservation {
        let start = VenueClock.instant(of: LocalTime(dateKey: TestClock.tuesday, minutes: hour * 60), offsetMinutes: 180)
        return NewReservation(venueId: venue.venue.id, tableId: venue.tables[index].id, startsAt: start, endsAt: start.addingTimeInterval(3_600))
    }

    /// Durum değişikliği ortak tabloya arka planda gider; testte gidene kadar beklenir.
    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    // MARK: - Tests

    @Test("İki telefon aynı masayı aynı saate ayıramaz; ikinci telefon masayı dolu görür")
    func noDoubleBookingAcrossPhones() async throws {
        let phoneA = makePhone("ali")
        let phoneB = makePhone("ayse")

        _ = try await phoneA.create(request(hour: 12), now: TestClock.date(10))
        #expect(table.rows.count == 1)

        // B'nin telefonunda bu rezervasyonun kaydı yok ama masa dolu görünür.
        let busy = try await phoneB.busyIntervals(for: venue, on: TestClock.tuesday, excluding: nil)
        #expect(busy.map(\.tableId) == [venue.tables[0].id])
        #expect(busy.first?.range == MinuteRange(start: 12 * 60, end: 13 * 60))

        // Aynı masa, aynı saat: ortak tablo reddeder, B'de kayıt oluşmaz.
        await #expect(throws: RepositoryError.tableUnavailable) {
            try await phoneB.create(request(hour: 12), now: TestClock.date(10))
        }
        #expect(try await phoneB.reservations(now: TestClock.date(10)).isEmpty)

        // Uç uca saat ve başka masa serbesttir.
        _ = try await phoneB.create(request(hour: 13), now: TestClock.date(10))
        _ = try await phoneB.create(request(hour: 14, table: 1), now: TestClock.date(10))
        #expect(table.rows.count == 3)
    }

    @Test("İptal edilen masa diğer telefonda da boşalır")
    func cancelFreesTableEverywhere() async throws {
        let phoneA = makePhone("ali")
        let phoneB = makePhone("ayse")
        let booked = try await phoneA.create(request(hour: 12), now: TestClock.date(10))

        try await phoneA.cancel(booked.id, now: TestClock.date(10))
        try await waitUntil { table.rows.first?.status == .cancelled }

        #expect(try await phoneB.busyIntervals(for: venue, on: TestClock.tuesday, excluding: nil).isEmpty)
        _ = try await phoneB.create(request(hour: 12), now: TestClock.date(10))
    }

    @Test("İşletme paneli başka telefondan yapılan rezervasyonu görür")
    func ownerSeesOtherPhones() async throws {
        let phoneA = makePhone("ali")
        let ownerPhone = makePhone("sahip")
        let booked = try await phoneA.create(request(hour: 12), now: TestClock.date(10))

        let atVenue = try await ownerPhone.reservations(atVenue: venue.venue.id, now: TestClock.date(10))
        #expect(atVenue.map(\.id) == [booked.id])
        #expect(atVenue.first?.tableNumber == 1)
    }

    @Test("İnternet yoksa rezervasyon yalnızca bu telefonda yapılır")
    func offlineFallsBackToPhone() async throws {
        table.isOffline = true
        let phoneA = makePhone("ali")

        let booked = try await phoneA.create(request(hour: 12), now: TestClock.date(10))
        #expect(try await phoneA.reservations(now: TestClock.date(10)).map(\.id) == [booked.id])
        #expect(table.rows.isEmpty)
        // Ortak tabloya ulaşılamasa da masa durumu bu telefonun verisiyle gösterilir.
        #expect(try await phoneA.busyIntervals(for: venue, on: TestClock.tuesday, excluding: nil).count == 1)
    }

    @Test("Ortak tablo satırı tarihleri ISO 8601 olarak yazar ve okur")
    func rowDates() throws {
        let start = TestClock.date(12)
        let reservation = Reservation(
            id: "r1", venueId: "v", tableId: "v-1", startsAt: start, endsAt: start.addingTimeInterval(3_600),
            status: .checkedIn, createdAt: start, checkedInAt: nil, remoteId: nil
        )
        let row = SharedReservationRow(reservation)
        #expect(row.startsAt == "2026-12-22T09:00:00Z")
        #expect(row.status == "checked_in")
        #expect(row.reservation?.startsAt == start)
        // Postgres'in döndürdüğü biçimler.
        #expect(SharedReservationRow.parse("2026-12-22T09:00:00+00:00") == start)
        #expect(SharedReservationRow.parse("2026-12-22T09:00:00.250+00:00") == start.addingTimeInterval(0.25))
    }
}

// MARK: - ContainerBag

final class ContainerBag {
    var items: [ModelContainer] = []
}

// MARK: - InMemorySharedStore

/// Supabase tablosunun testteki karşılığı: aynı masada çakışan aktif rezervasyonları reddeder
/// (`no_double_booking` kısıtının aynısı).
final class InMemorySharedStore: SharedReservationStoreProtocol {

    private(set) var rows: [Reservation] = []
    var isOffline = false

    func reservations(atVenue venueId: String, endingAfter date: Date) async throws -> [Reservation] {
        try checkConnection()
        return rows.filter { $0.venueId == venueId && $0.endsAt > date }
    }

    func insert(_ reservation: Reservation) async throws {
        try checkConnection()
        try checkConflict(reservation)
        rows.append(reservation)
    }

    func update(_ reservation: Reservation) async throws {
        try checkConnection()
        try checkConflict(reservation)
        rows.removeAll { $0.id == reservation.id }
        rows.append(reservation)
    }

    private func checkConnection() throws {
        if isOffline { throw URLError(.notConnectedToInternet) }
    }

    private func checkConflict(_ new: Reservation) throws {
        guard new.status.blocksTable else { return }
        let clash = rows.contains { row in
            row.id != new.id && row.tableId == new.tableId && row.status.blocksTable
                && row.startsAt < new.endsAt && row.endsAt > new.startsAt
        }
        if clash { throw SharedStoreError.conflict }
    }
}
