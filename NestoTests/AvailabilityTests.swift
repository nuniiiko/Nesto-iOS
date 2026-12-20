//
//  AvailabilityTests.swift
//  NestoTests
//

import Testing
@testable import Nesto

@Suite("Saat seçenekleri")
struct AvailabilityTests {

    private let open = MinuteRange(start: 9 * 60, end: 13 * 60)
    private let busy = [MinuteRange(start: 10 * 60, end: 11 * 60)]

    @Test("Dolu dilimler ve geçmiş saatler başlangıç olarak sunulmaz")
    func startOptionsSkipBusyAndPast() {
        let options = Availability.startOptions(open: open, busy: busy, earliest: 9 * 60 + 30)
        #expect(options == [570, 660, 690, 720, 750])
    }

    @Test("Bitiş, başlangıçtan sonraki ilk dolu aralıkta durur")
    func endOptionsStopAtNextBusy() {
        #expect(Availability.endOptions(open: open, busy: busy, start: 9 * 60) == [570, 600])
        #expect(Availability.endOptions(open: open, busy: busy, start: 11 * 60).last == 13 * 60)
    }

    @Test("İki aralık uç uca değiyorsa çakışmaz")
    func touchingRangesDoNotOverlap() {
        let first = MinuteRange(start: 600, end: 660)
        #expect(!first.overlaps(MinuteRange(start: 660, end: 720)))
        #expect(first.overlaps(MinuteRange(start: 630, end: 700)))
    }
}
