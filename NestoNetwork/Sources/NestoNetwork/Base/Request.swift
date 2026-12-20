//
//  Request.swift
//  NestoNetwork
//

import Foundation

// MARK: - Request

/// Bir ağ isteğini oluşturan tüm bilgileri bir arada tutan sözleşme.
///
/// Adres tek başına yeterli olmadığı için metot, başlık ve gövde de burada tanımlanır.
/// `Sendable` olması, isteğin ana iş parçacığından ağ katmanına güvenle geçmesini sağlar.
public protocol Request: Sendable {

    /// İsteğin gideceği adres.
    var endpoint: any EndpointProtocol { get }

    /// Kullanılacak HTTP metodu.
    var method: HTTPMethod { get }

    /// İstek başlıkları.
    var header: [String: String] { get }

    /// JSON'a çevrilerek gönderilecek gövde.
    var body: (any Encodable & Sendable)? { get }

    /// Sunucudan cevap beklenecek en uzun süre (saniye).
    var timeout: TimeInterval { get }
}

// MARK: - Request + Default Implementation

/// Varsayılan değerler. Bir istek yalnızca ihtiyaç duyduğu alanları override eder.
public extension Request {
    var method: HTTPMethod { .GET }
    var header: [String: String] { [:] }
    var body: (any Encodable & Sendable)? { nil }
    var timeout: TimeInterval { 15 }
}

// MARK: - Request + URLRequest Building

public extension Request {

    /// Sözleşmedeki bilgileri kullanarak gönderilecek `URLRequest`'i üretir.
    ///
    /// - Throws: `NetworkError.badURL` ya da `NetworkError.encodingError`.
    func buildURLRequest() throws -> URLRequest {
        guard let url = endpoint.url else {
            throw NetworkError.badURL
        }

        var urlRequest = URLRequest(url: url, timeoutInterval: timeout)
        urlRequest.httpMethod = method.rawValue
        urlRequest.allHTTPHeaderFields = header

        if let body {
            do {
                urlRequest.httpBody = try JSONEncoder().encode(body)
            } catch {
                throw NetworkError.encodingError
            }
            // Gövde JSON olduğu halde başlık unutulduysa sunucu isteği yanlış yorumlamasın.
            if urlRequest.value(forHTTPHeaderField: "Content-Type") == nil {
                urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
            }
        }
        return urlRequest
    }
}
