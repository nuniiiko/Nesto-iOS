//
//  Availability.swift
//  Nesto
//

import Foundation

/// Masa uygunluğu hesapları.
///
/// Bu hesaplar arayüzün doğru seçenekleri göstermesi içindir. Rezervasyonun
/// geçerliliğine repository (ileride PostgreSQL kısıtı) karar verir.
enum Availability {

    // MARK: - Constants

    /// Saat seçimleri yarım saatlik dilimlerle yapılır.
    static let slotMinutes = 30

    /// Kaç gün sonrasına kadar rezervasyon yapılabileceği.
    static let bookingWindowDays = 14

    // MARK: - Opening Hours

    static func hours(_ hours: WeeklyHours, on dateKey: String) -> MinuteRange? {
        hours[VenueClock.weekday(of: dateKey)]
    }

    static func isOpen(_ hours: WeeklyHours, at time: LocalTime) -> Bool {
        self.hours(hours, on: time.dateKey)?.contains(time.minutes) ?? false
    }

    /// Mekân açıksa şu an, kapalıysa bir sonraki açılış anı. Hiçbir gün açık değilse `nil`.
    static func nextOpenTime(_ hours: WeeklyHours, from now: LocalTime) -> LocalTime? {
        if isOpen(hours, at: now) { return now }
        for offset in 0...7 {
            let dateKey = VenueClock.addDays(now.dateKey, offset)
            if let day = self.hours(hours, on: dateKey), offset > 0 || now.minutes < day.start {
                return LocalTime(dateKey: dateKey, minutes: day.start)
            }
        }
        return nil
    }

    // MARK: - Table Status

    static func isFree(_ busy: [MinuteRange], at minute: Int) -> Bool {
        !busy.contains { $0.contains(minute) }
    }

    /// Masanın durumunun değişeceği dakika: boşsa dolacağı, doluysa boşalacağı an (ya da kapanış).
    static func statusUntil(_ busy: [MinuteRange], from minute: Int, closing: Int) -> Int {
        if isFree(busy, at: minute) {
            let nextStart = busy.filter { $0.start > minute }.map(\.start).min() ?? closing
            return min(closing, nextStart)
        }
        // Art arda gelen dolu aralıklar tek bir dolu dönem sayılır.
        var end = minute
        while let next = busy.first(where: { end >= $0.start && end < $0.end }) {
            end = next.end
        }
        return min(end, closing)
    }

    // MARK: - Time Options

    /// Geçmişte kalmayan ve en az bir dilimi boş olan başlangıç saatleri.
    static func startOptions(open: MinuteRange, busy: [MinuteRange], earliest: Int) -> [Int] {
        stride(from: open.start, through: open.end - slotMinutes, by: slotMinutes).filter { start in
            let slot = MinuteRange(start: start, end: start + slotMinutes)
            return start >= earliest && !busy.contains { $0.overlaps(slot) }
        }
    }

    /// Başlangıçtan sonraki ilk dolu aralığa ya da kapanışa kadar seçilebilecek bitiş saatleri.
    static func endOptions(open: MinuteRange, busy: [MinuteRange], start: Int) -> [Int] {
        let limit = statusUntil(busy, from: start, closing: open.end)
        guard limit >= start + slotMinutes else { return [] }
        return Array(stride(from: start + slotMinutes, through: limit, by: slotMinutes))
    }
}
