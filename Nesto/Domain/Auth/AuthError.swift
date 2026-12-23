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
    /// Şifre doğru ama hesap başka bir girişe ait (ör. işletme hesabı kullanıcı girişinden denendi).
    case wrongPortal(LoginPortal)
    case appleSignInFailed
    case notSignedIn
    case storageFailed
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
            return "Bu hesap Apple ile oluşturulmuş. Kullanıcı bölümündeki \"Apple ile giriş yap\" düğmesini kullan."
        case .wrongPortal(let portal):
            return "Bu hesap \(portal.title) girişinden açılır. Yukarıdan \"\(portal.title)\" seçip tekrar dene."
        case .appleSignInFailed:
            return "Apple ile giriş tamamlanamadı. Cihazda Apple hesabınla oturum açık olduğundan emin ol ya da e-posta ile devam et."
        case .notSignedIn:
            return "Oturumun kapanmış. Yeniden giriş yap."
        case .storageFailed:
            return "Bilgiler cihaza kaydedilemedi. Yeniden dene."
        }
    }
}
