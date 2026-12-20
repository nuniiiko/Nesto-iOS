//
//  ClientProtocol.swift
//  NestoNetwork
//

import Foundation

/// Ağ isteklerini gönderen istemcinin sözleşmesi.
///
/// Protokol üzerinden çalışmak, testlerde gerçek istemci yerine mock
/// verilebilmesini sağlar.
public protocol ClientProtocol: Sendable {

    /// Verilen isteği gönderir ve cevabı `T` modeline çevirerek döndürür.
    ///
    /// - Parameter request: Gönderilecek istek.
    /// - Returns: Sunucudan dönen ve decode edilmiş model.
    /// - Throws: `NetworkError` ya da görev iptal edildiyse `CancellationError`.
    func send<T: Decodable & Sendable>(request: any Request) async throws -> T
}
