//
//  ProgressStore.swift
//  Kishi-Teishi
//
//  回答履歴と習熟度の保存(SwiftData)。
//

import Foundation
import SwiftData

@Model
final class MuscleProgress {
    @Attribute(.unique) var muscleID: String
    var correctCount: Int = 0
    var wrongCount: Int = 0
    var streak: Int = 0
    var lastAnsweredAt: Date?
    var lastWrongAt: Date?
    var nextReviewAt: Date?
    var correctFormats: [String] = []

    init(muscleID: String) {
        self.muscleID = muscleID
    }

    var snapshot: ProgressSnapshot {
        ProgressSnapshot(
            muscleID: muscleID, correctCount: correctCount, wrongCount: wrongCount, streak: streak,
            lastAnsweredAt: lastAnsweredAt, lastWrongAt: lastWrongAt, nextReviewAt: nextReviewAt,
            correctFormats: Set(correctFormats)
        )
    }

    func apply(_ s: ProgressSnapshot) {
        correctCount = s.correctCount
        wrongCount = s.wrongCount
        streak = s.streak
        lastAnsweredAt = s.lastAnsweredAt
        lastWrongAt = s.lastWrongAt
        nextReviewAt = s.nextReviewAt
        correctFormats = Array(s.correctFormats).sorted()
    }
}

@Model
final class AnswerLog {
    var id: UUID = UUID()
    var muscleID: String
    var category: String
    var answeredAt: Date
    var isCorrect: Bool
    var responseTimeMs: Int

    init(muscleID: String, category: String, answeredAt: Date, isCorrect: Bool, responseTimeMs: Int) {
        self.muscleID = muscleID
        self.category = category
        self.answeredAt = answeredAt
        self.isCorrect = isCorrect
        self.responseTimeMs = responseTimeMs
    }
}

enum ProgressStore {
    /// 1回の回答を保存する。筋肉が特定できない問題(複数筋の3D骨指標など)は履歴だけ残す
    @MainActor
    static func record(in context: ModelContext, question: QuizQuestion, isCorrect: Bool, responseTime: TimeInterval, now: Date = Date()) {
        let key = question.muscleItem?.id ?? "landmark:\(question.landmarkQuestion?.correctID ?? question.muscleName)"
        context.insert(AnswerLog(muscleID: key, category: question.category.rawValue, answeredAt: now,
                                 isCorrect: isCorrect, responseTimeMs: Int(responseTime * 1000)))
        if let id = question.muscleItem?.id {
            let descriptor = FetchDescriptor<MuscleProgress>(predicate: #Predicate { $0.muscleID == id })
            let progress = (try? context.fetch(descriptor))?.first ?? {
                let p = MuscleProgress(muscleID: id)
                context.insert(p)
                return p
            }()
            progress.apply(MasteryCalculator.applying(answer: isCorrect, format: question.category.rawValue, at: now, to: progress.snapshot))
        }
        try? context.save()
    }
}
