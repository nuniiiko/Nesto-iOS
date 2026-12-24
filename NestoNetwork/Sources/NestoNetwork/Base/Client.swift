//
//  Client.swift
//  NestoNetwork
//

import Foundation

/// `ClientProtocol`'ün `URLSession` tabanlı varsayılan implementasyonu.
public final class Client: ClientProtocol {

    // MARK: - Properties

    /// İsteklerin gönderildiği oturum. Testlerde sahte cevap veren bir oturum verilebilir.
    private let session: URLSession

    // MARK: - Init

    /// Paket dışından `Client()` şeklinde oluşturulabilmesi için `public`.
    public init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - ClientProtocol

    /// İsteği gönderir, cevabı doğrular ve `T` modeline decode eder.
    public func send<T: Decodable & Sendable>(request: any Request) async throws -> T {

        // İstek hazırlanıyor.
        let urlRequest = try request.buildURLRequest()

        // İstek gönderiliyor; veri ve cevap birlikte dönüyor.
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch let error as URLError where error.code == .cancelled {
            // Ekran kapandığı için iptal edilen istek bir hata değildir; çağıran taraf sessizce bırakır.
            throw CancellationError()
        } catch {
            throw NetworkError.requestFailed
        }

        // Durum kodu okunabilmesi için cevap HTTPURLResponse'a çevriliyor.
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            if let rejection = ServerRejection(statusCode: httpResponse.statusCode, body: data) {
                throw NetworkError.rejected(rejection)
            }
            throw NetworkError.statusCode(httpResponse.statusCode)
        }

        // JSON modele dönüştürülüyor.
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            // Decode hataları da tek tip altında, NetworkError olarak yayılır.
            throw NetworkError.decodingError
        }
    }
}
