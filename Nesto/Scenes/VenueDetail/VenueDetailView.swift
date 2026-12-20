//
//  VenueDetailView.swift
//  Nesto
//

import SwiftUI

/// Mekânın tanıtımı: görseller, hava, kat planı, masa özellikleri, saatler ve giriş kodu.
struct VenueDetailView<ViewModel: VenueDetailViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        switch viewModel.state {
        case .loading:
            LoadingBlocksView(heights: [360, 40, 120])
                .padding(Spacing.three)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(NestoColor.background)
        case .failed(let message):
            ErrorStateView(message: message, retry: viewModel.retry)
                .padding(Spacing.three)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(NestoColor.background)
        case .loaded(nil):
            MessageStateView(title: "Mekân bulunamadı", message: "Bu mekân kaldırılmış ya da adı değişmiş olabilir.")
                .padding(Spacing.three)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(NestoColor.background)
        case .loaded(let summary?):
            content(summary)
        }
    }

    // MARK: - Content

    private func content(_ summary: VenueSummary) -> some View {
        let venue = summary.venue
        let count = summary.tableCount()

        return ScrollView {
            VStack(spacing: 0) {
                PhotoGalleryView(photos: venue.photos)

                VStack(alignment: .leading, spacing: Spacing.four) {
                    VStack(alignment: .leading, spacing: Spacing.half) {
                        Text(venue.name)
                            .nestoFont(.hero)
                            .foregroundStyle(NestoColor.text)
                            .accessibilityAddTraits(.isHeader)
                        Text(venue.type.title)
                            .nestoFont(.bodyStrong)
                            .foregroundStyle(NestoColor.wine)
                        Text(venue.address)
                            .nestoFont(.body)
                            .foregroundStyle(NestoColor.textSecondary)
                            .textSelection(.enabled)
                    }
                    Text(venue.summary)
                        .nestoFont(.body)
                        .foregroundStyle(NestoColor.text)

                    WeatherAdviceCard(state: viewModel.weather, placeName: venue.district, retry: viewModel.retryWeather)

                    VStack(alignment: .leading, spacing: Spacing.two) {
                        SectionHeader(title: "Çalışma alanı", subtitle: "Bir masaya dokun, lambasını yak.")
                        FloorPlanView(summary: summary, onSelect: viewModel.didSelectTable)
                    }

                    VStack(alignment: .leading, spacing: Spacing.two) {
                        SectionHeader(title: "Masalarda neler var?")
                        VStack(spacing: 0) {
                            ForEach(viewModel.featureCounts(in: summary), id: \.feature) { item in
                                featureRow(item.feature, count: item.count, total: summary.tables.count)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: Spacing.two) {
                        SectionHeader(title: "Çalışma saatleri")
                        OpeningHoursView(hours: venue.hours, today: summary.today)
                    }

                    checkInCodeSection(venue)

                    SampleDataNotice(
                        text: "Bu mekân örnek veridir; görseller 3D modellerden alınmıştır.",
                        isVisible: viewModel.usesSampleData
                    )
                }
                .padding(.top, Spacing.four)
                .padding(.horizontal, Spacing.three)
                .padding(.bottom, Spacing.five)
                .frame(maxWidth: .infinity, alignment: .leading)
                // Metin, sahnenin alt kenarına biner.
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: Radius.large, topTrailingRadius: Radius.large, style: .continuous)
                        .fill(NestoColor.background)
                )
                .padding(.top, -Spacing.four)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(NestoColor.background)
        .nestoBottomBar {
            HStack(spacing: Spacing.three) {
                Text("\(summary.referenceLabel) \(count.total) masanın \(count.free) tanesi boş")
                    .nestoFont(.smallStrong)
                    .foregroundStyle(NestoColor.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                NestoButton(title: "Masa seç", action: viewModel.didTapChooseTable)
            }
        }
    }

    // MARK: - Rows

    private func featureRow(_ feature: TableFeature, count: Int, total: Int) -> some View {
        HStack(spacing: Spacing.snug) {
            Image(systemName: feature.symbolName)
                .font(.system(size: 20))
                .foregroundStyle(NestoColor.primary)
                .frame(width: 28)
            Text(feature.title)
                .nestoFont(.body)
                .foregroundStyle(NestoColor.text)
            Spacer()
            Text(count == total ? "Her masada" : "\(count) masada")
                .nestoFont(.body)
                .foregroundStyle(NestoColor.textSecondary)
        }
        .padding(.vertical, Spacing.snug)
        .overlay(alignment: .bottom) {
            Rectangle().fill(NestoColor.line).frame(height: 0.5)
        }
        .accessibilityElement(children: .combine)
    }

    private func checkInCodeSection(_ venue: Venue) -> some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(
                title: "Giriş kodu",
                subtitle: "Mekân girişinde asılı duran kod. Rezervasyon saatinde okutunca masan sana açılır."
            )
            HStack(spacing: Spacing.three) {
                if let image = viewModel.checkInQRCode {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .padding(Spacing.two)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                        .accessibilityLabel("\(venue.name) giriş QR kodu")
                }
                VStack(alignment: .leading, spacing: Spacing.one) {
                    Text("Kamera yoksa bu kodu yaz")
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                    Text(venue.checkInCode)
                        .nestoFont(.name)
                        .foregroundStyle(NestoColor.text)
                        .textSelection(.enabled)
                }
            }
        }
    }
}
