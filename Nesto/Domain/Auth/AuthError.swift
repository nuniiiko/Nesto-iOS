//
//  AuthError.swift
//  Nesto
//

import Foundation

/// Kimlik işlemlerinin kullanıcıya gösterilecek hataları.
nonisolated enum AuthError: Error, Equatable {
    case invalidForm
    case emailInUse
    /// E-posta ya da şifre yanlış. Hangisinin yanlış olduğu bilerek söylenmez.
    case invalidCredentials
    case tooManyAttempts(seconds: Int)
    /// Bu e-posta Apple ile oluşturulmuş bir hesaba ait.
    case usesAppleSignIn
    case appleSignInFailed
    case notSignedIn
    case storageFailed
    /// Doğru şifreyle ama hesabın rolüne ait olmayan girişten denendi (ör. işletme hesabı kullanıcı girişinden).
    case wrongPortal(AccountRole)
}

extension AuthError: LocalizedError {

    var errorDescription: String? {
        switch self {
        case .invalidForm:
            return "Formdaki eksikleri tamamla."
        case .emailInUse:
            return "Bu e-posta ile zaten bir hesap var. Giriş yapmayı dene."
        case .invalidCredentials:
            return "E-posta ya da şifre hatalı."
        case .tooManyAttempts(let seconds):
            return "Çok fazla hatalı deneme yapıldı. \(seconds) saniye sonra tekrar dene."
        case .usesAppleSignIn:
            return "Bu hesap Apple ile oluşturulmuş. \"Apple ile giriş yap\" düğmesini kullan."
        case .appleSignInFailed:
            return "Apple ile giriş tamamlanamadı. Cihazda Apple hesabınla oturum açık olduğundan emin ol ya da e-posta ile devam et."
        case .notSignedIn:
            return "Oturumun kapanmış. Yeniden giriş yap."
        case .storageFailed:
            return "Bilgiler cihaza kaydedilemedi. Yeniden dene."
        case .wrongPortal(let role):
            return "Bu bir \(role.noun) hesabı. Yukarıdan \"\(role.portalTitle)\" girişini seç."
        }
    }
}
