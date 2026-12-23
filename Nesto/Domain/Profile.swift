//
//  Profile.swift
//  Nesto
//

import Foundation

// MARK: - Profile

/// Oturum açmış hesap ve masa tercihleri.
struct Profile: Hashable {
    var account: UserAccount
    /// Seçilenlerin hepsine uyan masalar masa listesinde en üstte çıkar.
    var preferredFeatures: Set<TableFeature>

    var fullName: String { account.fullName }
    var email: String { account.email }
}

// MARK: - StudySummary

/// Profil ekranındaki çalışma özeti: geçmiş rezervasyonlardan hesaplanır.
struct StudySummary: Hashable {
    let completedSessions: Int
    let studiedMinutes: Int
    let noShows: Int
    /// Erken bitirilen oturumların toplam cezası (TL).
    let earlyLeaveFees: Int
    let favoriteVenueName: String?

    init(reservations: [ReservationDetails]) {
        let attended = reservations.filter { $0.status == .completed || $0.status == .checkedIn }
        completedSessions = attended.count
        studiedMinutes = attended.reduce(0) { $0 + $1.reservation.usedMinutes }
        earlyLeaveFees = reservations.reduce(0) { $0 + ($1.reservation.earlyLeaveFee ?? 0) }
        noShows = reservations.filter { $0.status == .noShow }.count
        let visits = Dictionary(grouping: attended, by: \.venueName).mapValues(\.count)
        favoriteVenueName = visits.max { $0.value < $1.value || ($0.value == $1.value && $0.key > $1.key) }?.key
    }

    /// Gelinen oturumların oranı (yüzde). Hiç oturum yoksa `nil`.
    var attendanceRate: Int? {
        let total = completedSessions + noShows
        return total > 0 ? Int((Double(completedSessions) / Double(total) * 100).rounded()) : nil
    }
}
