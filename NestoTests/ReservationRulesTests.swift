//
//  ReservationRulesTests.swift
//  NestoTests
//

import Foundation
import Testing
@testable import Nesto

@Suite("Rezervasyon yaşam döngüsü")
struct ReservationRulesTests {

    private let start = TestClock.date(14)
    private let end = TestClock.date(17)

    @Test("Başlangıçtan 30 dakika sonra giriş yoksa 'gelinmedi' olur")
    func noShowAfterTolerance() {
        let reservation = TestClock.details(start: start, end: end).reservation
        #expect(ReservationRules.resolvedStatus(of: reservation, now: TestClock.date(14, 29)) == .confirmed)
        #expect(ReservationRules.resolvedStatus(of: reservation, now: TestClock.date(14, 31)) == .noShow)
    }

    @Test("Giriş yapılmış rezervasyon bitişte tamamlanır")
    func checkedInCompletesAtEnd() {
        let reservation = TestClock.details(start: start, end: end, status: .checkedIn).reservation
        #expect(ReservationRules.resolvedStatus(of: reservation, now: TestClock.date(16)) == .checkedIn)
        #expect(ReservationRules.resolvedStatus(of: reservation, now: TestClock.date(17, 1)) == .completed)
    }

    @Test("Giriş 15 dakika önce açılır, 30 dakika sonra kapanır")
    func checkInWindow() {
        let reservation = TestClock.details(start: start, end: end).reservation
        #expect(!ReservationRules.canCheckIn(reservation, now: TestClock.date(13, 44)))
        #expect(ReservationRules.canCheckIn(reservation, now: TestClock.date(13, 46)))
        #expect(ReservationRules.canCheckIn(reservation, now: TestClock.date(14, 30)))
        #expect(!ReservationRules.canCheckIn(reservation, now: TestClock.date(14, 31)))
    }

    @Test("Aktif ve geçmiş rezervasyonlar ayrılır")
    func splitActiveAndPast() {
        let upcoming = TestClock.details(id: "a", start: start, end: end)
        let done = TestClock.details(id: "b", start: TestClock.date(9), end: TestClock.date(10), status: .completed)
        let split = ReservationRules.split([done, upcoming], now: TestClock.date(12))
        #expect(split.active.map(\.id) == ["a"])
        #expect(split.past.map(\.id) == ["b"])
    }
}
