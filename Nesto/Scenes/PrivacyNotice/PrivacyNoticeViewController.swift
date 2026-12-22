//
//  PrivacyNoticeViewController.swift
//  Nesto
//

import UIKit

/// Aydınlatma metninin UIKit tarafındaki taşıyıcısı. Modal açıldığı için kapat butonu taşır.
final class PrivacyNoticeViewController<ViewModel: PrivacyNoticeViewModelInterface>: BaseViewController<PrivacyNoticeView<ViewModel>, ViewModel> {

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
