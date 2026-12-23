//
//  DeskSessionTests.swift
//  NestoTests
//

import Foundation
import Testing
@testable import Nesto

@Suite("Oturum sayacı ve erken bitirme")
struct DeskSessionTests {

    private let start = TestClock.date(14)
    private let end = TestClock.date(17)

    private func reservation(_ status: ReservationStatus) -> Reservation {
        TestClock.details(start: start, end: end, status: status).reservation
    }

    // MARK: - Countdown

    @Test("Sayaç sırayla başlangıcı, giriş süresini ve bitişi sayar")
    func countdownPhases() {
        let confirmed = reservation(.confirmed)
        #expect(ReservationRules.countdown(of: confirmed, now: TestClock.date(13)) == .untilStart(3_600))
        #expect(ReservationRules.countdown(of: confirmed, now: TestClock.date(14, 10)) == .untilCheckInCloses(1_200))
        #expect(ReservationRules.countdown(of: confirmed, now: TestClock.date(14, 30)) == nil)

        let checkedIn = reservation(.checkedIn)
        #expect(ReservationRules.countdown(of: checkedIn, now: TestClock.date(16)) == .untilEnd(3_600))
        #expect(ReservationRules.countdown(of: checkedIn, now: end) == nil)
        #expect(ReservationRules.countdown(of: reservation(.completed), now: TestClock.date(16)) == nil)
    }

    @Test("Sayaç metni saat, dakika ve saniyeyi gösterir", arguments: [
        (3_600.0 * 2 + 65, "2:01:05"), (65.0, "01:05"), (0.4, "00:01"), (-5.0, "00:00"), (86_400.0 * 2, "2 gün"), (136_800.0, "1 gün 14 saat")
    ])
    func countdownText(interval: TimeInterval, expected: String) {
        #expect(TimeText.countdown(interval) == expected)
    }

    @Test("Ekran bir sonraki eşikte tazelenir")
    func nextChange() {
        let details = TestClock.details(start: start, end: end)
        #expect(ReservationRules.nextChange(in: [details], now: TestClock.date(13)) == TestClock.date(13, 45))
        #expect(ReservationRules.nextChange(in: [details], now: TestClock.date(14, 5)) == TestClock.date(14, 30))
        #expect(ReservationRules.nextChange(in: [details], now: end) == nil)
    }

    // MARK: - Early Leave

    @Test("Ceza, başlanan her 30 dakikalık kalan süre için artar", arguments: [
        (16, 59, 1, 20), (16, 30, 30, 20), (16, 29, 31, 40), (15, 0, 120, 80)
    ])
    func earlyLeaveFee(hour: Int, minute: Int, remaining: Int, fee: Int) {
        let quote = EarlyLeavePolicy.quote(for: reservation(.checkedIn), at: TestClock.date(hour, minute))
        #expect(quote == EarlyLeaveQuote(remainingMinutes: remaining, fee: fee))
    }

    @Test("Erken giriş yapan, ayırmadığı süre için ceza ödemez")
    func earlyCheckInIsNotCharged() {
        let quote = EarlyLeavePolicy.quote(for: reservation(.checkedIn), at: TestClock.date(13, 50))
        #expect(quote == EarlyLeaveQuote(remainingMinutes: 180, fee: 120))
    }

    @Test("Yalnızca süren oturum bitirilebilir")
    func onlyActiveSessionEnds() {
        #expect(ReservationRules.canEndSession(reservation(.checkedIn), now: TestClock.date(15)))
        #expect(!ReservationRules.canEndSession(reservation(.checkedIn), now: end))
        #expect(!ReservationRules.canEndSession(reservation(.confirmed), now: TestClock.date(15)))
    }

    @Test("Çalışma özeti erken bitirilen oturumda gerçek süreyi sayar")
    func summaryUsesActualTime() {
        var early = reservation(.completed)
        early.endedAt = TestClock.date(15)
        early.earlyLeaveFee = 80
        let details = ReservationDetails(reservation: early, venueName: "Satır Arası", venueDistrict: "Moda", tableNumber: 4, utcOffsetMinutes: TestClock.istanbul)
        let summary = StudySummary(reservations: [details])
        #expect(summary.studiedMinutes == 60)
        #expect(summary.earlyLeaveFees == 80)
    }
}
