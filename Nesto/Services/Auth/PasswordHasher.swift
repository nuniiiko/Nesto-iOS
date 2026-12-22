//
//  PasswordHasher.swift
//  Nesto
//

import CommonCrypto
import Foundation
import Security

// MARK: - PasswordHash

/// Şifrenin saklanan hali: rastgele tuz ve PBKDF2 özeti. Şifrenin kendisi hiçbir yerde tutulmaz.
nonisolated struct PasswordHash: Codable, Equatable, Sendable {
    let salt: Data
    let hash: Data
    let iterations: Int
}

// MARK: - PasswordHasher

/// PBKDF2-HMAC-SHA256 ile şifre özeti üretir ve doğrular.
///
/// Yavaş olması bilerek seçilmiştir: çalınan bir özetten şifreyi tahmin etmek her deneme
/// için yüz binlerce tur hesap gerektirir. Hesaplama ana iş parçacığını kilitlemesin diye
/// `nonisolated` tutulur ve çağıranlar arka planda çalıştırır.
nonisolated struct PasswordHasher: Sendable {

    // MARK: - Properties

    /// OWASP'ın PBKDF2-HMAC-SHA256 için önerdiği tur sayısı. Testler daha düşük değer verir.
    static let recommendedIterations = 600_000

    let iterations: Int
    private let saltLength = 16
    private let keyLength = 32

    // MARK: - Init

    init(iterations: Int = PasswordHasher.recommendedIterations) {
        self.iterations = iterations
    }

    // MARK: - Hashing

    func makeHash(for password: String) throws -> PasswordHash {
        var salt = Data(count: saltLength)
        let status = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, saltLength, $0.baseAddress!) }
        guard status == errSecSuccess else { throw AuthError.storageFailed }
        return PasswordHash(salt: salt, hash: try derive(password, salt: salt, iterations: iterations), iterations: iterations)
    }

    /// Saklanan özetin tur sayısıyla yeniden hesaplar; karşılaştırma sabit sürede yapılır.
    func verify(_ password: String, against stored: PasswordHash) -> Bool {
        guard let candidate = try? derive(password, salt: stored.salt, iterations: stored.iterations),
              candidate.count == stored.hash.count else { return false }
        return zip(candidate, stored.hash).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
    }

    // MARK: - PBKDF2

    private func derive(_ password: String, salt: Data, iterations: Int) throws -> Data {
        let passwordData = Data(password.utf8)
        var derived = Data(count: keyLength)
        let status = derived.withUnsafeMutableBytes { derivedBytes in
            salt.withUnsafeBytes { saltBytes in
                passwordData.withUnsafeBytes { passwordBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.baseAddress?.assumingMemoryBound(to: Int8.self), passwordData.count,
                        saltBytes.baseAddress?.assumingMemoryBound(to: UInt8.self), salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(iterations),
                        derivedBytes.baseAddress?.assumingMemoryBound(to: UInt8.self), keyLength
                    )
                }
            }
        }
        guard status == kCCSuccess else { throw AuthError.storageFailed }
        return derived
    }
}
