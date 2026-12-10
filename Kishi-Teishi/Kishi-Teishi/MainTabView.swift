//
//  MainTabView.swift
//  Kishi-Teishi
//
//  タブ構成(UI/UX再設計計画 3-1)
//  学ぶ  … 今日の学習・3Dで学ぶ(ガイド学習・付着マップ・神経マップ・3D起始・停止・3D骨指標・層めくり)・続きから・要約
//  3D    … 3Dスタジオ(全身。筋・神経へ切替)
//  事典  … 筋・骨・神経を検索して調べる
//  クイズ … 出題モードの選択・解答・結果
//  記録  … 進捗・設定・ライセンス
//

import SwiftUI

enum AppTab: Int, Hashable, CaseIterable {
    case learn, studio, library, quiz, record

    var title: String {
        switch self {
        case .learn: return "学ぶ"
        case .studio: return "3D"
        case .library: return "事典"
        case .quiz: return "クイズ"
        case .record: return "記録"
        }
    }

    var icon: String {
        switch self {
        case .learn: return "sparkles"
        case .studio: return "cube.transparent"
        case .library: return "books.vertical"
        case .quiz: return "checkmark.circle"
        case .record: return "chart.bar"
        }
    }
}

struct MainTabView: View {
    @State private var selectedTab: AppTab = .learn
    @State private var showPlans = false
    @Environment(PurchaseManager.self) private var purchases

    var body: some View {
        Group {
        if !purchases.hasResolvedEntitlements {
            ProgressView("購入状態を確認しています…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab)
                .tabItem { Label(AppTab.learn.title, systemImage: AppTab.learn.icon) }
                .tag(AppTab.learn)
            Group {
                if purchases.hasAccess { StudioView(mode: .body, embedded: true) }
                else if let muscle = freeDefaultUpperArmMuscle {
                    StudioView(mode: .muscle(muscle), embedded: true, freeUpperArmPreview: true)
                } else { ProgressView("上腕モデルを準備しています") }
            }
                .tabItem { Label(AppTab.studio.title, systemImage: AppTab.studio.icon) }
                .tag(AppTab.studio)
            LibraryView()
                .allowsHitTesting(purchases.hasAccess)
                .accessibilityHidden(!purchases.hasAccess)
                .overlay {
                    if !purchases.hasAccess {
                        PremiumLockOverlay(feature: "筋・骨・神経の事典") { showPlans = true }
                    }
                }
                .tabItem { Label(AppTab.library.title, systemImage: AppTab.library.icon) }
                .tag(AppTab.library)
            Group {
                if purchases.hasAccess { QuizHomeView(isEmbeddedInTab: true) }
                else { QuizHomeView(isEmbeddedInTab: true, freePreview: true) }
            }
                .tabItem { Label(AppTab.quiz.title, systemImage: AppTab.quiz.icon) }
                .tag(AppTab.quiz)
            RecordView()
                .allowsHitTesting(purchases.hasAccess)
                .accessibilityHidden(!purchases.hasAccess)
                .overlay {
                    if !purchases.hasAccess {
                        PremiumLockOverlay(feature: "学習記録") { showPlans = true }
                    }
                }
                .tabItem { Label(AppTab.record.title, systemImage: AppTab.record.icon) }
                .tag(AppTab.record)
        }
        .tint(Palette.brand)
        .sheet(isPresented: $showPlans) {
            NavigationStack { PremiumOfferView() }
        }
        .onChange(of: purchases.hasAccess) { _, hasAccess in
            if hasAccess { showPlans = false }
        }
        }
        }
    }

    private var freeDefaultUpperArmMuscle: MuscleItem? {
        MuscleStore.shared.muscles.first { $0.id == "muscle_0051" }
    }
}

#Preview {
    MainTabView()
}
