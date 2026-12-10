//
//  AttachmentQuiz3DView.swift
//  Kishi-Teishi
//
//  3D起始・停止クイズの3D表示。筋のモデルは出さず、起始の骨(橙)・停止の骨(青緑)と、
//  起始から停止まで筋の走行をなぞる点線だけを描く。描画は3Dスタジオと同じ studio.html を、クイズ専用の描画部品(StudioEngine.quiz)で使う。
//  答えた後は、正解の筋(緑)と、誤答なら選んだ筋(橙)を骨と点線の上に重ねる。
//

import SwiftUI

struct AttachmentQuiz3DView: View {
    let muscle: MuscleItem
    /// 答えた後に true にすると、筋のモデルを重ねて答え合わせする
    var revealed: Bool = false
    /// 誤答のときに選んだ筋のID(3Dに筋のモデルがあるときだけ)
    var chosenID: String? = nil
    /// 3Dの高さ(nil なら既定)。答えた後は解説パネルの上に収まる高さにする
    var height: CGFloat? = nil

    @StateObject private var engine = StudioEngine.quiz
    @State private var host = UUID()
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            QuizStudioCanvas(engine: engine, host: host, identifier: "quiz.attachment3D",
                             label: "起始と停止の骨、筋の走行をなぞる点線の3D表示",
                             height: height,
                             hint: "3Dは読み上げに対応していません。解答後の解説で起始・停止を確認できます")

            HStack(spacing: 14) {
                // 誤答の筋(橙)を重ねたときは骨の色を消すので、骨の凡例も出さない
                if !(revealed && chosenID != nil) {
                    QuizLegendItem(color: Palette.origin, text: "起始の骨")
                    QuizLegendItem(color: Palette.insertion, text: "停止の骨")
                }
                HStack(spacing: 3) {
                    ForEach(0..<4, id: \.self) { _ in Circle().fill(Palette.muscle).frame(width: 5, height: 5) }
                    Text("筋の走行(起始→停止)").font(.footnote)
                }
                .accessibilityElement(children: .combine)
            }
            .foregroundStyle(.secondary)
            if revealed {
                HStack(spacing: 14) {
                    QuizLegendItem(color: Palette.correct, text: "正解の筋")
                    if chosenID != nil { QuizLegendItem(color: Palette.incorrect, text: "選んだ筋") }
                }
                .foregroundStyle(.secondary)
            }
            Text("1本指で回転・ピンチで拡大。点線は3Dモデルの筋をなぞった走行の目安で、筋の太さや広がりは表していません。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onAppear(perform: show)
        .onChange(of: muscle.id) { _, _ in show() }
        .onChange(of: revealed) { _, on in if on { engine.reveal(correctID: muscle.id, chosenID: chosenID) } }
        .onChange(of: colorScheme) { _, _ in applyTheme() }
    }

    private func show() {
        applyTheme()
        engine.setReduceMotion(reduceMotion)
        // 答え合わせで筋を重ねた後に同じ筋を出題し直したときも、骨と点線だけの状態から始める
        engine.activate(host: host, mode: .attach(muscle), force: true)
        if revealed { engine.reveal(correctID: muscle.id, chosenID: chosenID) }
    }

    private func applyTheme() { engine.setTheme(dark: colorScheme == .dark, scale: 1.0) }
}
