//
//  OccupancyParityTests.swift
//  NestoTests
//

import JavaScriptCore
import Testing
@testable import Nesto

/// iOS ve Android sürümleri aynı örnek dolulukları göstermeli.
///
/// Android sürümündeki (`sample-repository.ts`) algoritma JavaScriptCore'da birebir
/// çalıştırılır ve sonuçlar Swift uygulamasıyla karşılaştırılır.
@Suite("Android ile doluluk eşliği")
struct OccupancyParityTests {

    /// NestoMobile/src/services/sample/sample-repository.ts dosyasındaki kodun aynısı.
    private static let androidSource = """
    const SLOT_MINUTES = 30;
    function hash(text) {
      let value = 2166136261;
      for (const char of text) value = Math.imul(value ^ char.charCodeAt(0), 16777619);
      return value >>> 0;
    }
    function others(tableIds, open, dateKey) {
      return tableIds.flatMap((tableId) => {
        const seed = hash(`${tableId}/${dateKey}`);
        const halfSlots = Math.floor((open.end - open.start) / SLOT_MINUTES / 2);
        return [0, 1].flatMap((half) => {
          const bits = (seed >>> (half * 12)) & 0xfff;
          if (bits % 5 === 0) return [];
          const first = (bits >> 3) % (halfSlots - 2);
          const last = Math.min(halfSlots, first + 3 + ((bits >> 7) % 5));
          const toMinutes = (slot) => open.start + (half * halfSlots + slot) * SLOT_MINUTES;
          return { tableId, start: toMinutes(first), end: toMinutes(last) };
        });
      });
    }
    """

    @Test("Hash değerleri JavaScript ile aynı")
    func hashMatches() throws {
        let context = try #require(JSContext())
        context.evaluateScript(Self.androidSource)
        for text in ["", "a", "satir-arasi-4/2026-12-22", "kule-kitapligi-1/2027-01-05"] {
            let expected = context.objectForKeyedSubscript("hash").call(withArguments: [text]).toUInt32()
            #expect(OccupancySimulator.hash(text) == expected, "\(text)")
        }
    }

    @Test("Bütün mekân ve masalarda iki haftalık doluluk aynı")
    func intervalsMatch() throws {
        let context = try #require(JSContext())
        context.evaluateScript(Self.androidSource)
        let simulator = OccupancySimulator()

        for item in SampleVenues.all {
            for offset in 0..<14 {
                let dateKey = VenueClock.addDays(TestClock.tuesday, offset)
                guard let open = Availability.hours(item.venue.hours, on: dateKey) else { continue }

                let swift = simulator.busyIntervals(for: item.tables, open: open, dateKey: dateKey)
                    .map { "\($0.tableId) \($0.range.start)-\($0.range.end)" }
                let js = context.objectForKeyedSubscript("others")
                    .call(withArguments: [item.tables.map(\.id), ["start": open.start, "end": open.end], dateKey])
                    .toArray()
                    .compactMap { $0 as? [String: Any] }
                    .map { "\($0["tableId"]!) \($0["start"]!)-\($0["end"]!)" }

                #expect(swift == js, "\(item.venue.id) \(dateKey)")
            }
        }
    }
}
