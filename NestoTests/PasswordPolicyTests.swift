//
//  PasswordPolicyTests.swift
//  NestoTests
//

import Foundation
import Testing
@testable import Nesto

@Suite("Şifre kuralları ve kayıt formu")
struct PasswordPolicyTests {

    @Test("Bütün kurallara uyan şifre geçerlidir", arguments: ["Masa2026!", "Şifre12?", "Kütüphane9*"])
    func validPasswords(password: String) {
        #expect(PasswordPolicy.isValid(password))
    }

    @Test("Her eksik kural ayrı ayrı bulunur")
    func unmetRules() {
        #expect(PasswordPolicy.unmetRules(for: "Kısa1!") == [.minimumLength])
        #expect(PasswordPolicy.unmetRules(for: "masa2026!") == [.uppercase])
        #expect(PasswordPolicy.unmetRules(for: "MASA2026!") == [.lowercase])
        #expect(PasswordPolicy.unmetRules(for: "MasaMasa!") == [.digit])
        #expect(PasswordPolicy.unmetRules(for: "Masa20266") == [.symbol])
        #expect(PasswordPolicy.unmetRules(for: "Masa 2026!") == [.noWhitespace])
        #expect(PasswordPolicy.unmetRules(for: "") == PasswordRule.allCases)
    }

    @Test("Boş form her alan için hata verir")
    func emptyForm() {
        #expect(Set(SignUpForm().errors.keys) == Set(SignUpField.allCases))
    }

    @Test("Geçerli form gönderilebilir")
    func validForm() {
        #expect(TestAuth.validForm().isValid)
    }

    @Test("Şifre tekrarı, e-posta biçimi ve KVKK onayı denetlenir")
    func formErrors() {
        var form = TestAuth.validForm()
        form.passwordConfirmation = "Masa2026?"
        form.email = "ayse@ornek"
        form.acceptsPrivacyNotice = false
        #expect(Set(form.errors.keys) == [.passwordConfirmation, .email, .privacyNotice])
    }

    @Test("Ad ve soyad yalnızca harf içerir", arguments: [("Ayşe", true), ("Ali Rıza", true), ("O'Neil", true), ("A", false), ("Ayşe1", false), ("  ", false)])
    func names(name: String, isValid: Bool) {
        #expect((CredentialValidator.nameError(name, field: "Ad") == nil) == isValid)
    }

    @Test("Şifre özeti şifrenin kendisini içermez ve doğrulanabilir")
    func hashing() throws {
        let hasher = PasswordHasher(iterations: 1_000)
        let hash = try hasher.makeHash(for: "Masa2026!")
        #expect(hash.hash != Data("Masa2026!".utf8))
        #expect(hasher.verify("Masa2026!", against: hash))
        #expect(!hasher.verify("masa2026!", against: hash))
        // Aynı şifre her seferinde farklı tuzla farklı özet üretir.
        #expect(try hasher.makeHash(for: "Masa2026!").hash != hash.hash)
    }
}
