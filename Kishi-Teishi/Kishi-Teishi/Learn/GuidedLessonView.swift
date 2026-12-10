//
//  GuidedLessonView.swift
//  Kishi-Teishi
//
//  3Dガイド学習: 部位ごとの短いレッスン。1画面に1つのポイントを出し、3Dの視点と強調が自動で切り替わる。
//  全体 → 1筋ずつ(起始・停止・作用・支配神経) → 起始を比べる → 停止を比べる → 要点 → 確認クイズ(3D筋タップ)。
//  筋の情報は muscle_book.json(照合済み)から出す。導入文・要点は learn_lessons.json の文。
//

import SwiftUI

/// 修了したレッスン(カンマ区切りのID)
private let completedLessonsKey = "learn.completedLessons"

struct GuidedLessonListView: View {
    let lessons: [Lesson]
    var movements: [Movement] = LearnContent.movements
    @AppStorage(completedLessonsKey) private var completed = ""
    @AppStorage("learn.guidedMode") private var mode = "region"

    private var regions: [String] { lessons.map(\.region).reduce(into: []) { if !$0.contains($1) { $0.append($1) } } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if !movements.isEmpty {
                    Picker("学び方", selection: $mode) {
                        Text("部位ごと").tag("region")
                        Text("動作ごと").tag("movement")
                    }
                    .pickerStyle(.segmented)
                }
                if mode == "movement" && !movements.isEmpty {
                    MovementList(movements: movements, completed: completed)
                } else {
                    Text("部位ごとに、3Dの視点と強調が順番に切り替わります。1レッスン3分ほど。最後に3Dで探すクイズで確かめます。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ForEach(regions, id: \.self) { region in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(region).font(.headline)
                            ForEach(lessons.filter { $0.region == region }) { lesson in
                                NavigationLink { GuidedLessonView(lesson: lesson) } label: { row(lesson) }
                                    .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(Metrics.padding)
        }
        .background(Palette.paper)
        .navigationTitle("ガイド学習")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private func row(_ lesson: Lesson) -> some View {
        let done = completed.split(separator: ",").contains(Substring(lesson.id))
        let names = lesson.muscles.compactMap { LearnContent.muscle($0)?.quizName }
        return HStack(spacing: 14) {
            Image(systemName: done ? "checkmark.circle.fill" : "play.circle")
                .font(.title2)
                .foregroundStyle(done ? Palette.correct : Palette.select)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title).font(.body.bold()).foregroundStyle(.primary)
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

struct GuidedLessonView: View {
    let lesson: Lesson

    private enum Step: Hashable {
        case overview, muscle(String), compareOrigin, compareInsertion, point(Int), quiz
    }

    @StateObject private var engine = StudioEngine.learn
    @State private var host = UUID()
    @State private var index = 0
    @State private var quiz: QuizSession?
    @AppStorage(completedLessonsKey) private var completed = ""
    @Environment(\.dismiss) private var dismiss

    private var muscles: [MuscleItem] { lesson.muscles.compactMap(LearnContent.muscle) }
    private var steps: [Step] {
        [.overview] + lesson.muscles.map { .muscle($0) } + [.compareOrigin, .compareInsertion]
            + lesson.points.indices.map { .point($0) } + [.quiz]
    }
    private var step: Step { steps[min(index, steps.count - 1)] }
    /// レッスンの視点から見える筋(名前の札を付ける)。前から見る筋(肩甲下筋など)を後ろからの視点で札にしない
    private var visibleFromDefault: [String] { lesson.muscles.filter { lesson.view(for: $0) == lesson.view } }

    var body: some View {
        Learn3DScaffold(engine: engine, host: host, label: "\(lesson.title)の3D表示", onShow: show) {
            if LearnContent.isDraft(lesson.review_status) { DraftContentNotice() }
            stepContent
            MedicalFootnote(text: MedicalNotice.unreviewed3D)
        } bar: {
            LearnStepBar(backTitle: "戻る", nextTitle: index == steps.count - 1 ? "完了" : "次へ",
                         progress: "\(index + 1) / \(steps.count)", canGoBack: index > 0,
                         back: { index -= 1 }, next: next)
        }
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: index) { _, _ in show() }
        .fullScreenCover(item: $quiz) { s in QuizPlayView(category: s.category, region: s.region, questions: s.questions) }
    }

    // MARK: - 各ステップ
    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case .overview:
            header("全体を見る", "\(muscles.count)つの筋")
            Text(lesson.intro).font(.body)
            FlowLayout(spacing: 8) {
                ForEach(muscles) { m in
                    Text(m.quizName)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12).frame(minHeight: 32)
                        .background(Palette.muscle.opacity(0.12), in: Capsule())
                }
            }
        case .muscle(let id):
            if let m = LearnContent.muscle(id) {
                header(m.quizName, "\((lesson.muscles.firstIndex(of: id) ?? 0) + 1) / \(lesson.muscles.count)つ目")
                VStack(alignment: .leading, spacing: 10) {
                    LearnInfoRow(title: "起始", text: m.origin, tint: Palette.origin)
                    LearnInfoRow(title: "停止", text: m.insertion, tint: Palette.insertion)
                    LearnInfoRow(title: "作用", text: m.action)
                    LearnInfoRow(title: "支配神経", text: m.innervation)
                }
                .padding(12)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
            }
        case .compareOrigin:
            header("起始を比べる", "どこから起こるか")
            compareList { $0.origin }
        case .compareInsertion:
            header("停止を比べる", "どこに停止するか")
            compareList { $0.insertion }
        case .point(let i):
            header("ポイント", "\(i + 1) / \(lesson.points.count)")
            Text(lesson.points[i].text).font(.body)
        case .quiz:
            header("確認クイズ", "3Dで探して答える")
            Text("このレッスンの筋の名前が出ます。3Dで位置を探してタップしてください。見て覚えた直後に思い出すと、記憶に残りやすくなります。")
                .font(.body)
            Button(action: startQuiz) {
                Label("クイズを始める(\(min(5, muscles.count))問)", systemImage: "hand.tap.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: Metrics.minTap)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func header(_ title: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(sub).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            Text(title).font(.title2.bold())
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func compareList(_ text: @escaping (MuscleItem) -> String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(muscles) { m in
                Button { engine.focusMuscle(m.id) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.quizName).font(.subheadline.bold()).foregroundStyle(.primary)
                        Text(text(m)).font(.subheadline).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityHint("3Dでこの筋を示します")
            }
        }
    }

    // MARK: - 3D
    private func show() {
        let key = "lesson:" + lesson.id
        var scene = StudioScene(key: key, all: lesson.muscles)
        switch step {
        case .overview, .quiz, .compareOrigin, .compareInsertion:
            scene.focus = visibleFromDefault
            scene.view = lesson.view
            scene.frame = "show"
        case .muscle(let id):
            scene.focus = [id]
            scene.dimOthers = true
            scene.view = lesson.view(for: id)
        case .point(let i):
            let p = lesson.points[i]
            scene.focus = p.focus
            scene.dimOthers = true
            scene.view = p.view ?? lesson.view
        }
        engine.showScene(scene)
    }

    private func next() {
        if index < steps.count - 1 { index += 1 } else { markCompleted(); dismiss() }
    }

    private func startQuiz() {
        markCompleted()
        let qs = QuizEngine.shared.makeMuscleTapQuestions(pool: muscles, count: min(5, muscles.count))
        if !qs.isEmpty { quiz = QuizSession(category: .muscleTap3D, region: lesson.region, questions: qs) }
    }

    private func markCompleted() {
        var ids = completed.split(separator: ",").map(String.init)
        if !ids.contains(lesson.id) { ids.append(lesson.id); completed = ids.joined(separator: ",") }
    }
}
