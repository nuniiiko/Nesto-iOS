//
//  HomeViewController.swift
//  Nesto
//

import UIKit

/// Ana sayfanın UIKit tarafındaki taşıyıcısı.
///
/// Ekran koyu bir sahneyle açıldığı için `HomeRouter` onu `hidesNavigationBar: true` ile kurar;
/// bar'ı gizleme ve açık renk durum çubuğu `BaseViewController`'dadır.
final class HomeViewController<ViewModel: HomeViewModelInterface>: BaseViewController<HomeView<ViewModel>, ViewModel> { }
