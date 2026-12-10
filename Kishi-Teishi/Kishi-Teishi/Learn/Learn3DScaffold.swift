//
//  Learn3DScaffold.swift
//  Kishi-Teishi
//
//  「学ぶ」の3D画面(ガイド学習・付着マップ・層めくり)の共通の枠。
//  上に3D(画面の半分)、下に説明パネル、最下部に操作ボタン。描画は学ぶ専用の描画部品(StudioEngine.learn)を使う。
//

import SwiftUI

struct Learn3DScaffold<Panel: View, Bar: View>: View {
    @ObservedObject var engine: StudioEngine
    let host: UUID
    /// 読み上げ用の3Dの説明
    let label: String
    /// 描画部品をこの画面に移した後に呼ぶ(表示する内容を渡す)
    let onShow: () -> Void
    @ViewBuilder let panel: () -> Panel
    @ViewBuilder let bar: () -> Bar

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                QuizStudioCanvas(engine: engine, host: host, identifier: "learn.3d", label: label,
                                 height: max(240, geo.size.height * 0.5),
                                 hint: "3Dは読み上げに対応していません。下のパネルで同じ内容を確認できます")
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) { panel() }
                        .padding(Metrics.padding)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                bar()
            }
        }
        .background(Palette.paper)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackDisabled()   // 3Dを回す指の動きで前の画面に戻らないように
        .onAppear {
            engine.attach(host: host)
            applyTheme()
            engine.setReduceMotion(reduceMotion)
            onShow()
        }
        .onChange(of: colorScheme) { _, _ in applyTheme() }
    }

    private func applyTheme() {
        engine.setTheme(dark: colorScheme == .dark, scale: 1.0, highContrast: contrast == .increased)
    }
}

/// 学ぶの画面の下部の操作ボタン(戻る・進む)
struct LearnStepBar: View {
    let backTitle: String
    let nextTitle: String
    let progress: String?
    let canGoBack: Bool
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: back) {
                Label(backTitle, systemImage: "chevron.left")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
            }
            .buttonStyle(.bordered)
            .disabled(!canGoBack)
            if let progress {
                Text(progress)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
            Button(action: next) {
                Label(nextTitle, systemImage: "chevron.right")
                    .labelStyle(TrailingIconLabelStyle())
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

/// アイコンを文字の後ろに置く(「次へ ›」)
struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) { configuration.title; configuration.icon }
    }
}

/// 監修前のコンテンツの注意(開発版でだけ表示される内容)
struct DraftContentNotice: View {
    var body: some View {
        Label("監修前の内容です。教科書での確認が済むまで、リリース版には表示されません。", systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Palette.caution)
    }
}

/// 筋の情報の1行(起始・停止・作用など。色付きの見出し)
struct LearnInfoRow: View {
    let title: String
    let text: String
    var tint: Color = .secondary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(.footnote.bold())
                .foregroundStyle(tint)
                .frame(width: 64, alignment: .leading)
            Text(text.isEmpty ? "—" : text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}
