//
//  ReservationRecord.swift
//  Nesto
//

import Foundation
import SwiftData

/// Rezervasyonun cihazdaki kalıcı kaydı (SwiftData).
///
/// Ekranlar bu sınıfı görmez; repository kaydı `Reservation` değer tipine çevirir.
/// Böylece kalıcılık katmanı değişse de (ör. Supabase) ekranlar etkilenmez.
@Model
final class ReservationRecord {

    // MARK: - Properties

    @Attribute(.unique) var id: String
    /// Rezervasyonu yapan hesap. Eski sürümden kalan kayıtlar boş kimlikle gelir.
    var ownerId: String = ""
    var venueId: String
    var tableId: String
    var startsAt: Date
    var endsAt: Date
    var statusRaw: String
    var createdAt: Date
    var checkedInAt: Date?
    var remoteId: Int?
    // Sonradan eklenen alanlar isteğe bağlıdır; eski kayıtlar SwiftData'nın hafif geçişiyle açılır.
    var endedAt: Date?
    var earlyLeaveFee: Int?

    // MARK: - Init

    init(reservation: Reservation, ownerId: String) {
        id = reservation.id
        self.ownerId = ownerId
        venueId = reservation.venueId
        tableId = reservation.tableId
        startsAt = reservation.startsAt
        endsAt = reservation.endsAt
        statusRaw = reservation.status.rawValue
        createdAt = reservation.createdAt
        checkedInAt = reservation.checkedInAt
        remoteId = reservation.remoteId
        endedAt = reservation.endedAt
        earlyLeaveFee = reservation.earlyLeaveFee
    }

    // MARK: - Mapping

    /// SwiftData yalnızca temel tipleri saklar; durum ham değeriyle tutulur.
    var status: ReservationStatus {
        get { ReservationStatus(rawValue: statusRaw) ?? .cancelled }
        set { statusRaw = newValue.rawValue }
    }

    var reservation: Reservation {
        Reservation(
            id: id,
            venueId: venueId,
            tableId: tableId,
            startsAt: startsAt,
            endsAt: endsAt,
            status: status,
            createdAt: createdAt,
            checkedInAt: checkedInAt,
            remoteId: remoteId,
            endedAt: endedAt,
            earlyLeaveFee: earlyLeaveFee
        )
    }
}
