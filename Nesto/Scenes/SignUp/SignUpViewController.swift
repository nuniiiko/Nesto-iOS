//
//  SignUpViewController.swift
//  Nesto
//

import UIKit

/// Kayıt ekranının UIKit tarafındaki taşıyıcısı.
///
/// Ekranın kendine özgü bir UIKit ayarı yoktur; diğer ekranlarla aynı şablonu korumak için ayrı tiptir.
final class SignUpViewController<ViewModel: SignUpViewModelInterface>: BaseViewController<SignUpView<ViewModel>, ViewModel> { }
