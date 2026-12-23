//
//  VenueActionsMenu.swift
//  Nesto
//

import SwiftUI

/// Firma kartının köşesindeki "…" menüsü: düzenle ve sil.
///
/// Yönetim ve İşletmem panelleri ortak kullanır. Silme onayını da bu görünüm sorar.
struct VenueActionsMenu: View {

    // MARK: - Properties

    let venueName: String
    /// Onay penceresindeki açıklama; sonucu role göre değişir.
    let deletionMessage: String
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var isConfirmingDeletion = false

    // MARK: - Body

    var body: some View {
        Menu {
            Button(action: onEdit) {
                Label("Düzenle", systemImage: "pencil")
            }
            Button(role: .destructive) {
                isConfirmingDeletion = true
            } label: {
                Label("Sil", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.system(size: 22))
                .foregroundStyle(NestoColor.primary)
                .frame(width: Metrics.minTouchSize, height: Metrics.minTouchSize)
                .contentShape(Rectangle())
        }
        // Dokunma alanı geniş kalır ama kart, simgenin boyuna göre yerleşir.
        .padding(-Spacing.one)
        .accessibilityLabel("\(venueName) işlemleri")
        .confirmationDialog("\(venueName) silinsin mi?", isPresented: $isConfirmingDeletion, titleVisibility: .visible) {
            Button("Firmayı sil", role: .destructive, action: onDelete)
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text(deletionMessage)
        }
    }
}
