//
//  MuscleDifferenceCard.swift
//  Kishi-Teishi
//
//  クイズで筋を取り違えたとき、正解の筋と選んだ筋の起始・停止・支配神経・作用を項目ごとに並べる。
//  同じ内容の項目は「共通」とまとめ、見分ける手がかりになる違う項目を目立たせる。
//

import SwiftUI

struct MuscleDifferenceCard: View {
    let correct: MuscleItem
    let chosen: MuscleItem

    private var items: [(title: String, correct: String, chosen: String)] {
        [("起始", correct.origin, chosen.origin),
         ("停止", correct.insertion, chosen.insertion),
         ("支配神経", correct.innervation, chosen.innervation),
         ("作用", correct.action, chosen.action)]
            .filter { !$0.1.isEmpty || !$0.2.isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("見分けるポイント")
                .font(.subheadline.bold())
            ForEach(items, id: \.title) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if same(item.correct, item.chosen) {
                        Text("共通: \(item.correct)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        line(mark: "checkmark", color: Palette.correct, name: correct.quizName, text: item.correct)
                        line(mark: "xmark", color: Palette.incorrect, name: chosen.quizName, text: item.chosen)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func line(mark: String, color: Color, name: String, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: mark)
                .font(.caption.bold())
                .foregroundStyle(color)
                .accessibilityHidden(true)
            (Text(name).bold().foregroundColor(color) + Text("  \(text.isEmpty ? "—" : text)"))
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityLabel("\(mark == "checkmark" ? "正解" : "選んだ筋")、\(name)、\(text)")
    }

    /// 空白・句読点の違いだけなら同じとみなす
    private func same(_ a: String, _ b: String) -> Bool {
        let norm = { (s: String) in s.filter { !$0.isWhitespace && !"、,。・()（）".contains($0) } }
        return !a.isEmpty && norm(a) == norm(b)
    }
}
