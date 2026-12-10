//
//  MasteryCalculator.swift
//  Kishi-Teishi
//
//  習熟度(0〜5)と次回復習日の計算。画面から独立した純粋なロジックなのでテストしやすい。
//  「直後に1回正解しただけ」では習得扱いにせず、別の出題形式でも正解したときに高いレベルにする。
//

import Foundation

/// 1つの筋肉についての学習状況(保存形式に依存しない)
struct ProgressSnapshot: Equatable {
    var muscleID: String
    var correctCount = 0
    var wrongCount = 0
    var streak = 0
    var lastAnsweredAt: Date? = nil
    var lastWrongAt: Date? = nil
    var nextReviewAt: Date? = nil
    /// 正解したことのある出題形式(QuizCategory.rawValue)
    var correctFormats: Set<String> = []

    var answeredCount: Int { correctCount + wrongCount }
    var accuracy: Double { answeredCount == 0 ? 0 : Double(correctCount) / Double(answeredCount) }
}

enum MasteryCalculator {
    /// 習熟度 0(未学習)〜5(習得)
    static func level(for p: ProgressSnapshot, now: Date = Date()) -> Int {
        guard p.answeredCount > 0 else { return 0 }
        var level = 1
        if p.streak >= 1 && p.accuracy >= 0.5 { level = 2 }
        if p.streak >= 2 && p.accuracy >= 0.6 { level = 3 }
        if p.streak >= 3 && p.correctFormats.count >= 2 { level = 4 }          // 形式をまたいだ正解が必要
        if p.streak >= 4 && p.correctFormats.count >= 3 && p.accuracy >= 0.8 { level = 5 }
        // 長く復習していないと1段階下げる
        if let last = p.lastAnsweredAt, now.timeIntervalSince(last) > 14 * 86_400 {
            level = max(1, level - 1)
        }
        return level
    }

    /// 回答後の次回復習日。誤答はすぐ(10分後)、連続正解が増えるほど間隔を広げる
    static func nextReview(after now: Date, isCorrect: Bool, streak: Int) -> Date {
        guard isCorrect else { return now.addingTimeInterval(10 * 60) }
        let days: Double
        switch streak {
        case ..<1: days = 0
        case 1: days = 1
        case 2: days = 3
        case 3: days = 7
        case 4: days = 14
        default: days = 30
        }
        return now.addingTimeInterval(days * 86_400)
    }

    /// 回答を反映した新しい学習状況
    static func applying(answer isCorrect: Bool, format: String, at now: Date, to p: ProgressSnapshot) -> ProgressSnapshot {
        var n = p
        n.lastAnsweredAt = now
        if isCorrect {
            n.correctCount += 1
            n.streak += 1
            n.correctFormats.insert(format)
        } else {
            n.wrongCount += 1
            n.streak = 0
            n.lastWrongAt = now
        }
        n.nextReviewAt = nextReview(after: now, isCorrect: isCorrect, streak: n.streak)
        return n
    }
}
