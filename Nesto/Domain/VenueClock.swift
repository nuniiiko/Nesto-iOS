//
//  VenueClock.swift
//  Nesto
//

import Foundation

// MARK: - LocalTime

/// Mekânın yerel saatinde bir an: gün `YYYY-MM-DD`, saat ise gece yarısından itibaren dakikadır.
///
/// Hesaplar mekânın saatinde yapılır; telefon başka bir saat diliminde olsa da
/// mekânın açılış saati doğru kalır.
nonisolated struct LocalTime: Hashable {
    var dateKey: String
    var minutes: Int
}

// MARK: - VenueClock

/// Tarih dönüşümleri. Bütün hesaplar UTC takvimi üzerinde, mekânın sabit farkıyla yapılır.
nonisolated enum VenueClock {

    // MARK: - Private

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    private static let keyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static func startOfDay(_ dateKey: String) -> Date {
        keyFormatter.date(from: dateKey) ?? .distantPast
    }

    // MARK: - Conversions

    /// Gerçek bir anın mekândaki yerel karşılığı.
    static func localTime(of instant: Date, offsetMinutes: Int) -> LocalTime {
        let shifted = instant.addingTimeInterval(TimeInterval(offsetMinutes * 60))
        let parts = calendar.dateComponents([.hour, .minute], from: shifted)
        return LocalTime(
            dateKey: keyFormatter.string(from: shifted),
            minutes: (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        )
    }

    /// Mekândaki yerel zamanın gerçek an karşılığı.
    static func instant(of local: LocalTime, offsetMinutes: Int) -> Date {
        startOfDay(local.dateKey).addingTimeInterval(TimeInterval((local.minutes - offsetMinutes) * 60))
    }

    static func addDays(_ dateKey: String, _ days: Int) -> String {
        keyFormatter.string(from: startOfDay(dateKey).addingTimeInterval(TimeInterval(days * 86_400)))
    }

    /// 0 = Pazar.
    static func weekday(of dateKey: String) -> Int {
        calendar.component(.weekday, from: startOfDay(dateKey)) - 1
    }
}

// MARK: - TimeText

/// Saat ve günlerin Türkçe metinleri.
nonisolated enum TimeText {

    static let weekdays = ["Pazar", "Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi"]
    static let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
                         "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    /// `14:00`. Gece yarısı biten aralık `24:00` olarak yazılabilir.
    static func clock(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    /// `14:00–17:00`.
    static func range(_ range: MinuteRange) -> String {
        "\(clock(range.start))–\(clock(range.end))"
    }

    /// "Bugün", "Yarın" ya da "23 Aralık Salı".
    static func day(_ dateKey: String, today: String) -> String {
        if dateKey == today { return "Bugün" }
        if dateKey == VenueClock.addDays(today, 1) { return "Yarın" }
        let month = months[(Int(dateKey.dropFirst(5).prefix(2)) ?? 1) - 1]
        let day = Int(dateKey.suffix(2)) ?? 1
        return "\(day) \(month) \(weekdays[VenueClock.weekday(of: dateKey)])"
    }

    /// "2 saat 30 dakika"; süre yoksa "0 dakika".
    static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let rest = minutes % 60
        guard hours > 0 || rest > 0 else { return "0 dakika" }
        return [hours > 0 ? "\(hours) saat" : nil, rest > 0 ? "\(rest) dakika" : nil]
            .compactMap { $0 }
            .joined(separator: " ")
    }

    /// Bekleme süresi: bir günden kısaysa saat ve dakika, değilse gün ve saat.
    /// Gün yuvarlanmaz: yarınki rezervasyona "2 gün" denmez.
    /// "45 dakika", "3 saat 10 dakika", "1 gün 13 saat", "2 gün".
    static func waitingTime(_ minutes: Int) -> String {
        let day = 24 * 60
        guard minutes >= day else { return duration(minutes) }
        let hours = minutes % day / 60
        return "\(minutes / day) gün" + (hours > 0 ? " \(hours) saat" : "")
    }

    /// Sayaç: "1:23:45", bir saatten azsa "23:45", bir günden uzunsa "1 gün 13 saat".
    static func countdown(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval.rounded(.up)))
        let (hours, minutes, rest) = (seconds / 3600, seconds / 60 % 60, seconds % 60)
        if hours >= 24 { return waitingTime(seconds / 60) }
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, rest)
            : String(format: "%02d:%02d", minutes, rest)
    }

    /// "40 TL".
    static func price(_ lira: Int) -> String {
        "\(lira) TL"
    }
}
