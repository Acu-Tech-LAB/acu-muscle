//
//  LearnContent.swift
//  Kishi-Teishi
//
//  「学ぶ」タブの3D学習コンテンツ(付着マップ・ガイド学習・層めくり)のデータ。
//  tools/build_learn_content.py が作る bone_map.json / learn_lessons.json / layer_peel.json を読む。
//  公開基準: リリース版では、未確認(draft)のレッスン・層と、公開しない筋を出さない(ReviewGate・MuscleStore と同じ規則)。
//

import Foundation

// MARK: - 付着マップ

struct BoneMapData: Decodable {
    let regions: [BoneRegion]
    let bones: [String: BoneEntry]
}

struct BoneRegion: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    /// 最初の視点(front / back / side)
    let view: String
    /// 骨(右側のメッシュ名)
    let bones: [String]
}

struct BoneEntry: Decodable {
    let name: String
    let muscles: [BoneMuscle]
}

struct BoneMuscle: Decodable, Hashable {
    let id: String
    /// origin(この骨から起こる) / insertion(この骨に停止する)
    let role: String
}

// MARK: - ガイド学習

struct Lesson: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let region: String
    let view: String
    let muscles: [String]
    /// 筋ごとの視点(既定は view)
    let views: [String: String]?
    let intro: String
    let points: [LessonPoint]
    let review_status: String?

    func view(for muscleID: String) -> String { views?[muscleID] ?? view }
}

struct LessonPoint: Decodable, Hashable {
    let text: String
    let focus: [String]
    let view: String?
}

// MARK: - ガイド学習(動作ごと)

struct MovementMuscle: Decodable, Hashable {
    let id: String
    /// 働く部分(上部線維・長頭など)。筋全体なら nil
    let part: String?
}

struct Movement: Decodable, Identifiable, Hashable {
    let id: String
    /// 部位の見出し(肩関節・股関節など)
    let joint: String
    let title: String
    let view: String
    let definition: String
    /// 主動作筋
    let primary: [MovementMuscle]
    /// 協力筋
    let support: [MovementMuscle]
    let review_status: String?

    var muscleIDs: [String] { (primary + support).map(\.id) }
}

// MARK: - 層めくり

struct LayerRegion: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let region: String
    let view: String
    /// 浅層 → 深層
    let layers: [[String]]
    let review_status: String?
}

// MARK: - 読み込み

@MainActor
enum LearnContent {
    private struct LessonsFile: Decodable { let lessons: [Lesson] }
    private struct LayersFile: Decodable { let regions: [LayerRegion] }
    private struct MovementsFile: Decodable { let movements: [Movement] }

    private static func load<T: Decodable>(_ name: String, as type: T.Type) -> T? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json")
                ?? Bundle.main.url(forResource: "AtlasWeb/" + name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        do { return try JSONDecoder().decode(T.self, from: data) } catch {
            print("[LearnContent] \(name).json を読めません: \(error)")
            return nil
        }
    }

    /// 公開する筋(リリース版では draft を除く)
    private static var publishable: Set<String> { Set(MuscleStore.shared.muscles.map(\.id)) }

    /// 付着マップ。公開しない筋は除き、つく筋が無くなった骨は部位から外す
    static let boneMap: BoneMapData? = {
        guard let raw = load("bone_map", as: BoneMapData.self) else { return nil }
        let ok = publishable
        var bones: [String: BoneEntry] = [:]
        for (key, entry) in raw.bones {
            let muscles = entry.muscles.filter { ok.contains($0.id) }
            if !muscles.isEmpty { bones[key] = BoneEntry(name: entry.name, muscles: muscles) }
        }
        let regions = raw.regions.map { BoneRegion(id: $0.id, title: $0.title, view: $0.view, bones: $0.bones.filter { bones[$0] != nil }) }
            .filter { !$0.bones.isEmpty }
        return BoneMapData(regions: regions, bones: bones)
    }()

    /// ガイド学習。公開しない筋を除き、筋が2つ未満になったレッスンは出さない
    static let lessons: [Lesson] = {
        let ok = publishable
        return (load("learn_lessons", as: LessonsFile.self)?.lessons ?? [])
            .filter { ReviewGate.isPublishable($0.review_status) }
            .compactMap { l in
                let muscles = l.muscles.filter { ok.contains($0) }
                guard muscles.count >= 2 else { return nil }
                let points = l.points.compactMap { p -> LessonPoint? in
                    let f = p.focus.filter { ok.contains($0) }
                    return f.isEmpty ? nil : LessonPoint(text: p.text, focus: f, view: p.view)
                }
                return Lesson(id: l.id, title: l.title, region: l.region, view: l.view, muscles: muscles, views: l.views,
                              intro: l.intro, points: points, review_status: l.review_status)
            }
    }()

    /// 動作ごと。公開しない筋を除き、主動作筋が無くなった動作は出さない
    static let movements: [Movement] = {
        let ok = publishable
        return (load("movement_lessons", as: MovementsFile.self)?.movements ?? [])
            .filter { ReviewGate.isPublishable($0.review_status) }
            .compactMap { m in
                let primary = m.primary.filter { ok.contains($0.id) }
                guard !primary.isEmpty else { return nil }
                return Movement(id: m.id, joint: m.joint, title: m.title, view: m.view, definition: m.definition,
                                primary: primary, support: m.support.filter { ok.contains($0.id) },
                                review_status: m.review_status)
            }
    }()

    /// 層めくり。公開しない筋を除き、空になった層は詰める。層が2つ未満の部位は出さない
    static let layerRegions: [LayerRegion] = {
        let ok = publishable
        return (load("layer_peel", as: LayersFile.self)?.regions ?? [])
            .filter { ReviewGate.isPublishable($0.review_status) }
            .compactMap { r in
                let layers = r.layers.map { $0.filter { ok.contains($0) } }.filter { !$0.isEmpty }
                guard layers.count >= 2 else { return nil }
                return LayerRegion(id: r.id, title: r.title, region: r.region, view: r.view, layers: layers, review_status: r.review_status)
            }
    }()

    // MARK: - 神経マップ
    private struct NerveMapFile: Decodable { let muscle_y: [String: Double] }

    /// 筋の中心の高さ(m)。支配筋を上から下へ並べるのに使う(3Dのメッシュがある筋だけ)
    static let muscleHeights: [String: Double] = load("nerve_map", as: NerveMapFile.self)?.muscle_y ?? [:]

    static func muscle(_ id: String) -> MuscleItem? { MuscleStore.shared.muscles.first { $0.id == id } }

    /// 監修前のコンテンツか(開発版でだけ表示される)
    static func isDraft(_ status: String?) -> Bool { (status ?? "draft") == "draft" }
}
