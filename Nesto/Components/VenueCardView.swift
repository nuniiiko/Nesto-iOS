//
//  VenueCardView.swift
//  Nesto
//

import SwiftUI

/// Mekânın listelerdeki sahnesi: kapak görseli, adı, türü ve şu anki doluluğu.
struct VenueCardView: View {

    // MARK: - Layout

    /// - `wide`: ekranın iki kenarına yaslanan geniş sahne.
    /// - `offset`: sağ kenardan taşan, soldan içeride başlayan sahne; listede ritim kurar.
    /// - `poster`: yatay kaydırılan dikey sahne.
    enum Layout {
        case wide
        case offset
        case poster
    }

    // MARK: - Properties

    let summary: VenueSummary
    let layout: Layout
    var features: Set<TableFeature> = []
    let action: () -> Void

    // MARK: - Body

    var body: some View {
        let venue = summary.venue
        let count = summary.tableCount(matching: features)

        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.half) {
                cover(venue.photos.first)
                    .padding(.bottom, Spacing.snug - Spacing.half)

                Group {
                    Text(venue.name)
                        .nestoFont(layout == .wide ? .title : .heading)
                        .foregroundStyle(NestoColor.text)
                    Text(typeLine(for: venue))
                        .nestoFont(.small)
                    HStack(spacing: Spacing.two) {
                        TablePipsView(total: count.total, free: count.free)
                        Text(summary.availabilityText(matching: features))
                            .nestoFont(.smallStrong)
                            .foregroundStyle(count.free > 0 ? NestoColor.primary : NestoColor.textSecondary)
                    }
                    .padding(.top, Spacing.one)
                }
                .padding(.horizontal, layout == .wide ? Spacing.three : 0)
            }
            .multilineTextAlignment(.leading)
            .frame(width: layout == .poster ? 264 : nil, alignment: .leading)
        }
        .buttonStyle(.pressable)
        .padding(.leading, layout == .offset ? Spacing.five + Spacing.three : 0)
        .padding(.horizontal, layout == .poster ? 0 : -Spacing.three)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isLink)
    }

    // MARK: - Texts

    /// "**Kitap kafe**, Moda": tür bordo ve kalın, semt ikincil renkte.
    private func typeLine(for venue: Venue) -> AttributedString {
        var type = AttributedString(venue.type.title)
        type.foregroundColor = NestoColor.wine
        type.font = NestoTypography.smallStrong.font
        var district = AttributedString(", \(venue.district)")
        district.foregroundColor = NestoColor.textSecondary
        return type + district
    }

    // MARK: - Cover

    @ViewBuilder
    private func cover(_ photo: VenuePhoto?) -> some View {
        Color.clear
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                if let photo {
                    Image(photo.assetName).resizable().scaledToFill()
                } else {
                    VenuePhotoPlaceholder()
                }
            }
            .clipShape(coverShape)
            .accessibilityHidden(true)
    }

    private var aspectRatio: CGFloat {
        switch layout {
        case .wide: return 1.08
        case .offset: return 4 / 3
        case .poster: return 0.82
        }
    }

    private var coverShape: UnevenRoundedRectangle {
        switch layout {
        case .wide:
            return UnevenRoundedRectangle()
        case .offset:
            return UnevenRoundedRectangle(topLeadingRadius: Radius.large, bottomLeadingRadius: Radius.large, style: .continuous)
        case .poster:
            return UnevenRoundedRectangle(
                topLeadingRadius: Radius.large, bottomLeadingRadius: Radius.large,
                bottomTrailingRadius: Radius.large, topTrailingRadius: Radius.large, style: .continuous
            )
        }
    }
}

// MARK: - TablePipsView

/// Her masa bir kare: dolgu boş masayı, çerçeve dolu masayı gösterir. Metnin yanında kullanılır.
struct TablePipsView: View {

    let total: Int
    let free: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<total, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2.5)
                    .strokeBorder(index < free ? NestoColor.primary : NestoColor.busy, lineWidth: 1.5)
                    .background(RoundedRectangle(cornerRadius: 2.5).fill(index < free ? NestoColor.primary : .clear))
                    .frame(width: 11, height: 11)
            }
        }
        .accessibilityHidden(true)
    }
}
