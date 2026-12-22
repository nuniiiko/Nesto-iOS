//
//  SignUpValidation.swift
//  Nesto
//

import Foundation

// MARK: - SignUpField

nonisolated enum SignUpField: Hashable, CaseIterable {
    case firstName
    case lastName
    case email
    case password
    case passwordConfirmation
    case privacyNotice
}

// MARK: - SignUpForm

/// Kayıt formundaki bilgiler. Doğrulama kuralları ekrandan bağımsızdır ve test edilir.
nonisolated struct SignUpForm: Hashable {
    var firstName = ""
    var lastName = ""
    var email = ""
    var password = ""
    var passwordConfirmation = ""
    var acceptsPrivacyNotice = false

    /// Alan başına hata metni; boşsa form gönderilebilir.
    var errors: [SignUpField: String] {
        var errors: [SignUpField: String] = [:]
        errors[.firstName] = CredentialValidator.nameError(firstName, field: "Ad")
        errors[.lastName] = CredentialValidator.nameError(lastName, field: "Soyad")
        errors[.email] = CredentialValidator.emailError(email)
        if !PasswordPolicy.isValid(password) {
            errors[.password] = "Şifre aşağıdaki kuralların hepsine uymalı."
        }
        if passwordConfirmation.isEmpty {
            errors[.passwordConfirmation] = "Şifreni tekrar yaz."
        } else if passwordConfirmation != password {
            errors[.passwordConfirmation] = "Şifreler aynı değil."
        }
        if !acceptsPrivacyNotice {
            errors[.privacyNotice] = "Devam etmek için aydınlatma metnini onayla."
        }
        return errors
    }

    var isValid: Bool { errors.isEmpty }
}

// MARK: - CredentialValidator

nonisolated enum CredentialValidator {

    /// "ad@alan.uzanti" biçimi. Gerçek doğrulama ancak e-posta gönderilerek yapılabilir.
    private static let emailPattern = #"^[A-Z0-9a-z._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#

    static func normalizedEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func emailError(_ email: String) -> String? {
        let value = normalizedEmail(email)
        if value.isEmpty { return "E-posta adresini yaz." }
        if value.range(of: emailPattern, options: .regularExpression) == nil || value.contains("..") {
            return "Geçerli bir e-posta adresi yaz (ör. ad@ornek.com)."
        }
        return nil
    }

    /// Ad ve soyad: en az iki harf; harf, boşluk, kesme işareti ve tire dışında karakter yok.
    static func nameError(_ name: String, field: String) -> String? {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty { return "\(field) boş bırakılamaz." }
        if value.filter(\.isLetter).count < 2 { return "\(field) en az iki harf olmalı." }
        let allowed = value.allSatisfy { $0.isLetter || $0 == " " || $0 == "'" || $0 == "-" }
        return allowed ? nil : "\(field) yalnızca harf içermeli."
    }

    /// Fazla boşlukları temizler: "  ayşe   nur " -> "ayşe nur".
    static func cleanedName(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
