//
//  ProfileView.swift
//  Nesto
//

import SwiftUI

/// Kimlik, masa tercihleri, çalışma özeti, bildirim izni ve hesap işlemleri.
struct ProfileView<ViewModel: ProfileViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel
    @State private var isEditingName = false
    @State private var draftFirstName = ""
    @State private var draftLastName = ""
    @State private var isConfirmingDeletion = false

    // MARK: - Body

    var body: some View {
        Group {
            switch viewModel.profile {
            case .loading:
                LoadingBlocksView(heights: [96, 120, 140])
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .failed(let message):
                ErrorStateView(message: message, retry: viewModel.retry)
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(let profile):
                content(profile)
            }
        }
        .background(NestoColor.background)
        .sheet(isPresented: $isEditingName) {
            NameEditorView(firstName: $draftFirstName, lastName: $draftLastName) {
                viewModel.saveName(firstName: draftFirstName, lastName: draftLastName)
                isEditingName = false
            }
            .presentationDetents([.height(340)])
        }
        .alert(
            "Kaydedilemedi",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("Tamam", role: .cancel) { } },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    // MARK: - Content

    private func content(_ profile: Profile) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.five) {
                identity(profile)
                // Masa tercihi, çalışma özeti ve hatırlatma yalnızca masa ayırtan hesaplar içindir.
                if profile.account.role == .user {
                    preferences(profile)
                    if let summary = viewModel.summary {
                        StudySummaryView(summary: summary)
                    }
                    remindersRow
                }
                account(profile)
                SampleDataNotice(
                    text: "Profil ve rezervasyonlar yalnızca bu telefonda saklanır.",
                    isVisible: viewModel.usesSampleData
                )
            }
            .padding(Spacing.three)
        }
    }

    // MARK: - Sections

    private func identity(_ profile: Profile) -> some View {
        HStack(spacing: Spacing.three) {
            Text(initials(of: profile.fullName))
                .nestoFont(.title)
                .foregroundStyle(NestoColor.onLamp)
                .frame(width: 72, height: 72)
                .background(NestoColor.litDesk, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.half) {
                Text(profile.fullName)
                    .nestoFont(.heading)
                    .foregroundStyle(NestoColor.text)
                if !profile.email.isEmpty {
                    Text(profile.email)
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                }
            }
            Spacer()
            Button("Düzenle") {
                draftFirstName = profile.account.firstName
                draftLastName = profile.account.lastName
                isEditingName = true
            }
            .nestoFont(.smallStrong)
            .accessibilityLabel("Adını düzenle")
        }
    }

    private func preferences(_ profile: Profile) -> some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(
                title: "Masanda ne olsun?",
                subtitle: "Masa listelerinde bu özelliklerin hepsine sahip masalar en üstte gösterilir."
            )
            FlowLayout {
                ForEach(TableFeature.allCases) { feature in
                    ChipView(feature: feature, isSelected: profile.preferredFeatures.contains(feature)) {
                        viewModel.togglePreference(feature)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var remindersRow: some View {
        if let reminders = viewModel.reminders {
            VStack(alignment: .leading, spacing: Spacing.snug) {
                SectionHeader(title: "Hatırlatmalar")
                HStack(spacing: Spacing.snug) {
                    Image(systemName: reminders == .allowed ? "bell.badge.fill" : "bell.slash")
                        .font(.system(size: 22))
                        .foregroundStyle(NestoColor.primary)
                        .frame(width: 32)
                    Text(reminderText(reminders))
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                    Spacer(minLength: 0)
                    if reminders != .allowed {
                        NestoButton(title: reminders == .denied ? "Ayarlar" : "Aç", variant: .secondary, action: viewModel.didTapReminders)
                    }
                }
                .padding(Spacing.three)
                .nestoGlass(in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
            }
        }
    }

    private func account(_ profile: Profile) -> some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(title: "Hesap")
            VStack(spacing: 0) {
                accountRow(symbol: "person.badge.key", title: "Hesap türü", value: profile.account.role.title)
                Divider().overlay(NestoColor.line)
                accountRow(
                    symbol: profile.account.provider == .apple ? "apple.logo" : "envelope",
                    title: "Giriş yöntemi",
                    value: profile.account.provider.title
                )
                Divider().overlay(NestoColor.line)
                Button(action: viewModel.didTapPrivacyNotice) {
                    accountRow(
                        symbol: "doc.text",
                        title: "KVKK Aydınlatma Metni",
                        value: "Onay: \(profile.account.privacyNoticeAcceptedAt.formatted(date: .abbreviated, time: .omitted))",
                        showsChevron: true
                    )
                }
                .buttonStyle(.pressable)
            }
            .background(NestoColor.surface, in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))

            NestoGlassGroup {
                HStack(spacing: Spacing.snug) {
                    NestoButton(title: "Çıkış yap", variant: .secondary, fillsWidth: true, action: viewModel.didTapSignOut)
                    // Yönetici hesabı her açılışta kodda tanımlı hâliyle hazırlanır; silmek bir işe yaramaz.
                    if profile.account.role != .admin {
                        NestoButton(title: "Hesabı sil", variant: .danger, fillsWidth: true) {
                            isConfirmingDeletion = true
                        }
                        // iPad'de ve iOS 26'da onay penceresi bu düğmeden açılır.
                        .confirmationDialog(
                            "Hesabın silinsin mi?",
                            isPresented: $isConfirmingDeletion,
                            titleVisibility: .visible
                        ) {
                            Button("Hesabı kalıcı olarak sil", role: .destructive, action: viewModel.didConfirmDeleteAccount)
                            Button("Vazgeç", role: .cancel) { }
                        } message: {
                            Text("Hesabın, rezervasyonların ve tercihlerin bu telefondan silinir. Bu işlem geri alınamaz.")
                        }
                    }
                }
            }
        }
    }

    private func accountRow(symbol: String, title: String, value: String, showsChevron: Bool = false) -> some View {
        HStack(spacing: Spacing.snug) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(NestoColor.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: Spacing.half) {
                Text(title)
                    .nestoFont(.bodyStrong)
                    .foregroundStyle(NestoColor.text)
                Text(value)
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.textSecondary)
            }
            Spacer(minLength: 0)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(NestoColor.textSecondary)
            }
        }
        .padding(Spacing.three)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    // MARK: - Helpers

    private func reminderText(_ authorization: ReminderAuthorization) -> String {
        switch authorization {
        case .allowed: return "Rezervasyondan 30 dakika önce ve girişi unutursan hatırlatılır."
        case .notDetermined: return "Rezervasyonunu kaçırmaman için hatırlatma gönderelim mi?"
        case .denied: return "Bildirimler kapalı. Ayarlar'dan açabilirsin."
        }
    }

    private func initials(of name: String) -> String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased(with: Locale(identifier: "tr_TR"))
    }
}

// MARK: - StudySummaryView

/// Tamamlanan oturumlardan çıkarılan çalışma özeti.
private struct StudySummaryView: View {

    let summary: StudySummary

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(title: "Çalışma özetin", subtitle: summary.favoriteVenueName.map { "En sık gittiğin yer: \($0)" })
            HStack(alignment: .top, spacing: Spacing.two) {
                metric(value: "\(summary.completedSessions)", title: "oturum")
                metric(value: TimeText.duration(summary.studiedMinutes), title: "masa başında")
                metric(value: summary.attendanceRate.map { "%\($0)" } ?? "–", title: "katılım")
            }
            // Kutular en uzun olanın yüksekliğini alır.
            .fixedSize(horizontal: false, vertical: true)
            if summary.earlyLeaveFees > 0 {
                Text("Erken bitirme cezaların: \(TimeText.price(summary.earlyLeaveFees))")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.textSecondary)
            }
        }
    }

    private func metric(value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.half) {
            Text(value)
                .nestoFont(.heading)
                .foregroundStyle(NestoColor.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Spacing.snug)
        .background(NestoColor.surface, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - NameEditorView

/// Ad ve soyad düzenleme sayfası. Kayıt ekranındaki kurallar burada da geçerlidir.
private struct NameEditorView: View {

    @Binding var firstName: String
    @Binding var lastName: String
    let save: () -> Void
    @FocusState private var isFirstNameFocused: Bool

    private var firstNameError: String? {
        firstName.isEmpty ? nil : CredentialValidator.nameError(firstName, field: "Ad")
    }

    private var lastNameError: String? {
        lastName.isEmpty ? nil : CredentialValidator.nameError(lastName, field: "Soyad")
    }

    private var canSave: Bool {
        CredentialValidator.nameError(firstName, field: "Ad") == nil
            && CredentialValidator.nameError(lastName, field: "Soyad") == nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.three) {
            Text("Adın")
                .nestoFont(.heading)
            AuthTextField(title: "Ad", text: $firstName, kind: .givenName, error: firstNameError)
                .focused($isFirstNameFocused)
            AuthTextField(title: "Soyad", text: $lastName, kind: .familyName, error: lastNameError)
                .submitLabel(.done)
                .onSubmit { if canSave { save() } }
            NestoButton(title: "Kaydet", fillsWidth: true, action: save)
                .disabled(!canSave)
        }
        .padding(Spacing.three)
        .onAppear { isFirstNameFocused = true }
    }
}
