//
//  Venue.swift
//  Nesto
//

import Foundation

// MARK: - VenueType

/// Mekân türü. Ham değerler veritabanındaki değerlerle aynıdır.
enum VenueType: String, CaseIterable, Identifiable {
    case library
    case bookCafe = "book_cafe"
    case coworking

    var id: String { rawValue }

    var title: String {
        switch self {
        case .library: return "Kütüphane"
        case .bookCafe: return "Kitap kafe"
        case .coworking: return "Ortak çalışma alanı"
        }
    }
}

// MARK: - TableFeature

/// Masa özellikleri. Kullanıcı filtreleri ve tercihleri bu değerlerle çalışır.
enum TableFeature: String, CaseIterable, Identifiable {
    case outlet
    case quiet
    case window
    case lamp
    case monitor
    case group

    var id: String { rawValue }

    var title: String {
        switch self {
        case .outlet: return "Priz"
        case .quiet: return "Sessiz bölge"
        case .window: return "Pencere kenarı"
        case .lamp: return "Okuma lambası"
        case .monitor: return "Monitör"
        case .group: return "Grup masası"
        }
    }

    /// SF Symbols karşılığı. Süs amaçlıdır; anlam her zaman yanındaki metindedir.
    var symbolName: String {
        switch self {
        case .outlet: return "powerplug"
        case .quiet: return "speaker.slash"
        case .window: return "window.vertical.closed"
        case .lamp: return "lamp.desk"
        case .monitor: return "display"
        case .group: return "person.3"
        }
    }

    /// Kümeyi her zaman aynı sırada göstermek için.
    static func ordered(_ features: Set<TableFeature>) -> [TableFeature] {
        allCases.filter(features.contains)
    }
}

// MARK: - MinuteRange

/// Gece yarısından itibaren dakika cinsinden yarı açık aralık: `[start, end)`.
nonisolated struct MinuteRange: Hashable {
    var start: Int
    var end: Int

    var duration: Int { end - start }

    /// Yarı açık aralıklar: 10:00'da biten ile 10:00'da başlayan aralık çakışmaz.
    func overlaps(_ other: MinuteRange) -> Bool {
        start < other.end && end > other.start
    }

    func contains(_ minute: Int) -> Bool {
        minute >= start && minute < end
    }
}

/// Dizin haftanın günüdür (0 = Pazar). `nil` o gün kapalı demektir.
typealias WeeklyHours = [MinuteRange?]

// MARK: - PlanRect

/// Kat planındaki konum; planın genişlik ve yüksekliğinin yüzdesidir.
struct PlanRect: Hashable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

// MARK: - Coordinate

/// Hava durumu sorgusunda kullanılan konum.
struct Coordinate: Hashable, Sendable {
    let latitude: Double
    let longitude: Double

    /// İstanbul merkezi; ana sayfadaki şehir geneli hava durumu için.
    static let istanbul = Coordinate(latitude: 41.0082, longitude: 28.9784)
}

// MARK: - VenuePhoto

/// Mekân görseli. Asset kataloğunda gündüz hali açık, akşam hali koyu mod görünümüdür.
struct VenuePhoto: Identifiable, Hashable {
    let id: String
    let assetName: String
    let caption: String
}

// MARK: - VenuePlan

/// Kuşbakışı plan görseli. Her masanın lamba ışığı ayrı, saydam bir katmandır.
struct VenuePlan: Hashable {
    let assetName: String
    let lampAssetPrefix: String

    /// Masa seçilince planın üstüne binen ışık katmanı: `<önek>-isik-<masa numarası>`.
    func lampAssetName(for table: VenueTable) -> String {
        "\(lampAssetPrefix)-isik-\(table.number)"
    }
}

// MARK: - Venue

struct Venue: Identifiable, Hashable {
    let id: String
    let name: String
    let type: VenueType
    let district: String
    let address: String
    let summary: String
    let photos: [VenuePhoto]
    let plan: VenuePlan
    let hours: WeeklyHours
    /// Mekânın UTC farkı (dakika). Türkiye'de yaz saati uygulanmadığı için sabittir.
    let utcOffsetMinutes: Int
    let coordinate: Coordinate
    /// Girişteki QR kodunun elle yazılabilen kısa hali (ör. `NESTO-KULE`).
    let checkInCode: String
}

// MARK: - VenueTable

/// Mekândaki masa. SwiftUI'ın `Table` görünümüyle karışmaması için `VenueTable` adı verildi.
struct VenueTable: Identifiable, Hashable {
    let id: String
    let venueId: String
    let number: Int
    let capacity: Int
    let features: [TableFeature]
    let position: PlanRect

    /// İstenen özelliklerin hepsi bu masada var mı?
    func has(_ required: Set<TableFeature>) -> Bool {
        required.isSubset(of: features)
    }
}

// MARK: - BusyInterval

/// Bir masanın belirli bir gündeki dolu aralığı. Kimin ayırdığı bilgisi özellikle yer almaz.
struct BusyInterval: Hashable {
    let tableId: String
    let range: MinuteRange
}

// MARK: - VenueWithTables

struct VenueWithTables: Hashable {
    let venue: Venue
    let tables: [VenueTable]
}
