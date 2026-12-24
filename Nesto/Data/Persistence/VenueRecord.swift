//
//  VenueRecord.swift
//  Nesto
//

import Foundation
import SwiftData

/// Mekânın (firmanın) cihazdaki kalıcı kaydı (SwiftData).
///
/// Aranan ve listelenen alanlar ayrı sütunlardır. Çalışma saatleri, masalar ve görseller
/// iç içe yapılar olduğu için tek bir JSON alanında (`detailsData`) saklanır.
/// Ekranlar bu sınıfı görmez; repository kaydı `VenueWithTables` değer tipine çevirir.
@Model
final class VenueRecord {

    // MARK: - Properties

    @Attribute(.unique) var id: String
    var name: String
    var typeRaw: String
    var district: String
    var address: String
    var summary: String
    var checkInCode: String
    var latitude: Double
    var longitude: Double
    var utcOffsetMinutes: Int
    /// Mekânın sahibi olan hesap (işletme sahibi). Atanmamışsa `nil`.
    var ownerAccountId: String?
    /// Listelerdeki sıra: örnek mekânlar önce, yöneticinin eklediği mekânlar sonra.
    var sortOrder: Int
    var createdAt: Date
    var detailsData: Data
    /// Silinen mekân listelerden kalkar ama kaydı durur: geçmiş rezervasyonlarda adı görünür,
    /// örnek mekân bir sonraki açılışta geri gelmez, kimliği ve giriş kodu yeniden kullanılmaz.
    var isRemoved: Bool = false

    // MARK: - Init

    init(item: VenueWithTables, ownerAccountId: String?, sortOrder: Int, createdAt: Date) {
        let venue = item.venue
        id = venue.id
        name = venue.name
        typeRaw = venue.type.rawValue
        district = venue.district
        address = venue.address
        summary = venue.summary
        checkInCode = venue.checkInCode
        latitude = venue.coordinate.latitude
        longitude = venue.coordinate.longitude
        utcOffsetMinutes = venue.utcOffsetMinutes
        self.ownerAccountId = ownerAccountId
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        detailsData = (try? JSONEncoder().encode(VenueDetailsPayload(item: item))) ?? Data()
    }

    // MARK: - Update

    /// Formda düzenlenebilen alanları yazar. Kimlik, giriş kodu, konum, sahip ve sıra aynı kalır.
    func apply(_ item: VenueWithTables) {
        name = item.venue.name
        typeRaw = item.venue.type.rawValue
        district = item.venue.district
        address = item.venue.address
        if let data = try? JSONEncoder().encode(VenueDetailsPayload(item: item)) {
            detailsData = data
        }
    }

    // MARK: - Mapping

    /// Kayıt bozuksa `nil`; bozuk bir kayıt diğer mekânların listelenmesini engellemez.
    var item: VenueWithTables? {
        guard let details = try? JSONDecoder().decode(VenueDetailsPayload.self, from: detailsData) else { return nil }
        return details.makeItem(
            id: id,
            name: name,
            typeRaw: typeRaw,
            district: district,
            address: address,
            summary: summary,
            checkInCode: checkInCode,
            coordinate: Coordinate(latitude: latitude, longitude: longitude),
            utcOffsetMinutes: utcOffsetMinutes
        )
    }
}

// MARK: - VenueDetailsPayload

/// `detailsData` alanının JSON biçimi. Alan tipleri bilerek sade tutuldu (String, Int, Double).
nonisolated struct VenueDetailsPayload: Codable {

    struct Photo: Codable {
        let id: String
        let assetName: String
        let caption: String
    }

    struct Hours: Codable {
        let start: Int
        let end: Int
    }

    struct Table: Codable {
        let id: String
        let number: Int
        let capacity: Int
        let features: [String]
        let x: Double
        let y: Double
        let width: Double
        let height: Double
    }

    let photos: [Photo]
    let planAsset: String
    let lampAssetPrefix: String
    /// Dizin haftanın günüdür (0 = Pazar); `nil` o gün kapalı.
    let hours: [Hours?]
    let tables: [Table]
}

extension VenueDetailsPayload {

    init(item: VenueWithTables) {
        self.init(
            photos: item.venue.photos.map { Photo(id: $0.id, assetName: $0.assetName, caption: $0.caption) },
            planAsset: item.venue.plan.assetName,
            lampAssetPrefix: item.venue.plan.lampAssetPrefix,
            hours: item.venue.hours.map { $0.map { Hours(start: $0.start, end: $0.end) } },
            tables: item.tables.map { table in
                Table(
                    id: table.id,
                    number: table.number,
                    capacity: table.capacity,
                    features: table.features.map(\.rawValue),
                    x: table.position.x,
                    y: table.position.y,
                    width: table.position.width,
                    height: table.position.height
                )
            }
        )
    }
}

// MARK: - VenueDetailsPayload + Mapping

extension VenueDetailsPayload {

    /// Sütunlardaki alanlarla birleşip mekânı üretir; cihazdaki kayıt ve sunucu yanıtı aynı eşlemeyi kullanır.
    /// Tür tanınmıyorsa `nil`.
    func makeItem(
        id: String,
        name: String,
        typeRaw: String,
        district: String,
        address: String,
        summary: String,
        checkInCode: String,
        coordinate: Coordinate,
        utcOffsetMinutes: Int
    ) -> VenueWithTables? {
        guard let type = VenueType(rawValue: typeRaw) else { return nil }
        let venue = Venue(
            id: id,
            name: name,
            type: type,
            district: district,
            address: address,
            summary: summary,
            photos: photos.map { VenuePhoto(id: $0.id, assetName: $0.assetName, caption: $0.caption) },
            plan: VenuePlan(assetName: planAsset, lampAssetPrefix: lampAssetPrefix),
            hours: hours.map { $0.map { MinuteRange(start: $0.start, end: $0.end) } },
            utcOffsetMinutes: utcOffsetMinutes,
            coordinate: coordinate,
            checkInCode: checkInCode
        )
        let venueTables = tables.map { table in
            VenueTable(
                id: table.id,
                venueId: id,
                number: table.number,
                capacity: table.capacity,
                features: table.features.compactMap(TableFeature.init(rawValue:)),
                position: PlanRect(x: table.x, y: table.y, width: table.width, height: table.height)
            )
        }
        return VenueWithTables(venue: venue, tables: venueTables)
    }
}
