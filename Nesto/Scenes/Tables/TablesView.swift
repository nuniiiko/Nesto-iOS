//
//  TablesView.swift
//  Nesto
//

import SwiftUI

/// Kat planı ve masa listesiyle masa seçimi.
struct TablesView<ViewModel: TablesViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                LoadingBlocksView(heights: [340, 44, 72, 72])
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .failed(let message):
                ErrorStateView(message: message, retry: viewModel.retry)
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(nil):
                MessageStateView(title: "Mekân bulunamadı", message: "Bu mekân kaldırılmış olabilir.")
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(let summary?):
                content(summary)
            }
        }
        .background(NestoColor.background)
    }

    // MARK: - Content

    private func content(_ summary: VenueSummary) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.four) {
                VStack(alignment: .leading, spacing: Spacing.snug) {
                    FloorPlanView(
                        summary: summary,
                        selectedTableId: viewModel.selectedTableId,
                        isDimmed: viewModel.isDimmed,
                        onSelect: viewModel.select
                    )
                    legend(summary)
                }

                VStack(alignment: .leading, spacing: Spacing.snug) {
                    SectionHeader(title: "Masalar", subtitle: "Şimdi dolu olan masayı da başka bir saat için ayırabilirsin.")
                    ChipRow {
                        ForEach(viewModel.availableFeatures) { feature in
                            ChipView(feature: feature, isSelected: viewModel.features.contains(feature)) {
                                viewModel.toggleFeature(feature)
                            }
                        }
                    }
                    if viewModel.matchingTables.isEmpty {
                        MessageStateView(
                            title: "Uygun masa yok",
                            message: "Seçtiğin özelliklerin hepsi birlikte bu mekândaki hiçbir masada yok.",
                            actionTitle: "Filtreleri temizle",
                            action: viewModel.clearFeatures
                        )
                    } else {
                        VStack(spacing: 0) {
                            ForEach(viewModel.matchingTables) { table in
                                TableRowView(
                                    summary: summary,
                                    table: table,
                                    isSelected: table.id == viewModel.selectedTableId,
                                    isPreferred: viewModel.isPreferred(table)
                                ) {
                                    viewModel.select(table)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.three)
            .padding(.vertical, Spacing.three)
            .animation(.easeInOut(duration: 0.2), value: viewModel.features)
        }
        .nestoBottomBar(isVisible: viewModel.selectedTable != nil) {
            if let table = viewModel.selectedTable {
                HStack(spacing: Spacing.three) {
                    VStack(alignment: .leading, spacing: Spacing.half) {
                        Text("Masa \(table.number)")
                            .nestoFont(.name)
                            .foregroundStyle(NestoColor.text)
                        Text("\(table.capacity) kişilik")
                            .nestoFont(.small)
                            .foregroundStyle(NestoColor.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    NestoButton(title: "Saat seç", action: viewModel.didTapChooseTime)
                }
            }
        }
        .animation(.spring(duration: 0.35), value: viewModel.selectedTableId)
    }

    // MARK: - Legend

    private func legend(_ summary: VenueSummary) -> some View {
        HStack(spacing: Spacing.three) {
            legendItem("\(summary.referenceLabel) boş", fill: NestoColor.onRoom, border: NestoColor.busy)
            legendItem("Dolu", fill: NestoColor.room, border: NestoColor.roomLine)
            legendItem("Seçimin", fill: NestoColor.lamp, border: NestoColor.lamp)
        }
        .accessibilityElement(children: .combine)
    }

    private func legendItem(_ title: String, fill: Color, border: Color) -> some View {
        HStack(spacing: Spacing.two) {
            RoundedRectangle(cornerRadius: 3)
                .fill(fill)
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(border, lineWidth: 1.5))
                .frame(width: 16, height: 16)
            Text(title)
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
        }
    }
}
