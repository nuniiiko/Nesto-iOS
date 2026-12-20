//
//  Weather.swift
//  Nesto
//

import Foundation

// MARK: - WeatherCondition

/// WMO hava kodlarının sadeleştirilmiş hali.
enum WeatherCondition: Hashable {
    case clear
    case partlyCloudy
    case cloudy
    case fog
    case rain
    case snow
    case storm

    /// Open-Meteo'nun döndürdüğü WMO kodu.
    init(wmoCode: Int) {
        switch wmoCode {
        case 0: self = .clear
        case 1, 2: self = .partlyCloudy
        case 3: self = .cloudy
        case 45, 48: self = .fog
        case 71...77, 85, 86: self = .snow
        case 95...99: self = .storm
        case 51...67, 80...82: self = .rain
        default: self = .cloudy
        }
    }

    var title: String {
        switch self {
        case .clear: return "Açık"
        case .partlyCloudy: return "Parçalı bulutlu"
        case .cloudy: return "Kapalı"
        case .fog: return "Sisli"
        case .rain: return "Yağmurlu"
        case .snow: return "Karlı"
        case .storm: return "Fırtınalı"
        }
    }

    func symbolName(isDay: Bool) -> String {
        switch self {
        case .clear: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case .partlyCloudy: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case .cloudy: return "cloud.fill"
        case .fog: return "cloud.fog.fill"
        case .rain: return "cloud.rain.fill"
        case .snow: return "cloud.snow.fill"
        case .storm: return "cloud.bolt.rain.fill"
        }
    }

    var isWet: Bool {
        self == .rain || self == .snow || self == .storm
    }
}

// MARK: - WeatherSnapshot

/// Bir konumdaki anlık hava durumu.
struct WeatherSnapshot: Hashable {
    let temperature: Int
    let condition: WeatherCondition
    let isDay: Bool

    var symbolName: String { condition.symbolName(isDay: isDay) }
    var summary: String { "\(temperature)°, \(condition.title.lowercased())" }
}

// MARK: - LightAdvice

/// Havaya göre masa önerisi: dışarıdaki ışık, hangi masanın daha iyi olacağını belirler.
///
/// Uygulamanın lamba ve pencere temasını gerçek veriye bağlayan özgün özelliğidir.
struct LightAdvice: Hashable {
    let title: String
    let message: String
    let features: Set<TableFeature>

    init(weather: WeatherSnapshot) {
        switch (weather.condition, weather.isDay) {
        case (let condition, _) where condition.isWet:
            title = "Dışarısı \(condition.title.lowercased())"
            message = "Yağmur sesine karşı sessiz bölgede, lambalı bir masa iyi gider."
            features = [.quiet, .lamp]
        case (.clear, true), (.partlyCloudy, true):
            title = "Gün ışığı bol"
            message = "Pencere kenarındaki masalar şu an en güzel ışığı alıyor."
            features = [.window]
        case (_, true):
            title = "Hava kapalı"
            message = "Gün ışığı az; okuma lambalı masalar gözünü yormaz."
            features = [.lamp]
        case (_, false):
            title = "Akşam oldu"
            message = "Uzun bir çalışma için lambalı ve prizli bir masa seç."
            features = [.lamp, .outlet]
        }
    }
}
