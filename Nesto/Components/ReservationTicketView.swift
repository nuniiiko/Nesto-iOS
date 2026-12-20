//
//  ReservationTicketView.swift
//  Nesto
//

import SwiftUI

/// Kullanıcının ayırdığı masa: karanlık salonda yalnızca onun lambası yanıyor.
struct ReservationTicketView: View {

    let details: ReservationDetails
    let now: Date

    var body: some View {
        let texts = details.timeTexts(now: now)

        HStack(alignment: .bottom, spacing: Spacing.two) {
            VStack(alignment: .leading, spacing: Spacing.half) {
                Text(texts.day)
                    .nestoFont(.smallStrong)
                    .foregroundStyle(NestoColor.onRoomSecondary)
                Text(texts.hours)
                    .nestoFont(.title)
                    .foregroundStyle(NestoColor.onRoom)
                    .monospacedDigit()
                Text("\(details.venueName), \(details.venueDistrict)")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.onRoomSecondary)
            }
            .padding(.bottom, Spacing.three)
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: Spacing.one) {
                Image(systemName: "lamp.desk.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(NestoColor.lamp)
                    .shadow(color: NestoColor.lamp.opacity(0.8), radius: 12)
                Text("Masa \(details.tableNumber)")
                    .nestoFont(.name)
                    .foregroundStyle(NestoColor.onLamp)
                    .padding(.vertical, Spacing.two)
                    .padding(.horizontal, Spacing.snug)
                    .frame(minWidth: 124)
                    .background(LitTableTop())
            }
        }
        .padding(.leading, Spacing.three)
        .padding(.top, Spacing.snug)
        .background(NestoColor.room)
        .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Biletin kenarından taşan masa yüzeyi; ışık en çok lambanın altına düşer.
struct LitTableTop: View {
    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: Radius.small)
            .fill(RadialGradient(
                colors: [Color(hex: 0xFFF3CF), Color(hex: 0xFFDF96), NestoColor.wood],
                center: .top,
                startRadius: 0,
                endRadius: 90
            ))
    }
}
