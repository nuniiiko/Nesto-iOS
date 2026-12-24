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

    /// DummyJSON test API'si. Supabase bağlanana kadar sahte backend görevi görür.
    case dummyJson

    /// Supabase projesinin adresi (ör. `abcd.supabase.co`). Proje kodda yapılandırılır.
    case supabase(host: String)

    // MARK: - Properties

    /// Her domain'in ana adresi (host).
    var baseURL: String {
        switch self {
        case .openMeteo:
            return "api.open-meteo.com"
        case .dummyJson:
            return "dummyjson.com"
        case .supabase(let host):
            return host
        }
    }
}
