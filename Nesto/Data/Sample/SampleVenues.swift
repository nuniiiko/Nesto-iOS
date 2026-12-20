//
//  SampleVenues.swift
//  Nesto
//

import Foundation

/// ÖRNEK VERİ. Mekânların, adreslerin ve masaların hiçbiri gerçek değildir.
///
/// Veriler Android (Expo) sürümündeki örnek veriyle birebir aynıdır; iki uygulama
/// aynı mekânları, aynı masa konumlarını ve aynı dolulukları gösterir.
/// Görseller Blender'da modellenmiş odalardan alınmış render'lardır.
enum SampleVenues {

    // MARK: - Constants

    private static let turkeyUTCOffset = 180

    // MARK: - Venues

    static let all: [VenueWithTables] = [
        VenueWithTables(
            venue: venue(
                id: "kule-kitapligi", asset: "kule", name: "Kule Kitaplığı", type: .library,
                district: "Kadıköy", address: "Örnek Sokak 12, Kadıköy",
                summary: "Tavana kadar lacivert raflar, meşe kirişler ve uzun ceviz masalar. Pencere kenarındaki tekli masalar sabah ışığını alır ve sessiz çalışmaya ayrılmıştır.",
                captions: ("Yüksek lacivert kitap rafları, meşe kirişler ve uzun okuma masası",
                           "Pencere önünde okuma lambalı tekli masa ve arkasında kitap duvarı"),
                hours: weekly(range(8, 23), saturday: range(9, 22), sunday: range(10, 20)),
                coordinate: Coordinate(latitude: 40.9903, longitude: 29.0291),
                code: "NESTO-KULE"
            ),
            tables: tables("kule-kitapligi", [
                (9, 13, 15, 15, 1, [.window, .quiet, .lamp, .outlet]),
                (31, 13, 15, 15, 1, [.window, .quiet, .lamp]),
                (54, 13, 15, 15, 1, [.window, .quiet, .lamp, .outlet]),
                (76, 13, 15, 15, 1, [.window, .quiet, .lamp]),
                (9, 47, 32, 22, 6, [.group, .outlet]),
                (50, 47, 18, 22, 2, [.lamp, .outlet]),
                (77, 47, 16, 22, 2, [.lamp])
            ])
        ),
        VenueWithTables(
            venue: venue(
                id: "satir-arasi", asset: "satir", name: "Satır Arası", type: .bookCafe,
                district: "Moda", address: "Örnek Caddesi 48, Moda",
                summary: "Hasır sandalyeler, kilimler ve bol bitkiyle bohem bir kitap kafe. Tezgâha yakın masalar sohbete, kemerli rafların önündekiler odaklanmaya uygun.",
                captions: ("Kemerli pencereler, kilimler ve hasır sandalyelerle bohem salon",
                           "Kemerli pencerenin önünde hasır sandalyeli yuvarlak masa"),
                hours: weekly(range(9, 22), saturday: range(10, 23), sunday: range(10, 21)),
                coordinate: Coordinate(latitude: 40.9812, longitude: 29.0262),
                code: "NESTO-SATIR"
            ),
            tables: tables("satir-arasi", [
                (8, 25, 17, 17, 2, [.window, .outlet]),
                (8, 57, 17, 17, 2, [.window]),
                (36, 25, 17, 17, 1, [.quiet, .lamp]),
                (36, 57, 17, 17, 1, [.quiet, .lamp, .outlet]),
                (65, 34, 27, 30, 4, [.group, .outlet]),
                (68, 78, 18, 13, 2, [])
            ])
        ),
        VenueWithTables(
            venue: venue(
                id: "ortak-masa", asset: "ortak", name: "Ortak Masa", type: .coworking,
                district: "Levent", address: "Örnek Plaza, Levent",
                summary: "Düz çizgili, aydınlık ve modern bir ortak çalışma alanı. Monitörlü masaları ve grup alanları proje çalışmasına uygun; her masada priz var.",
                captions: ("Lacivert lamel duvarlı, beton zeminli modern çalışma alanı",
                           "Geniş camların yanında monitörlü çalışma masaları"),
                hours: weekly(range(7, 24), saturday: range(9, 20), sunday: nil),
                coordinate: Coordinate(latitude: 41.0819, longitude: 29.0106),
                code: "NESTO-ORTAK"
            ),
            tables: tables("ortak-masa", [
                (8, 11, 34, 20, 6, [.group, .outlet, .monitor]),
                (8, 48, 34, 20, 4, [.group, .outlet]),
                (54, 9, 15, 17, 1, [.outlet, .monitor]),
                (78, 9, 15, 17, 1, [.outlet, .monitor, .window]),
                (54, 38, 15, 17, 1, [.outlet, .monitor]),
                (78, 38, 15, 17, 1, [.outlet, .window]),
                (54, 68, 15, 17, 1, [.outlet, .quiet]),
                (78, 68, 15, 17, 1, [.outlet, .quiet, .window])
            ])
        ),
        VenueWithTables(
            venue: venue(
                id: "rihtim-okuma-salonu", asset: "rihtim", name: "Rıhtım Okuma Salonu", type: .library,
                district: "Karaköy", address: "Örnek Rıhtımı 3, Karaköy",
                summary: "Boydan boya camla suya bakan, açık ahşap ve keten dokulu ferah bir salon. Konuşmak yok, telefon sessizde.",
                captions: ("Boydan boya camla denize bakan açık ahşap okuma salonu",
                           "Deniz manzaralı tekli okuma masaları"),
                hours: weekly(range(9, 21), saturday: range(9, 18), sunday: nil),
                coordinate: Coordinate(latitude: 41.0227, longitude: 28.9770),
                code: "NESTO-RIHTIM"
            ),
            tables: tables("rihtim-okuma-salonu", [
                (8, 13, 14, 16, 1, [.window, .quiet, .lamp]),
                (31, 13, 14, 16, 1, [.window, .quiet, .lamp, .outlet]),
                (55, 13, 14, 16, 1, [.window, .quiet, .lamp, .outlet]),
                (78, 13, 14, 16, 1, [.window, .quiet, .lamp]),
                (8, 52, 37, 20, 4, [.quiet, .lamp, .outlet]),
                (55, 52, 37, 20, 4, [.quiet, .lamp, .outlet])
            ])
        ),
        VenueWithTables(
            venue: venue(
                id: "demli-sayfa", asset: "demli", name: "Demli Sayfa", type: .bookCafe,
                district: "Üsküdar", address: "Örnek Yokuşu 7, Üsküdar",
                summary: "Koyu ahşap, bordo kadife ve şömine başı: çayı bol, ışığı sıcak küçük bir kitap kafe. Masa sayısı az olduğu için hafta sonları erken doluyor.",
                captions: ("Bordo duvarlı, koyu ahşap salon; arkada şömine ve kitaplık",
                           "Şöminenin karşısında kadife koltuklu yuvarlak masa"),
                hours: weekly(range(10, 22), saturday: range(10, 23), sunday: range(10, 22)),
                coordinate: Coordinate(latitude: 41.0255, longitude: 29.0153),
                code: "NESTO-DEMLI"
            ),
            tables: tables("demli-sayfa", [
                (60, 13, 17, 17, 2, [.window, .lamp]),
                (60, 48, 30, 24, 4, [.group, .outlet]),
                (14, 36, 17, 17, 1, [.quiet, .outlet]),
                (14, 70, 17, 17, 2, [.lamp])
            ])
        ),
        VenueWithTables(
            venue: venue(
                id: "atolye-34", asset: "atolye", name: "Atölye 34", type: .coworking,
                district: "Şişli", address: "Örnek Han, Kat 2, Şişli",
                summary: "Tuğla duvarları ve çelik makasları korunmuş eski bir atölye. Ortadaki büyük masa gruplara, kenardaki masalar tek başına çalışanlara ayrılmış.",
                captions: ("Tuğla duvarlı, çelik makaslı atölyede sekiz kişilik ortak masa",
                           "Büyük atölye penceresinin önünde tekli masalar"),
                hours: weekly(range(8, 22), saturday: range(10, 20), sunday: range(10, 18)),
                coordinate: Coordinate(latitude: 41.0602, longitude: 28.9877),
                code: "NESTO-ATOLYE"
            ),
            tables: tables("atolye-34", [
                (10, 22, 15, 17, 1, [.window, .outlet]),
                (10, 52, 15, 17, 1, [.window, .outlet, .monitor]),
                (37, 31, 28, 36, 8, [.group, .outlet]),
                (78, 13, 15, 17, 1, [.quiet, .lamp, .outlet]),
                (78, 43, 15, 17, 1, [.quiet, .lamp]),
                (78, 72, 15, 17, 2, [.outlet])
            ])
        )
    ]

    // MARK: - Builders

    private typealias TableRow = (x: Double, y: Double, width: Double, height: Double, capacity: Int, features: [TableFeature])

    private static func range(_ startHour: Int, _ endHour: Int) -> MinuteRange {
        MinuteRange(start: startHour * 60, end: endHour * 60)
    }

    /// Hafta içi her gün aynı; dizinin ilk elemanı Pazar'dır.
    private static func weekly(_ weekday: MinuteRange, saturday: MinuteRange?, sunday: MinuteRange?) -> WeeklyHours {
        [sunday, weekday, weekday, weekday, weekday, weekday, saturday]
    }

    private static func tables(_ venueId: String, _ rows: [TableRow]) -> [VenueTable] {
        rows.enumerated().map { index, row in
            VenueTable(
                id: "\(venueId)-\(index + 1)",
                venueId: venueId,
                number: index + 1,
                capacity: row.capacity,
                features: row.features,
                position: PlanRect(x: row.x, y: row.y, width: row.width, height: row.height)
            )
        }
    }

    /// Görsel adları asset kataloğundaki adlarla eşleşir: `<asset>-salon`, `<asset>-kose`,
    /// `<asset>-plan` ve her masa için `<asset>-isik-<numara>`.
    private static func venue(
        id: String, asset: String, name: String, type: VenueType, district: String, address: String,
        summary: String, captions: (hall: String, corner: String), hours: WeeklyHours,
        coordinate: Coordinate, code: String
    ) -> Venue {
        Venue(
            id: id,
            name: name,
            type: type,
            district: district,
            address: address,
            summary: summary,
            photos: [
                VenuePhoto(id: "salon", assetName: "\(asset)-salon", caption: captions.hall),
                VenuePhoto(id: "kose", assetName: "\(asset)-kose", caption: captions.corner)
            ],
            plan: VenuePlan(assetName: "\(asset)-plan", lampAssetPrefix: asset),
            hours: hours,
            utcOffsetMinutes: turkeyUTCOffset,
            coordinate: coordinate,
            checkInCode: code
        )
    }
}
