//
//  MuscleStore.swift
//  Kishi-Teishi
//
//  筋のデータ(MuscleItem)と読み込み(MuscleStore)。muscle_book.json を読む。
//

import SwiftUI
import Combine

struct MuscleItem: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let regions: [String]
    let origin: String
    let insertion: String
    let innervation: String
    let action: String
    let bones: [String]
    let four_region: String?
    let origin_bones: [String]?
    let insertion_bones: [String]?
    /// 照合状態: draft(未確認) / source_checked(公開資料と照合済み) / anatomy_reviewed(教科書で確認済み)
    let review_status: String?
    /// 3D表示の状態: ok / approximate(近似) / unavailable(元データに筋のメッシュが無い)
    let mesh_status: String?
    let mesh_note: String?

    var fourRegion: String {
        four_region ?? "体幹"
    }

    var cleanName: String {
        let first = name.components(separatedBy: "\n").first ?? name
        return first.replacingOccurrences(of: "\\(.*?\\)", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    var primaryRegion: String {
        regions.first ?? fourRegion
    }

    var majorCategory: String {
        fourRegion
    }

    /// 選択肢に出す名前。「長頭」「短頭」のように筋名だけでは区別できないものは、親の筋名を付ける(例: 大腿二頭筋長頭)
    var quizName: String {
        let c = cleanName
        guard c.hasSuffix("頭"), !c.contains("筋"),
              let parent = name.firstMatch(of: /[\(（]([^)）]+)[\)）]/)?.1 else { return c }
        return String(parent) + c
    }
}

@MainActor
class MuscleStore: ObservableObject {
    static let shared = MuscleStore()

    @Published var muscles: [MuscleItem] = []
    /// データの読み込みに失敗したときの理由(nilなら正常)。画面側でエラー表示に使う
    @Published var loadError: String?
    @Published var bonesWithCounts: [(bone: String, count: Int)] = []

    init() {
        loadMuscles()
    }

    /// 公開基準: リリース版には未確認(draft)のデータを含めない。開発版では確認のためすべて表示する
    nonisolated static func publishable(_ items: [MuscleItem]) -> [MuscleItem] {
        #if DEBUG
        return items
        #else
        return items.filter { $0.review_status != "draft" }
        #endif
    }

    func loadMuscles() {
        loadError = nil
        // Try Bundle resources
        var data: Data?
        if let url = Bundle.main.url(forResource: "muscle_book", withExtension: "json") {
            data = try? Data(contentsOf: url)
        }
        if data == nil {
            let directPath = Bundle.main.bundlePath + "/muscle_book.json"
            data = try? Data(contentsOf: URL(fileURLWithPath: directPath))
        }

        if let data = data {
            do {
                let items = try JSONDecoder().decode([MuscleItem].self, from: data)
                self.muscles = Self.publishable(items)
                if items.isEmpty {
                    loadError = "利用できる筋肉データがありません。"
                }
            } catch {
                print("[MuscleStore] Failed to decode muscle_book.json: \(error)")
                loadError = "筋肉データを読み込めませんでした(形式が不正です)"
            }
        } else {
            loadError = "筋肉データ(muscle_book.json)が見つかりません"
        }

        // Aggregate bone counts
        var counts: [String: Int] = [:]
        for m in muscles {
            for b in m.bones {
                counts[b, default: 0] += 1
            }
        }
        self.bonesWithCounts = counts.sorted(by: { $0.value > $1.value }).map { ($0.key, $0.value) }
    }
}
