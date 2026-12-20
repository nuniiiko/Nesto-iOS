//
//  ProfileView.swift
//  Nesto
//

import SwiftUI

/// Kimlik, masa tercihleri, çalışma özeti ve bildirim izni.
struct ProfileView<ViewModel: ProfileViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel
    @State private var isEditingName = false
    @State private var draftName = ""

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
            NameEditorView(name: $draftName) {
                viewModel.saveName(draftName)
                isEditingName = false
            }
            .presentationDetents([.height(240)])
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
                preferences(profile)
                if let summary = viewModel.summary {
                    StudySummaryView(summary: summary)
                }
                remindersRow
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
                draftName = profile.fullName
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

/// Ad düzenleme sayfası.
private struct NameEditorView: View {

    @Binding var name: String
    let save: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.three) {
            Text("Adın")
                .nestoFont(.heading)
            TextField("Ad soyad", text: $name)
                .textContentType(.name)
                .submitLabel(.done)
                .focused($isFocused)
                .padding(Spacing.snug)
                .background(NestoColor.sunken, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                .onSubmit(save)
            NestoButton(title: "Kaydet", fillsWidth: true, action: save)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(Spacing.three)
        .onAppear { isFocused = true }
    }
}
