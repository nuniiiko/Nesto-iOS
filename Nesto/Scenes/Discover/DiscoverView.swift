//
//  DiscoverView.swift
//  Nesto
//

import SwiftUI

/// Mekânları tür ve masa özelliğine göre filtreleyip listeleyen ekran.
struct DiscoverView<ViewModel: DiscoverViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.five) {
                filters
                content
            }
            .padding(.horizontal, Spacing.three)
            .padding(.bottom, Spacing.five)
            .frame(maxWidth: Metrics.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(NestoColor.background)
        .animation(.easeInOut(duration: 0.2), value: viewModel.filter)
    }

    // MARK: - Filters

    private var filters: some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            ChipRow {
                ForEach(VenueType.allCases) { type in
                    ChipView(title: type.title, isSelected: viewModel.filter.type == type) {
                        viewModel.toggleType(type)
                    }
                }
            }
            ChipRow {
                ForEach(TableFeature.allCases) { feature in
                    ChipView(feature: feature, isSelected: viewModel.filter.features.contains(feature)) {
                        viewModel.toggleFeature(feature)
                    }
                }
            }
            if viewModel.state.value != nil, !viewModel.results.isEmpty {
                Text("\(viewModel.results.count) mekân")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.textSecondary)
            }
        }
        .padding(.top, Spacing.two)
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingBlocksView(heights: [340, 56, 260])
        case .failed(let message):
            ErrorStateView(message: message, retry: viewModel.retry)
        case .loaded:
            if viewModel.results.isEmpty {
                MessageStateView(
                    title: "Uygun mekân bulunamadı",
                    message: viewModel.filter.features.isEmpty
                        ? "Başka bir mekân adı ya da semt dene."
                        : "Seçtiğin özelliklerin hepsi aynı masada aranıyor. Birini kaldırmayı dene.",
                    actionTitle: "Filtreleri temizle",
                    action: viewModel.clearFilters
                )
            } else {
                ForEach(Array(viewModel.results.enumerated()), id: \.element.id) { index, summary in
                    VenueCardView(
                        summary: summary,
                        layout: index.isMultiple(of: 2) ? .wide : .offset,
                        features: viewModel.filter.features
                    ) {
                        viewModel.didSelectVenue(summary)
                    }
                }
            }
        }
    }
}
