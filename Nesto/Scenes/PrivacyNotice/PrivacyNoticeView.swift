//
//  PrivacyNoticeView.swift
//  Nesto
//

import SwiftUI

/// KVKK aydınlatma metni. Kayıttan açıldıysa altta "Okudum, anladım" düğmesi bulunur.
struct PrivacyNoticeView<ViewModel: PrivacyNoticeViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.four) {
                VStack(alignment: .leading, spacing: Spacing.two) {
                    Text(viewModel.title)
                        .nestoFont(.title)
                        .foregroundStyle(NestoColor.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(viewModel.summary)
                        .nestoFont(.body)
                        .foregroundStyle(NestoColor.textSecondary)
                }

                ForEach(viewModel.sections) { section in
                    VStack(alignment: .leading, spacing: Spacing.two) {
                        Text(section.title)
                            .nestoFont(.name)
                            .foregroundStyle(NestoColor.text)
                            .accessibilityAddTraits(.isHeader)
                        Text(section.body)
                            .nestoFont(.body)
                            .foregroundStyle(NestoColor.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                VStack(alignment: .leading, spacing: Spacing.one) {
                    if let accepted = viewModel.acceptedText {
                        Label(accepted, systemImage: "checkmark.seal")
                    }
                    Text(viewModel.versionText)
                }
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
            }
            .frame(maxWidth: Metrics.maxContentWidth, alignment: .leading)
            .padding(Spacing.three)
            .frame(maxWidth: .infinity)
        }
        .background(NestoColor.background)
        .nestoBottomBar(isVisible: viewModel.asksForAcknowledgement) {
            NestoButton(title: "Okudum, anladım", fillsWidth: true, action: viewModel.didTapAcknowledge)
        }
    }
}
