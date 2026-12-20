//
//  ReserveRouter.swift
//  Nesto
//

import UIKit

// MARK: - ReserveRoutable

/// Rezervasyon (ya da saat değiştirme) ekranına gidebilen router'ların sözleşmesi.
protocol ReserveRoutable: RouterProtocol {
    func showReserve(venueId: String, tableId: String)
    func showReschedule(_ details: ReservationDetails)
}

extension ReserveRoutable {

    func showReserve(venueId: String, tableId: String) {
        push(to: ReserveRouter.createModule(dependencies: dependencies, context: .new(venueId: venueId, tableId: tableId)))
    }

    func showReschedule(_ details: ReservationDetails) {
        push(to: ReserveRouter.createModule(dependencies: dependencies, context: .reschedule(details)))
    }
}

// MARK: - ReserveRouter

final class ReserveRouter: BaseRouter, TabRoutable {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies, context: ReserveContext) -> UIViewController {
        let router = ReserveRouter(dependencies: dependencies)
        let viewModel = ReserveViewModel(router: router, context: context)
        let contentView = ReserveView(viewModel: viewModel)
        return ReserveViewController(
            contentView: contentView,
            viewModel: viewModel,
            title: context.isReschedule ? "Saati değiştir" : "Saat seç",
            hidesTabBar: true
        )
    }

    // MARK: - Navigation

    /// Rezervasyon tamamlanınca yığını temizleyip rezervasyonlar sekmesine geçer.
    func finishAndShowReservations() {
        // Önce sekme değişir: yığından çıkan controller artık sekme denetleyicisine ulaşamaz.
        showReservationsTab()
        popToRoot()
    }
}
