//
//  OccupancySimulator.swift
//  Nesto
//

import Foundation

/// Diğer kullanıcıların rezervasyonlarını temsil eden, gün ve masaya göre sabit doluluklar.
///
/// Backend olmadığı için mekânlar boş görünmesin diye vardır. Aynı masa ve gün için
/// her zaman aynı sonucu üretir; algoritma Android sürümüyle bit düzeyinde aynıdır,
/// bu yüzden iki uygulama aynı dolulukları gösterir (bkz. `OccupancySimulatorTests`).
struct OccupancySimulator {

    // MARK: - Busy Intervals

    func busyIntervals(for tables: [VenueTable], open: MinuteRange, dateKey: String) -> [BusyInterval] {
        let halfSlots = open.duration / Availability.slotMinutes / 2
        guard halfSlots > 2 else { return [] }

        return tables.flatMap { table -> [BusyInterval] in
            let seed = Self.hash("\(table.id)/\(dateKey)")
            // Gün iki yarıya bölünür ve her yarıda en fazla bir kayıt olur; böylece kayıtlar çakışmaz.
            return [0, 1].compactMap { half -> BusyInterval? in
                let bits = Int((seed >> UInt32(half * 12)) & 0xFFF)
                if bits % 5 == 0 { return nil }
                let first = (bits >> 3) % (halfSlots - 2)
                let last = min(halfSlots, first + 3 + ((bits >> 7) % 5))
                let toMinutes = { (slot: Int) in open.start + (half * halfSlots + slot) * Availability.slotMinutes }
                return BusyInterval(tableId: table.id, range: MinuteRange(start: toMinutes(first), end: toMinutes(last)))
            }
        }
    }

    // MARK: - Hash

    /// FNV-1a: aynı metin için her zaman aynı 32 bit sayı.
    ///
    /// `&*` taşmayı yok sayan çarpmadır; JavaScript'teki `Math.imul` ile aynı sonucu verir.
    static func hash(_ text: String) -> UInt32 {
        var value: UInt32 = 2_166_136_261
        for unit in text.utf16 {
            value = (value ^ UInt32(unit)) &* 16_777_619
        }
        return value
    }
}
