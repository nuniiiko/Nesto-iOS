//
//  DeskSessionRouter.swift
//  Nesto
//

import UIKit

// MARK: - DeskSessionRoutable

/// Süren oturumun ekranını açabilen router'ların sözleşmesi.
protocol DeskSessionRoutable: RouterProtocol {
    func presentDeskSession(reservationId: String)
}

extension DeskSessionRoutable {

    func presentDeskSession(reservationId: String) {
        present(to: DeskSessionRouter.createModule(dependencies: dependencies, reservationId: reservationId))
    }
}

// MARK: - DeskSessionRouter

final class DeskSessionRouter: BaseRouter {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies, reservationId: String) -> UIViewController {
        let router = DeskSessionRouter(dependencies: dependencies)
        let viewModel = DeskSessionViewModel(router: router, reservationId: reservationId)
        let contentView = DeskSessionView(viewModel: viewModel)
        return DeskSessionViewController(contentView: contentView, viewModel: viewModel, title: "Oturumun")
    }

    // MARK: - Navigation

    func close() {
        dismiss()
    }
}
