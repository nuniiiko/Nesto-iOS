//
//  Reservation.swift
//  Nesto
//

import Foundation

// MARK: - ReservationStatus

/// Rezervasyonun yaşam döngüsü. Ham değerler veritabanındaki değerlerle aynıdır.
nonisolated enum ReservationStatus: String, CaseIterable {
    case pending
    case confirmed
    case checkedIn = "checked_in"
    case completed
    case cancelled
    case noShow = "no_show"

    var title: String {
        switch self {
        case .pending: return "Onay bekliyor"
        case .confirmed: return "Onaylandı"
        case .checkedIn: return "Giriş yapıldı"
        case .completed: return "Tamamlandı"
        case .cancelled: return "İptal edildi"
        case .noShow: return "Gelinmedi"
        }
    }

    /// Masayı dolduran durumlar. `cancelled` ve `noShow` masayı yeniden rezerve edilebilir yapar.
    var blocksTable: Bool {
        self == .pending || self == .confirmed || self == .checkedIn
    }
}

// MARK: - Reservation

nonisolated struct Reservation: Identifiable, Hashable {
    let id: String
    let venueId: String
    let tableId: String
    var startsAt: Date
    var endsAt: Date
    var status: ReservationStatus
    let createdAt: Date
    var checkedInAt: Date?
    /// Sunucuya senkronlandıysa sunucunun verdiği kimlik.
    var remoteId: Int?
    /// Oturum erken bitirildiyse masadan kalkılan an.
    var endedAt: Date?
    /// Erken bitirme cezası (TL). Süre sonuna kadar oturulduysa `nil`.
    var earlyLeaveFee: Int?

    /// Masada geçirilen süre: erken bitirilen oturumda ayrılan sürenin tamamı sayılmaz.
    var usedMinutes: Int {
        max(0, Int((endedAt ?? endsAt).timeIntervalSince(startsAt) / 60))
    }
}

// MARK: - ReservationDetails

/// Listelerde gösterim için mekân ve masa bilgisiyle birleştirilmiş rezervasyon.
nonisolated struct ReservationDetails: Identifiable, Hashable {
    let reservation: Reservation
    let venueName: String
    let venueDistrict: String
    let tableNumber: Int
    let utcOffsetMinutes: Int

    var id: String { reservation.id }
    var status: ReservationStatus { reservation.status }

    /// Mekânın yerel saatinde başlangıç ve bitiş.
    var localRange: (dateKey: String, range: MinuteRange) {
        let start = VenueClock.localTime(of: reservation.startsAt, offsetMinutes: utcOffsetMinutes)
        let minutes = Int(reservation.endsAt.timeIntervalSince(reservation.startsAt) / 60)
        return (start.dateKey, MinuteRange(start: start.minutes, end: start.minutes + minutes))
    }

    /// "Yarın" ve "14:00–17:00".
    func timeTexts(now: Date) -> (day: String, hours: String) {
        let today = VenueClock.localTime(of: now, offsetMinutes: utcOffsetMinutes).dateKey
        let local = localRange
        return (TimeText.day(local.dateKey, today: today), TimeText.range(local.range))
    }
}

// MARK: - NewReservation

struct NewReservation: Hashable {
    let venueId: String
    let tableId: String
    let startsAt: Date
    let endsAt: Date
}
