//
//  ReservationCountdown.swift
//  Nesto
//

import Foundation

/// Rezervasyon sayacının o an neyi saydığı ve kalan süre (saniye).
nonisolated enum ReservationCountdown: Equatable {
    /// Rezervasyonun başlamasına.
    case untilStart(TimeInterval)
    /// Başladı ama giriş yapılmadı: masanın başkasına açılmasına.
    case untilCheckInCloses(TimeInterval)
    /// Oturum sürüyor: bitmesine.
    case untilEnd(TimeInterval)

    // MARK: - Properties

    var title: String {
        switch self {
        case .untilStart: return "Başlamasına kalan"
        case .untilCheckInCloses: return "Giriş için kalan"
        case .untilEnd: return "Kalan süre"
        }
    }

    var remaining: TimeInterval {
        switch self {
        case .untilStart(let interval), .untilCheckInCloses(let interval), .untilEnd(let interval):
            return interval
        }
    }
}
