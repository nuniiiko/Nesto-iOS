//
//  VenueFilter.swift
//  Nesto
//

import Foundation

/// Keşfet ekranındaki arama ve filtreler.
struct VenueFilter: Equatable {

    var query = ""
    var type: VenueType?
    var features: Set<TableFeature> = []

    static let empty = VenueFilter()

    var isEmpty: Bool { self == .empty }

    // MARK: - Filtering

    /// Seçilen özelliklerin hepsi aynı masada bulunmalıdır.
    func apply(to summaries: [VenueSummary]) -> [VenueSummary] {
        let normalizedQuery = Self.normalize(query)
        return summaries.filter { summary in
            let venue = summary.venue
            let text = Self.normalize("\(venue.name) \(venue.district) \(venue.type.title)")
            return (normalizedQuery.isEmpty || text.contains(normalizedQuery))
                && (type == nil || venue.type == type)
                && summary.tables.contains { $0.has(features) }
        }
    }

    // MARK: - Normalization

    private static let turkishLetters: [Character: Character] = [
        "ç": "c", "ğ": "g", "ı": "i", "İ": "i", "ö": "o", "ş": "s", "ü": "u", "â": "a",
        "Ç": "c", "Ğ": "g", "Ö": "o", "Ş": "s", "Ü": "u", "Â": "a"
    ]

    /// "kadikoy" yazan da "Kadıköy"ü bulabilsin.
    static func normalize(_ text: String) -> String {
        String(text.map { turkishLetters[$0] ?? $0 })
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
