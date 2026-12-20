//
//  WeatherEndpoint.swift
//  Nesto
//

import Foundation
import NestoNetwork

/// Open-Meteo anlık hava durumu adresi.
///
/// Örnek: `https://api.open-meteo.com/v1/forecast?latitude=40.99&longitude=29.03&current=...`
/// `nonisolated`: ağ katmanı ana iş parçacığında çalışmaz; endpoint her yerden kullanılabilir.
nonisolated struct WeatherEndpoint: EndpointProtocol {

    // MARK: - Properties

    let coordinate: Coordinate

    // MARK: - EndpointProtocol

    var domain: Domain { .openMeteo }
    var path: String { "v1/forecast" }
    var queryItems: [String: String]? {
        [
            "latitude": String(format: "%.4f", coordinate.latitude),
            "longitude": String(format: "%.4f", coordinate.longitude),
            "current": "temperature_2m,weather_code,is_day",
            "timezone": "Europe/Istanbul"
        ]
    }
}
