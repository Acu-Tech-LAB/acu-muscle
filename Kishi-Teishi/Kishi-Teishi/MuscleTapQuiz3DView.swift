//
//  MuscleTapQuiz3DView.swift
//  Kishi-Teishi
//
//  3D筋タップクイズの3D表示と、誤答の3D比較。
//  筋タップ: 出題の筋と周りの筋を同じ赤で出し、タップした筋を青にする(答えるまで名前は出さない)。
//  答えた後は、正解の筋を緑・選んだ筋を橙にして名前の札を付ける。
//  描画は3Dスタジオと同じ studio.html を、クイズ専用の描画部品(StudioEngine.quiz)で使う。
//

import SwiftUI

struct MuscleTapQuiz3DView: View {
    let muscle: MuscleItem
    /// タップで選んだ筋(何も選んでいなければ nil)
    @Binding var choice: StudioTap?
    /// 答えた後に true にすると、正解・選んだ筋を色分けして示す
    let revealed: Bool
    /// 誤答のときに選んだ筋のID(正解・わからないのときは nil)
    let chosenID: String?
    /// 3Dの高さ(nil なら既定)。答えた後は解説パネルの上に収まる高さにする
    var height: CGFloat? = nil

    @StateObject private var engine = StudioEngine.quiz
    @State private var host = UUID()
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            QuizStudioCanvas(engine: engine, host: host, identifier: "quiz.muscleTap3D",
                             label: "出題の筋と周りの筋の3D表示",
                             height: height,
                             hint: "3Dは読み上げに対応していません。VoiceOver が有効なときは選択肢で答えられます")

            HStack(spacing: 14) {
                if revealed {
                    QuizLegendItem(color: Palette.correct, text: "正解の筋")
                    if chosenID != nil { QuizLegendItem(color: Palette.incorrect, text: "選んだ筋") }
                    QuizLegendItem(color: Color(.systemGray3), text: "周りの筋")
                } else {
                    QuizLegendItem(color: Palette.muscle, text: "筋")
                    QuizLegendItem(color: Palette.select, text: "タップで選んだ筋")
                }
            }
            .foregroundStyle(.secondary)
            Text(revealed ? "ほかの筋をタップすると名前を確認できます。" : "1本指で回転・ピンチで拡大。手前の筋の一部は、探しやすいよう外してあります。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onAppear(perform: show)
        .onChange(of: muscle.id) { _, _ in show() }
        .onChange(of: engine.tapped) { _, tap in if !revealed { choice = tap } }
        .onChange(of: revealed) { _, on in if on { engine.reveal(correctID: muscle.id, chosenID: chosenID) } }
        .onChange(of: colorScheme) { _, _ in applyTheme() }
    }

    private func show() {
        applyTheme()
        engine.setReduceMotion(reduceMotion)
        // 同じ筋をもう一度出題したとき(間違えた問題の解き直し)も、色分けを消して読み直す
        engine.activate(host: host, mode: .tap(muscle), force: true)
        if revealed { engine.reveal(correctID: muscle.id, chosenID: chosenID) }
    }

    private func applyTheme() { engine.setTheme(dark: colorScheme == .dark, scale: 1.0) }
}

/// 4択で筋を取り違えたとき、正解の筋(緑)と選んだ筋(橙)を付着する骨と一緒に3Dで並べる
struct MuscleCompare3DView: View {
    let correct: MuscleItem
    let chosen: MuscleItem

    @StateObject private var engine = StudioEngine.quiz
    @State private var host = UUID()
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            QuizStudioCanvas(engine: engine, host: host, identifier: "quiz.compare3D",
                             label: "\(correct.quizName)と\(chosen.quizName)の3D比較", height: 260,
                             hint: "3Dは読み上げに対応していません。違いは解説の文章で確認できます")
            HStack(spacing: 14) {
                QuizLegendItem(color: Palette.correct, text: "正解 \(correct.quizName)")
                QuizLegendItem(color: Palette.incorrect, text: "選択 \(chosen.quizName)")
            }
            .foregroundStyle(.secondary)
        }
        .onAppear(perform: show)
        .onChange(of: chosen.id) { _, _ in show() }
        .onChange(of: colorScheme) { _, _ in engine.setTheme(dark: colorScheme == .dark, scale: 1.0) }
    }

    private func show() {
        engine.setTheme(dark: colorScheme == .dark, scale: 1.0)
        engine.setReduceMotion(reduceMotion)
        engine.activate(host: host, mode: .compare(correct: correct, chosen: chosen), force: true)
    }
}

/// クイズの3D表示の枠(視点ボタン・読み込み中の表示・読み上げ用の説明)
struct QuizStudioCanvas: View {
    @ObservedObject var engine: StudioEngine
    let host: UUID
    let identifier: String
    let label: String
    /// nil のときは表示領域の高さから決める(分割表示や横向きでもはみ出さない)
    var height: CGFloat? = nil
    let hint: String

    var body: some View {
        ZStack(alignment: .topTrailing) {
            StudioWebView(engine: engine, host: host)
                .accessibilityHidden(true)
            Color.clear
                .allowsHitTesting(false)
                .accessibilityElement()
                .accessibilityIdentifier(identifier)
                .accessibilityLabel(label)
                .accessibilityValue(engine.isLoading ? "読み込み中" : "表示中")
                .accessibilityHint(hint)
            VStack(spacing: 8) {
                FloatingTextButton(title: "前") { engine.setView("front") }
                FloatingTextButton(title: "後") { engine.setView("back") }
                FloatingTextButton(title: "側") { engine.setView("side") }
                FloatingIconButton(systemImage: "arrow.counterclockwise", label: "視点を戻す") { engine.resetView() }
            }
            .padding(8)
            if let error = engine.errorMessage {
                // 描画の処理が続けて止まったとき(読み込み中の表示のままにしない)
                VStack(spacing: 10) {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(Palette.caution)
                        .multilineTextAlignment(.center)
                    Button("もう一度読み込む") { engine.retryAfterCrash() }
                        .buttonStyle(.borderedProminent)
                }
                .padding(14)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if engine.isLoading {
                ProgressView("3Dを準備しています")
                    .padding(14)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .allowsHitTesting(false)
            }
        }
        .containerRelativeFrame(.vertical) { length, _ in height ?? min(400, length * 0.5) }
        .animation(.easeInOut(duration: 0.3), value: height)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(.separator), lineWidth: 0.5))
    }
}

/// 3Dの色の凡例1つ分
struct QuizLegendItem: View {
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 12, height: 12)
            Text(text).font(.footnote)
        }
        .accessibilityElement(children: .combine)
    }
}
