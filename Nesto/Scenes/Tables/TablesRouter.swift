//
//  TablesRouter.swift
//  Nesto
//

import UIKit

// MARK: - TablesRoutable

/// Masa seçimine gidebilen router'ların sözleşmesi.
protocol TablesRoutable: RouterProtocol {
    func showTables(venueId: String, venueName: String, tableId: String?, features: Set<TableFeature>)
}

extension TablesRoutable {

    func showTables(venueId: String, venueName: String, tableId: String? = nil, features: Set<TableFeature> = []) {
        push(to: TablesRouter.createModule(
            dependencies: dependencies, venueId: venueId, venueName: venueName, tableId: tableId, features: features
        ))
    }
}

// MARK: - TablesRouter

final class TablesRouter: BaseRouter, ReserveRoutable {

    // MARK: - Module

    static func createModule(
        dependencies: AppDependencies, venueId: String, venueName: String, tableId: String?, features: Set<TableFeature>
    ) -> UIViewController {
        let router = TablesRouter(dependencies: dependencies)
        let viewModel = TablesViewModel(router: router, venueId: venueId, selectedTableId: tableId, features: features)
        let contentView = TablesView(viewModel: viewModel)
        return TablesViewController(contentView: contentView, viewModel: viewModel, title: venueName, hidesTabBar: true)
    }
}
