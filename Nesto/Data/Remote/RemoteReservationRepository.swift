//
//  RemoteReservationRepository.swift
//  Nesto
//

import Combine
import Foundation

/// Rezervasyonları ortak veritabanında tutar.
///
/// Çakışma, çalışma saati, giriş süresi ve ceza kuralları sunucuda uygulanır: iki telefon aynı masayı
/// aynı anda isterse veritabanı yalnızca birini kabul eder. Zamanı da sunucu belirler;
/// telefonun saatini değiştirmek kuralları aşmaz.
final class RemoteReservationRepository: ReservationRepositoryProtocol {

    // MARK: - Properties

    private let gateway: SupabaseGateway
    private let venues: RemoteVenueRepository
    private let sharedBusy = SharedFetch<[RemoteBusyTable]>()
    /// Çıkışta hatırlatıcıları kaldırmak için, son okunan aktif rezervasyonlar.
    private(set) var activeReservationIds: Set<String> = []

    var changes: AnyPublisher<Void, Never> { gateway.changes }

    // MARK: - Init

    init(gateway: SupabaseGateway, venues: RemoteVenueRepository) {
        self.gateway = gateway
        self.venues = venues
    }

    // MARK: - Read

    func reservations(now: Date) async throws -> [ReservationDetails] {
        async let rows: [RemoteReservation] = gateway.call("my_reservations")
        async let items = venues.venuesIncludingRemoved()
        let details = try await Self.details(for: rows, in: items)
        activeReservationIds = Set(details.filter(\.status.blocksTable).map(\.id))
        return details
    }

    func busyIntervals(for item: VenueWithTables, on dateKey: String, excluding reservationId: String?) async throws -> [BusyInterval] {
        let gateway = gateway
        let rows = try await sharedBusy.value(generation: gateway.generation) {
            try await gateway.call("busy_tables")
        }
        return rows
            .filter { $0.venueId == item.venue.id && $0.id != reservationId }
            .compactMap { row in
                let start = VenueClock.localTime(
                    of: Date(timeIntervalSince1970: row.startsAt),
                    offsetMinutes: item.venue.utcOffsetMinutes
                )
                guard start.dateKey == dateKey else { return nil }
                let duration = Int((row.endsAt - row.startsAt) / 60)
                return BusyInterval(tableId: row.tableId, range: MinuteRange(start: start.minutes, end: start.minutes + duration))
            }
            .sorted { $0.range.start < $1.range.start }
    }

    func reservations(atVenue venueId: String, now: Date) async throws -> [ReservationDetails] {
        async let panel: RemoteOwnerPanel = gateway.call("owner_panel")
        async let items = venues.venuesIncludingRemoved()
        return try await Self.details(for: panel.reservations.filter { $0.venueId == venueId }, in: items)
    }

    // MARK: - Write

    func create(_ request: NewReservation, now: Date) async throws -> ReservationDetails {
        try await write("create_reservation", RemoteArguments.NewSlot(
            p_venue_id: request.venueId,
            p_table_id: request.tableId,
            p_starts_at: request.startsAt.timeIntervalSince1970,
            p_ends_at: request.endsAt.timeIntervalSince1970
        ))
    }

    func reschedule(_ reservationId: String, startsAt: Date, endsAt: Date, now: Date) async throws -> ReservationDetails {
        try await write("reschedule_reservation", RemoteArguments.MovedSlot(
            p_id: reservationId,
            p_starts_at: startsAt.timeIntervalSince1970,
            p_ends_at: endsAt.timeIntervalSince1970
        ))
    }

    func cancel(_ reservationId: String, now: Date) async throws {
        _ = try await write("cancel_reservation", RemoteArguments.ReservationId(p_id: reservationId))
    }

    func checkIn(_ reservationId: String, at date: Date) async throws -> ReservationDetails {
        try await write("check_in_reservation", RemoteArguments.ReservationId(p_id: reservationId))
    }

    func endSession(_ reservationId: String, at date: Date) async throws -> ReservationDetails {
        try await write("end_reservation", RemoteArguments.ReservationId(p_id: reservationId))
    }

    func delete(_ reservationId: String) async throws {
        // Reddedilen işlem de değişiklik sayılır: ekrandaki liste eskimiş demektir.
        defer { gateway.notifyChange() }
        let _: Bool = try await gateway.call("delete_reservation", RemoteArguments.ReservationId(p_id: reservationId))
    }

    // MARK: - Helpers

    private func write(_ function: String, _ arguments: any Encodable & Sendable) async throws -> ReservationDetails {
        // Mekân adı önce okunur: kayıt yazıldıktan sonra bağlantı koparsa işlem başarısız görünmesin.
        let items = try await venues.venuesIncludingRemoved()
        defer { gateway.notifyChange() }
        let row: RemoteReservation = try await gateway.call(function, arguments)
        guard let details = Self.details(for: [row], in: items).first else { throw RepositoryError.notFound }
        return details
    }

    static func details(for rows: [RemoteReservation], in items: [VenueWithTables]) -> [ReservationDetails] {
        let byId = Dictionary(items.map { ($0.venue.id, $0) }, uniquingKeysWith: { first, _ in first })
        return rows.compactMap { row in
            guard let reservation = row.reservation, let item = byId[row.venueId],
                  let table = item.tables.first(where: { $0.id == row.tableId }) else { return nil }
            return ReservationDetails(
                reservation: reservation,
                venueName: item.venue.name,
                venueDistrict: item.venue.district,
                tableNumber: table.number,
                utcOffsetMinutes: item.venue.utcOffsetMinutes
            )
        }
    }
}
