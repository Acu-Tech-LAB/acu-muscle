//
//  QuizResultView.swift
//  Kishi-Teishi
//
//  クイズ結果・成績サマリー画面
//  - スコア、ランク判定 (S/A/B/C)、所要時間
//  - 間違えた問題の再挑戦 & 詳細見直し
//

import SwiftUI
import SwiftData

struct QuizResultView: View {
    @Environment(\.dismiss) private var dismiss

    let summary: QuizResultSummary
    let onRestart: () -> Void
    let onRetryMistakes: ([QuizQuestion]) -> Void

    @Query private var progress: [MuscleProgress]
    @State private var showing3DMuscleSheet: Bool = false
    @State private var selectedMuscleFor3D: MuscleItem? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Score & Rank Hero Card
                scoreHeroCard

                // Performance Metrics Grid
                metricsGrid

                masterySection

                // Review Section Header
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "list.clipboard.fill")
                            .foregroundStyle(.blue)
                        Text("問題の見直し・解説")
                            .font(.headline)
                        Spacer()
                        Text("全 \(summary.totalQuestions) 問")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    // Question Review List
                    ForEach(Array(summary.records.enumerated()), id: \.offset) { index, record in
                        questionReviewRow(index: index, record: record)
                    }
                }
                .padding(16)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16))

                // Bottom Action Buttons
                bottomActionButtons
            }
            .padding(16)
        }
        .background(Palette.paper)
        .navigationTitle("結果発表")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("完了") {
                    dismiss()
                }
                .fontWeight(.bold)
            }
        }
        .fullScreenCover(isPresented: $showing3DMuscleSheet) {
            if let muscle = selectedMuscleFor3D {
                Muscle3DView(muscle: muscle)
            }
        }
    }

    // MARK: - Score & Rank Hero Card
    private var scoreHeroCard: some View {
        VStack(spacing: 10) {
            Text("正答率").font(.headline).foregroundStyle(.secondary)
            Text("\(Int(summary.accuracyRate))%")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(summary.accuracyRate >= 60 ? Palette.correct : Palette.incorrect)
            Text("\(summary.totalQuestions) 問中 \(summary.correctCount) 問 正解").font(.body)
            if !summary.incorrectQuestions.isEmpty {
                Text("間違えた筋は、復習モードと「今日の復習」で優先して出題されます。")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    /// 今回出題された筋の、いまの習熟度
    @ViewBuilder private var masterySection: some View {
        let muscles = Array(Dictionary(grouping: summary.records.compactMap { $0.question.muscleItem }, by: \.id).values.compactMap(\.first))
            .sorted { $0.cleanName < $1.cleanName }
        if !muscles.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("今回の筋の習熟度").font(.headline)
                ForEach(muscles) { m in
                    let lv = progress.first { $0.muscleID == m.id }.map { MasteryCalculator.level(for: $0.snapshot) } ?? 0
                    HStack {
                        Text(m.cleanName).font(.body)
                        Spacer()
                        LevelBadge(level: lv)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("同じ形式だけでなく、別の形式でも正解すると習熟度が上がります。").font(.footnote).foregroundStyle(.secondary)
            }
            .padding(16)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Performance Metrics Grid
    private var metricsGrid: some View {
        HStack(spacing: 12) {
            metricItem(
                icon: "clock.fill",
                title: "所要時間",
                value: formatDuration(summary.timeSpent),
                color: .orange
            )

            metricItem(
                icon: "bolt.stop.fill",
                title: "平均回答時間",
                value: String(format: "%.1f秒/問", summary.totalQuestions > 0 ? summary.timeSpent / Double(summary.totalQuestions) : 0),
                color: .cyan
            )

            metricItem(
                icon: "flag.checkered",
                title: "出題範囲",
                value: summary.region,
                color: .purple
            )
        }
    }

    private func metricItem(icon: String, title: String, value: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)

            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Question Review Row
    private var questionReviewRow: some View {
        EmptyView()
    }

    @ViewBuilder
    private func questionReviewRow(index: Int, record: UserAnswerRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                // Correct / Incorrect Badge
                ZStack {
                    Circle()
                        .fill(record.isCorrect ? Palette.correct.opacity(0.15) : Palette.incorrect.opacity(0.15))
                        .frame(width: 26, height: 26)

                    Image(systemName: record.isCorrect ? "checkmark" : "xmark")
                        .font(.system(.footnote, weight: .bold))
                        .foregroundStyle(record.isCorrect ? Palette.correct : Palette.incorrect)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("第 \(index + 1) 問: \(record.question.prompt.replacingOccurrences(of: "\n", with: " "))")
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)

                    if record.question.is3DLandmark {
                        if !record.isCorrect, let selID = record.selectedLandmarkID,
                           let lq = record.question.landmarkQuestion,
                           let idx = lq.landmarks.firstIndex(where: { $0.id == selID }) {
                            let letter = String(UnicodeScalar(65 + idx)!)
                            let name = lq.landmarks[idx].name
                            Text("あなたの回答: \(letter)（\(name)）")
                                .font(.caption)
                                .foregroundStyle(Palette.incorrect)
                        }
                        Text("正解: \(record.question.correctAnswer)")
                            .font(.caption.bold())
                            .foregroundStyle(Palette.correct)
                    } else {
                        if !record.isCorrect, let selIdx = record.selectedIndex, selIdx < record.question.options.count {
                            Text("あなたの回答: \(record.question.options[selIdx])")
                                .font(.caption)
                                .foregroundStyle(Palette.incorrect)
                        }
                        if !record.isCorrect, let name = record.selectedMuscleName {
                            Text("あなたの回答: \(name)")
                                .font(.caption)
                                .foregroundStyle(Palette.incorrect)
                        }
                        Text("正解: \(record.question.correctAnswer)")
                            .font(.caption.bold())
                            .foregroundStyle(Palette.correct)
                    }
                }

                Spacer()

                if let muscle = record.question.muscleItem {
                    Button {
                        selectedMuscleFor3D = muscle
                        showing3DMuscleSheet = true
                    } label: {
                        Image(systemName: "cube.transparent")
                            .font(.caption.bold())
                            .foregroundStyle(.blue)
                            .padding(6)
                            .background(Color.blue.opacity(0.1), in: Circle())
                    }
                }
            }

            Divider()
        }
    }

    // MARK: - Bottom Action Buttons
    private var bottomActionButtons: some View {
        VStack(spacing: 12) {
            // Retry Mistakes Only Button
            if !summary.incorrectQuestions.isEmpty {
                Button {
                    onRetryMistakes(summary.incorrectQuestions)
                } label: {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("間違えた \(summary.incorrectQuestions.count) 問を再挑戦")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.orange, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
                }
            }

            // Retry All
            Button {
                onRestart()
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("もう一度挑戦")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.blue, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(.white)
            }

            // Return to Home
            Button {
                dismiss()
            } label: {
                Text("クイズトップへ戻る")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            }
        }
        .padding(.top, 8)
    }

    // MARK: - Color & Formatting Helpers
    private func formatDuration(_ duration: TimeInterval) -> String {
        let m = Int(duration) / 60
        let s = Int(duration) % 60
        if m > 0 {
            return "\(m)分\(s)秒"
        } else {
            return "\(s)秒"
        }
    }
}
