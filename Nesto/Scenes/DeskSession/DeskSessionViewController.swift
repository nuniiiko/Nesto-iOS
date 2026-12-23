//
//  DeskSessionViewController.swift
//  Nesto
//

import UIKit

/// Oturum ekranının UIKit tarafındaki taşıyıcısı. Modal açıldığı için kapat butonu taşır.
///
/// Ekranı kapatmak oturumu bitirmez; oturum arka planda sürer.
final class DeskSessionViewController<ViewModel: DeskSessionViewModelInterface>: BaseViewController<DeskSessionView<ViewModel>, ViewModel> {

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
