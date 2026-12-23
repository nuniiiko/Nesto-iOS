//
//  ReservationRules.swift
//  Nesto
//

import Foundation

/// Rezervasyon iş kuralları. Ekranlar ve repository aynı kuralları buradan okur.
enum ReservationRules {

    // MARK: - Constants

    /// Varış toleransı: başlangıçtan bu kadar sonra giriş yapılmazsa rezervasyon "gelinmedi" olur.
    static let arrivalTolerance: TimeInterval = 30 * 60

    /// Başlangıçtan en fazla bu kadar önce QR ile giriş yapılabilir.
    static let earlyCheckIn: TimeInterval = 15 * 60

    // MARK: - Lists

    /// Aktifler en yakından, geçmiştekiler en yeniden başlar.
    static func split(_ reservations: [ReservationDetails], now: Date) -> (active: [ReservationDetails], past: [ReservationDetails]) {
        let sorted = reservations.sorted { $0.reservation.startsAt < $1.reservation.startsAt }
        let isActive = { (details: ReservationDetails) in
            details.status.blocksTable && details.reservation.endsAt > now
        }
        return (sorted.filter(isActive), sorted.filter { !isActive($0) }.reversed())
    }

    // MARK: - Permissions

    /// Henüz başlamamış ve onaylı rezervasyon iptal edilebilir ya da saati değiştirilebilir.
    static func canModify(_ reservation: Reservation, now: Date) -> Bool {
        (reservation.status == .pending || reservation.status == .confirmed) && reservation.startsAt > now
    }

    /// Giriş penceresi: başlangıçtan 15 dk önce ile varış toleransının sonu arası.
    static func canCheckIn(_ reservation: Reservation, now: Date) -> Bool {
        reservation.status == .confirmed
            && now >= reservation.startsAt.addingTimeInterval(-earlyCheckIn)
            && now <= reservation.startsAt.addingTimeInterval(arrivalTolerance)
    }

    /// Yalnızca QR ile başlamış ve süresi dolmamış oturum erken bitirilebilir.
    static func canEndSession(_ reservation: Reservation, now: Date) -> Bool {
        reservation.status == .checkedIn && now < reservation.endsAt
    }

    // MARK: - Countdown

    /// Rezervasyonun sayacı. Kapanmış rezervasyonda `nil`.
    static func countdown(of reservation: Reservation, now: Date) -> ReservationCountdown? {
        switch reservation.status {
        case .pending, .confirmed:
            let deadline = reservation.startsAt.addingTimeInterval(arrivalTolerance)
            if now < reservation.startsAt { return .untilStart(reservation.startsAt.timeIntervalSince(now)) }
            return now < deadline ? .untilCheckInCloses(deadline.timeIntervalSince(now)) : nil
        case .checkedIn:
            return now < reservation.endsAt ? .untilEnd(reservation.endsAt.timeIntervalSince(now)) : nil
        case .completed, .cancelled, .noShow:
            return nil
        }
    }

    /// Bir rezervasyonun durumunun ya da izinlerinin değişeceği en yakın an.
    /// Açık ekranlar o anda kendini tazeler; saniyede bir veri okumaya gerek kalmaz.
    static func nextChange(in reservations: [ReservationDetails], now: Date) -> Date? {
        reservations
            .filter { $0.status.blocksTable }
            .flatMap { details -> [Date] in
                let reservation = details.reservation
                return [
                    reservation.startsAt.addingTimeInterval(-earlyCheckIn),
                    reservation.startsAt,
                    reservation.startsAt.addingTimeInterval(arrivalTolerance),
                    reservation.endsAt
                ]
            }
            .filter { $0 > now }
            .min()
    }

    // MARK: - Lifecycle

    /// Zamanın geçmesiyle değişmesi gereken durum.
    ///
    /// Gerçek sistemde bu iş sunucuda zamanlanmış bir görevle yapılmalıdır; uygulama
    /// açık kalmak zorunda olmamalıdır. Backend bağlanana kadar uygulama her açılışta uygular.
    static func resolvedStatus(of reservation: Reservation, now: Date) -> ReservationStatus {
        switch reservation.status {
        case .pending, .confirmed:
            let deadline = reservation.startsAt.addingTimeInterval(arrivalTolerance)
            return now > deadline ? .noShow : reservation.status
        case .checkedIn:
            return now >= reservation.endsAt ? .completed : .checkedIn
        case .completed, .cancelled, .noShow:
            return reservation.status
        }
    }
}
