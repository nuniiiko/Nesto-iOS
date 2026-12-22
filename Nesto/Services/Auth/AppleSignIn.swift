//
//  AppleSignIn.swift
//  Nesto
//

import AuthenticationServices
import Foundation

/// "Apple ile giriş" isteğini hazırlar ve sonucunu uygulamanın kendi tipine çevirir.
///
/// Giriş ve kayıt ekranları aynı düğmeyi kullanır; bu yardımcı ikisinde de tekrar yazılmasın diye ayrıdır.
nonisolated enum AppleSignIn {

    /// Ad ve e-posta istenir. Apple bunları yalnızca ilk girişte verir.
    static func configure(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
    }

    /// Kullanıcı vazgeçtiyse `nil` döner; bu bir hata değildir.
    static func credential(from result: Result<ASAuthorization, Error>) throws -> AppleCredential? {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                throw AuthError.appleSignInFailed
            }
            return AppleCredential(
                userId: credential.user,
                email: credential.email,
                givenName: credential.fullName?.givenName,
                familyName: credential.fullName?.familyName
            )
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code == .canceled {
                return nil
            }
            throw AuthError.appleSignInFailed
        }
    }
}
