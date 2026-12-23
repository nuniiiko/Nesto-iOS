//
//  DeskSessionView.swift
//  Nesto
//

import SwiftUI

/// Süren oturum: lamba yanarken kalan süre akar. Oturum bitince lamba söner ve özeti kalır.
struct DeskSessionView<ViewModel: DeskSessionViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        Group {
            switch viewModel.session {
            case .loading:
                LoadingBlocksView(heights: [280, 72])
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .failed(let message):
                ErrorStateView(message: message, retry: viewModel.retry)
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(let details):
                content(details)
            }
        }
        .background(NestoColor.background)
        .alert(
            "Erken kalkmak istediğine emin misin?",
            isPresented: Binding(
                get: { viewModel.pendingQuote != nil },
                set: { if !$0 { viewModel.pendingQuote = nil } }
            ),
            presenting: viewModel.pendingQuote
        ) { _ in
            Button("Oturumu bitir", role: .destructive, action: viewModel.confirmEnd)
            Button("Çalışmaya devam et", role: .cancel) { }
        } message: { quote in
            Text("Sürenin bitmesine \(TimeText.duration(quote.remainingMinutes)) var. Şimdi bitirirsen \(TimeText.price(quote.fee)) ceza işlenir ve masan başkalarına açılır.")
        }
        .alert(
            "Oturum bitirilemedi",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("Tamam", role: .cancel) { } },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    // MARK: - Content

    private func content(_ details: ReservationDetails) -> some View {
        let isActive = details.status == .checkedIn
        return ScrollView {
            VStack(alignment: .leading, spacing: Spacing.four) {
                VStack(spacing: 0) {
                    DeskSceneView(isOn: isActive, aspectRatio: 4 / 3)
                        .accessibilityHidden(true)
                    if isActive {
                        SessionClock(details: details)
                    } else {
                        SessionResult(details: details)
                    }
                }
                .background(NestoColor.room)
                .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))

                place(details)

                if isActive {
                    Text(EarlyLeavePolicy.explanation)
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                }
            }
            .padding(Spacing.three)
        }
        .nestoBottomBar {
            if isActive {
                NestoButton(
                    title: "Oturumu erken bitir",
                    variant: .danger,
                    isLoading: viewModel.isEnding,
                    fillsWidth: true,
                    action: viewModel.didTapEnd
                )
            } else {
                NestoButton(title: "Tamam", fillsWidth: true, action: viewModel.didTapClose)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: details.status)
        .sensoryFeedback(.success, trigger: details.status)
    }

    private func place(_ details: ReservationDetails) -> some View {
        VStack(alignment: .leading, spacing: Spacing.half) {
            Text("\(details.venueName), masa \(details.tableNumber)")
                .nestoFont(.heading)
                .foregroundStyle(NestoColor.text)
            Text(details.venueDistrict)
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - SessionClock

/// Geri sayım ve ışık çizgisi: süre azaldıkça lambanın ışığı kısalır.
private struct SessionClock: View {

    let details: ReservationDetails

    var body: some View {
        let range = details.localRange.range
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, details.reservation.endsAt.timeIntervalSince(context.date))
            VStack(alignment: .leading, spacing: Spacing.two) {
                Text("Kalan süre")
                    .nestoFont(.smallStrong)
                    .foregroundStyle(NestoColor.onRoomSecondary)
                Text(TimeText.countdown(remaining))
                    .nestoFont(.hero)
                    .monospacedDigit()
                    .foregroundStyle(NestoColor.lamp)
                    .accessibilityLabel(TimeText.duration(Int((remaining / 60).rounded(.up))))
                    .accessibilityAddTraits(.updatesFrequently)
                lightBar(fraction: fraction(remaining: remaining))
                HStack {
                    Text(TimeText.clock(range.start))
                    Spacer()
                    Text(TimeText.clock(range.end))
                }
                .nestoFont(.small)
                .monospacedDigit()
                .foregroundStyle(NestoColor.onRoomSecondary)
            }
            .padding(Spacing.three)
        }
    }

    /// Erken giriş yapıldıysa kalan süre ayrılan süreden uzundur; çizgi dolu başlar.
    private func fraction(remaining: TimeInterval) -> CGFloat {
        let total = details.reservation.endsAt.timeIntervalSince(details.reservation.startsAt)
        return total > 0 ? min(1, CGFloat(remaining / total)) : 0
    }

    private func lightBar(fraction: CGFloat) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .trailing) {
                Capsule().fill(NestoColor.roomLine)
                Capsule()
                    .fill(NestoColor.lamp)
                    .frame(width: max(Spacing.two, proxy.size.width * fraction))
                    .shadow(color: NestoColor.lamp.opacity(0.6), radius: 8)
            }
        }
        .frame(height: Spacing.two)
        .accessibilityHidden(true)
    }
}

// MARK: - SessionResult

/// Biten oturumun özeti: masada geçen süre ve varsa ceza.
private struct SessionResult: View {

    let details: ReservationDetails

    var body: some View {
        let used = details.reservation.usedMinutes
        VStack(alignment: .leading, spacing: Spacing.two) {
            Text("Oturumun bitti.")
                .nestoFont(.title)
                .foregroundStyle(NestoColor.onRoom)
            Text(used > 0 ? "Masada \(TimeText.duration(used)) çalıştın." : "Masada bir dakikadan az kaldın.")
                .nestoFont(.body)
                .foregroundStyle(NestoColor.onRoomSecondary)
            if let fee = details.reservation.earlyLeaveFee {
                Text("Erken bitirme cezası: \(TimeText.price(fee))")
                    .nestoFont(.bodyStrong)
                    .foregroundStyle(NestoColor.onRoom)
                Text("Örnek uygulama olduğu için ödeme alınmadı; ceza rezervasyonuna işlendi.")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.onRoomSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.three)
        .accessibilityElement(children: .combine)
    }
}
