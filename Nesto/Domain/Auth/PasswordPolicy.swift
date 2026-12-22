//
//  PasswordPolicy.swift
//  Nesto
//

import Foundation

// MARK: - PasswordRule

/// Şifre kuralları. Kayıt ekranı her kuralı ayrı ayrı, yazarken işaretler.
nonisolated enum PasswordRule: CaseIterable, Hashable {
    case minimumLength
    case uppercase
    case lowercase
    case digit
    case symbol
    case noWhitespace

    static let requiredLength = 8

    var title: String {
        switch self {
        case .minimumLength: return "En az \(Self.requiredLength) karakter"
        case .uppercase: return "En az bir büyük harf"
        case .lowercase: return "En az bir küçük harf"
        case .digit: return "En az bir rakam"
        case .symbol: return "En az bir özel karakter (!, ?, * gibi)"
        case .noWhitespace: return "Boşluk içermemeli"
        }
    }

    func isSatisfied(by password: String) -> Bool {
        switch self {
        case .minimumLength: return password.count >= Self.requiredLength
        // Türkçe harfler de (Ç, ğ, İ…) harf sayılır.
        case .uppercase: return password.contains { $0.isUppercase }
        case .lowercase: return password.contains { $0.isLowercase }
        case .digit: return password.contains { $0.isNumber }
        case .symbol: return password.contains { !$0.isLetter && !$0.isNumber && !$0.isWhitespace }
        case .noWhitespace: return !password.isEmpty && !password.contains { $0.isWhitespace }
        }
    }
}

// MARK: - PasswordPolicy

nonisolated enum PasswordPolicy {

    /// Karşılanmayan kurallar; boşsa şifre geçerlidir.
    static func unmetRules(for password: String) -> [PasswordRule] {
        PasswordRule.allCases.filter { !$0.isSatisfied(by: password) }
    }

    static func isValid(_ password: String) -> Bool {
        unmetRules(for: password).isEmpty
    }
}
