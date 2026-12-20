//
//  TablesViewController.swift
//  Nesto
//

import UIKit

/// Masa seçimi ekranının UIKit tarafındaki taşıyıcısı.
///
/// Görünüm SwiftUI'da yazıldığı için controller yalnızca `BaseViewController`
/// üzerinden yaşam döngüsünü yönetir.
final class TablesViewController<ViewModel: TablesViewModelInterface>: BaseViewController<TablesView<ViewModel>, ViewModel> { }
