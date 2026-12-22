//
//  SampleDataSeeder.swift
//  Nesto
//

import Foundation
import SwiftData

/// İlk açılışta örnek masa tercihlerini ve birkaç örnek rezervasyonu ekler.
///
/// Kayıtların sahibi yoktur; cihazda açılan ilk hesap bunları devralır
/// (`SwiftDataAccountRepository.insert`). Sonraki hesaplar boş başlar.
/// Yalnızca bir kez çalışır: cihazda herhangi bir kayıt varsa hiçbir şey yapmaz.
enum SampleDataSeeder {

    static func seedIfNeeded(context: ModelContext, venues: [VenueWithTables], now: Date) {
        let existing = ((try? context.fetchCount(FetchDescriptor<ProfileRecord>())) ?? 0)
            + ((try? context.fetchCount(FetchDescriptor<AccountRecord>())) ?? 0)
        guard existing == 0 else { return }

        context.insert(ProfileRecord(accountId: "", preferredFeatures: [.outlet, .quiet]))

        let offset = venues.first?.venue.utcOffsetMinutes ?? 180
        let today = VenueClock.localTime(of: now, offsetMinutes: offset).dateKey

        func make(_ id: Int, _ tableId: String, day: Int, from startHour: Int, to endHour: Int, _ status: ReservationStatus) -> Reservation {
            let dateKey = VenueClock.addDays(today, day)
            let venueId = String(tableId[..<(tableId.lastIndex(of: "-") ?? tableId.endIndex)])
            return Reservation(
                id: "sample-\(id)",
                venueId: venueId,
                tableId: tableId,
                startsAt: VenueClock.instant(of: LocalTime(dateKey: dateKey, minutes: startHour * 60), offsetMinutes: offset),
                endsAt: VenueClock.instant(of: LocalTime(dateKey: dateKey, minutes: endHour * 60), offsetMinutes: offset),
                status: status,
                createdAt: VenueClock.instant(of: LocalTime(dateKey: VenueClock.addDays(dateKey, -2), minutes: 720), offsetMinutes: offset),
                checkedInAt: nil,
                remoteId: nil
            )
        }

        // Android sürümündeki örnek rezervasyonların aynısı.
        let samples = [
            make(1, "satir-arasi-4", day: 1, from: 14, to: 17, .confirmed),
            make(2, "kule-kitapligi-3", day: -3, from: 10, to: 13, .completed),
            make(3, "demli-sayfa-1", day: -6, from: 15, to: 17, .cancelled),
            make(4, "atolye-34-2", day: -11, from: 12, to: 14, .noShow)
        ]
        samples.forEach { context.insert(ReservationRecord(reservation: $0, ownerId: "")) }
        try? context.save()
    }
}
