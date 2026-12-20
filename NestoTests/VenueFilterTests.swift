//
//  VenueFilterTests.swift
//  NestoTests
//

import Foundation
import Testing
@testable import Nesto

@Suite("Mekân filtresi ve hava önerisi")
struct VenueFilterTests {

    private let summaries = SampleVenues.all.map { VenueSummary(item: $0, now: TestClock.date(12), busy: []) }

    @Test("Türkçe karakter yazmadan arama yapılabilir")
    func searchIgnoresTurkishLetters() {
        #expect(VenueFilter.normalize("Rıhtım OKUMA") == "rihtim okuma")
        let result = VenueFilter(query: "rihtim").apply(to: summaries)
        #expect(result.map(\.venue.id) == ["rihtim-okuma-salonu"])
    }

    @Test("Özelliklerin hepsi aynı masada olmalı")
    func featuresMustShareATable() {
        let filter = VenueFilter(features: [.monitor, .group])
        for summary in filter.apply(to: summaries) {
            #expect(summary.tables.contains { $0.has([.monitor, .group]) })
        }
    }

    @Test("Yağmurda sessiz ve lambalı masa, güneşli günde pencere önerilir")
    func lightAdvice() {
        #expect(LightAdvice(weather: WeatherSnapshot(temperature: 8, condition: .rain, isDay: true)).features == [.quiet, .lamp])
        #expect(LightAdvice(weather: WeatherSnapshot(temperature: 20, condition: .clear, isDay: true)).features == [.window])
        #expect(LightAdvice(weather: WeatherSnapshot(temperature: 10, condition: .clear, isDay: false)).features == [.lamp, .outlet])
    }
}
