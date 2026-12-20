//
//  WeatherAdviceCard.swift
//  Nesto
//

import SwiftUI

/// Hava durumuna göre masa önerisi kartı (Open-Meteo).
///
/// Hava durumu ana akışın parçası değildir; alınamazsa kart sessizce küçülür ve
/// yeniden deneme imkânı verir, ekranın geri kalanını engellemez.
struct WeatherAdviceCard: View {

    // MARK: - Properties

    let state: ViewState<WeatherSnapshot>
    var placeName: String?
    var actionTitle: String?
    var action: ((Set<TableFeature>) -> Void)?
    let retry: () -> Void

    // MARK: - Body

    var body: some View {
        Group {
            switch state {
            case .loading:
                HStack(spacing: Spacing.snug) {
                    ProgressView()
                    Text("Hava durumuna bakılıyor…")
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .failed:
                HStack {
                    Label("Hava durumu alınamadı", systemImage: "cloud.slash")
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                    Spacer()
                    Button("Yeniden dene", action: retry)
                        .nestoFont(.smallStrong)
                }
            case .loaded(let weather):
                content(weather: weather, advice: LightAdvice(weather: weather))
            }
        }
        .padding(Spacing.three)
        .nestoGlass(in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
    }

    // MARK: - Content

    private func content(weather: WeatherSnapshot, advice: LightAdvice) -> some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.snug) {
                Image(systemName: weather.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(NestoColor.primary)
                    .font(.system(size: 30))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.half) {
                    Text(advice.title)
                        .nestoFont(.heading)
                        .foregroundStyle(NestoColor.text)
                    Text([placeName, weather.summary].compactMap { $0 }.joined(separator: " · "))
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                }
            }
            Text(advice.message)
                .nestoFont(.body)
                .foregroundStyle(NestoColor.text)

            HStack(spacing: Spacing.two) {
                ForEach(TableFeature.ordered(advice.features)) { feature in
                    Label(feature.title, systemImage: feature.symbolName)
                        .nestoFont(.smallStrong)
                        .foregroundStyle(NestoColor.primary)
                }
            }

            if let actionTitle, let action {
                NestoButton(title: actionTitle, variant: .secondary, fillsWidth: true) {
                    action(advice.features)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}
