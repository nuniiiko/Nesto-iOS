//
//  NestoNetworkTests.swift
//  NestoNetworkTests
//

import Foundation
import Testing
@testable import NestoNetwork

// MARK: - Fixtures

private struct ForecastEndpoint: EndpointProtocol {
    var domain: Domain { .openMeteo }
    var path: String { "v1/forecast" }
    var queryItems: [String: String]? { ["longitude": "29.03", "latitude": "40.99"] }
}

private struct EchoBody: Codable, Sendable, Equatable {
    let todo: String
    let completed: Bool
}

private struct EchoRequest: Request {
    let payload: EchoBody
    var endpoint: any EndpointProtocol { ForecastEndpoint() }
    var method: HTTPMethod { .POST }
    var body: (any Encodable & Sendable)? { payload }
}

private struct PlainRequest: Request {
    var endpoint: any EndpointProtocol { ForecastEndpoint() }
}

// MARK: - Endpoint & Request

@Suite("URL ve istek kurulumu")
struct RequestBuildingTests {

    @Test("Query parametreleri sıralı ve https ile kurulur")
    func buildsSortedURL() throws {
        let url = try #require(ForecastEndpoint().url)
        #expect(url.absoluteString == "https://api.open-meteo.com/v1/forecast?latitude=40.99&longitude=29.03")
    }

    @Test("GET varsayılandır ve gövde taşımaz")
    func defaultsToGet() throws {
        let request = try PlainRequest().buildURLRequest()
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
    }

    @Test("POST gövdesi JSON olarak kodlanır ve Content-Type eklenir")
    func encodesBody() throws {
        let payload = EchoBody(todo: "Masa 4", completed: false)
        let request = try EchoRequest(payload: payload).buildURLRequest()

        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let decoded = try JSONDecoder().decode(EchoBody.self, from: try #require(request.httpBody))
        #expect(decoded == payload)
    }
}

// MARK: - Client

/// Ağa çıkmadan sabit cevap döndüren `URLProtocol`. Testler bu yüzden seri çalışır.
private final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var response: (status: Int, body: Data) = (200, Data())

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let (status, body) = Self.response
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() { }
}

@Suite("Client", .serialized)
struct ClientTests {

    private let client: Client = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return Client(session: URLSession(configuration: configuration))
    }()

    @Test("2xx cevap modele çevrilir")
    func decodesSuccess() async throws {
        StubURLProtocol.response = (200, Data(#"{"todo":"Masa 4","completed":true}"#.utf8))
        let body: EchoBody = try await client.send(request: PlainRequest())
        #expect(body == EchoBody(todo: "Masa 4", completed: true))
    }

    @Test("2xx dışı durum kodu statusCode hatası olur")
    func mapsStatusCode() async {
        StubURLProtocol.response = (503, Data())
        await #expect(throws: NetworkError.statusCode(503)) {
            let _: EchoBody = try await client.send(request: PlainRequest())
        }
    }

    @Test("Sunucunun bildirdiği neden hatada taşınır (veritabanı ve kimlik biçimi)")
    func mapsRejection() async {
        StubURLProtocol.response = (400, Data(#"{"code":"P0001","details":"2","hint":null,"message":"venue_in_use"}"#.utf8))
        await #expect(throws: NetworkError.rejected(ServerRejection(statusCode: 400, reason: "venue_in_use", detail: "2"))) {
            let _: EchoBody = try await client.send(request: PlainRequest())
        }
        StubURLProtocol.response = (400, Data(#"{"code":400,"error_code":"invalid_credentials","msg":"Invalid"}"#.utf8))
        await #expect(throws: NetworkError.rejected(ServerRejection(statusCode: 400, reason: "invalid_credentials"))) {
            let _: EchoBody = try await client.send(request: PlainRequest())
        }
    }

    @Test("Uyumsuz JSON decodingError olur")
    func mapsDecodingError() async {
        StubURLProtocol.response = (200, Data(#"{"unexpected":1}"#.utf8))
        await #expect(throws: NetworkError.decodingError) {
            let _: EchoBody = try await client.send(request: PlainRequest())
        }
    }
}
