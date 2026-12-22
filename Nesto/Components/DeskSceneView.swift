//
//  DeskSceneView.swift
//  Nesto
//

import SwiftUI

/// Akşam vakti bir çalışma masası.
///
/// Aynı 3D sahnenin lambası sönük ve yanık iki render'ı üst üste durur; lamba
/// yanarken ışığın masaya ve kitaplara yayılışı bu ikisi arasındaki geçiştir.
struct DeskSceneView<Overlay: View>: View {

    // MARK: - Properties

    let isOn: Bool
    /// Lambanın yanmasından önceki bekleme (saniye).
    var delay: Double = 0.25
    /// Genişlik / yükseklik. 1'den büyük değerlerde sahnenin üstü ve altı kırpılır.
    var aspectRatio: CGFloat = 1
    @ViewBuilder var overlay: Overlay

    @State private var isLit = false

    // MARK: - Body

    var body: some View {
        Color.clear
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                ZStack {
                    Image("desk-lamp-off").resizable().scaledToFill()
                    Image("desk-lamp-on").resizable().scaledToFill().opacity(isLit ? 1 : 0)
                }
                .accessibilityHidden(true)
            }
            .overlay(alignment: .topLeading) { overlay }
            .clipped()
            .onAppear(perform: updateLight)
            .onChange(of: isOn) { updateLight() }
    }

    // MARK: - Helpers

    private func updateLight() {
        withAnimation(.easeInOut(duration: 0.6).delay(isOn ? delay : 0)) {
            isLit = isOn
        }
    }
}

extension DeskSceneView where Overlay == EmptyView {
    init(isOn: Bool, delay: Double = 0.25, aspectRatio: CGFloat = 1) {
        self.init(isOn: isOn, delay: delay, aspectRatio: aspectRatio) { EmptyView() }
    }
}
