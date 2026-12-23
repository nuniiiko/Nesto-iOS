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
                // "1 gün 13 saat" gibi uzun süreler dar satırda bölünmesin diye önce simge bırakılır.
                ViewThatFits(in: .horizontal) {
                    row(countdown, showsIcon: true)
                    row(countdown, showsIcon: false)
                }
                .nestoFont(.smallStrong)
                .foregroundStyle(titleColor)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.updatesFrequently)
            }
        }
    }

    private func row(_ countdown: ReservationCountdown, showsIcon: Bool) -> some View {
        HStack(spacing: Spacing.one) {
            if showsIcon {
                Image(systemName: "timer")
            }
            Text(countdown.title)
            Text(TimeText.countdown(countdown.remaining))
                .fontWeight(.bold)
                .monospacedDigit()
                .foregroundStyle(valueColor)
        }
    }
}
