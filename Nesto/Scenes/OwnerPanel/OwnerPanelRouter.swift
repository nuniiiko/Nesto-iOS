//
//  OwnerPanelRouter.swift
//  Nesto
//

import UIKit

final class OwnerPanelRouter: BaseRouter {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = OwnerPanelRouter(dependencies: dependencies)
        let viewModel = OwnerPanelViewModel(router: router)
        let contentView = OwnerPanelView(viewModel: viewModel)
        return OwnerPanelViewController(contentView: contentView, viewModel: viewModel, title: "İşletmem", largeTitle: true)
    }

    // MARK: - Navigation

    func presentEditVenue(_ item: VenueWithTables) {
        present(to: AddVenueRouter.createModule(dependencies: dependencies, editing: item))
    }
}
