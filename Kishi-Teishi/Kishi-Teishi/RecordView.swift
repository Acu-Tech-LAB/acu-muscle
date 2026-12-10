//
//  RecordView.swift
//  Kishi-Teishi
//
//  「記録」タブ。進捗・学習統計・設定・ライセンスを1か所にまとめる。
//

import SwiftUI
import SwiftData

struct RecordView: View {
    @ObservedObject private var stats = QuizStatsManager.shared
    @ObservedObject private var store = MuscleStore.shared
    @Query private var progress: [MuscleProgress]

    var body: some View {
        NavigationStack {
            List {
                Section("習熟度") {
                    let levels = progress.map { MasteryCalculator.level(for: $0.snapshot) }
                    HStack(spacing: 8) {
                        ForEach([5, 4, 3], id: \.self) { lv in
                            VStack(spacing: 4) {
                                Text("\(levels.filter { $0 == lv }.count)").font(.title2.bold().monospacedDigit())
                                LevelBadge(level: lv)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 4)
                    NavigationLink("習熟度の分布と苦手な筋") { ProgressOverviewView() }
                }
                .listRowBackground(Palette.surface)
                Section("クイズの記録") {
                    LabeledContent("解答した問題", value: "\(stats.totalAnswered) 問")
                    LabeledContent("正答率", value: stats.totalAnswered > 0 ? String(format: "%.0f%%", stats.overallAccuracy) : "―")
                    LabeledContent("最高連続正解", value: "\(stats.bestStreak) 回")
                }
                .listRowBackground(Palette.surface)
                Section("アプリ") {
                    NavigationLink("設定・出典・医学的な注意") { SettingsView() }
                    NavigationLink("オープンソースライセンス") { LicensesView() }
                }
                .listRowBackground(Palette.surface)
            }
            .atlasList()
            .navigationTitle("記録")
        }
    }
}
