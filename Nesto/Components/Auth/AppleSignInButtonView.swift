//
//  AppleSignInButtonView.swift
//  Nesto
//

import AuthenticationServices
import SwiftUI

/// Apple'ın kendi "Apple ile giriş" düğmesi.
///
/// Apple'ın tasarım kuralları bu düğmenin özel olarak çizilmesine izin vermez; renk
/// açık modda siyah, koyu modda beyazdır.
struct AppleSignInButtonView: View {

    let kind: SignInWithAppleButton.Label
    let onCompletion: (Result<ASAuthorization, Error>) -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        SignInWithAppleButton(kind, onRequest: AppleSignIn.configure, onCompletion: onCompletion)
            .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
            .frame(height: Metrics.minTouchSize + Spacing.one + Spacing.one)
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            // Renk şeması değişince düğme yeniden çizilsin.
            .id(colorScheme)
    }
}

// MARK: - AuthDivider

/// İki giriş yolu arasındaki "ya da" ayracı.
struct AuthDivider: View {

    var body: some View {
        HStack(spacing: Spacing.snug) {
            line
            Text("ya da")
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
            line
        }
        .accessibilityHidden(true)
    }

    private var line: some View {
        Rectangle()
            .fill(NestoColor.line)
            .frame(height: 1)
    }
}

// MARK: - PrivacyNoticeFootnote

/// "Aydınlatma Metni" bağlantısı içeren kısa bilgilendirme cümlesi.
struct PrivacyNoticeFootnote: View {

    let prefix: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Aydınlatma metnini açar")
    }

    private var text: AttributedString {
        var link = AttributedString("KVKK Aydınlatma Metni")
        link.foregroundColor = NestoColor.primary
        link.underlineStyle = .single
        return AttributedString(prefix + " ") + link + AttributedString("'ni okuduğunu kabul edersin.")
    }
}

// MARK: - FormErrorBanner

/// Formun tamamına ait hata (ör. "E-posta ya da şifre hatalı").
struct FormErrorBanner: View {

    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .nestoFont(.small)
            .foregroundStyle(NestoColor.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.snug)
            .background(NestoColor.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .accessibilityAddTraits(.isStaticText)
    }
}
