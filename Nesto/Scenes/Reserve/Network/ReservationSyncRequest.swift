//
//  ReservationSyncRequest.swift
//  Nesto
//

import Foundation
import NestoNetwork

/// Yeni rezervasyonu sunucuya gönderen POST isteği.
nonisolated struct ReservationSyncRequest: Request {

    // MARK: - Properties

    let payload: ReservationSyncBody

    // MARK: - Request

    var endpoint: any EndpointProtocol { ReservationSyncEndpoint() }
    var method: HTTPMethod { .POST }
    var body: (any Encodable & Sendable)? { payload }
}
