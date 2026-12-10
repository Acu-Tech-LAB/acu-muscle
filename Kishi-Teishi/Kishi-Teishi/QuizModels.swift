//
//  QuizModels.swift
//  Kishi-Teishi
//
//  解剖学・筋肉クイズのデータモデル
//  - 起始・停止、支配神経、作用、3D骨指標同定、国家試験総合模試に対応
//

import SwiftUI
import Combine

/// クイズの出題カテゴリー。並び順がクイズ画面の表示順(2列: 左→右、上→下)
enum QuizCategory: String, CaseIterable, Identifiable {
    case all = "総合模試"
    case review = "復習"
    case landmark3D = "3D骨指標"
    case attachment3D = "3D起始・停止"
    case muscleTap3D = "3D筋タップ"
    case nerveMuscle = "神経と支配筋"
    case originInsertion = "起始・停止"
    case innervation = "支配神経"
    case action = "作用・機能"

    var id: String { rawValue }

    var title: String { rawValue }

    var englishTitle: String {
        switch self {
        case .all: return "Comprehensive Exam"
        case .review: return "Review"
        case .nerveMuscle: return "Nerve & Muscle"
        case .originInsertion: return "Origin & Insertion"
        case .innervation: return "Nerve Innervation"
        case .action: return "Muscle Action"
        case .landmark3D: return "3D Landmarks"
        case .attachment3D: return "3D Attachments"
        case .muscleTap3D: return "3D Muscle Tap"
        }
    }

    var subtitle: String {
        switch self {
        case .all: return "全分野からランダム出題の実戦テスト"
        case .review: return "間違えた問題・忘れかけた筋肉を優先して出題"
        case .nerveMuscle: return "神経とその支配筋の対応(運動支配)"
        case .originInsertion: return "骨の付着部と筋肉の対応を覚える"
        case .innervation: return "国家試験最頻出の神経支配を攻略"
        case .action: return "関節運動と筋の協調・主動筋"
        case .landmark3D: return "3D骨格を360°回転して直接タップ同定"
        case .attachment3D: return "起始・停止の骨と、筋の走行をなぞる点線から筋を当てる"
        case .muscleTap3D: return "筋の名前から、3Dで位置を探してタップする"
        }
    }

    var icon: String {
        switch self {
        case .all: return "trophy.fill"
        case .review: return "arrow.triangle.2.circlepath"
        case .nerveMuscle: return "point.3.connected.trianglepath.dotted"
        case .originInsertion: return "link"
        case .innervation: return "bolt.fill"
        case .action: return "figure.run"
        case .landmark3D: return "cube.transparent.fill"
        case .attachment3D: return "point.topleft.down.curvedto.point.bottomright.up"
        case .muscleTap3D: return "hand.tap.fill"
        }
    }

    var themeColor: Color {
        switch self {
        case .all: return Color(red: 0.88, green: 0.22, blue: 0.25)       // Crimson Red
        case .review: return Color(red: 0.90, green: 0.55, blue: 0.10)    // Orange
        case .nerveMuscle: return Color(red: 0.05, green: 0.55, blue: 0.45) // Teal
        case .originInsertion: return Color(red: 0.15, green: 0.45, blue: 0.90) // Royal Blue
        case .innervation: return Color(red: 0.10, green: 0.68, blue: 0.50)     // Emerald Green
        case .action: return Color(red: 0.95, green: 0.50, blue: 0.15)          // Amber Orange
        case .landmark3D: return Color(red: 0.58, green: 0.32, blue: 0.88)      // Royal Purple
        case .attachment3D: return Color(red: 0.05, green: 0.50, blue: 0.55)    // Teal(停止の色)
        case .muscleTap3D: return Color(red: 0.80, green: 0.18, blue: 0.22)     // 筋の赤
        }
    }

    var gradient: LinearGradient {
        switch self {
        case .all:
            return LinearGradient(colors: [Color(red: 0.95, green: 0.25, blue: 0.30), Color(red: 0.80, green: 0.15, blue: 0.20)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .nerveMuscle:
            return LinearGradient(colors: [Color(red: 0.12, green: 0.70, blue: 0.58), Color(red: 0.04, green: 0.48, blue: 0.40)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .review:
            return LinearGradient(colors: [Color(red: 0.98, green: 0.62, blue: 0.18), Color(red: 0.88, green: 0.42, blue: 0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .originInsertion:
            return LinearGradient(colors: [Color(red: 0.20, green: 0.55, blue: 0.95), Color(red: 0.10, green: 0.35, blue: 0.85)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .innervation:
            return LinearGradient(colors: [Color(red: 0.15, green: 0.75, blue: 0.55), Color(red: 0.05, green: 0.58, blue: 0.42)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .action:
            return LinearGradient(colors: [Color(red: 0.98, green: 0.58, blue: 0.20), Color(red: 0.88, green: 0.40, blue: 0.10)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .landmark3D:
            return LinearGradient(colors: [Color(red: 0.68, green: 0.40, blue: 0.95), Color(red: 0.48, green: 0.22, blue: 0.80)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .attachment3D:
            return LinearGradient(colors: [Color(red: 0.85, green: 0.42, blue: 0.05), Color(red: 0.05, green: 0.50, blue: 0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .muscleTap3D:
            return LinearGradient(colors: [Color(red: 0.92, green: 0.30, blue: 0.30), Color(red: 0.72, green: 0.12, blue: 0.18)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

/// 3D骨指標クイズの候補ピン
struct Landmark: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let position: CGPoint
}

/// 3D骨指標クイズ1問分(候補ピンと正解)
struct LandmarkQuestion {
    let prompt: String
    let landmarks: [Landmark]
    let correctID: String
    var explanation: String = ""
    var boneGroup: String = "shoulder"
}

enum QuizState {
    case answering
    case correct
    case incorrect
}

/// クイズ1問のデータモデル
struct QuizQuestion: Identifiable {
    let id = UUID()
    let category: QuizCategory
    let region: String // 上肢、頭頸部、体幹、下肢
    let muscleName: String
    let prompt: String
    let subtitle: String?
    let options: [String] // 4択
    let correctIndex: Int
    let explanation: String
    var muscleItem: MuscleItem? = nil
    var landmarkQuestion: LandmarkQuestion? = nil // 3D骨指標問題用
    /// 3D付着クイズで、起始・停止の骨と点線を表示する筋(4択で筋名を当てる)
    var attachmentMuscleID: String? = nil
    /// 3D筋タップで、3D上で探してタップさせる筋(VoiceOver のときは4択で答える)
    var tapMuscleID: String? = nil

    var isAttachment3D: Bool { attachmentMuscleID != nil }
    var isMuscleTap3D: Bool { tapMuscleID != nil }

    var is3DLandmark: Bool {
        category == .landmark3D && landmarkQuestion != nil
    }

    var correctAnswer: String {
        if is3DLandmark, let lq = landmarkQuestion {
            if let idx = lq.landmarks.firstIndex(where: { $0.id == lq.correctID }) {
                let letter = String(UnicodeScalar(65 + idx)!)
                let name = lq.landmarks[idx].name
                return "\(letter)（\(name)）"
            }
            return lq.landmarks.first(where: { $0.id == lq.correctID })?.name ?? ""
        }
        guard correctIndex >= 0 && correctIndex < options.count else { return "" }
        return options[correctIndex]
    }
}

/// ユーザーの回答記録
struct UserAnswerRecord: Identifiable {
    let id = UUID()
    let question: QuizQuestion
    let selectedIndex: Int? // 4択の場合
    let selectedLandmarkID: String? // 3D骨指標の場合
    /// 3D筋タップで誤ってタップした筋の名前
    var selectedMuscleName: String? = nil
    let isCorrect: Bool
    let timeSpent: TimeInterval
}

/// クイズセッション情報（モーダル遷移を安全かつ確実に実行するため）
struct QuizSession: Identifiable {
    let id = UUID()
    let category: QuizCategory
    let region: String
    let questions: [QuizQuestion]
}

/// クイズ結果サマリー
struct QuizResultSummary {
    let category: QuizCategory
    let region: String
    let totalQuestions: Int
    let correctCount: Int
    let timeSpent: TimeInterval
    let records: [UserAnswerRecord]

    var accuracyRate: Double {
        guard totalQuestions > 0 else { return 0 }
        return Double(correctCount) / Double(totalQuestions) * 100.0
    }

    var rank: String {
        if accuracyRate >= 100 { return "S" }
        if accuracyRate >= 80 { return "A" }
        if accuracyRate >= 60 { return "B" }
        return "C"
    }

    var rankTitle: String {
        switch rank {
        case "S": return "解剖学マスター 🏆"
        case "A": return "合格レベル達成 🌟"
        case "B": return "あと一歩！復習推奨 📖"
        default: return "基礎を固めよう 💪"
        }
    }

    var incorrectQuestions: [QuizQuestion] {
        records.filter { !$0.isCorrect }.map { $0.question }
    }
}

/// 永続化される学習統計マネージャー
class QuizStatsManager: ObservableObject {
    static let shared = QuizStatsManager()

    @Published var totalAnswered: Int = 0
    @Published var totalCorrect: Int = 0
    @Published var currentStreak: Int = 0
    @Published var bestStreak: Int = 0

    private let kTotalAnswered = "kQuizTotalAnswered"
    private let kTotalCorrect = "kQuizTotalCorrect"
    private let kCurrentStreak = "kQuizCurrentStreak"
    private let kBestStreak = "kQuizBestStreak"

    init() {
        load()
    }

    func load() {
        totalAnswered = UserDefaults.standard.integer(forKey: kTotalAnswered)
        totalCorrect = UserDefaults.standard.integer(forKey: kTotalCorrect)
        currentStreak = UserDefaults.standard.integer(forKey: kCurrentStreak)
        bestStreak = UserDefaults.standard.integer(forKey: kBestStreak)
    }

    func record(isCorrect: Bool) {
        totalAnswered += 1
        if isCorrect {
            totalCorrect += 1
            currentStreak += 1
            if currentStreak > bestStreak {
                bestStreak = currentStreak
            }
        } else {
            currentStreak = 0
        }
        save()
    }

    private func save() {
        UserDefaults.standard.set(totalAnswered, forKey: kTotalAnswered)
        UserDefaults.standard.set(totalCorrect, forKey: kTotalCorrect)
        UserDefaults.standard.set(currentStreak, forKey: kCurrentStreak)
        UserDefaults.standard.set(bestStreak, forKey: kBestStreak)
    }

    var overallAccuracy: Double {
        guard totalAnswered > 0 else { return 0 }
        return Double(totalCorrect) / Double(totalAnswered) * 100.0
    }
}
