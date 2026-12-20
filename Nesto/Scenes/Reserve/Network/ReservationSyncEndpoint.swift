//
//  ReservationSyncEndpoint.swift
//  Nesto
//

import Foundation
import NestoNetwork

/// Rezervasyonun sunucuya kaydedildiği adres.
///
/// Ders projesinde gerçek bir sunucu yerine DummyJSON'un yazma uç noktası kullanılır:
/// istek gerçekten gönderilir, sunucu bir kimlik döndürür ama kaydı saklamaz.
/// Gerçek arka uca geçerken yalnızca `domain` ve `path` değişir.
nonisolated struct ReservationSyncEndpoint: EndpointProtocol {

    // MARK: - EndpointProtocol

    var domain: Domain { .dummyJson }
    var path: String { "todos/add" }
}
