//
//  LoginViewController.swift
//  Nesto
//

import UIKit

/// Giriş ekranının UIKit tarafındaki taşıyıcısı.
///
/// Ekran koyu masa sahnesiyle açıldığı için `LoginRouter` onu `hidesNavigationBar: true` ile kurar;
/// kayıt ekranına geçerken bar geri gelir.
final class LoginViewController<ViewModel: LoginViewModelInterface>: BaseViewController<LoginView<ViewModel>, ViewModel> { }
