//
//  WeatherResponse.swift
//  Nesto
//

import Foundation

/// Open-Meteo cevabının Swift karşılığı. Yalnızca kullanılan alanlar tanımlıdır.
///
/// ```json
/// { "current": { "temperature_2m": 8.1, "weather_code": 61, "is_day": 1 } }
/// ```
nonisolated struct WeatherResponse: Decodable, Sendable {

    // MARK: - Current

    struct Current: Decodable, Sendable {
        let temperature: Double
        let weatherCode: Int
        let isDay: Int

        enum CodingKeys: String, CodingKey {
            case temperature = "temperature_2m"
            case weatherCode = "weather_code"
            case isDay = "is_day"
        }
    }

    // MARK: - Properties

    let current: Current
}

// MARK: - WeatherSnapshot + Response

extension WeatherSnapshot {

    /// API modelini uygulamanın kendi modeline çevirir; ekranlar API'nin alan adlarını bilmez.
    init(response: WeatherResponse) {
        self.init(
            temperature: Int(response.current.temperature.rounded()),
            condition: WeatherCondition(wmoCode: response.current.weatherCode),
            isDay: response.current.isDay == 1
        )
    }
}
