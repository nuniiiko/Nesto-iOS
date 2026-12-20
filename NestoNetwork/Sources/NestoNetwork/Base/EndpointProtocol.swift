//
//  EndpointProtocol.swift
//  NestoNetwork
//

import Foundation

// MARK: - EndpointURLComponent

/// URL kurulumunda kullanılan sabitler.
public enum EndpointURLComponent {
    public static let urlScheme: String = "https"
}

// MARK: - EndpointProtocol

/// Bir adresin hangi parçalardan oluştuğunu tanımlayan sözleşme.
///
/// Örnek: `https://api.open-meteo.com/v1/forecast?latitude=41.0`
/// -> scheme + domain + path + queryItems
public protocol EndpointProtocol: Sendable {
    var domain: Domain { get }
    var baseURL: String { get }
    var path: String { get }
    var queryItems: [String: String]? { get }
}

// MARK: - EndpointProtocol + Default Implementation

/// Varsayılan değerler. Her endpoint yalnızca farklı olan alanları yazar.
public extension EndpointProtocol {
    var baseURL: String { domain.baseURL }
    var queryItems: [String: String]? { nil }
}

// MARK: - EndpointProtocol + URL Building

public extension EndpointProtocol {

    /// Parçaları birleştirerek nihai `URL`'i üretir. Parçalar geçersizse `nil` döner;
    /// uygulamayı çökertmek yerine hata `Client` tarafından `NetworkError.badURL` olarak bildirilir.
    var url: URL? {
        var components = URLComponents()
        components.scheme = EndpointURLComponent.urlScheme
        components.host = baseURL
        components.path = "/" + path

        // Sözlüğün sırası belirsizdir; anahtarlar sıralanınca aynı istek her zaman aynı URL'i üretir.
        if let queryItems, !queryItems.isEmpty {
            components.queryItems = queryItems
                .sorted { $0.key < $1.key }
                .map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        return components.url
    }
}
