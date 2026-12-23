//
//  AdminPanelRouter.swift
//  Nesto
//

import UIKit

final class AdminPanelRouter: BaseRouter {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = AdminPanelRouter(dependencies: dependencies)
        let viewModel = AdminPanelViewModel(router: router)
        let contentView = AdminPanelView(viewModel: viewModel)
        return AdminPanelViewController(contentView: contentView, viewModel: viewModel, title: "Yönetim", largeTitle: true)
    }

    // MARK: - Navigation

    func presentAddVenue() {
        present(to: AddVenueRouter.createModule(dependencies: dependencies))
    }

    func presentEditVenue(_ item: VenueWithTables) {
        present(to: AddVenueRouter.createModule(dependencies: dependencies, editing: item))
    }
}
