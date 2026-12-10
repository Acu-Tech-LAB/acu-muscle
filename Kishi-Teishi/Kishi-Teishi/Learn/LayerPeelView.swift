//
//  LayerPeelView.swift
//  Kishi-Teishi
//
//  層めくり: 部位の筋を出し、ボタンを押すごとにいちばん浅い層を外して、表層から深層への重なりを見せる。
//  「予想してからめくる」にすると、各層の筋の名前を、思い出してから「答えを見る」で確かめる。
//  層の順は layer_peel.json(人が書いた順。tools/build_learn_content.py が3Dモデルとの整合を確かめる)。
//

import SwiftUI

struct LayerPeelListView: View {
    let regions: [LayerRegion]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("部位の筋を、表層から深層へ1層ずつめくって見ます。どの筋の下にどの筋があるかを、空間で覚えます。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(regions) { r in
                    NavigationLink { LayerPeelView(region: r) } label: { row(r) }
                        .buttonStyle(.plain)
                }
            }
            .padding(Metrics.padding)
        }
        .background(Palette.paper)
        .navigationTitle("層めくり")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private func row(_ r: LayerRegion) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "square.3.layers.3d")
                .font(.title2)
                .foregroundStyle(Palette.select)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(r.title).font(.body.bold()).foregroundStyle(.primary)
                Text("\(r.region)・\(r.layers.count)層・\(r.layers.flatMap { $0 }.count)筋").font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary).accessibilityHidden(true)
        }
        .padding(Metrics.padding)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius))
        .accessibilityElement(children: .combine)
    }
}

struct LayerPeelView: View {
    let region: LayerRegion

    @StateObject private var engine = StudioEngine.learn
    @State private var host = UUID()
    @State private var layer = 0
    @State private var revealed = false
    @AppStorage("learn.layerPredict") private var predict = false

    private var count: Int { region.layers.count }
    private var current: [MuscleItem] { region.layers[layer].compactMap(LearnContent.muscle) }
    /// 名前を出すか(予想モードでは「答えを見る」まで出さない)
    private var showNames: Bool { !predict || revealed }

    var body: some View {
        Learn3DScaffold(engine: engine, host: host, label: "\(region.title)の筋の層の3D表示", onShow: show) {
            if LearnContent.isDraft(region.review_status) { DraftContentNotice() }
            VStack(alignment: .leading, spacing: 2) {
                Text(layer == 0 ? "いちばん浅い層" : layer == count - 1 ? "いちばん深い層" : "中間の層")
                    .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                Text("第\(layer + 1)層 / \(count)層").font(.title2.bold())
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Toggle("予想してからめくる", isOn: $predict)
                .font(.subheadline)

            if showNames {
                Text("赤く見えている、いちばん手前の層の筋です。タップすると3Dで青く示します。")
                    .font(.footnote).foregroundStyle(.secondary)
                ForEach(current) { m in
                    Button { engine.focusMuscle(m.id) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.quizName).font(.body.weight(.semibold)).foregroundStyle(.primary)
                            Text("停止: \(m.insertion)").font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("3Dでこの筋を示します")
                }
            } else {
                Text("いちばん手前に見えている \(current.count) つの筋の名前を思い出してから、答えを見てください。")
                    .font(.body)
                Button { revealed = true } label: {
                    Label("答えを見る", systemImage: "eye")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
                }
                .buttonStyle(.borderedProminent)
            }
            MedicalFootnote(text: MedicalNotice.unreviewed3D)
        } bar: {
            LearnStepBar(backTitle: "戻す", nextTitle: layer == count - 1 ? "最初から" : "めくる",
                         progress: nil, canGoBack: layer > 0,
                         back: { layer -= 1 }, next: { layer = layer == count - 1 ? 0 : layer + 1 })
        }
        .navigationTitle(region.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: layer) { _, _ in revealed = false; show() }
        .onChange(of: predict) { _, _ in revealed = false; show() }
        .onChange(of: revealed) { _, _ in show() }
    }

    private func show() {
        var scene = StudioScene(key: "layer:" + region.id, all: region.layers.flatMap { $0 })
        scene.show = region.layers[layer...].flatMap { $0 }
        scene.focus = region.layers[layer]
        scene.labels = showNames
        scene.tapNames = showNames
        scene.view = region.view
        scene.frame = "show"
        engine.showScene(scene)
    }
}
