//
//  AddVenueRouter.swift
//  Nesto
//

import UIKit

final class AddVenueRouter: BaseRouter {

    // MARK: - Module

    /// - Parameter editing: Verilirse form bu firmayı düzenler, verilmezse yeni firma ekler.
    static func createModule(dependencies: AppDependencies, editing item: VenueWithTables? = nil) -> UIViewController {
        let router = AddVenueRouter(dependencies: dependencies)
        let viewModel = AddVenueViewModel(router: router, editing: item)
        let contentView = AddVenueView(viewModel: viewModel)
        return AddVenueViewController(contentView: contentView, viewModel: viewModel, title: item == nil ? "Firma ekle" : "Firmayı düzenle")
    }

    // MARK: - Navigation

    func close() {
        dismiss()
    }
}
