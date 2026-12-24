//
//  RemoteModels.swift
//  Nesto
//

import Foundation

// MARK: - RemoteSession

/// Sunucudaki oturum. Anahtarlar ve hesabın son bilinen hali Anahtar Zinciri'nde birlikte saklanır.
nonisolated struct RemoteSession: Codable, Equatable, Sendable {
    var accessToken: String
    var refreshToken: String
    var expiresAt: Date
    var profile: RemoteProfile
}

/// Kimlik servisinin giriş ve yenileme yanıtı.
nonisolated struct RemoteTokens: Decodable, Sendable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Double

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
    }
}

// MARK: - RemoteProfile

nonisolated struct RemoteProfile: Codable, Equatable, Sendable {
    let id: String
    let firstName: String
    let lastName: String
    let email: String
    let provider: String
    let role: String
    /// Tarihler, biçim farkı yaşanmasın diye saniye olarak taşınır (1970'ten beri).
    let createdAt: Double
    let privacyVersion: String
    let privacyAcceptedAt: Double
    let preferredFeatures: [String]

    var account: UserAccount {
        UserAccount(
            id: id,
            firstName: firstName,
            lastName: lastName,
            email: email,
            provider: AuthProvider(rawValue: provider) ?? .password,
            createdAt: Date(timeIntervalSince1970: createdAt),
            privacyNoticeVersion: privacyVersion,
            privacyNoticeAcceptedAt: Date(timeIntervalSince1970: privacyAcceptedAt),
            role: AccountRole(rawValue: role) ?? .user
        )
    }
}

// MARK: - RemoteReservation

nonisolated struct RemoteReservation: Decodable, Sendable {
    let id: String
    let number: Int
    let venueId: String
    let tableId: String
    let startsAt: Double
    let endsAt: Double
    let status: String
    let createdAt: Double
    let checkedInAt: Double?
    let endedAt: Double?
    let earlyLeaveFee: Int?

    /// Durum tanınmıyorsa `nil`.
    var reservation: Reservation? {
        guard let status = ReservationStatus(rawValue: status) else { return nil }
        return Reservation(
            id: id,
            venueId: venueId,
            tableId: tableId,
            startsAt: Date(timeIntervalSince1970: startsAt),
            endsAt: Date(timeIntervalSince1970: endsAt),
            status: status,
            createdAt: Date(timeIntervalSince1970: createdAt),
            checkedInAt: checkedInAt.map(Date.init(timeIntervalSince1970:)),
            remoteId: number,
            endedAt: endedAt.map(Date.init(timeIntervalSince1970:)),
            earlyLeaveFee: earlyLeaveFee
        )
    }
}

/// Dolu bir masa. Kimin ayırdığı sunucudan hiç gelmez.
nonisolated struct RemoteBusyTable: Decodable, Sendable {
    let id: String
    let venueId: String
    let tableId: String
    let startsAt: Double
    let endsAt: Double
}

// MARK: - RemoteVenue

/// `venues` tablosunun satırı; yeni mekân da aynı biçimde gönderilir.
nonisolated struct RemoteVenue: Codable, Sendable {
    let id: String
    let name: String
    let type: String
    let district: String
    let address: String
    let summary: String
    let checkInCode: String
    let latitude: Double
    let longitude: Double
    let utcOffsetMinutes: Int
    var isRemoved: Bool?
    let details: VenueDetailsPayload

    enum CodingKeys: String, CodingKey {
        case id, name, type, district, address, summary, latitude, longitude, details
        case checkInCode = "check_in_code"
        case utcOffsetMinutes = "utc_offset_minutes"
        case isRemoved = "is_removed"
    }

    static let columns = "id,name,type,district,address,summary,check_in_code,latitude,longitude,utc_offset_minutes,is_removed,details"
}

extension RemoteVenue {

    init(item: VenueWithTables) {
        self.init(
            id: item.venue.id,
            name: item.venue.name,
            type: item.venue.type.rawValue,
            district: item.venue.district,
            address: item.venue.address,
            summary: item.venue.summary,
            checkInCode: item.venue.checkInCode,
            latitude: item.venue.coordinate.latitude,
            longitude: item.venue.coordinate.longitude,
            utcOffsetMinutes: item.venue.utcOffsetMinutes,
            isRemoved: nil,
            details: VenueDetailsPayload(item: item)
        )
    }

    /// Tür tanınmıyorsa `nil`; o mekân listelenmez, diğerleri etkilenmez.
    var item: VenueWithTables? {
        details.makeItem(
            id: id,
            name: name,
            typeRaw: type,
            district: district,
            address: address,
            summary: summary,
            checkInCode: checkInCode,
            coordinate: Coordinate(latitude: latitude, longitude: longitude),
            utcOffsetMinutes: utcOffsetMinutes
        )
    }
}

// MARK: - RemoteOwnerPanel

nonisolated struct RemoteOwnerPanel: Decodable, Sendable {
    let venueIds: [String]
    let reservations: [RemoteReservation]
}

// MARK: - RemoteArguments

/// Veritabanı fonksiyonlarının parametreleri. Alan adları SQL'deki parametre adlarıdır.
nonisolated enum RemoteArguments {

    struct None: Encodable, Sendable { }

    /// Gövdesi okunmayan yanıt.
    struct Empty: Decodable, Sendable { }

    struct ReservationId: Encodable, Sendable {
        let p_id: String
    }

    struct NewSlot: Encodable, Sendable {
        let p_venue_id: String
        let p_table_id: String
        let p_starts_at: Double
        let p_ends_at: Double
    }

    struct MovedSlot: Encodable, Sendable {
        let p_id: String
        let p_starts_at: Double
        let p_ends_at: Double
    }

    struct Name: Encodable, Sendable {
        let p_first_name: String
        let p_last_name: String
    }

    struct Features: Encodable, Sendable {
        let p_features: [String]
    }

    struct VenueId: Encodable, Sendable {
        let p_id: String
    }

    struct NewVenue: Encodable, Sendable {
        let p_venue: RemoteVenue
        let p_owner_email: String
    }

    struct EditedVenue: Encodable, Sendable {
        let p_id: String
        let p_name: String
        let p_type: String
        let p_district: String
        let p_address: String
        let p_hours: [VenueDetailsPayload.Hours?]
    }

    struct Owner: Encodable, Sendable {
        let p_id: String
        let p_email: String
    }

    struct Registration: Encodable, Sendable {
        let email: String
        let password: String
        let first_name: String
        let last_name: String
        let privacy_version: String
    }

    struct Password: Encodable, Sendable {
        let email: String
        let password: String
    }

    struct Refresh: Encodable, Sendable {
        let refresh_token: String
    }
}
