//
//  CheckInViewController.swift
//  Nesto
//

import UIKit

/// QR ile giriş ekranının UIKit tarafındaki taşıyıcısı. Modal açıldığı için kapat butonu taşır.
final class CheckInViewController<ViewModel: CheckInViewModelInterface>: BaseViewController<CheckInView<ViewModel>, ViewModel> {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .close,
            primaryAction: UIAction { [weak self] _ in
                guard let self else { return }
                self.viewModel.didTapClose()
            }
        )
    }
}
