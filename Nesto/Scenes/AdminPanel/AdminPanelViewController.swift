//
//  AdminPanelViewController.swift
//  Nesto
//

import UIKit

final class AdminPanelViewController<ViewModel: AdminPanelViewModelInterface>: BaseViewController<AdminPanelView<ViewModel>, ViewModel> {

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add,
            primaryAction: UIAction { [weak self] _ in
                guard let self else { return }
                self.viewModel.didTapAddVenue()
            }
        )
        navigationItem.rightBarButtonItem?.accessibilityLabel = "Firma ekle"
    }
}
