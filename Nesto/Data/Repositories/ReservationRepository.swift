//
//  ReservationRepository.swift
//  Nesto
//

import Combine
import Foundation
import SwiftData

// MARK: - ReservationRepositoryProtocol

/// Rezervasyonların kaynağı. Ekleme, listeleme, güncelleme ve silme bu sözleşmeden geçer.
protocol ReservationRepositoryProtocol: AnyObject {

    /// Rezervasyonlar değiştiğinde yayın yapar; açık ekranlar kendini tazeler.
    var changes: AnyPublisher<Void, Never> { get }

    func reservations(now: Date) async throws -> [ReservationDetails]
    func busyIntervals(for item: VenueWithTables, on dateKey: String, excluding reservationId: String?) async throws -> [BusyInterval]

    func create(_ request: NewReservation, now: Date) async throws -> ReservationDetails
    func reschedule(_ reservationId: String, startsAt: Date, endsAt: Date, now: Date) async throws -> ReservationDetails
    func cancel(_ reservationId: String, now: Date) async throws
    func checkIn(_ reservationId: String, at date: Date) async throws -> ReservationDetails
    /// Oturumu süresinden önce bitirir, cezasını işler ve masayı boşaltır.
    func endSession(_ reservationId: String, at date: Date) async throws -> ReservationDetails
    /// Bir mekândaki bütün hesapların rezervasyonları (işletme paneli için). Kimin ayırdığı yer almaz.
    func reservations(atVenue venueId: String, now: Date) async throws -> [ReservationDetails]
    func delete(_ reservationId: String) async throws
    func attachRemoteId(_ remoteId: Int, to reservationId: String) async throws
}

// MARK: - SwiftDataReservationRepository

/// Rezervasyonları cihazda SwiftData ile saklar.
///
/// Her kayıt bir hesaba aittir: listeler yalnızca oturum açmış hesabın kayıtlarını gösterir.
/// Aynı cihazdaki başka bir hesabın rezervasyonu ise o masayı dolu gösterir.
///
/// Çakışma kontrolü burada yapılır. Supabase bağlandığında bu kontrolün asıl sahibi
/// veritabanı kısıtı olacak; uygulamadaki kontrol yalnızca erken uyarı olarak kalacak.
final class SwiftDataReservationRepository: ReservationRepositoryProtocol {

    // MARK: - Properties

    private let context: ModelContext
    private let session: SessionStore
    /// Mekânlar her kullanımda güncel kaynaktan okunur: yöneticinin eklediği mekân hemen rezerve edilebilir.
    private let venueProvider: () -> [VenueWithTables]
    private let simulator: OccupancySimulator
    /// Telefonlar arası ortak tablo (Supabase). `nil` ise yalnızca bu telefonun verisi kullanılır.
    /// İnternet yoksa da yalnızca bu telefonun verisiyle devam edilir.
    private let shared: SharedReservationStoreProtocol?
    /// Ortak tablodaki rezervasyonların durumunu hesaplamak için saat (testlerde sabitlenir).
    private let clock: () -> Date
    private let changeSubject = PassthroughSubject<Void, Never>()

    var changes: AnyPublisher<Void, Never> {
        changeSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(
        context: ModelContext,
        session: SessionStore,
        venueProvider: @escaping () -> [VenueWithTables],
        simulator: OccupancySimulator,
        shared: SharedReservationStoreProtocol? = nil,
        clock: @escaping () -> Date = Date.init
    ) {
        self.context = context
        self.session = session
        self.venueProvider = venueProvider
        self.simulator = simulator
        self.shared = shared
        self.clock = clock
    }

    /// Sabit mekân listesiyle (testler ve önizlemeler).
    convenience init(
        context: ModelContext,
        session: SessionStore,
        venues: [VenueWithTables],
        simulator: OccupancySimulator,
        shared: SharedReservationStoreProtocol? = nil,
        clock: @escaping () -> Date = Date.init
    ) {
        self.init(context: context, session: session, venueProvider: { venues }, simulator: simulator, shared: shared, clock: clock)
    }

    private var venues: [String: VenueWithTables] {
        Dictionary(venueProvider().map { ($0.venue.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    // MARK: - Read

    func reservations(now: Date) async throws -> [ReservationDetails] {
        let records = try fetchRecords()
        // Varış süresi geçenler "gelinmedi", süresi biten girişler "tamamlandı" olur.
        var changed: [Reservation] = []
        for record in records {
            let resolved = ReservationRules.resolvedStatus(of: record.reservation, now: now)
            if resolved != record.status {
                record.status = resolved
                changed.append(record.reservation)
            }
        }
        if !changed.isEmpty {
            try context.save()
            // "Gelinmedi" olan rezervasyonun masası diğer telefonlarda da boşalsın.
            pushToShared(changed)
        }
        return records.compactMap { details(for: $0.reservation) }
    }

    func busyIntervals(for item: VenueWithTables, on dateKey: String, excluding reservationId: String?) async throws -> [BusyInterval] {
        let local = try busy(for: item, on: dateKey, excluding: reservationId)
        let offset = item.venue.utcOffsetMinutes
        let remote = await sharedReservations(atVenue: item.venue.id)
            .filter { $0.id != reservationId }
            .compactMap { reservation -> BusyInterval? in
                let start = VenueClock.localTime(of: reservation.startsAt, offsetMinutes: offset)
                guard start.dateKey == dateKey else { return nil }
                let duration = Int(reservation.endsAt.timeIntervalSince(reservation.startsAt) / 60)
                return BusyInterval(tableId: reservation.tableId, range: MinuteRange(start: start.minutes, end: start.minutes + duration))
            }
        return (local + remote).sorted { $0.range.start < $1.range.start }
    }

    // MARK: - Write

    func create(_ request: NewReservation, now: Date) async throws -> ReservationDetails {
        try validate(venueId: request.venueId, tableId: request.tableId, startsAt: request.startsAt, endsAt: request.endsAt, excluding: nil)

        let reservation = Reservation(
            id: UUID().uuidString,
            venueId: request.venueId,
            tableId: request.tableId,
            startsAt: request.startsAt,
            endsAt: request.endsAt,
            status: .confirmed,
            createdAt: now,
            checkedInAt: nil,
            remoteId: nil
        )
        let ownerId = try currentAccountId()
        // Önce ortak tabloya yazılır: masa başka telefondan ayrıldıysa veritabanı reddeder.
        try await claimInShared(reservation)
        context.insert(ReservationRecord(reservation: reservation, ownerId: ownerId))
        try saveAndNotify()
        return try requireDetails(for: reservation)
    }

    func reschedule(_ reservationId: String, startsAt: Date, endsAt: Date, now: Date) async throws -> ReservationDetails {
        let record = try requireRecord(reservationId)
        guard ReservationRules.canModify(record.reservation, now: now) else {
            throw RepositoryError.notModifiable
        }
        try validate(venueId: record.venueId, tableId: record.tableId, startsAt: startsAt, endsAt: endsAt, excluding: reservationId)

        var moved = record.reservation
        moved.startsAt = startsAt
        moved.endsAt = endsAt
        try await claimInShared(moved, isUpdate: true)

        record.startsAt = startsAt
        record.endsAt = endsAt
        try saveAndNotify()
        return try requireDetails(for: record.reservation)
    }

    func cancel(_ reservationId: String, now: Date) async throws {
        let record = try requireRecord(reservationId)
        guard ReservationRules.canModify(record.reservation, now: now) else {
            throw RepositoryError.notModifiable
        }
        record.status = .cancelled
        try saveAndNotify()
        pushToShared([record.reservation])
    }

    func checkIn(_ reservationId: String, at date: Date) async throws -> ReservationDetails {
        let record = try requireRecord(reservationId)
        guard ReservationRules.canCheckIn(record.reservation, now: date) else {
            throw RepositoryError.notModifiable
        }
        record.status = .checkedIn
        record.checkedInAt = date
        try saveAndNotify()
        pushToShared([record.reservation])
        return try requireDetails(for: record.reservation)
    }

    func endSession(_ reservationId: String, at date: Date) async throws -> ReservationDetails {
        let record = try requireRecord(reservationId)
        guard ReservationRules.canEndSession(record.reservation, now: date) else {
            throw RepositoryError.sessionNotActive
        }
        record.earlyLeaveFee = EarlyLeavePolicy.quote(for: record.reservation, at: date).fee
        record.endedAt = date
        record.status = .completed
        try saveAndNotify()
        pushToShared([record.reservation])
        return try requireDetails(for: record.reservation)
    }

    func reservations(atVenue venueId: String, now: Date) async throws -> [ReservationDetails] {
        // Yalnızca okunur: durumlar kaydedilmeden, o anki kurala göre hesaplanır.
        let local = try fetchAllRecords().filter { $0.venueId == venueId }.map(\.reservation)
        let localIds = Set(local.map(\.id))
        // Başka telefonlardan yapılan rezervasyonlar da işletme panelinde görünür.
        let remote = await sharedReservations(atVenue: venueId, includingLocal: true).filter { !localIds.contains($0.id) }
        return (local + remote).compactMap { reservation in
            var reservation = reservation
            reservation.status = ReservationRules.resolvedStatus(of: reservation, now: now)
            return details(for: reservation)
        }
    }

    func delete(_ reservationId: String) async throws {
        let record = try requireRecord(reservationId)
        guard !record.status.blocksTable else {
            throw RepositoryError.stillActive
        }
        context.delete(record)
        try saveAndNotify()
    }

    func attachRemoteId(_ remoteId: Int, to reservationId: String) async throws {
        let record = try requireRecord(reservationId)
        record.remoteId = remoteId
        try context.save()
    }

    // MARK: - Validation

    /// Saat, mekân, masa ve çakışma kurallarını kontrol eder.
    private func validate(venueId: String, tableId: String, startsAt: Date, endsAt: Date, excluding: String?) throws {
        guard let item = venues[venueId], item.tables.contains(where: { $0.id == tableId }) else {
            throw RepositoryError.notFound
        }

        let start = VenueClock.localTime(of: startsAt, offsetMinutes: item.venue.utcOffsetMinutes)
        let duration = Int(endsAt.timeIntervalSince(startsAt) / 60)
        let requested = MinuteRange(start: start.minutes, end: start.minutes + duration)
        guard duration > 0,
              let open = Availability.hours(item.venue.hours, on: start.dateKey),
              requested.start >= open.start, requested.end <= open.end else {
            throw RepositoryError.outsideHours
        }

        let isTaken = try busy(for: item, on: start.dateKey, excluding: excluding)
            .contains { $0.tableId == tableId && $0.range.overlaps(requested) }
        if isTaken {
            throw RepositoryError.tableUnavailable
        }

        // Kişi aynı anda iki masada oturamaz.
        let overlapsOwn = try fetchRecords().contains { record in
            record.id != excluding && record.status.blocksTable
                && record.startsAt < endsAt && record.endsAt > startsAt
        }
        if overlapsOwn {
            throw RepositoryError.overlapsOwnReservation
        }
    }

    // MARK: - Shared Table

    /// Başka telefonların hâlâ masayı tutan rezervasyonları. Bu telefonda kaydı olanlar yerelden okunur.
    /// İnternet yoksa boş döner; uygulama bu telefonun verisiyle çalışmaya devam eder.
    private func sharedReservations(atVenue venueId: String, includingLocal: Bool = false) async -> [Reservation] {
        guard let shared else { return [] }
        let now = clock()
        guard let rows = try? await shared.reservations(atVenue: venueId, endingAfter: now.addingTimeInterval(-86_400)) else { return [] }
        let localIds = includingLocal ? [] : Set(((try? fetchAllRecords()) ?? []).map(\.id))
        return rows.filter { row in
            !localIds.contains(row.id) && ReservationRules.resolvedStatus(of: row, now: now).blocksTable
        }
    }

    /// Masayı ortak tabloda ayırır. Çakışma varsa "masa dolu" hatası verir; internet yoksa sessizce geçer.
    private func claimInShared(_ reservation: Reservation, isUpdate: Bool = false) async throws {
        guard let shared else { return }
        do {
            if isUpdate {
                try await shared.update(reservation)
            } else {
                try await shared.insert(reservation)
            }
        } catch SharedStoreError.conflict {
            throw RepositoryError.tableUnavailable
        } catch {
            // Ağ hatası: rezervasyon bu telefonda yine de yapılır.
        }
    }

    /// Durum değişikliğini (iptal, giriş, bitiş) ortak tabloya bildirir; sonucu beklenmez.
    private func pushToShared(_ reservations: [Reservation]) {
        guard let shared, !reservations.isEmpty else { return }
        Task {
            for reservation in reservations {
                try? await shared.update(reservation)
            }
        }
    }

    // MARK: - Busy Intervals

    private func busy(for item: VenueWithTables, on dateKey: String, excluding: String?) throws -> [BusyInterval] {
        guard let open = Availability.hours(item.venue.hours, on: dateKey) else { return [] }
        let offset = item.venue.utcOffsetMinutes

        // Cihazdaki bütün hesapların rezervasyonları masayı doldurur.
        let own = try fetchAllRecords()
            .filter { $0.venueId == item.venue.id && $0.id != excluding && $0.status.blocksTable }
            .compactMap { record -> BusyInterval? in
                let start = VenueClock.localTime(of: record.startsAt, offsetMinutes: offset)
                guard start.dateKey == dateKey else { return nil }
                let duration = Int(record.endsAt.timeIntervalSince(record.startsAt) / 60)
                return BusyInterval(tableId: record.tableId, range: MinuteRange(start: start.minutes, end: start.minutes + duration))
            }

        // Örnek doluluk yalnızca örnek mekânlar içindir; yöneticinin eklediği firmada gerçek rezervasyonlar görünür.
        let isSample = SampleVenues.all.contains { $0.venue.id == item.venue.id }
        let simulated = isSample ? simulator.busyIntervals(for: item.tables, open: open, dateKey: dateKey) : []
        let others = simulated
            .filter { other in !own.contains { $0.tableId == other.tableId && $0.range.overlaps(other.range) } }

        return (own + others).sorted { $0.range.start < $1.range.start }
    }

    // MARK: - Helpers

    /// Oturum açmış hesabın rezervasyonları.
    private func fetchRecords() throws -> [ReservationRecord] {
        let ownerId = try currentAccountId()
        return try context.fetch(FetchDescriptor<ReservationRecord>(
            predicate: #Predicate { $0.ownerId == ownerId },
            sortBy: [SortDescriptor(\.startsAt)]
        ))
    }

    private func fetchAllRecords() throws -> [ReservationRecord] {
        try context.fetch(FetchDescriptor<ReservationRecord>(sortBy: [SortDescriptor(\.startsAt)]))
    }

    private func currentAccountId() throws -> String {
        guard let accountId = session.accountId else { throw AuthError.notSignedIn }
        return accountId
    }

    private func requireRecord(_ id: String) throws -> ReservationRecord {
        guard let record = try fetchRecords().first(where: { $0.id == id }) else {
            throw RepositoryError.notFound
        }
        return record
    }

    private func details(for reservation: Reservation) -> ReservationDetails? {
        guard let item = venues[reservation.venueId],
              let table = item.tables.first(where: { $0.id == reservation.tableId }) else { return nil }
        return ReservationDetails(
            reservation: reservation,
            venueName: item.venue.name,
            venueDistrict: item.venue.district,
            tableNumber: table.number,
            utcOffsetMinutes: item.venue.utcOffsetMinutes
        )
    }

    private func requireDetails(for reservation: Reservation) throws -> ReservationDetails {
        guard let details = details(for: reservation) else { throw RepositoryError.notFound }
        return details
    }

    private func saveAndNotify() throws {
        try context.save()
        changeSubject.send()
    }
}
