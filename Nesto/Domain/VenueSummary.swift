//
//  VenueSummary.swift
//  Nesto
//

import Foundation

/// Bir mekân ve masalarının, şu anki (kapalıysa bir sonraki açılıştaki) doluluğu.
///
/// Ekranlar doluluğu kendileri hesaplamaz; hepsi bu tek modelden okur.
struct VenueSummary: Identifiable, Hashable {

    // MARK: - Properties

    let venue: Venue
    let tables: [VenueTable]
    /// Mekânın yerel takvimine göre bugün.
    let today: String
    let isOpen: Bool
    /// Doluluğun hesaplandığı an: açıksa şimdi, değilse bir sonraki açılış.
    let reference: LocalTime?
    let busy: [BusyInterval]

    var id: String { venue.id }

    // MARK: - Init

    /// - Parameter busy: `reference` gününe ait dolu aralıklar.
    init(item: VenueWithTables, now: Date, busy: [BusyInterval]) {
        let local = VenueClock.localTime(of: now, offsetMinutes: item.venue.utcOffsetMinutes)
        self.venue = item.venue
        self.tables = item.tables
        self.today = local.dateKey
        self.isOpen = Availability.isOpen(item.venue.hours, at: local)
        let reference = Availability.nextOpenTime(item.venue.hours, from: local)
        self.reference = reference
        self.busy = reference == nil ? [] : busy
    }

    /// Doluluğun hangi an için hesaplanacağı: açıksa şimdi, değilse bir sonraki açılış.
    static func referenceTime(for venue: Venue, now: Date) -> LocalTime? {
        Availability.nextOpenTime(venue.hours, from: VenueClock.localTime(of: now, offsetMinutes: venue.utcOffsetMinutes))
    }

    // MARK: - Tables

    func busyRanges(for tableId: String) -> [MinuteRange] {
        busy.filter { $0.tableId == tableId }.map(\.range)
    }

    func isTableFree(_ tableId: String) -> Bool {
        guard let reference else { return false }
        return Availability.isFree(busyRanges(for: tableId), at: reference.minutes)
    }

    /// İstenen özelliklere uyan masalar ve bunlardan boş olanların sayısı.
    func tableCount(matching features: Set<TableFeature> = []) -> (total: Int, free: Int) {
        let matching = tables.filter { $0.has(features) }
        return (matching.count, matching.filter { isTableFree($0.id) }.count)
    }

    // MARK: - Texts

    /// "Şu an" ya da "Yarın 09:00 için".
    var referenceLabel: String {
        if isOpen { return "Şu an" }
        guard let reference else { return "Kapalı," }
        return "\(TimeText.day(reference.dateKey, today: today)) \(TimeText.clock(reference.minutes)) için"
    }

    /// "Şu an 3 masa boş" ya da "Yarın 09:00 için boş uygun masa yok".
    func availabilityText(matching features: Set<TableFeature> = []) -> String {
        let free = tableCount(matching: features).free
        let kind = features.isEmpty ? "masa" : "uygun masa"
        return "\(referenceLabel) \(free > 0 ? "\(free) \(kind) boş" : "boş \(kind) yok")"
    }

    /// "Saat 16:30 olana kadar boş" ya da "Kapanışa kadar dolu".
    func availabilityText(for table: VenueTable) -> String {
        guard let reference, let open = Availability.hours(venue.hours, on: reference.dateKey) else {
            return "Kapalı"
        }
        let until = Availability.statusUntil(busyRanges(for: table.id), from: reference.minutes, closing: open.end)
        let status = isTableFree(table.id) ? "boş" : "dolu"
        return until == open.end ? "Kapanışa kadar \(status)" : "Saat \(TimeText.clock(until)) olana kadar \(status)"
    }
}
