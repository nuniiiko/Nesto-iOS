//
//  ReservationRepositoryTests.swift
//  NestoTests
//

import Foundation
import SwiftData
import Testing
@testable import Nesto

/// SwiftData kalıcılığı, bellek içi depoyla uçtan uca denenir.
@Suite("Rezervasyon deposu")
struct ReservationRepositoryTests {

    /// `ModelContext` kapsayıcısını güçlü tutmaz; test boyunca kapsayıcı burada yaşar.
    /// Swift Testing her test için yeni bir örnek oluşturduğundan testler birbirini etkilemez.
    private let container = PersistenceController.makeContainer(inMemory: true)
    private let session = TestAuth.session(accountId: "hesap-a")

    private func makeRepository() -> SwiftDataReservationRepository {
        SwiftDataReservationRepository(context: container.mainContext, session: session, venues: SampleVenues.all, simulator: OccupancySimulator())
    }

    /// Simülasyonun boş bıraktığı ilk iki saatlik aralık.
    private func freeSlot(in repository: SwiftDataReservationRepository) async throws -> (table: VenueTable, start: Int) {
        let item = try #require(SampleVenues.all.first { $0.venue.id == "satir-arasi" })
        let open = try #require(Availability.hours(item.venue.hours, on: TestClock.tuesday))
        let busy = try await repository.busyIntervals(for: item, on: TestClock.tuesday, excluding: nil)
        for table in item.tables {
            let ranges = busy.filter { $0.tableId == table.id }.map(\.range)
            if let start = Availability.startOptions(open: open, busy: ranges, earliest: 0)
                .first(where: { Availability.endOptions(open: open, busy: ranges, start: $0).contains($0 + 120) }) {
                return (table, start)
            }
        }
        throw RepositoryError.tableUnavailable
    }

    @Test("Ekle, listele, güncelle, iptal et ve sil")
    func crudFlow() async throws {
        let repository = makeRepository()
        let slot = try await freeSlot(in: repository)
        let now = TestClock.date(9, on: "2026-12-21")
        let start = TestClock.date(0).addingTimeInterval(TimeInterval(slot.start * 60))

        let created = try await repository.create(
            NewReservation(venueId: "satir-arasi", tableId: slot.table.id, startsAt: start, endsAt: start.addingTimeInterval(7_200)),
            now: now
        )
        #expect(try await repository.reservations(now: now).map(\.id) == [created.id])

        let moved = try await repository.reschedule(created.id, startsAt: start, endsAt: start.addingTimeInterval(3_600), now: now)
        #expect(moved.reservation.endsAt == start.addingTimeInterval(3_600))

        await #expect(throws: RepositoryError.stillActive) { try await repository.delete(created.id) }

        try await repository.cancel(created.id, now: now)
        try await repository.delete(created.id)
        #expect(try await repository.reservations(now: now).isEmpty)
    }

    @Test("Aynı saatte ikinci rezervasyon yapılamaz")
    func rejectsOwnOverlap() async throws {
        let repository = makeRepository()
        let slot = try await freeSlot(in: repository)
        let now = TestClock.date(9, on: "2026-12-21")
        let start = TestClock.date(0).addingTimeInterval(TimeInterval(slot.start * 60))
        let request = NewReservation(venueId: "satir-arasi", tableId: slot.table.id, startsAt: start, endsAt: start.addingTimeInterval(3_600))

        _ = try await repository.create(request, now: now)
        await #expect(throws: (any Error).self) { try await repository.create(request, now: now) }
    }

    @Test("Oturum erken bitince ceza işlenir ve masa boşalır")
    func endsSessionEarly() async throws {
        let repository = makeRepository()
        let slot = try await freeSlot(in: repository)
        let start = TestClock.date(0).addingTimeInterval(TimeInterval(slot.start * 60))
        let request = NewReservation(venueId: "satir-arasi", tableId: slot.table.id, startsAt: start, endsAt: start.addingTimeInterval(7_200))
        let created = try await repository.create(request, now: start.addingTimeInterval(-3_600))

        // QR okutulmadan oturum bitirilemez.
        await #expect(throws: RepositoryError.sessionNotActive) { try await repository.endSession(created.id, at: start) }

        _ = try await repository.checkIn(created.id, at: start)
        let leftAt = start.addingTimeInterval(3_600)
        let ended = try await repository.endSession(created.id, at: leftAt)
        #expect(ended.status == .completed)
        #expect(ended.reservation.endedAt == leftAt)
        #expect(ended.reservation.earlyLeaveFee == 40)

        // Ceza kalıcıdır, ikinci kez kesilmez; masa yeniden ayrılabilir.
        await #expect(throws: RepositoryError.sessionNotActive) { try await repository.endSession(created.id, at: leftAt) }
        #expect(try await repository.reservations(now: leftAt).first?.reservation.earlyLeaveFee == 40)
        _ = try await repository.create(
            NewReservation(venueId: "satir-arasi", tableId: slot.table.id, startsAt: leftAt, endsAt: start.addingTimeInterval(7_200)), now: leftAt
        )
    }

    @Test("Başka hesabın rezervasyonu listede görünmez ama masayı doldurur")
    func accountsAreIsolated() async throws {
        let repository = makeRepository()
        let slot = try await freeSlot(in: repository)
        let now = TestClock.date(9, on: "2026-12-21")
        let start = TestClock.date(0).addingTimeInterval(TimeInterval(slot.start * 60))
        let request = NewReservation(venueId: "satir-arasi", tableId: slot.table.id, startsAt: start, endsAt: start.addingTimeInterval(7_200))
        _ = try await repository.create(request, now: now)

        session.begin(accountId: "hesap-b")
        #expect(try await repository.reservations(now: now).isEmpty)
        await #expect(throws: RepositoryError.tableUnavailable) { try await repository.create(request, now: now) }

        session.end()
        await #expect(throws: AuthError.notSignedIn) { try await repository.reservations(now: now) }
    }
}
