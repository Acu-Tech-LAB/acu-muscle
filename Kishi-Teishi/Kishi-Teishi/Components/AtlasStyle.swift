//
//  AtlasStyle.swift
//  Kishi-Teishi
//
//  見た目の方向「解剖図譜」: 生成りの紙、明朝の見出し、細い罫、差し色は筋の赤。
//  色に意味のある部分(起始・停止、神経の金、正解・不正解、選択の青)は DesignTokens のまま。
//

import SwiftUI
import UIKit

extension Palette {
    /// 画面の地(紙)
    static let paper = adaptive(light: 0xF4F0E7, dark: 0x121318)
    /// 紙の上の面
    static let surface = adaptive(light: 0xFFFCF6, dark: 0x1D1F26)
    /// 細い罫。コントラストを上げる設定では濃くする
    static let hairline = Color(UIColor { t in
        let ink: UIColor = t.userInterfaceStyle == .dark ? .white : UIColor(red: 0.18, green: 0.13, blue: 0.10, alpha: 1)
        return ink.withAlphaComponent(t.accessibilityContrast == .high ? 0.45 : 0.10)
    })
    /// 主役のカード(筋の深い赤から墨へ)
    static let heroTop = Color(red: 0.55, green: 0.13, blue: 0.11)
    static let heroBottom = Color(red: 0.20, green: 0.08, blue: 0.09)

    private static func adaptive(light: Int, dark: Int) -> Color {
        Color(UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
}

extension Font {
    /// 明朝の見出し。文字の大きさの設定に追従する
    static func mincho(_ size: CGFloat, relativeTo style: TextStyle) -> Font {
        .custom("HiraMinProN-W6", size: size, relativeTo: style)
    }
}

/// ナビゲーションの見出しも明朝にする(起動時に1回)
enum AtlasChrome {
    static func apply() {
        func font(_ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont? {
            UIFont(name: "HiraMinProN-W6", size: size).map { UIFontMetrics(forTextStyle: style).scaledFont(for: $0) }
        }
        let bar = UINavigationBar.appearance()
        if let large = font(32, .largeTitle) { bar.largeTitleTextAttributes = [.font: large] }
        if let inline = font(17, .headline) { bar.titleTextAttributes = [.font: inline] }
    }
}

extension View {
    /// 紙の上の面(角丸と細い罫)
    func atlasCard(radius: CGFloat = Metrics.cardRadius) -> some View {
        background(Palette.surface, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Palette.hairline).allowsHitTesting(false))
    }

    /// 一覧(List)の地を紙にする。行には listRowBackground(Palette.surface) を付ける
    func atlasList() -> some View {
        scrollContentBackground(.hidden).background(Palette.paper)
    }

    /// 広い画面で行が伸びすぎないようにする
    func atlasColumn() -> some View {
        frame(maxWidth: 760).frame(maxWidth: .infinity)
    }
}

/// 節の見出し(明朝と、左の短い赤い罫)
struct AtlasHeading: View {
    let title: String
    var note: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Capsule().fill(Palette.brand).frame(width: 3, height: 18).accessibilityHidden(true)
                Text(title).font(.mincho(20, relativeTo: .title3))
            }
            if let note { Text(note).font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// 主役のカードの地模様(等高線のような弧)。飾りなので読み上げない
struct AtlasContours: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width * 0.92, y: size.height * 1.15)
            for i in 1...9 {
                let r = CGFloat(i) * 34
                let rect = CGRect(x: center.x - r * 1.25, y: center.y - r, width: r * 2.5, height: r * 2)
                context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.09)), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
