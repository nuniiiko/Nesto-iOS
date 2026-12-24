//
//  SharedReservationStore.swift
//  Nesto
//

import Foundation
import NestoNetwork

// MARK: - SharedReservationStoreProtocol

/// Bütün telefonların ortak rezervasyon tablosu (Supabase).
///
/// Hesaplar ve giriş telefonda kalır; ortak tabloda yalnızca mekân, masa, saat ve durum vardır.
/// Aynı masada çakışan iki aktif rezervasyonu veritabanı kısıtı reddeder: iki telefon aynı anda
/// "Ayır"a bassa da yalnızca biri kaydedilir.
protocol SharedReservationStoreProtocol: AnyObject {
    /// Mekânın, verilen andan sonra biten rezervasyonları.
    func reservations(atVenue venueId: String, endingAfter date: Date) async throws -> [Reservation]
    /// Çakışma varsa `SharedStoreError.conflict` fırlatır.
    func insert(_ reservation: Reservation) async throws
    /// Durumu ve saatleri günceller. Yeni saat çakışıyorsa `SharedStoreError.conflict` fırlatır.
    func update(_ reservation: Reservation) async throws
}

// MARK: - SharedStoreError

enum SharedStoreError: Error, Equatable {
    /// Masa o saatte başka bir telefondan ayrılmış.
    case conflict
}

// MARK: - SupabaseConfig

/// Ortak veritabanının adresi ve herkese açık (publishable) anahtarı.
///
/// Bu anahtar uygulamalara gömülmek için tasarlanmıştır; gizli (`service_role`) anahtar uygulamada yoktur.
/// Demo için tablo herkese açık politikalarla kurulmuştur; tabloda ad, e-posta ya da şifre bulunmaz.
enum SupabaseConfig {
    static let host = "bekejjrsuxoahoraflir.supabase.co"
    static let publishableKey = "sb_publishable_XWJnimX_Hq79pfahkVGMBw_3Gx2oqri"

    static var isConfigured: Bool { !host.isEmpty && !publishableKey.isEmpty }
}

// MARK: - SupabaseReservationStore

/// Ortak rezervasyon tablosuna Supabase'in REST arayüzüyle (PostgREST) erişir.
final class SupabaseReservationStore: SharedReservationStoreProtocol {

    // MARK: - Properties

    private let client: ClientProtocol
    private let host: String
    private let key: String

    // MARK: - Init

    init(client: ClientProtocol, host: String = SupabaseConfig.host, key: String = SupabaseConfig.publishableKey) {
        self.client = client
        self.host = host
        self.key = key
    }

    // MARK: - SharedReservationStoreProtocol

    func reservations(atVenue venueId: String, endingAfter date: Date) async throws -> [Reservation] {
        let request = SupabaseRequest(
            host: host, key: key, method: .GET,
            query: [
                "select": "id,venue_id,table_id,starts_at,ends_at,status",
                "venue_id": "eq.\(venueId)",
                "ends_at": "gt.\(SharedReservationRow.format(date))"
            ],
            body: nil
        )
        let rows: [SharedReservationRow] = try await client.send(request: request)
        return rows.compactMap(\.reservation)
    }

    func insert(_ reservation: Reservation) async throws {
        try await send(SupabaseRequest(host: host, key: key, method: .POST, query: [:], body: SharedReservationRow(reservation)))
    }

    func update(_ reservation: Reservation) async throws {
        try await send(SupabaseRequest(host: host, key: key, method: .PATCH, query: ["id": "eq.\(reservation.id)"], body: SharedReservationRow(reservation)))
    }

    // MARK: - Helpers

    private func send(_ request: SupabaseRequest) async throws {
        do {
            let _: [SharedReservationRow] = try await client.send(request: request)
        } catch NetworkError.statusCode(let code) where code == 400 || code == 409 {
            // Veritabanının çakışma kısıtı (`no_double_booking`, Postgres hatası 23P01) isteği reddetti.
            // Supabase bu hatayı 400 ile döndürür.
            throw SharedStoreError.conflict
        }
    }
}

// MARK: - Request

/// Supabase REST isteği: anahtar her istekte başlıkta gönderilir.
nonisolated private struct SupabaseRequest: Request {

    let host: String
    let key: String
    let method: HTTPMethod
    let query: [String: String]
    let body: (any Encodable & Sendable)?

    var endpoint: any EndpointProtocol { SupabaseEndpoint(host: host, query: query) }

    var header: [String: String] {
        var header = [
            "apikey": key,
            "Content-Type": "application/json",
            // Eklenen ya da güncellenen satır cevapta döner; böylece cevap her zaman JSON olur.
            "Prefer": "return=representation"
        ]
        // Eski tip (JWT) anahtar ayrıca Authorization başlığında da gönderilir.
        if key.hasPrefix("eyJ") {
            header["Authorization"] = "Bearer \(key)"
        }
        return header
    }

    var timeout: TimeInterval { 8 }
}

nonisolated private struct SupabaseEndpoint: EndpointProtocol {
    let host: String
    let query: [String: String]

    var domain: Domain { .supabase(host: host) }
    var path: String { "rest/v1/reservations" }
    var queryItems: [String: String]? { query }
}

// MARK: - Row

/// Ortak tablodaki satır. Tarihler ISO 8601 metni olarak gönderilir ve okunur.
nonisolated struct SharedReservationRow: Codable, Sendable, Equatable {
    let id: String
    let venueId: String
    let tableId: String
    let startsAt: String
    let endsAt: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case id
        case venueId = "venue_id"
        case tableId = "table_id"
        case startsAt = "starts_at"
        case endsAt = "ends_at"
        case status
    }

    init(_ reservation: Reservation) {
        id = reservation.id
        venueId = reservation.venueId
        tableId = reservation.tableId
        startsAt = Self.format(reservation.startsAt)
        endsAt = Self.format(reservation.endsAt)
        status = reservation.status.rawValue
    }

    /// Başka telefonun rezervasyonu. Bu telefonda yalnızca masayı doldurmak için kullanılır.
    var reservation: Reservation? {
        guard let start = Self.parse(startsAt), let end = Self.parse(endsAt),
              let status = ReservationStatus(rawValue: status) else { return nil }
        return Reservation(
            id: id, venueId: venueId, tableId: tableId, startsAt: start, endsAt: end,
            status: status, createdAt: start, checkedInAt: nil, remoteId: nil
        )
    }

    // MARK: - Dates

    static func format(_ date: Date) -> String {
        date.formatted(.iso8601)
    }

    static func parse(_ text: String) -> Date? {
        if let date = try? Date(text, strategy: .iso8601) { return date }
        // Postgres kesirli saniyeli de döndürebilir: "2026-12-24T11:00:00.123+00:00".
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: text)
    }
}
