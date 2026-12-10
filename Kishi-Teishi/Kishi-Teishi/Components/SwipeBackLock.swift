//
//  SwipeBackLock.swift
//  Kishi-Teishi
//
//  3Dを指で回す画面では、右スワイプで前の画面に戻る操作を止める(戻るのは左上のボタンで)。
//  画面を離れると元に戻す。
//

import SwiftUI
import UIKit

private struct SwipeBackLock: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        private weak var locked: UINavigationController?

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            locked = navigationController
            setSwipeBack(false)
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            setSwipeBack(true)
        }

        private func setSwipeBack(_ enabled: Bool) {
            locked?.interactivePopGestureRecognizer?.isEnabled = enabled
            // iOS 26 からは画面の途中からのスワイプでも戻るので、そちらも止める
            if #available(iOS 26.0, *) { locked?.interactiveContentPopGestureRecognizer?.isEnabled = enabled }
        }
    }
}

extension View {
    func swipeBackDisabled() -> some View {
        background(SwipeBackLock().frame(width: 0, height: 0).accessibilityHidden(true))
    }
}
