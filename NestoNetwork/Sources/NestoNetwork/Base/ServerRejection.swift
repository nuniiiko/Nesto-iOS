//
//  ServerRejection.swift
//  NestoNetwork
//

import Foundation

/// Sunucunun 2xx dışı cevabında verdiği neden.
///
/// Supabase'in iki servisi farklı alan adları kullanır: kimlik servisi `error_code` ve `msg`,
/// veritabanı servisi `message` ve `details` döndürür. İkisi burada tek biçime çevrilir.
public struct ServerRejection: Equatable, Sendable {

    public let statusCode: Int
    /// Kural adı, ör. `table_unavailable` ya da `invalid_credentials`.
    public let reason: String
    /// Nedene ek bilgi, ör. engelleyen rezervasyon sayısı.
    public let detail: String?

    public init(statusCode: Int, reason: String, detail: String? = nil) {
        self.statusCode = statusCode
        self.reason = reason
        self.detail = detail
    }

    /// Gövde bir neden içermiyorsa `nil`.
    init?(statusCode: Int, body: Data) {
        guard let payload = try? JSONDecoder().decode(Payload.self, from: body),
              let reason = payload.errorCode ?? payload.message ?? payload.msg else { return nil }
        self.init(statusCode: statusCode, reason: reason, detail: payload.details)
    }

    private struct Payload: Decodable {
        let errorCode: String?
        let message: String?
        let msg: String?
        let details: String?

        enum CodingKeys: String, CodingKey {
            case errorCode = "error_code"
            case message, msg, details
        }
    }
}
