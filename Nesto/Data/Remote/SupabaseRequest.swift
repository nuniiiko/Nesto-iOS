//
//  SupabaseRequest.swift
//  Nesto
//

import Foundation
import NestoNetwork

// MARK: - SupabaseConfig

/// Ortak veritabanının herkese açık istemci anahtarı.
///
/// Bu anahtar gizli değildir: yalnızca hangi projeye bağlanıldığını söyler. Veriyi koruyan şey
/// oturum anahtarı ve veritabanındaki yetki kurallarıdır. Gizli (secret) anahtar uygulamada bulunmaz.
nonisolated enum SupabaseConfig {
    static let publishableKey = "sb_publishable_n_ikrvXhR0HPb3msh0jpZQ_ICy_-2ll"
}

// MARK: - SupabaseEndpoint

nonisolated struct SupabaseEndpoint: EndpointProtocol {
    let path: String
    var queryItems: [String: String]?

    var domain: Domain { .supabase }
}

// MARK: - SupabaseRequest

/// Ortak veritabanına giden bütün istekler. Oturum varsa anahtarı başlıkta taşınır.
nonisolated struct SupabaseRequest: Request {

    // MARK: - Properties

    let path: String
    var query: [String: String]?
    var accessToken: String?
    var method: HTTPMethod = .POST
    var body: (any Encodable & Sendable)?

    // MARK: - Request

    var endpoint: any EndpointProtocol { SupabaseEndpoint(path: path, queryItems: query) }

    var header: [String: String] {
        var fields = ["apikey": SupabaseConfig.publishableKey]
        if let accessToken {
            fields["Authorization"] = "Bearer \(accessToken)"
        }
        return fields
    }
}
