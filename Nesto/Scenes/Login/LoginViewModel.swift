//
//  LoginViewModel.swift
//  Nesto
//

import AuthenticationServices
import Combine
import Foundation

// MARK: - LoginViewModelInterface

protocol LoginViewModelInterface: BaseViewModelProtocol {
    /// Giriş türü: kullanıcı, işletme sahibi ya da yönetici. Hesap yalnızca kendi rolünün girişinden girer.
    var portal: AccountRole { get set }
    var email: String { get set }
    var password: String { get set }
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

    @Published var portal: AccountRole = .user { didSet { errorMessage = nil } }
    /// Kullanıcı yazmaya başlayınca önceki hata kaybolur.
    @Published var email = "" { didSet { errorMessage = nil } }
    @Published var password = "" { didSet { errorMessage = nil } }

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
