//
//  Kishi_TeishiApp.swift
//  Kishi-Teishi
//
//  Created by MiyamotoNao on 2026/07/13.
//

import SwiftUI
import SwiftData

@main
struct Kishi_TeishiApp: App {
    init() { AtlasChrome.apply() }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(PurchaseManager.shared)
                .task { await PurchaseManager.shared.loadProducts() }
                // 3Dスタジオを裏で準備しておく(初回に3Dを開くまでの待ち時間を減らす)
                .task { StudioEngine.shared.prepare() }
        }
        .modelContainer(for: [MuscleProgress.self, AnswerLog.self])
    }
}
