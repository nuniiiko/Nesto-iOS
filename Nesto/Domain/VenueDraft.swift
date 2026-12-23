//
//  VenueDraft.swift
//  Nesto
//

import Foundation

// MARK: - VenueDraft

/// Yönetici panelinde doldurulan "firma ekle" formu.
///
/// Kurallar ekrandan bağımsızdır ve test edilir. Mekâna ait görsel ve 3D plan olmadığı için
/// kat planı masalardan çizilir.
struct VenueDraft: Hashable {
    var name = ""
    var district = ""
    var address = ""
    var type: VenueType = .bookCafe
    /// Her gün aynı açılış ve kapanış saati (tam saat). Kapanış 24 olabilir.
    var openHour = 9
    var closeHour = 22
    var tableCount = 6
    /// Bütün masalarda bulunan özellikler.
    var features: Set<TableFeature> = [.outlet]
    /// İsteğe bağlı: mekânın sahibi olacak hesabın e-postası.
    var ownerEmail = ""

    static let tableRange = 1...12

    /// Formdaki ilk hata; `nil` ise kaydedilebilir.
    var validationError: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 {
            return "Firma adı en az iki karakter olmalı."
        }
        if district.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Semt boş bırakılamaz."
        }
        if !(0...23).contains(openHour) || !(1...24).contains(closeHour) || closeHour <= openHour {
            return "Kapanış saati açılış saatinden sonra olmalı."
        }
        if !Self.tableRange.contains(tableCount) {
            return "Masa sayısı \(Self.tableRange.lowerBound) ile \(Self.tableRange.upperBound) arasında olmalı."
        }
        let email = ownerEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        if !email.isEmpty, CredentialValidator.emailError(email) != nil {
            return "Sahip e-postası geçerli değil."
        }
        return nil
    }
}

// MARK: - VenueFactory

/// Formdan mekân ve masalarını üretir.
enum VenueFactory {

    /// Türkiye'de yaz saati uygulanmadığı için sabit fark.
    static let turkeyUTCOffset = 180

    /// - Parameters:
    ///   - existingIds: Var olan mekân kimlikleri; yeni kimlik bunlarla çakışmaz.
    ///   - existingCodes: Var olan giriş kodları (ör. `NESTO-KULE`).
    static func make(from draft: VenueDraft, existingIds: Set<String>, existingCodes: Set<String>) -> VenueWithTables {
        let name = CredentialValidator.cleanedName(draft.name)
        let district = CredentialValidator.cleanedName(draft.district)
        let address = CredentialValidator.cleanedName(draft.address)
        let slug = slug(for: name)

        let id = unique(slug, in: existingIds) { "\(slug)-\($0)" }
        let codeBase = "NESTO-" + (slug.split(separator: "-").first.map(String.init) ?? "MEKAN").prefix(8).uppercased()
        let code = unique(codeBase, in: Set(existingCodes.map { $0.uppercased() })) { "\(codeBase)\($0)" }

        let open = MinuteRange(start: draft.openHour * 60, end: draft.closeHour * 60)
        let venue = Venue(
            id: id,
            name: name,
            type: draft.type,
            district: district,
            address: address.isEmpty ? district : address,
            summary: "Yönetici panelinden eklendi. Bu mekân için henüz görsel ve 3D plan yok; kat planı masalardan çizilir.",
            photos: [],
            plan: VenuePlan(assetName: "", lampAssetPrefix: ""),
            hours: Array(repeating: open, count: 7),
            utcOffsetMinutes: turkeyUTCOffset,
            coordinate: .istanbul,
            checkInCode: code
        )
        return VenueWithTables(venue: venue, tables: tables(for: id, count: draft.tableCount, features: draft.features))
    }

    // MARK: - Helpers

    /// "Kitap Evi Kadıköy" -> "kitap-evi-kadikoy"
    static func slug(for name: String) -> String {
        let normalized = VenueFilter.normalize(name)
        let words = normalized
            .map { $0.isLetter || $0.isNumber ? $0 : " " }
            .split(separator: " ")
            .map { String($0).filter(\.isASCII) }
            .filter { !$0.isEmpty }
        return words.isEmpty ? "mekan" : words.joined(separator: "-")
    }

    private static func unique(_ base: String, in existing: Set<String>, suffixed: (Int) -> String) -> String {
        guard existing.contains(base) else { return base }
        var number = 2
        while existing.contains(suffixed(number)) { number += 1 }
        return suffixed(number)
    }

    /// Masalar planın üstüne ızgara halinde dizilir; konumlar planın yüzdesidir.
    private static func tables(for venueId: String, count: Int, features: Set<TableFeature>) -> [VenueTable] {
        let columns = count <= 4 ? max(count, 1) : (count <= 6 ? 3 : 4)
        let rows = Int((Double(count) / Double(columns)).rounded(.up))
        let cellWidth = 100.0 / Double(columns)
        let cellHeight = 100.0 / Double(rows)
        return (0..<count).map { index in
            let column = index % columns
            let row = index / columns
            return VenueTable(
                id: "\(venueId)-\(index + 1)",
                venueId: venueId,
                number: index + 1,
                capacity: 2,
                features: TableFeature.ordered(features),
                position: PlanRect(
                    x: Double(column) * cellWidth + cellWidth * 0.18,
                    y: Double(row) * cellHeight + cellHeight * 0.22,
                    width: cellWidth * 0.64,
                    height: cellHeight * 0.56
                )
            )
        }
    }
}
