//
//  CheckInRouter.swift
//  Nesto
//

import UIKit

// MARK: - CheckInRoutable

/// QR ile giriş ekranını açabilen router'ların sözleşmesi.
protocol CheckInRoutable: RouterProtocol {
    func presentCheckIn()
}

extension CheckInRoutable {

    func presentCheckIn() {
        present(to: CheckInRouter.createModule(dependencies: dependencies))
    }
}

// MARK: - CheckInRouter

final class CheckInRouter: BaseRouter {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = CheckInRouter(dependencies: dependencies)
        let viewModel = CheckInViewModel(router: router)
        let contentView = CheckInView(viewModel: viewModel)
        return CheckInViewController(contentView: contentView, viewModel: viewModel, title: "QR ile giriş")
    }

    // MARK: - Navigation

    func close() {
        dismiss()
    }

    /// Giriş tamamlandı: aynı pencerede tarayıcının yerini oturum ekranı alır.
    func showDeskSession(reservationId: String) {
        replaceStack(with: DeskSessionRouter.createModule(dependencies: dependencies, reservationId: reservationId))
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
