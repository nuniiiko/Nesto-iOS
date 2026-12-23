//
//  VenueManageButtons.swift
//  Nesto
//

import SwiftUI

/// Yönetim ve İşletmem panellerindeki firma kartında "Düzenle" ve "Sil" düğmeleri.
///
/// Silme onayı düğmeyi kullanan ekranda sorulur; bu görünüm yalnızca dokunuşu bildirir.
struct VenueManageButtons: View {

    // MARK: - Properties

    let onEdit: () -> Void
    let onDelete: () -> Void

    // MARK: - Body

    var body: some View {
        NestoGlassGroup {
            HStack(spacing: Spacing.snug) {
                NestoButton(title: "Düzenle", variant: .secondary, fillsWidth: true, action: onEdit)
                    .accessibilityLabel("Firmayı düzenle")
                NestoButton(title: "Sil", variant: .danger, fillsWidth: true, action: onDelete)
                    .accessibilityLabel("Firmayı sil")
            }
        }
    }
}
