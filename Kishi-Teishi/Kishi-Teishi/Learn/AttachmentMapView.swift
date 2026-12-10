//
//  AttachmentMapView.swift
//  Kishi-Teishi
//
//  付着マップ: 部位の骨を3Dで出し、骨をタップ(または一覧で選ぶ)と、その骨から起こる筋(橙)・停止する筋(青緑)をまとめて出す。
//  「この骨指標につく筋は？」を空間ごと覚えるための画面。最後に3D起始・停止クイズで確かめられる。
//

import SwiftUI

struct AttachmentMapView: View {
    let data: BoneMapData

    @StateObject private var engine = StudioEngine.learn
    @State private var host = UUID()
    @State private var regionID: String
    @State private var bone: String?
    @State private var focused: String?
    @State private var quiz: QuizSession?

    init(data: BoneMapData) {
        self.data = data
        _regionID = State(initialValue: data.regions.first?.id ?? "")
    }

    private var region: BoneRegion? { data.regions.first { $0.id == regionID } }
    private var entry: BoneEntry? { bone.flatMap { data.bones[$0] } }

    var body: some View {
        Learn3DScaffold(engine: engine, host: host, label: "部位の骨と、選んだ骨につく筋の3D表示", onShow: showRegion) {
            Picker("部位", selection: $regionID) {
                ForEach(data.regions) { Text($0.title).tag($0.id) }
            }
            .pickerStyle(.segmented)

            if let bone, let entry {
                boneDetail(bone, entry)
            } else {
                bonePicker
            }
            MedicalFootnote(text: MedicalNotice.unreviewed3D)
        } bar: {
            EmptyView()
        }
        .navigationTitle("付着マップ")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: engine.tappedBone) { _, tap in if let tap { select(tap.bone) } }
        .onChange(of: regionID) { _, _ in bone = nil; focused = nil; showRegion() }
        .fullScreenCover(item: $quiz) { s in QuizPlayView(category: s.category, region: s.region, questions: s.questions) }
    }

    // MARK: - 骨を選ぶ前
    private var bonePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("3Dの骨をタップすると、その骨につく筋が出ます", systemImage: "hand.tap")
                .font(.headline)
            Text("一覧から選ぶこともできます")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            FlowLayout(spacing: 8) {
                ForEach(region?.bones ?? [], id: \.self) { b in
                    Button { select(b) } label: {
                        Text(data.bones[b]?.name ?? b)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .background(Palette.bone.opacity(0.35), in: Capsule())
                            .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("この骨につく筋を表示します")
                }
            }
        }
    }

    // MARK: - 骨を選んだ後
    private func boneDetail(_ bone: String, _ entry: BoneEntry) -> some View {
        let origins = entry.muscles.filter { $0.role == "origin" }.compactMap { m in LearnContent.muscle(m.id).map { (m, $0) } }
        let insertions = entry.muscles.filter { $0.role == "insertion" }.compactMap { m in LearnContent.muscle(m.id).map { (m, $0) } }
        let muscles = (origins + insertions).map(\.1)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.name).font(.title2.bold())
                Spacer()
                Button("骨を選び直す") { self.bone = nil; focused = nil; showRegion(force: true) }
                    .font(.subheadline)
            }
            Text("筋をタップすると3Dで青く示します。")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if !origins.isEmpty { section("この骨から起こる筋(起始)", tint: Palette.origin, rows: origins.map { ($0.1, $0.1.origin) }) }
            if !insertions.isEmpty { section("この骨に停止する筋", tint: Palette.insertion, rows: insertions.map { ($0.1, $0.1.insertion) }) }
            Button {
                let qs = QuizEngine.shared.makeAttachmentQuestions(pool: muscles, count: min(5, muscles.count))
                if !qs.isEmpty { quiz = QuizSession(category: .attachment3D, region: region?.title ?? "全身", questions: qs) }
            } label: {
                Label("これらの筋を3D起始・停止クイズで確かめる", systemImage: "checkmark.circle")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
            }
            .buttonStyle(.borderedProminent)
            .disabled(muscles.isEmpty)
        }
    }

    private func section(_ title: String, tint: Color, rows: [(MuscleItem, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 3).fill(tint).frame(width: 12, height: 12)
                Text("\(title)  \(rows.count)筋").font(.subheadline.bold())
            }
            ForEach(rows, id: \.0.id) { m, detail in
                Button {
                    focused = m.id
                    engine.focusMuscle(m.id)
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.quizName).font(.body.weight(.semibold)).foregroundStyle(.primary)
                            Text(detail).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                        }
                        Spacer()
                        if focused == m.id {
                            Image(systemName: "eye.fill").foregroundStyle(Palette.select).accessibilityHidden(true)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(focused == m.id ? Palette.select : .clear, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(focused == m.id ? .isSelected : [])
            }
        }
    }

    // MARK: - 3D
    private func showRegion() { showRegion(force: false) }

    private func showRegion(force: Bool) {
        guard let region else { return }
        if force { engine.showBoneAttachments(bone: "", muscles: []) }
        engine.showBoneMap(key: "bonemap:" + region.id, bones: region.bones, view: region.view)
        if let bone, let entry = data.bones[bone] { show(bone, entry) }
    }

    private func select(_ bone: String) {
        guard let entry = data.bones[bone] else { return }
        self.bone = bone
        focused = nil
        show(bone, entry)
    }

    private func show(_ bone: String, _ entry: BoneEntry) {
        engine.showBoneAttachments(bone: bone, muscles: entry.muscles.map { ($0.id, $0.role) })
    }
}
