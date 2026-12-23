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

/// Uygulamanın sekmeleri. Hangilerinin görüneceğini `visible(for:)` belirler.
enum MainTab: CaseIterable {
    case home
    case discover
    case reservations
    case profile
    /// Yönetici için "Yönetim", işletme sahibi için "İşletmem".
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

    /// Rolün gördüğü sekmeler, soldan sağa. Masa ayırtma ekranları yalnızca kullanıcılar içindir.
    static func visible(for role: AccountRole) -> [MainTab] {
        switch role {
        case .user: return [.home, .discover, .reservations, .profile]
        case .owner, .admin: return [.management, .profile]
        }
    }
}

// MARK: - MainTabBarController

/// Oturum açan hesabın rolüne göre sekmeleri kurar. Her sekme kendi navigation stack'ine sahiptir.
final class MainTabBarController: UITabBarController, TabNavigating {

    // MARK: - Properties

    /// Sekme çubuğundaki sırayla bu oturumun sekmeleri.
    private let visibleTabs: [MainTab]

    /// Ana sayfadan filtreyle gelindiğinde Keşfet ekranına filtreyi iletmek için.
    private weak var discoverInput: DiscoverModuleInput?

    // MARK: - Init

    init(dependencies: AppDependencies) {
        // Sekmeler her oturumda ve rol değiştiğinde yeniden kurulur; rol oturum açan hesaptan okunur.
        let role = dependencies.authService.currentAccount?.role ?? .user
        visibleTabs = MainTab.visible(for: role)
        super.init(nibName: nil, bundle: nil)

        viewControllers = visibleTabs.map { tab in
            let root = makeRoot(for: tab, role: role, dependencies: dependencies)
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

    private func makeRoot(for tab: MainTab, role: AccountRole, dependencies: AppDependencies) -> UIViewController {
        switch tab {
        case .home:
            return HomeRouter.createModule(dependencies: dependencies)
        case .discover:
            let discover = DiscoverRouter.createModule(dependencies: dependencies)
            discoverInput = discover.input
            return discover.viewController
        case .reservations:
            return ReservationsRouter.createModule(dependencies: dependencies)
        case .profile:
            return ProfileRouter.createModule(dependencies: dependencies)
        case .management:
            return role == .admin
                ? AdminPanelRouter.createModule(dependencies: dependencies)
                : OwnerPanelRouter.createModule(dependencies: dependencies)
        }
    }

    /// Sekmeyi seçer ve o sekmenin stack'ini köküne döndürür. Bu rolde görünmeyen sekme yok sayılır.
    private func select(_ tab: MainTab) {
        guard let index = visibleTabs.firstIndex(of: tab) else { return }
        // Mevcut sekmede açık akış (detay > masa > saat) varsa kapatılır.
        (selectedViewController as? UINavigationController)?.popToRootViewController(animated: false)
        selectedIndex = index
        (selectedViewController as? UINavigationController)?.popToRootViewController(animated: false)
    }
}
