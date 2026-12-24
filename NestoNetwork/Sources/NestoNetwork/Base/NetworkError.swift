//
//  NetworkError.swift
//  NestoNetwork
//

import Foundation

/// Ağ katmanında oluşabilecek hatalar.
///
/// `Equatable` olması, testlerde ve view model'lerde hatanın türüne göre karar verilmesini kolaylaştırır.
public enum NetworkError: Error, Equatable, Sendable {

    /// URL kurulamadı.
    case badURL

    /// İstek gövdesi JSON'a çevrilemedi.
    case encodingError

    /// İstek gönderilemedi (bağlantı yok, zaman aşımı vb.).
    case requestFailed

    /// Sunucu HTTP olmayan, beklenmeyen bir cevap döndü.
    case invalidResponse

    /// Sunucu 2xx dışında bir durum kodu döndü.
    case statusCode(Int)

    /// Sunucu isteği, nedenini açıklayan bir gövdeyle reddetti (ör. iş kuralı hatası).
    case rejected(ServerRejection)

    /// Gelen JSON modele çevrilemedi.
    case decodingError
}

// MARK: - NetworkError + LocalizedError

extension NetworkError: LocalizedError {

    /// Kullanıcıya gösterilebilecek kısa açıklama.
    public var errorDescription: String? {
        switch self {
        case .requestFailed:
            return "Sunucuya ulaşılamadı. Bağlantını kontrol et."
        case .statusCode(let code):
            return "Sunucu isteği kabul etmedi (\(code))."
        case .rejected:
            return "Sunucu isteği kabul etmedi. Yeniden dene."
        case .badURL, .encodingError, .invalidResponse, .decodingError:
            return "Sunucudan beklenmeyen bir cevap geldi."
        }
    }
}
