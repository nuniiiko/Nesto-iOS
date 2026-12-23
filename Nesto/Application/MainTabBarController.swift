//
//  MainTabBarController.swift
//  Nesto
//

import UIKit

// MARK: - TabNavigating

/// Sekmeler arası geçişin sözleşmesi. Router'lar sekme denetleyicisinin
/// somut tipini bilmeden bu protokol üzerinden konuşur.
protocol TabNavigating: AnyObject {
    func showDiscover(features: Set<TableFeature>)
    func showReservations()
}

// MARK: - MainTab

/// Uygulamanın sekmeleri. Sıra, sekme çubuğundaki sıradır.
enum MainTab: Int, CaseIterable {
    case home
    case discover
    case reservations
    case profile
    /// Yalnızca yönetici ("Yönetim") ve işletme sahibi ("İşletmem") görür. En sonda olduğu için
    /// diğer sekmelerin sırası değişmez.
    case management

    var title: String {
        switch self {
        case .home: return "Ana sayfa"
        case .discover: return "Keşfet"
        case .reservations: return "Rezervasyonlar"
        case .profile: return "Profil"
        case .management: return "Yönetim"
        }
    }

    var symbolName: String {
        switch self {
        case .home: return "house"
        case .discover: return "magnifyingglass"
        case .reservations: return "lamp.desk"
        case .profile: return "person"
        case .management: return "building.2"
        }
    }

    var selectedSymbolName: String {
        self == .discover ? symbolName : symbolName + ".fill"
    }
}

// MARK: - MainTabBarController

/// Dört sekmeyi kurar. Her sekme kendi navigation stack'ine sahiptir.
final class MainTabBarController: UITabBarController, TabNavigating {

    // MARK: - Properties

    /// Ana sayfadan filtreyle gelindiğinde Keşfet ekranına filtreyi iletmek için.
    private weak var discoverInput: DiscoverModuleInput?

    // MARK: - Init

    init(dependencies: AppDependencies) {
        super.init(nibName: nil, bundle: nil)

        let discover = DiscoverRouter.createModule(dependencies: dependencies)
        discoverInput = discover.input

        var roots: [MainTab: UIViewController] = [
            .home: HomeRouter.createModule(dependencies: dependencies),
            .discover: discover.viewController,
            .reservations: ReservationsRouter.createModule(dependencies: dependencies),
            .profile: ProfileRouter.createModule(dependencies: dependencies)
        ]

        // Sekmeler her oturumda yeniden kurulur; rol oturum açan hesaptan okunur.
        let role = dependencies.authService.currentAccount?.role ?? .user
        switch role {
        case .admin: roots[.management] = AdminPanelRouter.createModule(dependencies: dependencies)
        case .owner: roots[.management] = OwnerPanelRouter.createModule(dependencies: dependencies)
        case .user: break
        }

        viewControllers = MainTab.allCases.compactMap { tab in
            guard let root = roots[tab] else { return nil }
            let navigationController = NestoNavigationController(rootViewController: root)
            let isOwnerPanel = tab == .management && role == .owner
            navigationController.tabBarItem = UITabBarItem(
                title: isOwnerPanel ? "İşletmem" : tab.title,
                image: UIImage(systemName: isOwnerPanel ? "storefront" : tab.symbolName),
                selectedImage: UIImage(systemName: isOwnerPanel ? "storefront.fill" : tab.selectedSymbolName)
            )
            return navigationController
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - TabNavigating

    func showDiscover(features: Set<TableFeature>) {
        discoverInput?.apply(features: features)
        select(.discover)
    }

    func showReservations() {
        select(.reservations)
    }

    // MARK: - Helpers

    /// Sekmeyi seçer ve o sekmenin stack'ini köküne döndürür.
    private func select(_ tab: MainTab) {
        // Mevcut sekmede açık akış (detay > masa > saat) varsa kapatılır.
        (selectedViewController as? UINavigationController)?.popToRootViewController(animated: false)
        selectedIndex = tab.rawValue
        (selectedViewController as? UINavigationController)?.popToRootViewController(animated: false)
    }
}
