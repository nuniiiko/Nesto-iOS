//
//  LoginView.swift
//  Nesto
//

import AuthenticationServices
import SwiftUI

/// Giriş ekranı: e-posta ve şifreyle ya da Apple ile.
///
/// Üstteki masa sahnesi ana sayfadakiyle aynıdır; iki alan da dolunca lamba yanar.
struct LoginView<ViewModel: LoginViewModelInterface>: View {

    // MARK: - Focus

    private enum Field: Hashable {
        case email
        case password
    }

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel
    @FocusState private var focusedField: Field?

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                form
                    .frame(maxWidth: Metrics.maxContentWidth)
                    .padding(Spacing.three)
            }
        }
        .ignoresSafeArea(edges: .top)
        .scrollDismissesKeyboard(.interactively)
        .background(NestoColor.background)
        .animation(.easeOut(duration: 0.2), value: viewModel.errorMessage)
    }

    // MARK: - Hero

    private var hero: some View {
        DeskSceneView(isOn: viewModel.canSubmit, delay: 0, aspectRatio: 4 / 3) {
            ZStack(alignment: .topLeading) {
                LinearGradient(
                    stops: [
                        .init(color: NestoColor.room, location: 0),
                        .init(color: NestoColor.room.opacity(0.7), location: 0.35),
                        .init(color: NestoColor.room.opacity(0), location: 0.7)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                VStack(alignment: .leading, spacing: Spacing.one) {
                    Text("Nesto")
                        .nestoFont(.bodyStrong)
                        .foregroundStyle(NestoColor.lamp)
                    Text("Masan seni bekliyor.")
                        .nestoFont(.hero)
                        .foregroundStyle(NestoColor.onRoom)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.top, Spacing.six)
                .padding(.horizontal, Spacing.three)
            }
        }
    }

    // MARK: - Form

    private var form: some View {
        VStack(alignment: .leading, spacing: Spacing.three) {
            portalPicker

            AuthTextField(title: "E-posta", text: $viewModel.email, kind: .email, prompt: "ad@ornek.com")
                .focused($focusedField, equals: .email)
                .submitLabel(.next)
                .onSubmit { focusedField = .password }

            AuthTextField(title: "Şifre", text: $viewModel.password, kind: .password)
                .focused($focusedField, equals: .password)
                .submitLabel(.go)
                .onSubmit(viewModel.didTapSignIn)

            if let message = viewModel.errorMessage {
                FormErrorBanner(message: message)
            }

            NestoButton(title: "Giriş yap", isLoading: viewModel.isSubmitting, fillsWidth: true) {
                focusedField = nil
                viewModel.didTapSignIn()
            }
            .disabled(!viewModel.canSubmit)

            // Kayıt ve Apple ile giriş yalnızca kullanıcılar içindir.
            if viewModel.portal == .user {
                AuthDivider()

                AppleSignInButtonView(kind: .signIn, onCompletion: viewModel.didCompleteAppleSignIn)
                    .disabled(viewModel.isSubmitting)

                PrivacyNoticeFootnote(prefix: "Apple ile devam ederek", action: viewModel.didTapPrivacyNotice)

                HStack(spacing: Spacing.one) {
                    Text("Hesabın yok mu?")
                        .foregroundStyle(NestoColor.textSecondary)
                    Button("Kayıt ol", action: viewModel.didTapSignUp)
                        .fontWeight(.semibold)
                }
                .nestoFont(.body)
                .frame(maxWidth: .infinity)
                .frame(minHeight: Metrics.minTouchSize)
            }
        }
    }

    // MARK: - Portal

    private var portalPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.one) {
            Picker("Giriş türü", selection: $viewModel.portal) {
                ForEach(AccountRole.allCases, id: \.self) { role in
                    Text(role.portalTitle).tag(role)
                }
            }
            .pickerStyle(.segmented)
            if let hint = portalHint {
                Text(hint)
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var portalHint: String? {
        switch viewModel.portal {
        case .user: return nil
        case .owner: return "Yöneticinin firmana atadığı hesapla gir. Hesabın yoksa önce kullanıcı olarak kayıt ol, sonra yöneticiden atama iste."
        case .admin: return "Yalnızca Nesto yöneticisi içindir."
        }
    }
}
