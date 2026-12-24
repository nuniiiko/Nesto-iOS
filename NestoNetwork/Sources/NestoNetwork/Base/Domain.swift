//
//  Domain.swift
//  NestoNetwork
//

import Foundation

/// İstek atılacak sunucular.
///
/// Seçenekler sınırlı ve belirli olduğu için `enum` kullanılır. Varsayılan bir
/// `.default` durumu bilinçli olarak yoktur: her endpoint hangi sunucuya
/// gittiğini açıkça söylemek zorundadır, unutulursa derleme hatası verir.
public enum Domain: Sendable {

    /// Open-Meteo hava durumu API'si. Anahtar gerektirmez.
    case openMeteo

    /// Nesto'nun ortak veritabanı (Supabase): hesaplar, mekânlar ve rezervasyonlar.
    case supabase

    // MARK: - Properties

    /// Her domain'in ana adresi (host).
    var baseURL: String {
        switch self {
        case .openMeteo:
            return "api.open-meteo.com"
        case .supabase:
            return "umjznlwtdbqqzcmjujac.supabase.co"
        }
    }
}
