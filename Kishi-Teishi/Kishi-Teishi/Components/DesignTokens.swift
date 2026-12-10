//
//  DesignTokens.swift
//  Kishi-Teishi
//
//  色・寸法の基準(UI/UX再設計計画 6章)。色に意味を持たせ、全画面で同じにする。
//  文字は Dynamic Type のスタイル(.body / .subheadline / .footnote)を使い、固定サイズや caption2 は使わない。
//

import SwiftUI

enum Palette {
    /// 骨(象牙色)
    static let bone = Color(red: 0.91, green: 0.89, blue: 0.84)
    /// 筋(赤)
    static let muscle = Color(red: 0.86, green: 0.15, blue: 0.15)
    /// 神経(金)
    static let nerve = Color(red: 0.96, green: 0.72, blue: 0.0)
    /// 選択・強調(青)
    static let select = Color(red: 0.15, green: 0.39, blue: 0.92)
    /// 正解(緑。記号と併用)
    static let correct = Color(red: 0.09, green: 0.60, blue: 0.30)
    /// 誤答(橙。筋の赤と区別する。記号と併用)
    static let incorrect = Color(red: 0.92, green: 0.45, blue: 0.05)
    /// 注意・監修前
    static let caution = Color.orange
    /// 起始・停止のラベル
    static let origin = Color(red: 0.85, green: 0.42, blue: 0.05)
    static let insertion = Color(red: 0.05, green: 0.50, blue: 0.55)
    /// ブランド(ロゴ・主要ボタンのみ)
    static let brand = Color(red: 0.88, green: 0.22, blue: 0.18)
}

enum Metrics {
    /// タップできる部品の最小の大きさ
    static let minTap: CGFloat = 44
    static let cardRadius: CGFloat = 16
    static let buttonRadius: CGFloat = 12
    static let padding: CGFloat = 16
}

/// 3D の上に重ねる浮きボタン(44pt、すりガラスの背景で3Dの上でも読める)
struct FloatingIconButton: View {
    let systemImage: String
    let label: String
    var isOn: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .frame(width: Metrics.minTap, height: Metrics.minTap)
                .background(isOn ? AnyShapeStyle(Palette.select) : AnyShapeStyle(.regularMaterial), in: Circle())
                .foregroundStyle(isOn ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// 3D の上に重ねる文字ボタン(44pt)
struct FloatingTextButton: View {
    let title: String
    var isOn: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .frame(minWidth: Metrics.minTap, minHeight: Metrics.minTap)
                .background(isOn ? AnyShapeStyle(Palette.select) : AnyShapeStyle(.regularMaterial), in: Capsule())
                .foregroundStyle(isOn ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
