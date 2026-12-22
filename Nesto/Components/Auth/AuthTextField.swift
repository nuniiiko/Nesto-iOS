//
//  AuthTextField.swift
//  Nesto
//

import SwiftUI

/// Giriş ve kayıt formlarının metin alanı: başlık, alan ve altında hata metni.
///
/// Şifre alanında göz düğmesi şifreyi gösterir ya da gizler.
struct AuthTextField: View {

    // MARK: - Kind

    enum Kind {
        case givenName
        case familyName
        case email
        case password
        case newPassword

        var contentType: UITextContentType {
            switch self {
            case .givenName: return .givenName
            case .familyName: return .familyName
            case .email: return .username
            case .password: return .password
            case .newPassword: return .newPassword
            }
        }

        var isSecure: Bool { self == .password || self == .newPassword }
    }

    // MARK: - Properties

    let title: String
    @Binding var text: String
    let kind: Kind
    var prompt = ""
    var error: String?

    @State private var isRevealed = false

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.one) {
            Text(title)
                .nestoFont(.smallStrong)
                .foregroundStyle(NestoColor.text)

            HStack(spacing: Spacing.two) {
                field
                    .textContentType(kind.contentType)
                    .keyboardType(kind == .email ? .emailAddress : .default)
                    .textInputAutocapitalization(kind == .givenName || kind == .familyName ? .words : .never)
                    .autocorrectionDisabled()
                if kind.isSecure {
                    Button {
                        isRevealed.toggle()
                    } label: {
                        Image(systemName: isRevealed ? "eye.slash" : "eye")
                            .foregroundStyle(NestoColor.textSecondary)
                            .frame(width: Metrics.minTouchSize, height: Metrics.minTouchSize)
                    }
                    .accessibilityLabel(isRevealed ? "Şifreyi gizle" : "Şifreyi göster")
                }
            }
            .padding(.leading, Spacing.snug)
            .padding(.trailing, kind.isSecure ? 0 : Spacing.snug)
            .frame(minHeight: Metrics.minTouchSize + Spacing.one)
            .background(NestoColor.surface, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .stroke(error == nil ? NestoColor.line : NestoColor.danger, lineWidth: 1)
            )

            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.danger)
                    .transition(.opacity)
            }
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Field

    @ViewBuilder
    private var field: some View {
        if kind.isSecure && !isRevealed {
            SecureField(title, text: $text, prompt: Text(prompt))
        } else {
            TextField(title, text: $text, prompt: Text(prompt))
        }
    }
}
