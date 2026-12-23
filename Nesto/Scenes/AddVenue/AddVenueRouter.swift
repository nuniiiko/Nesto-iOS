//
//  AddVenueRouter.swift
//  Nesto
//

import UIKit

final class AddVenueRouter: BaseRouter {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = AddVenueRouter(dependencies: dependencies)
        let viewModel = AddVenueViewModel(router: router)
        let contentView = AddVenueView(viewModel: viewModel)
        return AddVenueViewController(contentView: contentView, viewModel: viewModel, title: "Firma ekle")
    }

    // MARK: - Navigation

    func close() {
        dismiss()
    }
}
