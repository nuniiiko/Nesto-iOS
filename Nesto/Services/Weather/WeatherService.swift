//
//  WeatherService.swift
//  Nesto
//

import Foundation
import NestoNetwork

// MARK: - WeatherServiceProtocol

protocol WeatherServiceProtocol: AnyObject {
    func currentWeather(at coordinate: Coordinate) async throws -> WeatherSnapshot
}

// MARK: - WeatherService

/// Hava durumunu Open-Meteo'dan çeker ve kısa süre önbellekte tutar.
///
/// Ana sayfa ve mekân detayı aynı konumu sorabilir; önbellek gereksiz istekleri önler.
final class WeatherService: WeatherServiceProtocol {

    // MARK: - Properties

    private let client: ClientProtocol
    private let cacheLifetime: TimeInterval
    private var cache: [Coordinate: (snapshot: WeatherSnapshot, fetchedAt: Date)] = [:]

    // MARK: - Init

    init(client: ClientProtocol, cacheLifetime: TimeInterval = 10 * 60) {
        self.client = client
        self.cacheLifetime = cacheLifetime
    }

    // MARK: - WeatherServiceProtocol

    func currentWeather(at coordinate: Coordinate) async throws -> WeatherSnapshot {
        if let cached = cache[coordinate], Date().timeIntervalSince(cached.fetchedAt) < cacheLifetime {
            return cached.snapshot
        }
        let response: WeatherResponse = try await client.send(request: CurrentWeatherRequest(coordinate: coordinate))
        let snapshot = WeatherSnapshot(response: response)
        cache[coordinate] = (snapshot, Date())
        return snapshot
    }
}
