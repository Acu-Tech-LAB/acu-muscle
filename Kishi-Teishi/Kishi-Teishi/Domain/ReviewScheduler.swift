//
//  ReviewScheduler.swift
//  Kishi-Teishi
//
//  復習の優先順位づけ。
//  直近の誤答 > 正答率が低い > 最終回答から時間が空いた
//

import Foundation

enum ReviewScheduler {
    /// 復習期限が来ている筋肉(優先度の高い順)
    static func dueMuscleIDs(_ all: [ProgressSnapshot], now: Date = Date(), limit: Int = .max) -> [String] {
        let due = all.filter { p in
            guard p.answeredCount > 0 else { return false }
            return (p.nextReviewAt ?? .distantPast) <= now
        }
        return due.sorted { priority($0, now: now) > priority($1, now: now) }
            .prefix(limit)
            .map(\.muscleID)
    }

    /// 大きいほど先に復習する
    static func priority(_ p: ProgressSnapshot, now: Date) -> Double {
        var score = 0.0
        if let w = p.lastWrongAt, now.timeIntervalSince(w) < 2 * 86_400 { score += 100 }   // 直近の誤答
        score += (1 - p.accuracy) * 50                                                      // 正答率が低い
        if let next = p.nextReviewAt {
            score += min(max(now.timeIntervalSince(next) / 86_400, 0), 30)                  // 期限超過の日数
        }
        return score
    }
}
