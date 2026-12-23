//
//  ReservationsRouter.swift
//  Nesto
//

import UIKit

final class ReservationsRouter: BaseRouter, ReserveRoutable, VenueDetailRoutable, CheckInRoutable, DeskSessionRoutable, TabRoutable {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = ReservationsRouter(dependencies: dependencies)
        let viewModel = ReservationsViewModel(router: router)
        let contentView = ReservationsView(viewModel: viewModel)
        return ReservationsViewController(contentView: contentView, viewModel: viewModel, title: "Rezervasyonlarım", largeTitle: true)
    }
}
