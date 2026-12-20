//
//  HTTPMethod.swift
//  NestoNetwork
//

import Foundation

/// Desteklenen HTTP metotları.
///
/// `String` ham değeri `URLRequest.httpMethod` alanına doğrudan verilir.
public enum HTTPMethod: String, Sendable {
    case GET
    case POST
    case PUT
    case PATCH
    case DELETE
}
