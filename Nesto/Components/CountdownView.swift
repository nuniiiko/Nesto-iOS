//
//  CountdownView.swift
//  Nesto
//

import SwiftUI

/// Rezervasyonun canlı sayacı: başlamasına, giriş süresinin dolmasına ya da bitmesine kalan süre.
///
/// Saniyede bir yalnızca bu küçük parça yenilenir; bulunduğu listenin tamamı yeniden çizilmez.
struct CountdownView: View {

    let reservation: Reservation
    var titleColor: Color = NestoColor.textSecondary
    var valueColor: Color = NestoColor.text

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if let countdown = ReservationRules.countdown(of: reservation, now: context.date) {
                HStack(spacing: Spacing.one) {
                    Image(systemName: "timer")
                    Text(countdown.title)
                    Text(TimeText.countdown(countdown.remaining))
                        .fontWeight(.bold)
                        .monospacedDigit()
                        .foregroundStyle(valueColor)
                }
                .nestoFont(.smallStrong)
                .foregroundStyle(titleColor)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.updatesFrequently)
            }
        }
    }
}
