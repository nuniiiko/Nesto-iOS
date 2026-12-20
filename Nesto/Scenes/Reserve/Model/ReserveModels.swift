//
//  ReserveModels.swift
//  Nesto
//

import Foundation

// MARK: - ReserveContext

/// Rezervasyon ekranının hangi amaçla açıldığı.
enum ReserveContext: Hashable {
    /// Seçilen masa için yeni rezervasyon.
    case new(venueId: String, tableId: String)
    /// Var olan rezervasyonun saatini değiştirme.
    case reschedule(ReservationDetails)

    var venueId: String {
        switch self {
        case .new(let venueId, _): return venueId
        case .reschedule(let details): return details.reservation.venueId
        }
    }

    var tableId: String {
        switch self {
        case .new(_, let tableId): return tableId
        case .reschedule(let details): return details.reservation.tableId
        }
    }

    /// Saat değiştirilirken rezervasyonun kendi aralığı dolu sayılmaz.
    var excludedReservationId: String? {
        if case .reschedule(let details) = self { return details.id }
        return nil
    }

    var isReschedule: Bool { excludedReservationId != nil }
}

// MARK: - ReserveDay

/// Gün seçicideki bir gün.
struct ReserveDay: Identifiable, Hashable {
    let dateKey: String
    let title: String
    /// Kapalıysa `nil`.
    let open: MinuteRange?

    var id: String { dateKey }
}

// MARK: - SyncStatus

/// Sunucuya gönderimin durumu. Gönderim başarısız olsa da rezervasyon cihazda kayıtlıdır.
enum SyncStatus: Equatable {
    case idle
    case syncing
    case synced(remoteId: Int)
    case failed

    var text: String? {
        switch self {
        case .idle: return nil
        case .syncing: return "Sunucuya gönderiliyor…"
        case .synced(let id): return "Sunucuya kaydedildi (#\(id))"
        case .failed: return "Sunucuya gönderilemedi; rezervasyon telefonunda kayıtlı."
        }
    }
}

// MARK: - ReservePhase

/// Ekranın aşaması: seçim mi yapılıyor, yoksa rezervasyon tamamlandı mı.
enum ReservePhase: Equatable {
    case choosing
    case confirmed(ReservationDetails, remindersScheduled: Bool)

    var isConfirmed: Bool {
        if case .confirmed = self { return true }
        return false
    }
}
