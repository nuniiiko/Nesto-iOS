//
//  SignUpView.swift
//  Nesto
//

import AuthenticationServices
import SwiftUI

/// Kayıt ekranı: ad, soyad, e-posta, şifre ve KVKK aydınlatma metni onayı.
///
/// Şifre kuralları yazarken tek tek işaretlenir. Apple ile kayıtta ad ve e-posta Apple'dan gelir.
struct SignUpView<ViewModel: SignUpViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel
    @FocusState private var focusedField: SignUpField?

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.four) {
                appleSection
                AuthDivider()
                manualSection
                signInLink
            }
            .frame(maxWidth: Metrics.maxContentWidth, alignment: .leading)
            .padding(Spacing.three)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(NestoColor.background)
        .animation(.easeOut(duration: 0.2), value: viewModel.errorMessage)
        .onChange(of: focusedField) { previous, _ in
            if let previous {
                viewModel.didLeave(previous)
            }
        }
    }

    // MARK: - Sections

    private var appleSection: some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(title: "Hızlıca başla", subtitle: "Apple hesabınla şifre oluşturmadan kayıt ol.")
            AppleSignInButtonView(kind: .signUp, onCompletion: viewModel.didCompleteAppleSignIn)
                .disabled(viewModel.isSubmitting)
            PrivacyNoticeFootnote(prefix: "Apple ile devam ederek", action: viewModel.didTapPrivacyNotice)
        }
    }

    private var manualSection: some View {
        VStack(alignment: .leading, spacing: Spacing.three) {
            SectionHeader(title: "E-posta ile kayıt ol")

            HStack(alignment: .top, spacing: Spacing.snug) {
                field("Ad", text: $viewModel.form.firstName, kind: .givenName, field: .firstName, next: .lastName)
                field("Soyad", text: $viewModel.form.lastName, kind: .familyName, field: .lastName, next: .email)
            }
            field("E-posta", text: $viewModel.form.email, kind: .email, field: .email, next: .password, prompt: "ad@ornek.com")

            VStack(alignment: .leading, spacing: Spacing.snug) {
                field("Şifre", text: $viewModel.form.password, kind: .newPassword, field: .password, next: .passwordConfirmation)
                PasswordRulesView(password: viewModel.form.password)
            }
            field("Şifre tekrar", text: $viewModel.form.passwordConfirmation, kind: .newPassword, field: .passwordConfirmation, next: nil)

            privacyConsent

            if let message = viewModel.errorMessage {
                FormErrorBanner(message: message)
            }

            NestoButton(title: "Hesap oluştur", isLoading: viewModel.isSubmitting, fillsWidth: true) {
                focusedField = nil
                viewModel.didTapCreateAccount()
            }
        }
    }

    /// KVKK: kullanıcı metne ulaşabilmeli ve okuduğunu kendisi işaretlemeli. Kutu önceden işaretli gelmez.
    private var privacyConsent: some View {
        VStack(alignment: .leading, spacing: Spacing.one) {
            HStack(alignment: .top, spacing: Spacing.snug) {
                Button {
                    viewModel.form.acceptsPrivacyNotice.toggle()
                } label: {
                    Image(systemName: viewModel.form.acceptsPrivacyNotice ? "checkmark.square.fill" : "square")
                        .font(.system(size: 24))
                        .foregroundStyle(viewModel.form.acceptsPrivacyNotice ? NestoColor.primary : NestoColor.textSecondary)
                        .frame(width: Metrics.minTouchSize, height: Metrics.minTouchSize)
                }
                .accessibilityLabel("Aydınlatma metnini okudum ve anladım")
                .accessibilityAddTraits(viewModel.form.acceptsPrivacyNotice ? .isSelected : [])

                VStack(alignment: .leading, spacing: Spacing.one) {
                    Text("Kişisel verilerimin işlenmesine ilişkin aydınlatma metnini okudum ve anladım.")
                        .nestoFont(.body)
                        .foregroundStyle(NestoColor.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("KVKK Aydınlatma Metni'ni oku", action: viewModel.didTapPrivacyNotice)
                        .nestoFont(.smallStrong)
                }
                .padding(.vertical, Spacing.snug)
            }
            .padding(.trailing, Spacing.snug)
            .background(NestoColor.surface, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .stroke(viewModel.error(for: .privacyNotice) == nil ? NestoColor.line : NestoColor.danger, lineWidth: 1)
            )

            if let error = viewModel.error(for: .privacyNotice) {
                Label(error, systemImage: "exclamationmark.circle")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.danger)
            }
        }
    }

    private var signInLink: some View {
        HStack(spacing: Spacing.one) {
            Text("Zaten hesabın var mı?")
                .foregroundStyle(NestoColor.textSecondary)
            Button("Giriş yap", action: viewModel.didTapSignIn)
                .fontWeight(.semibold)
        }
        .nestoFont(.body)
        .frame(maxWidth: .infinity)
        .frame(minHeight: Metrics.minTouchSize)
    }

    // MARK: - Helpers

    private func field(
        _ title: String,
        text: Binding<String>,
        kind: AuthTextField.Kind,
        field: SignUpField,
        next: SignUpField?,
        prompt: String = ""
    ) -> some View {
        AuthTextField(title: title, text: text, kind: kind, prompt: prompt, error: viewModel.error(for: field))
            .focused($focusedField, equals: field)
            .submitLabel(next == nil ? .done : .next)
            .onSubmit { focusedField = next }
    }
}
