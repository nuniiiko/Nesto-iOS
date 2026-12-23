//
//  CheckInValidatorTests.swift
//  NestoTests
//

import Foundation
import Testing
@testable import Nesto

@Suite("QR ile giriş doğrulaması")
struct CheckInValidatorTests {

    private let venues = SampleVenues.all.map(\.venue)
    private let reservation = TestClock.details(start: TestClock.date(14), end: TestClock.date(17))

    private func validate(_ code: String, at now: Date) -> Result<ReservationDetails, CheckInFailure> {
        CheckInValidator.validate(code: code, reservations: [reservation], venues: venues, now: now)
    }

    @Test("Doğru mekânda, zamanında okutulan kod kabul edilir")
    func acceptsPayloadInWindow() throws {
        let result = validate("nesto://checkin/satir-arasi", at: TestClock.date(14, 5))
        #expect(try result.get().id == reservation.id)
    }

    @Test("Kısa kod büyük-küçük harf gözetmeden kabul edilir")
    func acceptsShortCode() {
        #expect((try? validate("nesto-satir", at: TestClock.date(14)).get()) != nil)
    }

    @Test("Nesto'ya ait olmayan kod reddedilir")
    func rejectsForeignCode() {
        #expect(validate("https://example.com", at: TestClock.date(14)) == .failure(.invalidCode))
    }

    @Test("Erken gelen kaç dakika beklemesi gerektiğini öğrenir")
    func tooEarly() {
        #expect(validate("NESTO-SATIR", at: TestClock.date(13, 30)) == .failure(.tooEarly(minutes: 15)))
    }

    @Test("Uzun bekleme süresi okunur biçimde yazılır")
    func waitingTimeText() {
        #expect(TimeText.waitingTime(45) == "45 dakika")
        #expect(TimeText.waitingTime(190) == "3 saat 10 dakika")
        // 37 saat yarına denk gelir; "2 gün" diye yuvarlanmaz.
        #expect(TimeText.waitingTime(2_236) == "1 gün 13 saat")
        #expect(TimeText.waitingTime(1_440) == "1 gün")
        #expect(TimeText.waitingTime(2_880) == "2 gün")
    }

    @Test("Sıfır süre boş metin değil, \"0 dakika\" olarak yazılır")
    func zeroDurationText() {
        #expect(TimeText.duration(0) == "0 dakika")
        #expect(TimeText.duration(60) == "1 saat")
        #expect(TimeText.duration(150) == "2 saat 30 dakika")
    }

    @Test("Tolerans geçtikten sonra giriş yapılamaz")
    func expired() {
        #expect(validate("NESTO-SATIR", at: TestClock.date(14, 45)) == .failure(.expired))
    }

    @Test("Başka mekânın kodu okutulursa doğru mekân söylenir")
    func wrongVenue() {
        #expect(validate("NESTO-KULE", at: TestClock.date(14)) == .failure(.wrongVenue(expected: "Satır Arası")))
    }
}
