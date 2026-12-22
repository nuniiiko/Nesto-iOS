//
//  SignUpViewModel.swift
//  Nesto
//

import AuthenticationServices
import Combine
import Foundation

// MARK: - SignUpViewModelInterface

protocol SignUpViewModelInterface: BaseViewModelProtocol {
    var form: SignUpForm { get set }
    var isSubmitting: Bool { get }
    var errorMessage: String? { get }

    /// Kullanıcı bir alandan çıkmadan ya da formu göndermeden o alanın hatası gösterilmez.
    func error(for field: SignUpField) -> String?
    func didLeave(_ field: SignUpField)
    func didTapCreateAccount()
    func didTapSignIn()
    func didTapPrivacyNotice()
    func didCompleteAppleSignIn(_ result: Result<ASAuthorization, Error>)
}

// MARK: - SignUpViewModel

final class SignUpViewModel: AuthFormViewModel<SignUpRouter>, SignUpViewModelInterface {

    // MARK: - Published Properties

    /// Kullanıcı formu düzeltmeye başlayınca formun genel hatası kaybolur; alan hataları kalır.
    @Published var form = SignUpForm() { didSet { errorMessage = nil } }
    @Published private var touchedFields: Set<SignUpField> = []
    @Published private var hasAttemptedSubmit = false

    // MARK: - Validation

    func error(for field: SignUpField) -> String? {
        guard hasAttemptedSubmit || touchedFields.contains(field) else { return nil }
        return form.errors[field]
    }

    func didLeave(_ field: SignUpField) {
        // Boş bırakılıp geçilen alan hemen kırmızıya dönmesin; yazılmışsa denetlenir.
        let isEmpty: Bool
        switch field {
        case .firstName: isEmpty = form.firstName.isEmpty
        case .lastName: isEmpty = form.lastName.isEmpty
        case .email: isEmpty = form.email.isEmpty
        case .password: isEmpty = form.password.isEmpty
        case .passwordConfirmation: isEmpty = form.passwordConfirmation.isEmpty
        case .privacyNotice: isEmpty = false
        }
        if !isEmpty {
            touchedFields.insert(field)
        }
    }

    // MARK: - Actions

    func didTapCreateAccount() {
        hasAttemptedSubmit = true
        guard form.isValid else {
            errorMessage = AuthError.invalidForm.errorDescription
            return
        }
        let form = form
        submit { try await $0.signUp(form) }
    }

    func didTapSignIn() {
        router.showSignIn()
    }

    /// Kayıt ekranından açılan metnin altında "Okudum, anladım" düğmesi bulunur.
    override func didTapPrivacyNotice() {
        router.presentPrivacyNotice { [weak self] in
            guard let self else { return }
            self.form.acceptsPrivacyNotice = true
        }
    }
}
