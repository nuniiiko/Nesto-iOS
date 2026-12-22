//
//  BaseViewController.swift
//  Nesto
//

import Combine
import SwiftUI
import UIKit

/// SwiftUI view'larını UIKit navigasyon akışında kullanılabilir hale getiren temel controller.
///
/// Ekranlar SwiftUI ile çizilir, geçişler ise router üzerinden UIKit'in
/// `UINavigationController`'ı ile yapılır. iOS 26'da navigation bar ve tab bar
/// Liquid Glass görünümünü sistemden otomatik alır.
///
/// - Parameters:
///   - Content: Sarmalanacak SwiftUI view tipi.
///   - ViewModel: Ekranı besleyen view model tipi.
class BaseViewController<Content: View, ViewModel: BaseViewModelProtocol>: UIHostingController<Content> {

    // MARK: - Properties

    /// Ekranın view model referansı.
    let viewModel: ViewModel

    /// Ekrana özel UIKit ayarlarının (arama çubuğu, bar butonları) abonelikleri.
    var cancellables = Set<AnyCancellable>()

    /// Başlığın büyük mü yoksa satır içi mi gösterileceği.
    private let largeTitleDisplayMode: UINavigationItem.LargeTitleDisplayMode

    /// Koyu masa sahnesiyle açılan ekranlarda (ana sayfa, giriş) navigation bar gizlenir.
    private let hidesNavigationBar: Bool

    // MARK: - Init

    /// - Parameters:
    ///   - contentView: Ekranın SwiftUI görünümü.
    ///   - viewModel: Görünümü besleyen view model.
    ///   - title: Navigation bar başlığı.
    ///   - largeTitle: Sekmelerin kök ekranlarında büyük başlık kullanılır.
    ///   - hidesTabBar: Akış ekranlarında (detay, masa, saat) alt sekmeler gizlenir.
    ///   - hidesNavigationBar: Ekran koyu bir sahneyle açılıyorsa bar gizlenir, durum çubuğu açık renk olur.
    init(
        contentView: Content,
        viewModel: ViewModel,
        title: String? = nil,
        largeTitle: Bool = false,
        hidesTabBar: Bool = false,
        hidesNavigationBar: Bool = false
    ) {
        self.viewModel = viewModel
        self.largeTitleDisplayMode = largeTitle ? .always : .never
        self.hidesNavigationBar = hidesNavigationBar
        super.init(rootView: contentView)
        self.title = title
        self.hidesBottomBarWhenPushed = hidesTabBar
    }

    /// Storyboard desteklenmiyor; ekranlar koddan kuruluyor.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Status Bar

    override var preferredStatusBarStyle: UIStatusBarStyle {
        hidesNavigationBar ? .lightContent : .default
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = NestoColor.backgroundUIColor
        navigationItem.largeTitleDisplayMode = largeTitleDisplayMode
        // Aktif ekran view model üzerinden router'a bildiriliyor.
        viewModel.setViewController(self)
        viewModel.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if hidesNavigationBar {
            navigationController?.setNavigationBarHidden(true, animated: animated)
        }
        viewModel.viewWillAppear()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Sonraki ekran bar'ı görünür bulur.
        if hidesNavigationBar {
            navigationController?.setNavigationBarHidden(false, animated: animated)
        }
    }
}
