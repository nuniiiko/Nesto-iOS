//
//  AddVenueRouter.swift
//  Nesto
//

import UIKit

final class AddVenueRouter: BaseRouter {

    // MARK: - Module

    /// - Parameter editing: Verilirse form bu mekânı düzenler; yoksa yeni firma ekler.
    static func createModule(dependencies: AppDependencies, editing: VenueWithTables? = nil) -> UIViewController {
        let router = AddVenueRouter(dependencies: dependencies)
        let viewModel = AddVenueViewModel(router: router, editing: editing)
        let contentView = AddVenueView(viewModel: viewModel)
        return AddVenueViewController(contentView: contentView, viewModel: viewModel, title: editing == nil ? "Firma ekle" : "Firmayı düzenle")
    }

    // MARK: - Navigation

    func close() {
        dismiss()
    }
}
