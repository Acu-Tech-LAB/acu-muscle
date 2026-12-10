//
//  NerveMapView.swift
//  Kishi-Teishi
//
//  神経マップ: 神経を選ぶと、その走行(金色。筋の手前に重ねる)と支配筋を3Dで出し、
//  支配筋を上から下へ1つずつたどる(神経の走行ツアー)。最後に支配筋を3Dで探すクイズで確かめる。
//  支配の対応は muscle_innervation_map.json(照合状態つき。リリース版では未確認を除く)。運動支配の情報で、皮膚の感覚領域とは別。
//

import SwiftUI

/// 神経マップで扱う、神経と支配筋のまとまり
struct NerveMapEntry: Identifiable, Hashable {
    let nerve: Nerve
    /// 支配筋(上から下へ)。3Dのモデルが無い筋は最後
    let muscles: [Supplied]

    var id: String { nerve.id }

    struct Supplied: Identifiable, Hashable {
        let muscle: MuscleItem
        /// 支配する神経(選んだ神経そのもの、または枝)
        let via: Nerve
        let isPartial: Bool
        let has3D: Bool
        var id: String { muscle.id }
    }

    /// 支配筋がある神経(その神経そのもの、または枝を介して)。3Dの走行がある神経だけ
    @MainActor
    static func all() -> [NerveMapEntry] {
        let repo = NerveRepository.shared, store = MuscleStore.shared, engine = QuizEngine.shared
        let heights = LearnContent.muscleHeights
        return repo.nerves.filter { repo.hasMesh($0) }.compactMap { nerve in
            let ids = descendants(of: nerve, in: repo)
            var byMuscle: [String: Supplied] = [:]
            for e in repo.innervations where ids.contains(e.nerve_id) {
                guard let m = store.muscles.first(where: { $0.id == e.muscle_id }), let via = repo.nerve(e.nerve_id) else { continue }
                let s = Supplied(muscle: m, via: via, isPartial: e.isPartial, has3D: engine.hasExactMesh(m))
                // 同じ筋に主の支配と一部の支配があれば、主を残す
                if let old = byMuscle[m.id], !old.isPartial { continue }
                byMuscle[m.id] = s
            }
            guard !byMuscle.isEmpty else { return nil }
            let sorted = byMuscle.values.sorted { a, b in
                if a.has3D != b.has3D { return a.has3D }
                let ya = heights[a.muscle.id] ?? -.infinity, yb = heights[b.muscle.id] ?? -.infinity
                return ya != yb ? ya > yb : a.muscle.quizName < b.muscle.quizName
            }
            return NerveMapEntry(nerve: nerve, muscles: sorted)
        }
    }

    @MainActor
    private static func descendants(of nerve: Nerve, in repo: NerveRepository) -> Set<String> {
        var out: Set<String> = [nerve.id]
        var queue = [nerve.id]
        while let id = queue.popLast() {
            for n in repo.nerves where n.parent == id && !out.contains(n.id) { out.insert(n.id); queue.append(n.id) }
        }
        return out
    }
}

struct NerveMapListView: View {
    let entries: [NerveMapEntry]
    private let groups = ["上肢", "下肢", "体幹", "頭頸部"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("神経を選ぶと、走行(金色)と支配筋を3Dで出します。支配筋を上から順にたどり、最後に3Dで探して確かめます。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(groups, id: \.self) { group in
                    let list = entries.filter { $0.nerve.group == group }
                    if !list.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(group).font(.headline)
                            ForEach(list) { entry in
                                NavigationLink { NerveMapView(entry: entry) } label: { row(entry) }
                                    .buttonStyle(.plain)
                            }
                        }
                    }
                }
                MedicalFootnote(text: MedicalNotice.nerveShort)
            }
            .padding(Metrics.padding)
        }
        .background(Palette.paper)
        .navigationTitle("神経マップ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private func row(_ entry: NerveMapEntry) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .font(.title3)
                .foregroundStyle(Palette.nerve)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(entry.nerve.name_ja).font(.body.bold()).foregroundStyle(.primary)
                    if let seg = entry.nerve.segments, !seg.isEmpty {
                        Text(seg).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Text(entry.muscles.prefix(4).map(\.muscle.quizName).joined(separator: "・") + (entry.muscles.count > 4 ? " ほか" : ""))
                    .font(.footnote).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Text("\(entry.muscles.count)筋").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            Image(systemName: "chevron.right").foregroundStyle(.tertiary).accessibilityHidden(true)
        }
        .padding(Metrics.padding)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius))
        .accessibilityElement(children: .combine)
    }
}

struct NerveMapView: View {
    let entry: NerveMapEntry

    @StateObject private var engine = StudioEngine.learn
    @State private var host = UUID()
    /// 0: 全体、1…: 支配筋(上から下へ)、最後: 確認クイズ
    @State private var step = 0
    @State private var quiz: QuizSession?
    @Environment(\.dismiss) private var dismiss

    private var muscles: [NerveMapEntry.Supplied] { entry.muscles }
    private var stepCount: Int { muscles.count + 2 }
    private var tappable: [MuscleItem] { muscles.filter(\.has3D).map(\.muscle) }

    var body: some View {
        Learn3DScaffold(engine: engine, host: host, label: "\(entry.nerve.name_ja)の走行と支配筋の3D表示", onShow: show) {
            if step == 0 {
                overview
            } else if step <= muscles.count {
                muscleStep(muscles[step - 1], number: step)
            } else {
                quizStep
            }
            MedicalFootnote(text: MedicalNotice.nerveShort)
            MedicalFootnote(text: MedicalNotice.unreviewed3D)
        } bar: {
            LearnStepBar(backTitle: "戻る", nextTitle: step == stepCount - 1 ? "完了" : "次へ",
                         progress: "\(step + 1) / \(stepCount)", canGoBack: step > 0,
                         back: { step -= 1 }, next: { if step < stepCount - 1 { step += 1 } else { dismiss() } })
        }
        .navigationTitle(entry.nerve.name_ja)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: step) { _, _ in focus() }
        .fullScreenCover(item: $quiz) { s in QuizPlayView(category: s.category, region: s.region, questions: s.questions) }
    }

    // MARK: - 全体
    private var overview: some View {
        VStack(alignment: .leading, spacing: 12) {
            header(entry.nerve.name_ja, sub: "全体を見る")
            VStack(alignment: .leading, spacing: 8) {
                if let seg = entry.nerve.segments, !seg.isEmpty { LearnInfoRow(title: "髄節", text: seg) }
                if !entry.nerve.origin.isEmpty { LearnInfoRow(title: "起こり", text: entry.nerve.origin) }
            }
            .padding(12)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
            HStack(spacing: 14) {
                QuizLegendItem(color: Palette.nerve, text: "神経の走行")
                QuizLegendItem(color: Palette.muscle, text: "主に支配")
                QuizLegendItem(color: Palette.muscle.opacity(0.4), text: "一部を支配")
            }
            .foregroundStyle(.secondary)
            Text("支配筋 \(muscles.count)筋(上から順)。タップすると、その筋から見ていきます。")
                .font(.subheadline.bold())
            ForEach(Array(muscles.enumerated()), id: \.element.id) { i, s in
                Button { step = i + 1 } label: { muscleRow(s, number: i + 1) }
                    .buttonStyle(.plain)
            }
        }
    }

    private func muscleRow(_ s: NerveMapEntry.Supplied, number: Int) -> some View {
        HStack(spacing: 12) {
            Text("\(number)")
                .font(.footnote.bold().monospacedDigit())
                .frame(width: 26, height: 26)
                .background(Palette.muscle.opacity(s.isPartial ? 0.15 : 0.9), in: Circle())
                .foregroundStyle(s.isPartial ? Palette.muscle : .white)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.muscle.quizName).font(.body.weight(.semibold)).foregroundStyle(.primary)
                Text(detail(s)).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary).accessibilityHidden(true)
        }
        .padding(12)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    /// 「一部を支配」「枝(〇〇神経)から」「3Dモデルなし」
    private func detail(_ s: NerveMapEntry.Supplied) -> String {
        var parts: [String] = []
        parts.append(s.isPartial ? "一部を支配" : "主に支配")
        if s.via.id != entry.nerve.id { parts.append("\(s.via.name_ja)から") }
        if !s.has3D { parts.append("3Dモデルなし") }
        return parts.joined(separator: "・")
    }

    // MARK: - 1筋ずつ
    private func muscleStep(_ s: NerveMapEntry.Supplied, number: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            header(s.muscle.quizName, sub: "支配筋 \(number) / \(muscles.count)")
            Text(detail(s)).font(.subheadline).foregroundStyle(s.isPartial ? Palette.caution : .secondary)
            if !s.has3D {
                Label("この筋は3Dモデルが無いため、3Dでは示せません。", systemImage: "cube.transparent")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 10) {
                LearnInfoRow(title: "起始", text: s.muscle.origin, tint: Palette.origin)
                LearnInfoRow(title: "停止", text: s.muscle.insertion, tint: Palette.insertion)
                LearnInfoRow(title: "作用", text: s.muscle.action)
                LearnInfoRow(title: "支配神経", text: s.muscle.innervation)
            }
            .padding(12)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - 確認クイズ
    private var quizStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            header("確認クイズ", sub: "3Dで探して答える")
            if tappable.isEmpty {
                Text("この神経の支配筋には3Dモデルが無いため、3Dのクイズはありません。")
                    .font(.body)
            } else {
                Text("\(entry.nerve.name_ja)の支配筋の名前が出ます。3Dで位置を探してタップしてください。")
                    .font(.body)
                Button {
                    let qs = QuizEngine.shared.makeMuscleTapQuestions(pool: tappable, count: min(5, tappable.count))
                    if !qs.isEmpty { quiz = QuizSession(category: .muscleTap3D, region: entry.nerve.group, questions: qs) }
                } label: {
                    Label("クイズを始める(\(min(5, tappable.count))問)", systemImage: "hand.tap.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func header(_ title: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(sub).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            Text(title).font(.title2.bold())
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: - 3D
    private func show() {
        engine.showNerveMap(nerveID: entry.nerve.id,
                            main: muscles.filter { !$0.isPartial }.map(\.muscle.id),
                            partial: muscles.filter(\.isPartial).map(\.muscle.id))
        focus()
    }

    private func focus() {
        if step >= 1, step <= muscles.count, muscles[step - 1].has3D {
            engine.focusMuscle(muscles[step - 1].muscle.id, zoom: true)
        } else {
            engine.clearFocus()
        }
    }
}
