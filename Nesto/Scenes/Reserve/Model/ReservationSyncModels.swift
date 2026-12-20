//
//  ReservationSyncModels.swift
//  Nesto
//

import Foundation

// MARK: - ReservationSyncBody

/// POST isteğinin gövdesi. Alan adları DummyJSON'un beklediği biçimdedir;
/// rezervasyonun özeti `todo` alanında taşınır.
nonisolated struct ReservationSyncBody: Encodable, Sendable, Equatable {
    let todo: String
    let completed: Bool
    let userId: Int

    /// Örnek: "Nesto rezervasyonu: Satır Arası, masa 4, 2026-12-22 14:00-17:00"
    init(details: ReservationDetails, userId: Int = 1) {
        let local = details.localRange
        self.todo = "Nesto rezervasyonu: \(details.venueName), masa \(details.tableNumber), "
            + "\(local.dateKey) \(TimeText.range(local.range))"
        self.completed = false
        self.userId = userId
    }
}

// MARK: - ReservationSyncResponse

/// Sunucunun yanıtı. Yalnızca dönen kimlik kullanılır.
nonisolated struct ReservationSyncResponse: Decodable, Sendable {
    let id: Int
    let todo: String
    let completed: Bool
    let userId: Int
}
