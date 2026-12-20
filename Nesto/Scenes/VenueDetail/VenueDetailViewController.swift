//
//  VenueDetailViewController.swift
//  Nesto
//

import UIKit

/// Mekân detayının UIKit tarafındaki taşıyıcısı.
///
/// Fotoğraf ekranın en üstünden başladığı için başlık boştur; geri butonu
/// iOS 26'da cam bir düğme olarak fotoğrafın üstünde durur.
final class VenueDetailViewController<ViewModel: VenueDetailViewModelInterface>: BaseViewController<VenueDetailView<ViewModel>, ViewModel> {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.backButtonDisplayMode = .minimal
    }
}
