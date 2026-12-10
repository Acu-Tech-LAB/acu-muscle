//
//  BodyExplorer.swift
//  Kishi-Teishi
//
//  3Dタブ(全身)の操作部品。左=表示(ラベル・組織の表示と濃さ)、右=視点、下=画面の中央にある構造。
//

import SwiftUI

/// 全身の表示設定。初期値は studio.html の display と同じ(皮膚20%・筋膜25%・ほかは100%)
struct BodyDisplaySettings: Equatable, Encodable {
    struct Layer: Equatable, Encodable {
        var on = true
        var opacity = 1.0
    }
    struct Labels: Equatable, Encodable {
        var on = false
        var bone = true, muscle = true, nerve = true, artery = true, vein = true
    }

    var layers: [String: Layer] = [
        "skin": Layer(opacity: 0.2), "fascia": Layer(opacity: 0.25), "muscle": Layer(),
        "bone": Layer(), "nerve": Layer(), "vessel": Layer(),
    ]
    var labels = Labels()

    /// 一覧に出す順(表層から)
    static let layerOrder: [(id: String, title: String)] = [
        ("skin", "皮膚"), ("fascia", "筋膜"), ("muscle", "筋肉"), ("nerve", "神経"), ("vessel", "血管"), ("bone", "骨"),
    ]
}

/// 画面の中央にある構造の種類
enum BodyKind: String, CaseIterable, Identifiable {
    case bone, muscle, nerve, artery, vein
    var id: String { rawValue }
    var title: String { ["bone": "骨", "muscle": "筋", "nerve": "神経", "artery": "動脈", "vein": "静脈"][rawValue]! }
    var labelTitle: String { self == .muscle ? "筋肉" : title }
    var color: Color {
        switch self {
        case .bone: return Palette.bone
        case .muscle: return Palette.muscle
        case .nerve: return Palette.nerve
        case .artery: return Color(red: 0.89, green: 0.15, blue: 0.24)
        case .vein: return Color(red: 0.18, green: 0.38, blue: 0.84)
        }
    }
    var labelKeyPath: WritableKeyPath<BodyDisplaySettings.Labels, Bool> {
        switch self {
        case .bone: return \.bone
        case .muscle: return \.muscle
        case .nerve: return \.nerve
        case .artery: return \.artery
        case .vein: return \.vein
        }
    }
}

struct CenterStructure: Equatable, Identifiable {
    let key: String
    let name: String
    var id: String { key }
}

private struct MenuBox: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.08)))
    }
}

// MARK: - 左: 表示メニュー
struct BodyDisplayMenu: View {
    @Binding var settings: BodyDisplaySettings
    @Binding var isOpen: Bool
    let onFullAtlas: () -> Void
    @State private var showLabels = true
    @State private var showTissues = true

    @ScaledMetric(relativeTo: .subheadline) private var menuWidth: CGFloat = 232

    var body: some View {
        if isOpen {
            VStack(spacing: 0) {
                Button { isOpen = false } label: {
                    HStack {
                        Text("表示メニュー").font(.subheadline.bold())
                        Spacer()
                        Image(systemName: "chevron.left").font(.footnote.bold())
                    }
                    .frame(minHeight: Metrics.minTap).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("表示メニューを閉じる")
                .padding(.horizontal, 12)
                Divider()
                ViewThatFits(in: .vertical) {
                    sections
                    ScrollView { sections }
                }
            }
            .frame(width: min(menuWidth, 300))
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .modifier(MenuBox())
        } else {
            FloatingIconButton(systemImage: "sidebar.left", label: "表示メニューを開く") { isOpen = true }
        }
    }

    /// シートで出すとき(iPhone)の中身
    var sheetBody: some View {
        ScrollView { sections }
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: $settings.labels.on) { disclosure("ラベルの表示", isOpen: $showLabels) }
                .accessibilityIdentifier("studio.labels")
            if showLabels {
                VStack(spacing: 0) {
                    ForEach(BodyKind.allCases) { kind in
                        Toggle(isOn: $settings.labels[dynamicMember: kind.labelKeyPath]) {
                            HStack(spacing: 6) {
                                Circle().fill(kind.color).frame(width: 10, height: 10).accessibilityHidden(true)
                                Text(kind.labelTitle).font(.subheadline)
                            }
                        }
                        .disabled(!settings.labels.on)
                        .frame(minHeight: Metrics.minTap)
                    }
                }
                .padding(.leading, 14)
            }
            Divider().padding(.vertical, 4)
            disclosure("組織と表示", isOpen: $showTissues)
            if showTissues {
                ForEach(BodyDisplaySettings.layerOrder, id: \.id) { layerRow($0.id, $0.title) }
            }
            Divider().padding(.vertical, 4)
            Button(action: onFullAtlas) {
                Label("詳細な全身アトラス(英語表記)", systemImage: "cube.transparent")
                    .font(.footnote.weight(.semibold))
                    .multilineTextAlignment(.leading)
            }
            .frame(minHeight: Metrics.minTap)
        }
        .controlSize(.small)
        .padding(.horizontal, 12).padding(.vertical, 8)
    }

    private func disclosure(_ title: String, isOpen: Binding<Bool>) -> some View {
        Button { isOpen.wrappedValue.toggle() } label: {
            HStack(spacing: 4) {
                Image(systemName: isOpen.wrappedValue ? "chevron.down" : "chevron.right").font(.caption.bold()).frame(width: 14)
                Text(title).font(.subheadline.weight(.semibold))
                Spacer(minLength: 0)
            }
            .frame(minHeight: Metrics.minTap).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOpen.wrappedValue ? "開いています" : "閉じています")
    }

    private func layerRow(_ id: String, _ title: String) -> some View {
        let layer = Binding(get: { settings.layers[id] ?? .init() }, set: { settings.layers[id] = $0 })
        return VStack(spacing: 0) {
            Toggle(title, isOn: layer.on).font(.subheadline).frame(minHeight: Metrics.minTap)
            HStack(spacing: 6) {
                Slider(value: layer.opacity, in: 0...1, step: 0.05)
                    .disabled(!layer.wrappedValue.on)
                    .accessibilityLabel("\(title)の不透明度")
                Text("\(Int((layer.wrappedValue.opacity * 100).rounded()))%")
                    .font(.caption).monospacedDigit().lineLimit(1).fixedSize().frame(minWidth: 38, alignment: .trailing)
                    .foregroundStyle(layer.wrappedValue.on ? .primary : .secondary)
            }
        }
        .padding(.leading, 14)
    }
}

// MARK: - 右: 視点メニュー
struct BodyCameraMenu: View {
    let engine: StudioEngine
    @Binding var isOpen: Bool

    var body: some View {
        if isOpen {
            ViewThatFits(in: .vertical) {
                rows
                ScrollView { rows }
            }
            .frame(width: 112)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .modifier(MenuBox())
        } else {
            FloatingIconButton(systemImage: "camera.rotate", label: "視点メニューを開く") { isOpen = true }
        }
    }

    private var rows: some View {
        VStack(spacing: 6) {
            Button { isOpen = false } label: {
                HStack {
                    Text("視点").font(.subheadline.bold())
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.bold())
                }
                .frame(minHeight: Metrics.minTap).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("視点メニューを閉じる")
            pair(("前", "front", "前から見る"), ("後", "back", "後ろから見る"))
            pair(("右", "right", "体の右側から見る"), ("左", "left", "体の左側から見る"))
            pair(("上", "top", "上から見る"), ("下", "bottom", "下から見る"))
            Divider()
            Text("回転").font(.caption).foregroundStyle(.secondary)
            key("chevron.up", "上へ回す") { engine.orbit(azimuth: 0, polar: -15) }
            HStack(spacing: 6) {
                key("chevron.left", "左へ回す") { engine.orbit(azimuth: -15, polar: 0) }
                key("chevron.right", "右へ回す") { engine.orbit(azimuth: 15, polar: 0) }
            }
            key("chevron.down", "下へ回す") { engine.orbit(azimuth: 0, polar: 15) }
            Divider()
            Text("拡大縮小").font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 6) {
                key("minus", "縮小") { engine.zoom(1.25) }
                key("plus", "拡大") { engine.zoom(0.8) }
            }
            Divider()
            Button { engine.resetView() } label: {
                Label("戻す", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
            }
            .accessibilityLabel("視点を戻す")
        }
        .padding(.horizontal, 8).padding(.bottom, 8)
    }

    private func pair(_ a: (String, String, String), _ b: (String, String, String)) -> some View {
        HStack(spacing: 6) {
            ForEach([a, b], id: \.1) { item in
                Button { engine.setView(item.1) } label: {
                    Text(item.0).font(.subheadline.weight(.semibold)).frame(width: 44, height: 44)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.2)
            }
        }
    }

    private func key(_ image: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: image).font(.body.weight(.semibold)).frame(width: 44, height: 44)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - 下: 中央にある構造
struct BodyCenterBar: View {
    let lists: [BodyKind: [CenterStructure]]
    let selectedKey: String?
    @Binding var isOpen: Bool
    let onPick: (String) -> Void
    @State private var more: BodyKind?
    @ScaledMetric(relativeTo: .subheadline) private var kindWidth: CGFloat = 52

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { isOpen.toggle() } label: {
                HStack {
                    Image(systemName: "scope")
                    Text("画面の中央にある組織").font(.subheadline.bold())
                    Spacer()
                    Image(systemName: isOpen ? "chevron.down" : "chevron.up").font(.footnote.bold())
                }
                .frame(minHeight: Metrics.minTap).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "開いています" : "閉じています")
            if isOpen {
                ForEach(BodyKind.allCases) { row($0) }
            }
        }
        .padding(.horizontal, 12)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .modifier(MenuBox())
        .sheet(item: $more) { kind in
            NavigationStack {
                List(Array((lists[kind] ?? []).enumerated()), id: \.element.id) { i, item in
                    Button {
                        onPick(item.key); more = nil
                    } label: {
                        Text("\(i + 1). \(item.name)").foregroundStyle(.primary)
                    }
                }
                .navigationTitle("中央にある\(kind.title)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("閉じる") { more = nil } } }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func row(_ kind: BodyKind) -> some View {
        let items = lists[kind] ?? []
        return HStack(spacing: 8) {
            HStack(spacing: 4) {
                Circle().fill(kind.color).frame(width: 8, height: 8).accessibilityHidden(true)
                Text(kind.title).font(.subheadline.bold()).lineLimit(1).fixedSize()
            }
            .frame(width: kindWidth, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if items.isEmpty { Text("なし").font(.footnote).foregroundStyle(.secondary) }
                    ForEach(Array(items.prefix(5).enumerated()), id: \.element.id) { i, item in
                        Button { onPick(item.key) } label: {
                            Text("\(i + 1). \(item.name)")
                                .font(.footnote.weight(.semibold))
                                .lineLimit(1)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 32)
                                .background(selectedKey == item.key ? AnyShapeStyle(Color.green.opacity(0.35)) : AnyShapeStyle(Color(.tertiarySystemFill)), in: Capsule())
                                // 見た目は小さいまま、押せる高さは44pt
                                .frame(minHeight: Metrics.minTap).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selectedKey == item.key ? .isSelected : [])
                    }
                }
            }
            if items.count > 5 {
                Button("もっと見る") { more = kind }
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1).fixedSize()
                    .frame(minHeight: Metrics.minTap)
                    .accessibilityLabel("\(kind.title)をもっと見る")
            }
        }
    }
}
