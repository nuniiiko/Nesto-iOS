//
//  HomeView.swift
//  Nesto
//

import SwiftUI

/// Ana sayfa: sıradaki masan, havaya göre öneri, mekânlar ve öne çıkan mekânın planı.
///
/// View generic tutulur; somut bir sınıfa değil `HomeViewModelInterface` sözleşmesine bağlıdır.
struct HomeView<ViewModel: HomeViewModelInterface>: View {

    // MARK: - Properties

    /// View model'in sahibi controller'dır; view yalnızca gözlemler.
    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.five) {
                    NextDeskHero(
                        greeting: viewModel.greeting,
                        state: viewModel.nextReservation,
                        now: viewModel.now,
                        canCheckIn: viewModel.canCheckInNow,
                        topInset: proxy.safeAreaInsets.top,
                        action: viewModel.didTapNextDesk
                    )

                    VStack(alignment: .leading, spacing: Spacing.five) {
                        WeatherAdviceCard(
                            state: viewModel.weather,
                            placeName: "İstanbul",
                            actionTitle: "Bu masaları göster",
                            action: viewModel.didTapWeatherAdvice,
                            retry: viewModel.retryWeather
                        )
                        venuesSection
                        needsSection
                        SampleDataNotice(
                            text: "Mekânlar örnektir, gerçek yerleri göstermez; doluluklar uygulamadaki rezervasyonlardır.",
                            isVisible: viewModel.usesSampleData
                        )
                    }
                    .padding(.horizontal, Spacing.three)
                    .padding(.bottom, Spacing.five)
                }
            }
            .ignoresSafeArea(edges: .top)
            .background(NestoColor.background)
            // Sayfa kaydırıldığında açık renk durum çubuğu okunaklı kalsın.
            .overlay {
                VStack(spacing: 0) {
                    NestoColor.room.frame(height: proxy.safeAreaInsets.top)
                    Spacer(minLength: 0)
                }
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var venuesSection: some View {
        switch viewModel.venues {
        case .loading:
            LoadingBlocksView(heights: [32, 320, 112])
        case .failed(let message):
            ErrorStateView(message: message, retry: viewModel.retryVenues)
        case .loaded:
            if let featured = viewModel.featured {
                VStack(alignment: .leading, spacing: Spacing.snug) {
                    SectionHeader(title: "Bugün nerede çalışsan?")
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: Spacing.three) {
                            ForEach(viewModel.otherVenues) { summary in
                                VenueCardView(summary: summary, layout: .poster) {
                                    viewModel.didSelectVenue(summary)
                                }
                            }
                        }
                        .scrollTargetLayout()
                        .padding(.horizontal, Spacing.three)
                    }
                    .scrollTargetBehavior(.viewAligned)
                    .padding(.horizontal, -Spacing.three)
                    NestoButton(title: "Bütün mekânları keşfet", variant: .secondary, fillsWidth: true, action: viewModel.didTapExploreAll)
                }

                VStack(alignment: .leading, spacing: Spacing.snug) {
                    SectionHeader(
                        title: featured.venue.name,
                        subtitle: "\(featured.referenceLabel) \(featured.tableCount().free) masa boş. Birine dokunup yerini ayır."
                    )
                    FloorPlanView(summary: featured) { table in
                        viewModel.didSelectTable(table, in: featured)
                    }
                }
            }
        }
    }

    private var needsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(title: "Masanda ne olsun?")
            FlowLayout {
                ForEach(TableFeature.allCases) { feature in
                    ChipView(feature: feature) {
                        viewModel.didSelectFeature(feature)
                    }
                }
            }
        }
    }
}

// MARK: - NextDeskHero

/// Ana sayfanın açılışı: ayrılmış masan varsa lambası yanık, yoksa salon karanlık.
private struct NextDeskHero: View {

    let greeting: String
    let state: ViewState<ReservationDetails?>
    let now: Date
    let canCheckIn: Bool
    let topInset: CGFloat
    let action: () -> Void

    private var reservation: ReservationDetails? { state.value ?? nil }

    private var accessibilityHint: String {
        guard let reservation else { return "Mekânları açar" }
        return reservation.status == .checkedIn ? "Oturumunu açar" : "Rezervasyonlarını açar"
    }

    var body: some View {
        VStack(spacing: 0) {
            DeskSceneView(isOn: reservation != nil) {
                ZStack(alignment: .topLeading) {
                    // Başlık okunaklı kalır, görsel üstteki durum çubuğuna kesintisiz bağlanır.
                    LinearGradient(
                        stops: [
                            .init(color: NestoColor.room, location: 0),
                            .init(color: NestoColor.room.opacity(0.72), location: 0.3),
                            .init(color: NestoColor.room.opacity(0), location: 0.62)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    VStack(alignment: .leading, spacing: Spacing.one) {
                        Text(greeting)
                            .nestoFont(.body)
                            .foregroundStyle(NestoColor.onRoomSecondary)
                        Text(reservation == nil ? "Boş masanı bul, lambanı yak." : "Lamban yanıyor, masan seni bekliyor.")
                            .nestoFont(.hero)
                            .foregroundStyle(NestoColor.onRoom)
                            .accessibilityAddTraits(.isHeader)
                    }
                    .frame(maxWidth: 362, alignment: .leading)
                    .padding(.top, Spacing.two)
                    .padding(.horizontal, Spacing.three)
                }
            }
            .padding(.top, topInset)
            .background(NestoColor.room)

            Button(action: action) {
                desk
                    .frame(maxWidth: .infinity, minHeight: 108, alignment: .leading)
                    .padding(Spacing.three)
                    .background {
                        if reservation != nil {
                            Rectangle().fill(NestoColor.litDesk)
                        } else {
                            Rectangle().fill(NestoColor.darkDesk)
                        }
                    }
            }
            .buttonStyle(.pressable)
            .disabled(state.value == nil)
            .accessibilityHint(accessibilityHint)
        }
        .animation(.easeInOut(duration: 0.4), value: reservation?.id)
    }

    @ViewBuilder
    private var desk: some View {
        if let reservation {
            let texts = reservation.timeTexts(now: now)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: Spacing.half) {
                    Text("\(texts.day), masa \(reservation.tableNumber)")
                        .nestoFont(.smallStrong)
                    Text(texts.hours)
                        .nestoFont(.title)
                        .monospacedDigit()
                    Text("\(reservation.venueName), \(reservation.venueDistrict)")
                        .nestoFont(.small)
                    CountdownView(reservation: reservation.reservation, titleColor: NestoColor.onLamp, valueColor: NestoColor.onLamp)
                }
                Spacer(minLength: Spacing.two)
                if canCheckIn {
                    Label("QR ile giriş", systemImage: "qrcode.viewfinder")
                        .nestoFont(.smallStrong)
                        .padding(.horizontal, Spacing.snug)
                        .padding(.vertical, Spacing.two)
                        .nestoGlass(in: Capsule(), tint: NestoColor.lamp)
                }
            }
            .foregroundStyle(NestoColor.onLamp)
        } else {
            VStack(alignment: .leading, spacing: Spacing.half) {
                Text(state.value == nil ? " " : "Mekânları keşfet")
                    .nestoFont(.heading)
                Text(state.value == nil ? " " : "Ayrılmış masan yok.")
                    .nestoFont(.small)
            }
            .foregroundStyle(NestoColor.onRoom)
        }
    }
}
