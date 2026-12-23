//
//  LoginViewModel.swift
//  Nesto
//

import AuthenticationServices
import Combine
import Foundation

// MARK: - LoginViewModelInterface

protocol LoginViewModelInterface: BaseViewModelProtocol {
    var email: String { get set }
    var password: String { get set }
    /// Kullanıcı, işletme ya da yönetici girişi.
    var portal: LoginPortal { get set }
    var isSubmitting: Bool { get }
    var errorMessage: String? { get }
    /// İki alan da doluysa giriş yapılabilir; masanın lambası da bu anda yanar.
    var canSubmit: Bool { get }

    func didTapSignIn()
    func didTapSignUp()
    func didTapPrivacyNotice()
    func didCompleteAppleSignIn(_ result: Result<ASAuthorization, Error>)
}

// MARK: - LoginViewModel

final class LoginViewModel: AuthFormViewModel<LoginRouter>, LoginViewModelInterface {

    // MARK: - Published Properties

    /// Kullanıcı yazmaya başlayınca önceki hata kaybolur.
    @Published var email = "" { didSet { errorMessage = nil } }
    @Published var password = "" { didSet { errorMessage = nil } }
    @Published var portal: LoginPortal = .user { didSet { errorMessage = nil } }

    // MARK: - Computed Properties

    var canSubmit: Bool {
        !CredentialValidator.normalizedEmail(email).isEmpty && !password.isEmpty
    }

    // MARK: - Actions

    func didTapSignIn() {
        guard canSubmit else { return }
        let email = email
        let password = password
        let portal = portal
        submit { try await $0.signIn(email: email, password: password, portal: portal) }
    }

    func didTapSignUp() {
        errorMessage = nil
        router.showSignUp()
    }
}
