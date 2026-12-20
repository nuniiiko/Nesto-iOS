//
//  HomeViewController.swift
//  Nesto
//

import SwiftUI
import UIKit

/// Ana sayfanın UIKit tarafındaki taşıyıcısı.
///
/// Ana sayfa koyu bir sahneyle açıldığı için navigation bar gizlenir ve
/// durum çubuğu açık renk olur. Başka ekrana geçerken bar geri gelir.
final class HomeViewController<ViewModel: HomeViewModelInterface>: BaseViewController<HomeView<ViewModel>, ViewModel> {

    // MARK: - Status Bar

    override var preferredStatusBarStyle: UIStatusBarStyle {
        .lightContent
    }

    // MARK: - Lifecycle

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }
}
