//
//  CurrentWeatherRequest.swift
//  Nesto
//

import Foundation
import NestoNetwork

/// Anlık hava durumunu çeken GET isteği.
///
/// `method` ve `buildURLRequest()` varsayılan olarak `Request` protokolünden gelir.
nonisolated struct CurrentWeatherRequest: Request {

    let coordinate: Coordinate

    var endpoint: any EndpointProtocol { WeatherEndpoint(coordinate: coordinate) }
}
