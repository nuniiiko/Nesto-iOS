//
//  TestSupport.swift
//  NestoTests
//

import Foundation
@testable import Nesto

/// Testlerde mekân saatiyle tarih üretmek için kısayollar.
enum TestClock {

    /// Örnek mekânların hepsi İstanbul saatindedir (UTC+3).
    static let istanbul = 180

    /// 22 Aralık 2026 Salı.
    static let tuesday = "2026-12-22"

    static func date(_ hour: Int, _ minute: Int = 0, on dateKey: String = tuesday) -> Date {
        VenueClock.instant(of: LocalTime(dateKey: dateKey, minutes: hour * 60 + minute), offsetMinutes: istanbul)
    }

    static func details(
        id: String = "r1",
        venueId: String = "satir-arasi",
        tableId: String = "satir-arasi-4",
        start: Date,
        end: Date,
        status: ReservationStatus = .confirmed,
        venueName: String = "Satır Arası"
    ) -> ReservationDetails {
        ReservationDetails(
            reservation: Reservation(
                id: id, venueId: venueId, tableId: tableId, startsAt: start, endsAt: end,
                status: status, createdAt: start.addingTimeInterval(-86_400), checkedInAt: nil, remoteId: nil
            ),
            venueName: venueName,
            venueDistrict: "Moda",
            tableNumber: 4,
            utcOffsetMinutes: istanbul
        )
    }
}
