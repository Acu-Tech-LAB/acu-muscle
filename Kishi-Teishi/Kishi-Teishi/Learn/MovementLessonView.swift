//
//  MovementLessonView.swift
//  Kishi-Teishi
//
//  ガイド学習の「動作ごと」: 1つの動きに関わる筋を、主動作筋と協力筋に分けて3Dと一覧で見る。
//  一覧の筋を選ぶと3Dでその筋を示し、作用・支配神経を出す。下のボタンで前後の動作へ移る。
//  一覧は movement_lessons.json(tools/movement_data.py)、筋の情報は muscle_book.json から。
//

import SwiftUI

/// 「動作ごと」の一覧(部位の見出しごと)
struct MovementList: View {
    let movements: [Movement]
    /// 修了したID(カンマ区切り)
    let completed: String

    private var joints: [String] { movements.map(\.joint).reduce(into: []) { if !$0.contains($1) { $0.append($1) } } }

    var body: some View {
        Text("動きから筋を覚えます。動作を選ぶと、働く筋が3Dで示されます。")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        ForEach(joints, id: \.self) { joint in
            VStack(alignment: .leading, spacing: 10) {
                Text(joint).font(.headline).accessibilityAddTraits(.isHeader)
                ForEach(movements.filter { $0.joint == joint }) { movement in
                    NavigationLink {
                        MovementLessonView(movements: movements, start: movements.firstIndex(of: movement) ?? 0)
                    } label: { row(movement) }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func row(_ movement: Movement) -> some View {
        let done = completed.split(separator: ",").contains(Substring("move:" + movement.id))
        let names = movement.primary.compactMap { LearnContent.muscle($0.id)?.quizName }
        return HStack(spacing: 14) {
            Image(systemName: done ? "checkmark.circle.fill" : "figure.walk.motion")
                .font(.title2)
                .foregroundStyle(done ? Palette.correct : Palette.select)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(movement.title).font(.body.bold()).foregroundStyle(.primary)
                Text(names.joined(separator: "・")).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary).accessibilityHidden(true)
        }
        .padding(Metrics.padding)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius))
        .accessibilityElement(children: .combine)
        .accessibilityValue(done ? "修了" : "")
    }
}

struct MovementLessonView: View {
    let movements: [Movement]

    @StateObject private var engine = StudioEngine.learn
    @State private var host = UUID()
    @State private var index: Int
    @State private var selected: String?
    @State private var quiz: QuizSession?
    @AppStorage("learn.completedLessons") private var completed = ""

    init(movements: [Movement], start: Int) {
        self.movements = movements
        _index = State(initialValue: start)
    }

    private var movement: Movement { movements[min(index, movements.count - 1)] }

    var body: some View {
        Learn3DScaffold(engine: engine, host: host, label: "\(movement.title)で働く筋の3D表示", onShow: show) {
            if LearnContent.isDraft(movement.review_status) { DraftContentNotice() }
            VStack(alignment: .leading, spacing: 2) {
                Text(movement.joint).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                Text(movement.title).font(.title2.bold())
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Text(movement.definition).font(.body)
            section("主動作筋", movement.primary)
            if !movement.support.isEmpty { section("協力筋", movement.support) }
            Button(action: startQuiz) {
                Label("主動作筋を3Dで探す(\(min(5, movement.primary.count))問)", systemImage: "hand.tap.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
            }
            .buttonStyle(.borderedProminent)
            MedicalFootnote(text: MedicalNotice.unreviewed3D)
        } bar: {
            LearnStepBar(backTitle: "前の動作", nextTitle: "次の動作",
                         progress: "\(index + 1) / \(movements.count)", canGoBack: index > 0,
                         back: { move(-1) }, next: { move(1) })
        }
        .navigationTitle(movement.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: index) { _, _ in show() }
        .onChange(of: selected) { _, _ in show() }
        .fullScreenCover(item: $quiz) { s in QuizPlayView(category: s.category, region: s.region, questions: s.questions) }
    }

    private func section(_ title: String, _ entries: [MovementMuscle]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(title)(\(entries.count))").font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(entries, id: \.self) { entry in
                if let muscle = LearnContent.muscle(entry.id) { row(muscle, part: entry.part) }
            }
        }
    }

    private func row(_ muscle: MuscleItem, part: String?) -> some View {
        let isSelected = selected == muscle.id
        return Button { selected = isSelected ? nil : muscle.id } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(muscle.quizName).font(.subheadline.bold()).foregroundStyle(.primary)
                    if let part { Text(part).font(.footnote).foregroundStyle(.secondary) }
                    Spacer()
                    Image(systemName: isSelected ? "chevron.up" : "chevron.down")
                        .font(.footnote).foregroundStyle(.tertiary).accessibilityHidden(true)
                }
                if isSelected {
                    LearnInfoRow(title: "起始", text: muscle.origin, tint: Palette.origin)
                    LearnInfoRow(title: "停止", text: muscle.insertion, tint: Palette.insertion)
                    LearnInfoRow(title: "作用", text: muscle.action)
                    LearnInfoRow(title: "支配神経", text: muscle.innervation)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTap, alignment: .leading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(isSelected ? Palette.select : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityHint("3Dでこの筋を示します")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func move(_ step: Int) {
        let next = index + step
        guard movements.indices.contains(next) else { return }
        selected = nil
        index = next
    }

    private func show() {
        var scene = StudioScene(key: "move:" + movement.id, all: movement.muscleIDs)
        scene.focus = selected.map { [$0] } ?? movement.primary.map(\.id)
        scene.dimOthers = true
        scene.view = movement.view
        scene.frame = "show"
        engine.showScene(scene)
    }

    private func startQuiz() {
        let pool = movement.primary.compactMap { LearnContent.muscle($0.id) }
        let qs = QuizEngine.shared.makeMuscleTapQuestions(pool: pool, count: min(5, pool.count))
        guard !qs.isEmpty else { return }
        let key = "move:" + movement.id
        var ids = completed.split(separator: ",").map(String.init)
        if !ids.contains(key) { ids.append(key); completed = ids.joined(separator: ",") }
        quiz = QuizSession(category: .muscleTap3D, region: movement.joint, questions: qs)
    }
}
