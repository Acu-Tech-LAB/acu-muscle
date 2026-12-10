//
//  ProgressOverviewView.swift
//  Kishi-Teishi
//
//  筋肉ごとの習熟度(0〜5)と復習待ちの一覧。
//

import SwiftUI
import SwiftData

struct ProgressOverviewView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = MuscleStore.shared
    @Query private var progress: [MuscleProgress]

    private var snapshots: [ProgressSnapshot] { progress.map(\.snapshot) }

    private func level(_ id: String) -> Int {
        guard let p = progress.first(where: { $0.muscleID == id }) else { return 0 }
        return MasteryCalculator.level(for: p.snapshot)
    }

    private var levelCounts: [Int] {
        var counts = Array(repeating: 0, count: 6)
        for m in store.muscles { counts[level(m.id)] += 1 }
        return counts
    }

    private var weakest: [(MuscleItem, ProgressSnapshot)] {
        progress
            .filter { $0.correctCount + $0.wrongCount > 0 }
            .sorted { $0.snapshot.accuracy < $1.snapshot.accuracy }
            .prefix(10)
            .compactMap { p in store.muscles.first { $0.id == p.muscleID }.map { ($0, p.snapshot) } }
    }

    var body: some View {
        List {
                Section("習熟度の分布") {
                    ForEach((0...5).reversed(), id: \.self) { lv in
                        HStack {
                            LevelBadge(level: lv)
                            Spacer()
                            Text("\(levelCounts[lv]) 筋")
                                .monospacedDigit()
                        }
                        .accessibilityElement(children: .combine)
                    }
                }

                Section("復習待ち") {
                    let due = ReviewScheduler.dueMuscleIDs(snapshots)
                    Text(due.isEmpty ? "今日復習する筋肉はありません" : "\(due.count) 筋が復習の時期です")
                        .foregroundStyle(due.isEmpty ? .secondary : .primary)
                }

                if !weakest.isEmpty {
                    Section("正答率が低い筋肉") {
                        ForEach(weakest, id: \.0.id) { muscle, snap in
                            HStack {
                                Text(muscle.cleanName)
                                Spacer()
                                Text("\(Int(snap.accuracy * 100))%(\(snap.correctCount)/\(snap.answeredCount))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                LevelBadge(level: MasteryCalculator.level(for: snap))
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }

                Section {
                    Text("習熟度は、連続正解・正答率・出題形式の広がりから計算します。1回正解しただけでは上がりにくく、別の形式でも正解するとレベル4以上になります。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        .atlasList()
            .navigationTitle("進捗・習熟度")
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// 習熟度の表示(色だけでなく数値と文字でも伝える)
struct LevelBadge: View {
    let level: Int

    private var title: String {
        ["未学習", "学習中", "初級", "中級", "上級", "習得"][min(max(level, 0), 5)]
    }

    var body: some View {
        HStack(spacing: 6) {
            Text("Lv.\(level)")
                .font(.caption.bold().monospacedDigit())
            Text(title)
                .font(.caption)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color.accentColor.opacity(0.08 + 0.05 * Double(level)), in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("習熟度 \(level)、\(title)")
    }
}
