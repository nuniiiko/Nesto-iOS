//
//  RepositoryError.swift
//  Nesto
//

import Foundation

/// Veri katmanının iş kuralı hataları.
enum RepositoryError: Error, Equatable {
    /// Seçilen aralıkta masa başka biri tarafından ayrılmış.
    case tableUnavailable
    /// Seçilen aralık mekânın çalışma saatleri dışında.
    case outsideHours
    /// Kullanıcının aynı saatlerde başka bir rezervasyonu var.
    case overlapsOwnReservation
    /// Başlamış ya da kapanmış rezervasyon değiştirilemez.
    case notModifiable
    /// Aktif rezervasyon silinemez; önce iptal edilmelidir.
    case stillActive
    /// Başlamamış ya da süresi dolmuş oturum erken bitirilemez.
    case sessionNotActive
    case notFound
}

// MARK: - RepositoryError + LocalizedError

extension RepositoryError: LocalizedError {

    var errorDescription: String? {
        switch self {
        case .tableUnavailable: return "Bu saatler az önce doldu. Başka bir aralık seç."
        case .outsideHours: return "Mekân bu saatlerde kapalı. Başka bir aralık seç."
        case .overlapsOwnReservation: return "Bu saatlerde başka bir rezervasyonun var."
        case .notModifiable: return "Bu rezervasyon artık değiştirilemez."
        case .stillActive: return "Aktif rezervasyon silinemez; önce iptal et."
        case .sessionNotActive: return "Bu oturum zaten bitmiş."
        case .notFound: return "Rezervasyon bulunamadı."
        }
    }
}
