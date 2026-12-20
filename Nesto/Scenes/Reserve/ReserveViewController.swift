//
//  ReserveViewController.swift
//  Nesto
//

import Combine
import SwiftUI
import UIKit

/// Rezervasyon ekranının UIKit tarafındaki taşıyıcısı.
///
/// Rezervasyon tamamlanınca geri butonu gizlenir: geri gitmek aynı formu
/// yeniden gösterip ikinci bir rezervasyona yol açmasın.
final class ReserveViewController<ViewModel: ReserveViewModelInterface>: BaseViewController<ReserveView<ViewModel>, ViewModel> {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        bindPhase()
    }

    // MARK: - Binding

    private func bindPhase() {
        viewModel.phasePublisher
            .map(\.isConfirmed)
            .removeDuplicates()
            .sink { [weak self] isConfirmed in
                guard let self else { return }
                self.navigationItem.setHidesBackButton(isConfirmed, animated: true)
                self.navigationController?.interactivePopGestureRecognizer?.isEnabled = !isConfirmed
                if isConfirmed {
                    self.title = "Masan hazır"
                }
            }
            .store(in: &cancellables)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
}
