//
//  VenuePhotoPlaceholder.swift
//  Nesto
//

import SwiftUI

/// Görseli olmayan mekânın (yöneticinin eklediği) kapak yeri.
struct VenuePhotoPlaceholder: View {

    var body: some View {
        ZStack {
            NestoColor.room
            VStack(spacing: Spacing.two) {
                Image(systemName: "building.2")
                    .font(.system(size: 34, weight: .light))
                Text("Görsel henüz eklenmedi")
                    .nestoFont(.small)
            }
            .foregroundStyle(NestoColor.onRoomSecondary)
        }
        .accessibilityHidden(true)
    }
}
