//
//  HomeBackdrop.swift
//  Kishi-Teishi
//
//  ホーム画面の見た目(暗い地、筋ごとに色分けした日替わりの図、ガラス調の面)。
//  ホームだけは端末の外観設定にかかわらず暗い画面にする。
//  図は tools/home_figure で3Dモデルから書き出したもの(CC BY-SA 4.0)。
//

import SwiftUI
import Combine

enum HomeStyle {
    static let accent = Color(red: 1.0, green: 0.42, blue: 0.36)
    static let accentSoft = Color(red: 1.0, green: 0.70, blue: 0.67)
    static let buttonTop = Color(red: 0.93, green: 0.24, blue: 0.20)
    static let buttonBottom = Color(red: 0.70, green: 0.12, blue: 0.10)
    static let glow = Color(red: 1.0, green: 0.20, blue: 0.15)
}

/// 背景の筋肉図は日替わり(10枚を順に使う)
enum HomeArt {
    static let count = 10

    static func name(for date: Date, calendar: Calendar = .current) -> String {
        var index = ((calendar.ordinality(of: .day, in: .era, for: date) ?? 1) - 1) % count
        #if DEBUG
        // 確認用: 起動引数 --home-art 3 で図を指定する
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "--home-art"), i + 1 < args.count, let n = Int(args[i + 1]), (1...count).contains(n) { index = n - 1 }
        #endif
        return String(format: "HomeArt%02d", index + 1)
    }
}

struct HomeBackdrop: View {
    let regular: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathing = false
    @State private var today = Date()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            // 横向きは中央に全体を収め、縦向きは右へ大きくはみ出させる
            let wide = w > h && w >= 700
            let figureWidth = wide ? min(w * 0.50, h * 0.64) : (regular ? min(w * 0.82, h * 0.66) : w * 0.92)
            ZStack(alignment: .topLeading) {
                RadialGradient(colors: [Color(red: 0.30, green: 0.08, blue: 0.08), Color(red: 0.09, green: 0.04, blue: 0.05), Color(red: 0.025, green: 0.025, blue: 0.035)],
                               center: UnitPoint(x: 0.75, y: 0.28), startRadius: 0, endRadius: max(w, h) * 0.75)
                ZStack {
                    // 背後の赤い光。ゆっくり強弱をつける(視差効果を減らす設定では止める)
                    Ellipse().fill(HomeStyle.glow)
                        .frame(width: figureWidth * 0.62, height: figureWidth)
                        .blur(radius: 90)
                        .opacity(breathing ? 0.42 : 0.22)
                    Image(decorative: HomeArt.name(for: today))
                        .resizable().scaledToFit()
                        .mask(LinearGradient(stops: [.init(color: .black, location: 0.72), .init(color: .clear, location: 0.98)],
                                             startPoint: .top, endPoint: .bottom))
                }
                .frame(width: figureWidth)
                .offset(x: wide ? w * 0.48 - figureWidth / 2 : w - figureWidth * (regular ? 0.86 : 0.70),
                        y: wide ? h * 0.08 : (regular ? 84 : 10))
                .opacity(regular || wide ? 1 : 0.55)
                // 左側の文字を読みやすくする
                LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .leading, endPoint: .center)
            }
            .frame(width: w, height: h, alignment: .topLeading)
            .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        // 日付が変わったら(開いたままでも、戻ってきたときも)図を差し替える
        .onChange(of: scenePhase) { _, phase in if phase == .active { today = Date() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in today = Date() }
        .onAppear {
            today = Date()
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 3.6).repeatForever(autoreverses: true)) { breathing = true }
        }
    }
}

private struct GlassCard: ViewModifier {
    let radius: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .background {
                if reduceTransparency || contrast == .increased {
                    shape.fill(Color(red: 0.11, green: 0.09, blue: 0.10))
                } else {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(.black.opacity(0.22))
                }
            }
            .overlay(shape.strokeBorder(.white.opacity(contrast == .increased ? 0.5 : 0.16)).allowsHitTesting(false))
            .contentShape(shape)
    }
}

extension View {
    func glassCard(radius: CGFloat) -> some View { modifier(GlassCard(radius: radius)) }
}
