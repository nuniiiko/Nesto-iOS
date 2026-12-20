//
//  ReservationsViewController.swift
//  Nesto
//

import UIKit

/// Rezervasyonlar ekranının UIKit tarafındaki taşıyıcısı.
///
/// QR ile giriş her zaman bir dokunuş uzakta olsun diye navigation bar'a eklenir.
final class ReservationsViewController<ViewModel: ReservationsViewModelInterface>: BaseViewController<ReservationsView<ViewModel>, ViewModel> {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBarButton()
    }

    // MARK: - Setup

    private func setupBarButton() {
        let item = UIBarButtonItem(
            image: UIImage(systemName: "qrcode.viewfinder"),
            primaryAction: UIAction { [weak self] _ in
                guard let self else { return }
                self.viewModel.didTapCheckIn()
            }
        )
        item.accessibilityLabel = "QR ile giriş yap"
        navigationItem.rightBarButtonItem = item
    }
}
