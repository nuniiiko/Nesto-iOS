//
//  AuthFormViewModel.swift
//  Nesto
//

import AuthenticationServices
import Combine
import Foundation

/// Giriş ve kayıt ekranlarının ortak view model'i.
///
/// Gönderim durumu, hata metni, "Apple ile giriş" ve aydınlatma metnini açma iki ekranda
/// da aynıdır; burada bir kez yazılır. Başarılı girişten sonra ekran bir yere geçmez:
/// oturum değişince `AppRouter` kök ekranı sekmelere çevirir.
class AuthFormViewModel<R: PrivacyNoticeRoutable>: BaseViewModel<R> {

    // MARK: - Published Properties

    @Published private(set) var isSubmitting = false
    @Published var errorMessage: String?

    // MARK: - Actions

    func didTapPrivacyNotice() {
        router.presentPrivacyNotice()
    }

    func didCompleteAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        do {
            guard let credential = try AppleSignIn.credential(from: result) else { return }
            submit { try await $0.signInWithApple(credential) }
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    // MARK: - Submitting

    /// Kimlik işlemini çalıştırır; aynı anda ikinci bir gönderime izin vermez.
    final func submit(_ operation: @escaping @MainActor (AuthServiceProtocol) async throws -> UserAccount) {
        guard !isSubmitting else { return }
        isSubmitting = true
        errorMessage = nil
        let service = dependencies.authService
        Task { [weak self] in
            do {
                _ = try await operation(service)
            } catch {
                self?.errorMessage = Self.message(for: error)
            }
            self?.isSubmitting = false
        }
    }
}
