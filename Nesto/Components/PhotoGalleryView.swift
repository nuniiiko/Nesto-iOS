//
//  PhotoGalleryView.swift
//  Nesto
//

import SwiftUI

/// Mekân görsellerinin sayfalı galerisi. Koyu modda aynı sahnenin akşam ışığı gösterilir
/// (asset kataloğundaki koyu mod görünümü).
struct PhotoGalleryView: View {

    let photos: [VenuePhoto]
    @State private var selection = 0

    var body: some View {
        if photos.isEmpty {
            // Yöneticinin eklediği mekânların henüz görseli yok.
            VenuePhotoPlaceholder()
                .aspectRatio(0.9, contentMode: .fit)
        } else {
            gallery
        }
    }

    private var gallery: some View {
        TabView(selection: $selection) {
            ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                Image(photo.assetName)
                    .resizable()
                    .scaledToFill()
                    .accessibilityLabel(photo.caption)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .aspectRatio(0.9, contentMode: .fit)
        .clipped()
        .overlay(alignment: .bottom) {
            if photos.count > 1 {
                HStack(spacing: 6) {
                    ForEach(photos.indices, id: \.self) { index in
                        Circle()
                            .fill(.white.opacity(index == selection ? 1 : 0.5))
                            .frame(width: 6, height: 6)
                    }
                }
                .padding(Spacing.two)
                .nestoGlass(in: Capsule(), tint: Color(hex: 0x1B2126, opacity: 0.5))
                .padding(.bottom, Spacing.four + Spacing.snug)
                .accessibilityHidden(true)
            }
        }
    }
}
