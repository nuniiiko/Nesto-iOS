//
//  AddVenueViewController.swift
//  Nesto
//

import UIKit

final class AddVenueViewController<ViewModel: AddVenueViewModelInterface>: BaseViewController<AddVenueView<ViewModel>, ViewModel> {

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
