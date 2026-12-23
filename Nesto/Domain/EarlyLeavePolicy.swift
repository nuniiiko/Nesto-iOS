//
//  EarlyLeavePolicy.swift
//  Nesto
//

import Foundation

// MARK: - EarlyLeaveQuote

/// Oturum şu an bitirilirse ne olacağı. Onay penceresi kullanıcıya bunu gösterir.
nonisolated struct EarlyLeaveQuote: Hashable {
    let remainingMinutes: Int
    /// Türk lirası.
    let fee: Int
}

// MARK: - EarlyLeavePolicy

/// Masadan rezervasyon bitmeden kalkmanın cezası.
///
/// Kullanılmayan süre, başkasının oturabileceği süredir; ceza bu yüzden kalan süreyle artar.
/// Tutarlar örnektir. Uygulama ödeme almaz, cezayı yalnızca rezervasyona işler.
enum EarlyLeavePolicy {

    // MARK: - Constants

    static let blockMinutes = 30
    static let feePerBlock = 20

    /// Kuralın ekranlarda gösterilen tek metni.
    static let explanation = "Erken bitirirsen, başlanan her \(blockMinutes) dakikalık kalan süre için \(TimeText.price(feePerBlock)) ceza işlenir."

    // MARK: - Calculation

    /// Giriş 15 dakika erken yapılabildiği için hesap en erken rezervasyonun başlangıcından yapılır;
    /// kullanıcı ayırmadığı süre için ceza ödemez.
    static func quote(for reservation: Reservation, at date: Date) -> EarlyLeaveQuote {
        let unused = max(0, reservation.endsAt.timeIntervalSince(max(date, reservation.startsAt)))
        let blocks = Int((unused / TimeInterval(blockMinutes * 60)).rounded(.up))
        return EarlyLeaveQuote(remainingMinutes: Int((unused / 60).rounded(.up)), fee: blocks * feePerBlock)
    }
}
