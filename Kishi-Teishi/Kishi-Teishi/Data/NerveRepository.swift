//
//  NerveRepository.swift
//  Kishi-Teishi
//
//  神経データの読み込み。次の3つは別の情報なので、別ファイルで持つ。
//    nerve_master.json            神経そのもの(名称・髄節・起始・枝)
//    muscle_innervation_map.json  筋 ↔ 神経(運動支配)
//    cutaneous_field_master.json  皮神経 ↔ 皮膚の領域(感覚)
//  皮膚の感覚領域は隣り合う神経と重なり、個人差がある。症状だけで障害部位を特定しない。
//

import Foundation
import Combine

struct Nerve: Codable, Identifiable, Hashable {
    let id: String
    let name_ja: String
    let name_en: String
    let segments: String?
    let origin: String
    let parent: String?
    let branches: [String]
    let group: String
    let note: String
    let review_status: String
}

struct MuscleInnervation: Codable, Hashable {
    let muscle_id: String
    let muscle: String
    let nerve_id: String
    let role: String          // primary / partial
    let branch: String?
    let note: String
    let review_status: String

    var isPartial: Bool { role == "partial" }
}

struct CutaneousField: Codable, Identifiable, Hashable {
    let id: String
    let nerve_id: String
    let region_ja: String
    let description: String
    let overlap_note: String
    let review_status: String
}

enum ReviewGate {
    /// 公開基準: リリース版には未確認(draft)のデータを含めない。開発版ではすべて表示する
    nonisolated static func isPublishable(_ status: String?) -> Bool {
        #if DEBUG
        return true
        #else
        return status != "draft"
        #endif
    }
}

nonisolated private struct NerveMeshIndex: Decodable {
    struct Part: Decodable { let nerve_id: String }
    let parts: [Part]
}

@MainActor
final class NerveRepository: ObservableObject {
    static let shared = NerveRepository()

    @Published private(set) var nerves: [Nerve] = []
    @Published private(set) var innervations: [MuscleInnervation] = []
    @Published private(set) var fields: [CutaneousField] = []
    @Published private(set) var loadError: String?
    /// 3Dの神経メッシュがある神経ID(nerves.json)
    @Published private(set) var meshNerveIDs: Set<String> = []

    init() { load() }

    func load() {
        loadError = nil
        do {
            let n: [Nerve] = try Self.decode("nerve_master", key: "nerves")
            let i: [MuscleInnervation] = try Self.decode("muscle_innervation_map", key: "entries")
            let f: [CutaneousField] = try Self.decode("cutaneous_field_master", key: "fields")
            nerves = n.filter { ReviewGate.isPublishable($0.review_status) }
            let ids = Set(nerves.map(\.id))
            innervations = i.filter { ReviewGate.isPublishable($0.review_status) && ids.contains($0.nerve_id) }
            fields = f.filter { ReviewGate.isPublishable($0.review_status) && ids.contains($0.nerve_id) }
            meshNerveIDs = Self.loadMeshNerveIDs()
        } catch {
            loadError = "神経データを読み込めませんでした: \(error.localizedDescription)"
        }
    }

    nonisolated static func decode<T: Decodable>(_ name: String, key: String) throws -> [T] {
        let url = Bundle.main.url(forResource: name, withExtension: "json")
            ?? Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "AtlasWeb")
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        let data = try Data(contentsOf: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any], let array = root[key] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let part = try JSONSerialization.data(withJSONObject: array)
        return try JSONDecoder().decode([T].self, from: part)
    }

    nonisolated static func loadMeshNerveIDs() -> Set<String> {
        guard let url = Bundle.main.url(forResource: "nerves", withExtension: "json")
                ?? Bundle.main.url(forResource: "nerves", withExtension: "json", subdirectory: "AtlasWeb"),
              let data = try? Data(contentsOf: url),
              let index = try? JSONDecoder().decode(NerveMeshIndex.self, from: data) else { return [] }
        return Set(index.parts.map(\.nerve_id))
    }

    /// この神経、または枝に、3Dの神経メッシュがあるか
    func hasMesh(_ nerve: Nerve) -> Bool {
        if meshNerveIDs.contains(nerve.id) { return true }
        return branches(of: nerve).contains { hasMesh($0) }
    }

    // MARK: - 検索
    func nerve(_ id: String) -> Nerve? { nerves.first { $0.id == id } }

    func branches(of nerve: Nerve) -> [Nerve] {
        nerve.branches.compactMap { self.nerve($0) }
    }

    /// 神経が支配する筋(この神経そのもの、または枝を介して)
    func muscles(of nerve: Nerve, in store: MuscleStore) -> [(muscle: MuscleItem, entry: MuscleInnervation)] {
        innervations
            .filter { $0.nerve_id == nerve.id }
            .compactMap { e in store.muscles.first { $0.id == e.muscle_id }.map { ($0, e) } }
    }

    /// 筋を支配する神経
    func nerves(for muscleID: String) -> [(nerve: Nerve, entry: MuscleInnervation)] {
        innervations
            .filter { $0.muscle_id == muscleID }
            .compactMap { e in nerve(e.nerve_id).map { ($0, e) } }
    }

    func fields(of nerve: Nerve) -> [CutaneousField] {
        fields.filter { $0.nerve_id == nerve.id }
    }

    /// 事典に載せる神経: 筋支配・皮膚の領域・3Dの走行のどれかを持つもの
    var guideNerves: [Nerve] {
        let withMuscles = Set(innervations.map(\.nerve_id))
        let withFields = Set(fields.map(\.nerve_id))
        return nerves.filter { withMuscles.contains($0.id) || withFields.contains($0.id) || meshNerveIDs.contains($0.id) }
    }
}
