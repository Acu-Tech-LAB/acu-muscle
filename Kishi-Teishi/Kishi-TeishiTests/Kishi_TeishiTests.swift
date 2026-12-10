//
//  Kishi_TeishiTests.swift
//  Kishi-TeishiTests
//
//  データの整合・問題生成・習熟度計算のテスト。
//

import Testing
import Foundation
import UIKit
@testable import Kishi_Teishi

// MARK: - リソース読み込み

private func bundleURL(_ name: String, _ ext: String) -> URL? {
    let bundle = Bundle(for: MuscleStore.self)
    return bundle.url(forResource: name, withExtension: ext)
        ?? bundle.url(forResource: name, withExtension: ext, subdirectory: "AtlasWeb")
}

private func jsonObject(_ name: String) throws -> Any {
    let url = try #require(bundleURL(name, "json"), "\(name).json がバンドルに無い")
    return try JSONSerialization.jsonObject(with: Data(contentsOf: url))
}

// MARK: - データの整合

@MainActor
struct DataIntegrityTests {
    @Test func musclesLoadWithUniqueIDs() {
        let muscles = MuscleStore.shared.muscles
        #expect(muscles.count == 160)
        #expect(Set(muscles.map(\.id)).count == muscles.count, "筋肉IDが重複している")
        #expect(muscles.allSatisfy { !$0.cleanName.isEmpty && !$0.origin.isEmpty && !$0.insertion.isEmpty })
    }

    @Test func landmarksAreWellFormed() {
        let all = LandmarkRepository.all
        #expect(!all.isEmpty, Comment(rawValue: LandmarkRepository.loadError ?? "landmarks.json が空"))
        #expect(Set(all.map(\.id)).count == all.count, "骨指標IDが重複している")
        let regions: Set<String> = ["上肢", "下肢", "体幹", "頭頸部"]
        #expect(all.allSatisfy { regions.contains($0.region) && !$0.muscle.isEmpty })
        // 候補ピンは同じ骨グループの中から出すので、各グループに2か所以上必要
        for (group, items) in Dictionary(grouping: all, by: \.boneGroup) {
            #expect(items.count >= 2, "\(group) の骨指標が少なすぎる")
        }
    }

    /// quiz.html が読む座標(pos/normal/view)が全指標に揃っている
    @Test func landmarkJSONHasCoordinatesForWebView() throws {
        let list = try #require(try jsonObject("landmarks") as? [[String: Any]])
        for item in list {
            let id = item["id"] as? String ?? "?"
            #expect((item["pos"] as? [Double])?.count == 3, "\(id): pos")
            #expect((item["normal"] as? [Double])?.count == 3, "\(id): normal")
            #expect(["front", "back"].contains(item["view"] as? String ?? ""), "\(id): view")
        }
    }

    @Test func landmarkQuestionsReferenceExistingLandmarks() {
        let ids = Set(LandmarkRepository.all.map(\.id))
        let questions = QuizEngine.shared.generateQuiz(category: .landmark3D, count: 40)
        #expect(!questions.isEmpty)
        for q in questions {
            let lq = q.landmarkQuestion
            #expect(lq != nil)
            #expect(ids.contains(lq?.correctID ?? ""))
            #expect(lq?.landmarks.contains { $0.id == lq?.correctID } == true)
        }
    }

    /// 3Dで光らせる骨のメッシュ名が、実際のアトラスに存在する
    @Test func boneMeshNamesExistInAtlas() throws {
        let atlas = try #require(try jsonObject("atlas") as? [String: Any])
        let parts = try #require(atlas["parts"] as? [[String: Any]])
        let names = Set(parts.compactMap { $0["name"] as? String })
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        for m in book {
            let name = m["name"] as? String ?? "?"
            for key in ["bones_right", "bones_left"] {
                for mesh in m[key] as? [String] ?? [] {
                    #expect(names.contains(mesh), "\(name): \(mesh) がアトラスに無い")
                }
            }
        }
    }

    @Test func boneListsAreConsistent() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        for m in book {
            let name = m["name"] as? String ?? "?"
            let origin = m["origin_bones"] as? [String] ?? []
            let insertion = m["insertion_bones"] as? [String] ?? []
            let bones = m["bones"] as? [String] ?? []
            #expect(Set(bones) == Set(origin + insertion), "\(name): bones が起始・停止の合計と一致しない")
        }
    }

    /// 肋骨番号が文章どおりに反映されている(以前は常に第4〜6肋骨になっていた)
    @Test func ribNumbersFollowText() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        let latissimus = try #require(book.first { ($0["name"] as? String) == "広背筋" })
        let right = latissimus["bones_right"] as? [String] ?? []
        #expect(right.contains("Ninth rib.r"))
        #expect(right.contains("Twelfth rib.r"))
        #expect(!right.contains("Fourth rib.r"))
    }

    /// 肋軟骨・尾骨・椎骨の範囲など、以前3Dで欠けていた起始・停止の骨が表示される
    @Test func previouslyMissingAttachmentBonesAreShown() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        func right(_ name: String) -> [String] {
            (book.first { ($0["name"] as? String)?.hasPrefix(name) == true }?["bones_right"] as? [String]) ?? []
        }
        #expect(right("腹直筋").contains("Costal cartilage of fifth rib.r"))
        #expect(right("大胸筋").contains("Costal cartilage of first rib.r"))
        #expect(right("尾骨筋").contains("Coccyx"))
        #expect(right("恥骨尾骨筋").contains("Coccyx") && !right("恥骨尾骨筋").contains("Sacrum"))
        #expect(right("上後鋸筋").contains("Vertebra C7") && right("上後鋸筋").contains("Vertebra T1"))
        #expect(right("広背筋").contains("Vertebra T10"))
        #expect(right("後脛骨筋").contains("Cuboid bone.r"))
        #expect(right("母指内転筋").contains("Trapezoid bone.r"))
    }

    /// 手の筋に足の記載(足底神経・中足骨・踵骨など)が混ざっていない。以前は混入していた
    @Test func upperLimbMusclesHaveNoFootTerms() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        let foot = try Regex("足底神経|腓骨神経|中足骨|踵骨|楔状骨|立方骨|腓骨|脛骨|母趾|小趾")
        for m in book where (m["four_region"] as? String) == "上肢" {
            let name = m["name"] as? String ?? "?"
            for key in ["origin", "insertion", "innervation"] {
                let text = m[key] as? String ?? ""
                #expect(text.firstMatch(of: foot) == nil, "\(name) の\(key)に足の記載: \(text)")
            }
        }
    }

    /// 下肢の筋の用語は「趾」(「指」ではない)
    @Test func lowerLimbMusclesUseToeTerminology() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        for m in book where (m["four_region"] as? String) == "下肢" {
            let name = m["name"] as? String ?? "?"
            for key in ["name", "origin", "insertion", "action"] {
                #expect(!(m[key] as? String ?? "").contains("指"), "\(name) の\(key)に「指」: 下肢では「趾」を使う")
            }
        }
    }

    @Test func reviewMetadataIsConsistent() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        let allowed: Set<String> = ["draft", "source_checked", "anatomy_reviewed"]
        for m in book {
            let name = m["name"] as? String ?? "?"
            let status = m["review_status"] as? String ?? ""
            #expect(allowed.contains(status), "\(name): review_status が不正")
            let refs = m["source_refs"] as? [[String: Any]] ?? []
            let notes = m["review_notes"] as? [String] ?? []
            if status == "source_checked" { #expect(!refs.isEmpty, "\(name): 照合済みなのに出典が無い") }
            if status == "draft" { #expect(!notes.isEmpty, "\(name): 未確認の理由が書かれていない") }
            #expect(m["schema_version"] as? String == "1.1.0")
        }
    }

    /// 3Dのメッシュが無い筋は、別の筋のメッシュを流用せず空にし、状態を持つ(以前は咬筋などに広頚筋のメッシュを表示していた)
    @Test func muscleMeshStatusIsHonest() throws {
        let index = try #require(try jsonObject("muscle_mesh_index") as? [String: Any])
        let muscles = try #require(index["muscles"] as? [[String: Any]])
        var unavailable = 0
        for m in muscles {
            let name = m["cleanName"] as? String ?? "?"
            let status = m["mesh_status"] as? String ?? ""
            let parts = (m["parts_right"] as? [String] ?? []) + (m["parts_left"] as? [String] ?? [])
            #expect(["ok", "approximate", "unavailable"].contains(status), "\(name): mesh_status が不正")
            if status == "unavailable" { unavailable += 1; #expect(parts.isEmpty, "\(name): メッシュ無しなのに部品がある") }
            if status != "unavailable" { #expect(!parts.isEmpty, "\(name): 3D表示する部品が無い") }
            if status == "approximate" { #expect(!(m["mesh_note"] as? String ?? "").isEmpty, "\(name): 近似の理由が無い") }
            // 広頚筋以外は platysma を使わない
            if name != "広頚筋" { #expect(!parts.contains { $0.lowercased().contains("platysma") }, "\(name): 広頚筋のメッシュを流用している") }
        }
        #expect(unavailable > 0)
    }

    @Test func meshIndexMatchesMuscleBook() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        let index = try #require(try jsonObject("muscle_mesh_index") as? [String: Any])
        let muscles = try #require(index["muscles"] as? [[String: Any]])
        #expect(book.count == muscles.count)
        let byID = Dictionary(uniqueKeysWithValues: muscles.compactMap { m in (m["id"] as? String).map { ($0, m) } })
        for m in book {
            let id = m["id"] as? String ?? ""
            #expect((byID[id]?["bones_right"] as? [String]) == (m["bones_right"] as? [String]), "\(id): 3Dの索引と事典がずれている")
        }
    }
}

// MARK: - 神経データ

@MainActor
struct NerveDataTests {
    private let repo = NerveRepository.shared

    @Test func nervesLoad() {
        #expect(repo.loadError == nil, Comment(rawValue: repo.loadError ?? ""))
        // 皮膚の感覚領域(11件)は出典の許諾が確認できず収録していないため、空でよい
        #expect(!repo.nerves.isEmpty && !repo.innervations.isEmpty)
        #expect(Set(repo.nerves.map(\.id)).count == repo.nerves.count, "神経IDが重複している")
    }

    @Test func referencesResolve() {
        let nerveIDs = Set(repo.nerves.map(\.id))
        let muscleIDs = Set(MuscleStore.shared.muscles.map(\.id))
        // リリース版では未確認(draft)の神経が除かれるため、除かれた神経への参照は許す(確認済みの親が未確認の枝を持つ場合)
        let allIDs = Set(((try? NerveRepository.decode("nerve_master", key: "nerves")) ?? []).map { (n: Nerve) in n.id })
        for n in repo.nerves {
            if let p = n.parent { #expect(allIDs.contains(p), "\(n.id): 親 \(p) が無い"); #expect(nerveIDs.contains(p) || !ReviewGate.isPublishable("draft"), "\(n.id): 親 \(p) が見えない") }
            for b in n.branches { #expect(allIDs.contains(b), "\(n.id): 枝 \(b) が無い") }
        }
        for e in repo.innervations {
            #expect(nerveIDs.contains(e.nerve_id), "\(e.muscle): 神経 \(e.nerve_id) が無い")
            #expect(muscleIDs.contains(e.muscle_id), "筋ID \(e.muscle_id) が無い")
            if let b = e.branch { #expect(nerveIDs.contains(b), "枝 \(b) が無い") }
        }
        for f in repo.fields { #expect(nerveIDs.contains(f.nerve_id), "\(f.id): 神経が無い") }
    }

    @Test func everyMuscleHasAnInnervation() {
        let covered = Set(repo.innervations.map(\.muscle_id))
        #if DEBUG
        // 上肢の神経と肋間神経は出典の許諾が確認できず支配の対応から除外している。対応が無くてよいのは、記載がそれらの神経の筋だけ
        let held = ["腕神経叢", "胸筋神経", "肩甲背神経", "肩甲上神経", "肩甲下神経", "長胸神経", "胸背神経",
                    "腋窩神経", "筋皮神経", "橈骨神経", "正中神経", "尺骨神経", "肋間神経"]
        for m in MuscleStore.shared.muscles where !covered.contains(m.id) {
            #expect(held.contains { m.innervation.contains($0) }, "\(m.cleanName) に支配神経が無い")
        }
        #endif
    }

    /// 構造化データと、筋の記載(支配神経の文章)が食い違っていない(上肢の主要な神経)
    @Test func structuredInnervationMatchesMuscleText() {
        let key: [String: String] = ["axillary": "腋窩神経", "musculocutaneous": "筋皮神経", "radial": "橈骨神経", "median": "正中神経",
                                     "ulnar": "尺骨神経", "suprascapular": "肩甲上神経", "dorsal_scapular": "肩甲背神経",
                                     "long_thoracic": "長胸神経", "thoracodorsal": "胸背神経"]
        for e in repo.innervations where e.review_status == "source_checked" {
            guard let word = key[e.nerve_id], let m = MuscleStore.shared.muscles.first(where: { $0.id == e.muscle_id }) else { continue }
            let text = m.innervation
            // 枝の名前で書かれている場合(前骨間神経・後骨間神経・深枝・浅枝・母指球筋反回枝)も許す
            let branchWords = ["骨間神経", "深枝", "浅枝", "反回枝"]
            #expect(text.contains(word) || branchWords.contains { text.contains($0) }, "\(m.cleanName): 構造化データは\(word)だが、記載は「\(text)」")
        }
    }

    /// 確認済み(source_checked)の神経は、出典(URL)と「教科書での確認は未了」の注記を持ち、親も確認済みである(リリース版で親が欠けない)
    @Test func sourceCheckedNervesCarrySourcesAndHaveCheckedParents() throws {
        let all: [Nerve] = try NerveRepository.decode("nerve_master", key: "nerves")
        let status = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0.review_status) })
        let url = try #require(Bundle(for: MuscleStore.self).url(forResource: "nerve_master", withExtension: "json"))
        let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        for n in root["nerves"] as? [[String: Any]] ?? [] where n["review_status"] as? String == "source_checked" {
            let id = n["id"] as? String ?? ""
            let refs = n["source_refs"] as? [[String: String]] ?? []
            #expect(!refs.isEmpty && refs.allSatisfy { ($0["url"] ?? "").hasPrefix("https://") }, "\(id): 出典(URL)が無い")
            if let parent = n["parent"] as? String { #expect(status[parent] == "source_checked", "\(id): 親 \(parent) が確認済みでない") }
        }
    }

    /// 皮膚の感覚領域は別データで、重なり・個人差の注意を必ず持つ
    @Test func cutaneousFieldsAreSeparateAndCarryOverlapNote() {
        for f in repo.fields {
            #expect(f.overlap_note.contains("重なり") && f.overlap_note.contains("個人差"), "\(f.id): 重なり・個人差の注意が無い")
        }
        // 神経マスターに感覚領域の項目が混ざっていない(別データであること)
        let raw = (try? Data(contentsOf: Bundle(for: MuscleStore.self).url(forResource: "nerve_master", withExtension: "json")!)) ?? Data()
        let text = String(decoding: raw, as: UTF8.self)
        #expect(!text.contains("region_ja"))
    }

    @Test func nerveQuestionsAreValid() {
        for _ in 0..<10 {
            let qs = QuizEngine.shared.generateQuiz(category: .nerveMuscle, count: 10)
            #expect(!qs.isEmpty)
            for q in qs {
                #expect(q.options.count == 4 && Set(q.options).count == 4, "選択肢が不正: \(q.prompt)")
                #expect(q.options.indices.contains(q.correctIndex))
                #expect(q.explanation.contains("運動神経"), "運動支配であることの注記が無い")
            }
        }
    }

    /// 神経→筋の正解は、その神経が実際に支配する筋であり、誤答は支配しない筋
    @Test func nerveToMuscleAnswersAreCorrect() {
        for _ in 0..<20 {
            for q in QuizEngine.shared.generateQuiz(category: .nerveMuscle, count: 10) where q.prompt.hasSuffix("が支配する筋はどれか？") {
                let nerveName = q.prompt.replacingOccurrences(of: "「", with: "").components(separatedBy: "」").first ?? ""
                guard let nerve = repo.nerves.first(where: { $0.name_ja == nerveName }) else { Issue.record("神経が見つからない: \(nerveName)"); continue }
                let supplied = Set(repo.muscles(of: nerve, in: MuscleStore.shared).map(\.muscle.cleanName))
                #expect(supplied.contains(q.options[q.correctIndex]))
                for (i, o) in q.options.enumerated() where i != q.correctIndex { #expect(!supplied.contains(o), "\(nerveName): 誤答 \(o) は支配筋") }
            }
        }
    }
}

// MARK: - 筋の3Dメッシュの左右

struct MuscleMeshSideTests {
    private struct Atlas: Decodable { struct Part: Decodable { let name: String; let bounds: [[Double]] }; let parts: [Part] }
    private struct Index: Decodable {
        struct Muscle: Decodable { let id: String; let parts_right: [String]?; let parts_left: [String]? }
        let muscles: [Muscle]
    }

    /// 右の筋として、丸ごと体の左(x>0)にあるメッシュを出していない(左も同様)。名前の左右と索引の左右が入れ違っていた不具合の再発防止
    @Test func musclePartsAreOnTheirOwnSide() throws {
        let atlas = try JSONDecoder().decode(Atlas.self, from: Data(contentsOf: try #require(bundleURL("atlas", "json"))))
        let index = try JSONDecoder().decode(Index.self, from: Data(contentsOf: try #require(bundleURL("muscle_mesh_index", "json"))))
        let byName = Dictionary(atlas.parts.map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })
        for m in index.muscles {
            for n in m.parts_right ?? [] { if let p = byName[n] { #expect(p.bounds[0][0] < 0.005, "\(m.id): 右に \(n)(x \(p.bounds[0][0])〜)") } }
            for n in m.parts_left ?? [] { if let p = byName[n] { #expect(p.bounds[1][0] > -0.005, "\(m.id): 左に \(n)(x 〜\(p.bounds[1][0]))") } }
        }
    }
}

// MARK: - 神経の3Dメッシュ

@MainActor
struct NerveMeshTests {
    private struct Index: Decodable {
        struct Part: Decodable {
            let nerve_id: String, side: String, vertexCount: Int, indexCount: Int, positions: Int, indices: Int
            let bounds: [[Double]]
        }
        let parts: [Part]
    }

    private func load() throws -> (Index, Int) {
        let jsonURL = try #require(bundleURL("nerves", "json"))
        let binURL = try #require(bundleURL("nerves", "bin"))
        let index = try JSONDecoder().decode(Index.self, from: Data(contentsOf: jsonURL))
        let size = try binURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        return (index, size)
    }

    @Test func meshIndexIsConsistentWithBinary() throws {
        let (index, size) = try load()
        #expect(index.parts.count == 234, "Acu361 v1.0.1 の神経(脊髄の伝導路・核と脊髄神経節を除く)")
        for p in index.parts {
            #expect(p.vertexCount > 0 && p.vertexCount < 65536)
            #expect(p.indexCount % 3 == 0 && p.indexCount > 0)
            #expect(p.positions % 4 == 0 && p.indices % 4 == 0, "float32 の境界に揃っていない")
            #expect(p.positions + p.vertexCount * 12 <= p.indices, "頂点とインデックスが重なっている")
            #expect(p.indices + p.indexCount * 2 <= size, "バイナリの範囲を超えている")
        }
    }

    /// インデックスが、その部品の頂点だけを指している(以前、インデックスの位置がずれて頂点データを読んでいた不具合の再発防止)
    @Test func meshIndicesPointIntoTheirOwnVertices() throws {
        let (index, _) = try load()
        let bin = try Data(contentsOf: try #require(bundleURL("nerves", "bin")))
        for p in index.parts {
            let maxIndex = bin.withUnsafeBytes { raw -> Int in
                (0..<p.indexCount).reduce(0) { m, i in max(m, Int(raw.loadUnaligned(fromByteOffset: p.indices + i * 2, as: UInt16.self).littleEndian)) }
            }
            #expect(maxIndex < p.vertexCount, "\(p.nerve_id): インデックス \(maxIndex) が頂点数 \(p.vertexCount) を超えている")
        }
    }

    /// 位置合わせ後の神経が、体の該当する部位(アトラスの座標系。足底 y≈0、頭頂 y≈1.7)にある。軸の取り違えや位置合わせの失敗を検出する
    @Test func nervesLieInTheirBodyRegion() throws {
        let (index, _) = try load()
        let master = Dictionary(uniqueKeysWithValues: try NerveRepository.decode("nerve_master", key: "nerves").map { (n: Nerve) in (n.id, n) })
        // 迷走神経は食道の周り(食道神経叢)で正中を越えて腹部へ下るため、左右の判定から外す
        let crossesMidline: Set<String> = ["vagus"]
        for p in index.parts {
            let lo = p.bounds[0], hi = p.bounds[1]
            #expect(lo[1] > -0.01 && hi[1] < 1.72, "\(p.nerve_id): 高さ(y)が体の範囲外 \(lo[1])〜\(hi[1])")
            if crossesMidline.contains(p.nerve_id) { continue }
            if p.side == "r" { #expect(lo[0] < 0 && hi[0] < 0.05, "\(p.nerve_id): 右側が体の右(x<0)にない") }
            if p.side == "l" { #expect(hi[0] > 0 && lo[0] > -0.05, "\(p.nerve_id): 左側が体の左(x>0)にない") }
            if p.side == "c" { #expect(abs((lo[0] + hi[0]) / 2) < 0.03, "\(p.nerve_id): 正中の神経が正中にない") }
            switch master[p.nerve_id]?.group {
            case "上肢": #expect(lo[1] > 0.55 && hi[1] < 1.60, "\(p.nerve_id): 上肢の範囲外 \(lo[1])〜\(hi[1])")
            case "下肢": #expect(hi[1] < 1.20, "\(p.nerve_id): 下肢の神経が骨盤より上にある \(hi[1])")
            default: break
            }
        }
        // 脳神経(Ⅰ〜Ⅻ)は頭頸部にある
        for id in ["olfactory", "optic", "oculomotor", "trochlear", "trigeminal", "abducens", "facial", "vestibulocochlear", "glossopharyngeal", "hypoglossal"] {
            for p in index.parts where p.nerve_id == id { #expect(p.bounds[0][1] > 1.40, "\(id): 頭部にない \(p.bounds[0][1])") }
        }
    }

    /// 神経の大きさ。左右で同じであること(以前、右だけ約1.8倍に太くなっていた不具合の再発防止)と、
    /// 教科書(分担解剖学)の「坐骨神経は人体で最大の神経」に合うこと。直径の目安は 4×体積÷表面積
    @Test func nerveThicknessIsSymmetricAndSciaticIsThickest() throws {
        struct P: Decodable { let nerve_id: String, side: String, indexCount: Int, positions: Int, indices: Int }
        struct Idx: Decodable { let parts: [P] }
        let idx = try JSONDecoder().decode(Idx.self, from: Data(contentsOf: try #require(bundleURL("nerves", "json"))))
        let bin = try Data(contentsOf: try #require(bundleURL("nerves", "bin")))
        func measure(_ p: P) -> (area: Double, volume: Double) {
            bin.withUnsafeBytes { raw in
                func v(_ i: Int) -> [Double] { (0..<3).map { Double(raw.loadUnaligned(fromByteOffset: p.positions + i * 12 + $0 * 4, as: Float.self)) } }
                var area = 0.0, volume = 0.0
                let origin = v(0)
                for t in 0..<(p.indexCount / 3) {
                    let ids = (0..<3).map { Int(raw.loadUnaligned(fromByteOffset: p.indices + (t * 3 + $0) * 2, as: UInt16.self)) }
                    let a = v(ids[0]), b = v(ids[1]), c = v(ids[2])
                    let u = (0..<3).map { b[$0] - a[$0] }, w = (0..<3).map { c[$0] - a[$0] }
                    let n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
                    area += n.map { $0 * $0 }.reduce(0, +).squareRoot() / 2
                    volume += (0..<3).map { (a[$0] - origin[$0]) * n[$0] }.reduce(0, +) / 6
                }
                return (area, abs(volume))
            }
        }
        var areas: [String: [String: Double]] = [:]
        var diameters: [String: Double] = [:]   // 神経ID → 部品の最大
        for p in idx.parts {
            let m = measure(p)
            guard m.area > 0 else { continue }
            if p.side != "c" { areas[p.nerve_id, default: [:]][p.side, default: 0] += m.area }
            diameters[p.nerve_id] = max(diameters[p.nerve_id] ?? 0, 4 * m.volume / m.area)
        }
        // 左右比較の対象外: 迷走神経(右は腹部まで長い)、内側足底神経(Acu361 v1.0.1 には右の総底側趾神経が無い)
        for (id, s) in areas where !["medial_plantar", "vagus"].contains(id) {
            guard let r = s["r"], let l = s["l"] else { continue }
            #expect(r / l > 0.8 && r / l < 1.25, "\(id): 右/左の表面積の比が \(r / l)")
        }
        let sciatic = try #require(diameters["sciatic"])
        for (id, g) in diameters where id != "sciatic" { #expect(sciatic > g * 1.2, "坐骨神経(\(sciatic))が \(id)(\(g)) より十分に太くない") }
    }

    @Test func meshNervesExistInMaster() throws {
        let (index, _) = try load()
        let ids = Set(try NerveRepository.decode("nerve_master", key: "nerves").map { (n: Nerve) in n.id })
        // 3Dはあるが、出典の許諾が確認できず神経マスターから除外している上肢などの神経
        let held: Set<String> = [
            "axillary", "brachial_plexus", "common_palmar_digital", "dorsal_scapular", "inferior_lateral_brachial_cutaneous",
            "intercostal", "lateral_antebrachial_cutaneous", "lateral_pectoral", "long_thoracic", "lower_subscapular",
            "medial_antebrachial_cutaneous", "medial_brachial_cutaneous", "medial_pectoral", "median", "median_palmar_branch",
            "musculocutaneous", "posterior_antebrachial_cutaneous", "posterior_interosseous", "radial", "radial_superficial_branch",
            "superior_lateral_brachial_cutaneous", "suprascapular", "thoracodorsal", "ulnar", "ulnar_deep_branch",
            "ulnar_dorsal_branch", "ulnar_palmar_branch", "ulnar_superficial_branch", "upper_subscapular"]
        for id in Set(index.parts.map(\.nerve_id)).subtracting(held) { #expect(ids.contains(id), "神経マスターに無い: \(id)") }
        // 上肢・下肢・脳神経の主な神経は、左右とも3Dがある
        for id in ["median", "ulnar", "radial", "axillary", "musculocutaneous", "sciatic", "femoral", "tibial", "common_fibular",
                   "facial", "trigeminal", "vagus", "hypoglossal", "intercostal"] {
            #expect(Set(index.parts.filter { $0.nerve_id == id }.map(\.side)) == ["r", "l"], "\(id): 左右の3Dが揃っていない")
        }
    }

    /// CC BY-SA 4.0 の出典・ライセンス・改変内容が同梱されている
    @Test func shareAlikeAttributionIsBundled() throws {
        let attribution = try String(contentsOf: try #require(bundleURL("NERVES-ATTRIBUTION", "md")), encoding: .utf8)
        for word in ["Z-Anatomy", "CC-BY-SA 4.0", "9a5ccc1dd5b9458bf624e7be539d5cc87d81f33b", "改変内容"] {
            #expect(attribution.contains(word), "出典に「\(word)」が無い")
        }
        let license = try String(contentsOf: try #require(bundleURL("LICENSE-CC-BY-SA-4.0", "txt")), encoding: .utf8)
        #expect(license.contains("Attribution-ShareAlike 4.0 International"))
        #expect(bundleURL("nerve_registration", "json") != nil)
    }
}

// MARK: - 公開基準

struct PublicationComplianceTests {
    /// 当社と無関係の外部サービス名がアプリの同梱物に含まれていない(参照のみで、アプリには出さない方針)
    @Test func bundleDoesNotMentionUnrelatedServices() throws {
        let bundle = Bundle(for: MuscleStore.self)
        let root = try #require(bundle.resourceURL)
        let banned = ["jintai"]
        let textExtensions: Set<String> = ["html", "js", "json", "md", "txt", "css", "plist", "strings"]
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { textExtensions.contains($0.pathExtension.lowercased()) } ?? []
        #expect(!files.isEmpty)
        for url in files {
            guard let text = try? String(contentsOf: url, encoding: .utf8).lowercased() else { continue }
            for word in banned {
                #expect(!text.contains(word), "\(url.lastPathComponent) に「\(word)」が含まれている")
            }
        }
    }

    /// 出典の無い神経は未確認(draft)で、リリース版の3Dでは未確認の神経を隠す仕組みがある
    @Test func unsourcedNervesAreDraftAndHiddenInRelease() throws {
        let url = try #require(Bundle(for: MuscleStore.self).url(forResource: "nerve_master", withExtension: "json"))
        let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        for n in root["nerves"] as? [[String: Any]] ?? [] {
            let refs = n["source_refs"] as? [Any] ?? []
            if refs.isEmpty { #expect(n["review_status"] as? String == "draft", "\(n["id"] ?? ""): 出典が無いのに draft でない") }
        }
        let html = try String(contentsOf: try #require(bundleURL("studio", "html")), encoding: .utf8)
        #expect(html.contains("STUDIO_HIDE_DRAFT") && html.contains("review_status !== 'draft'"))
    }

    /// 同梱ソフトウェアのライセンス一覧があり、各項目にライセンス文がある
    @Test func thirdPartyLicensesAreBundled() {
        let list = ThirdPartyLicense.all
        #expect(list.contains { $0.name == "three" })
        #expect(list.contains { $0.name.contains("human-atlas") })
        #expect(list.contains { $0.name == "react" })
        #expect(list.allSatisfy { !$0.text.isEmpty })
    }

    @Test func privacyManifestIsBundled() {
        #expect(Bundle(for: MuscleStore.self).url(forResource: "PrivacyInfo", withExtension: "xcprivacy") != nil)
    }

    /// 3Dモデルの出典(Acu361, CC BY-SA 4.0)と元素材の指定クレジットが同梱されている
    @Test func modelAttributionIsBundled() throws {
        let url = try #require(bundleURL("ATTRIBUTION", "md"))
        let text = try String(contentsOf: url, encoding: .utf8)
        for word in ["Acu361 v1.0.1", "CC BY-SA 4.0", "Z-Anatomy", "BodyParts3D", "University of Dundee",
                     "9a5ccc1dd5b9458bf624e7be539d5cc87d81f33b"] {
            #expect(text.contains(word), "出典に「\(word)」が無い")
        }
    }

    /// リリース版では未確認(draft)の筋を除く
    @Test func releaseFilterDropsDraftRecords() throws {
        let book = try #require(try jsonObject("muscle_book") as? [[String: Any]])
        let data = try JSONSerialization.data(withJSONObject: book)
        let items = try JSONDecoder().decode([MuscleItem].self, from: data)
        let drafts = items.filter { $0.review_status == "draft" }.count
        #expect(drafts > 0)
        #if DEBUG
        #expect(MuscleStore.publishable(items).count == items.count)
        #else
        #expect(MuscleStore.publishable(items).count == items.count - drafts)
        #endif
    }
}

// MARK: - 問題生成

@MainActor
struct QuizEngineTests {
    @Test(arguments: [QuizCategory.all, .originInsertion, .innervation, .action, .attachment3D, .muscleTap3D])
    func fourChoiceQuestionsAreValid(category: QuizCategory) {
        for _ in 0..<5 {
            let questions = QuizEngine.shared.generateQuiz(category: category, count: 20)
            #expect(!questions.isEmpty)
            for q in questions where !q.is3DLandmark {
                #expect(q.options.count == 4, "選択肢が4つない: \(q.prompt)")
                #expect(Set(q.options).count == q.options.count, "選択肢が重複: \(q.prompt)")
                #expect(q.options.indices.contains(q.correctIndex))
                #expect(!q.options[q.correctIndex].isEmpty)
            }
        }
    }

    /// 3D起始・停止: 出題する筋は付着点のデータがあり、正解の筋名は選択肢にあり、問題文に筋名を出さない
    @Test func attachmentQuestionsShowOnlyBonesAndLines() {
        let engine = QuizEngine.shared
        #expect(engine.attachableMuscleIDs.count >= 100, "3Dで出題できる筋が少ない")
        for region in ["全身", "上肢", "下肢", "体幹", "頭頸部"] {
            let questions = engine.generateQuiz(category: .attachment3D, region: region, count: 15)
            #expect(!questions.isEmpty, "\(region): 問題が無い")
            for q in questions {
                let m = try? #require(q.muscleItem)
                #expect(q.isAttachment3D && engine.attachableMuscleIDs.contains(q.attachmentMuscleID ?? ""))
                #expect(q.options[q.correctIndex] == m?.quizName)
                #expect(!q.prompt.contains(m?.cleanName ?? "?"), "問題文に答えが出ている")
                if region != "全身" { #expect(q.region == region) }
            }
        }
        // 「長頭」「短頭」だけでは区別できないため、親の筋名を付ける
        let longHead = MuscleStore.shared.muscles.first { $0.cleanName == "長頭" }
        #expect(longHead.map { $0.quizName == "大腿二頭筋長頭" } ?? true)
    }

    /// 3D筋タップ: 出題する筋は3Dに近似でない筋のメッシュがあり、4択(VoiceOver 用)の正解は出題の筋
    @Test func muscleTapQuestionsHaveExactMeshes() {
        let engine = QuizEngine.shared
        #expect(engine.meshMuscleIDs.count >= 100, "3Dで出題できる筋が少ない")
        for region in ["全身", "上肢", "下肢", "体幹", "頭頸部"] {
            let questions = engine.generateQuiz(category: .muscleTap3D, region: region, count: 15)
            #expect(!questions.isEmpty, "\(region): 問題が無い")
            for q in questions {
                let m = try? #require(q.muscleItem)
                #expect(q.isMuscleTap3D && q.tapMuscleID == m?.id)
                #expect(m.map(engine.hasExactMesh) == true, "近似・メッシュ無しの筋を出題している")
                #expect(q.options[q.correctIndex] == m?.quizName)
                if region != "全身" { #expect(q.region == region) }
            }
        }
    }

    /// 3D起始・停止: どの線にも筋の走行(paths)があり、走行の両端は付着点と同じ
    @Test func attachmentPathsFollowLines() throws {
        let root = try #require(try jsonObject("attachment_lines") as? [String: Any])
        let muscles = try #require(root["muscles"] as? [String: [String: Any]])
        for (id, rec) in muscles {
            for side in ["right", "left"] {
                let r = try #require(rec[side] as? [String: Any])
                let lines = try #require(r["lines"] as? [[[Double]]])
                let paths = try #require(r["paths"] as? [[[Double]]], "\(id) \(side): 走行が無い")
                #expect(paths.count == lines.count, "\(id) \(side): 線と走行の数が違う")
                for (line, path) in zip(lines, paths) {
                    #expect(path.count >= 2)
                    #expect(path.first == line.first && path.last == line.last, "\(id) \(side): 走行の端が付着点とずれている")
                }
            }
        }
    }

    /// 3D筋タップ: 出題できる筋にはすべて前もって計算した場面があり、出題の筋の部品を含む
    @Test func tapScenesCoverTappableMuscles() throws {
        let root = try #require(try jsonObject("tap_scenes") as? [String: Any])
        let scenes = try #require(root["muscles"] as? [String: [String: Any]])
        let index = try #require((try jsonObject("muscle_mesh_index") as? [String: Any])?["muscles"] as? [[String: Any]])
        let partsByID = Dictionary(uniqueKeysWithValues: index.compactMap { m in (m["id"] as? String).map { ($0, m["parts_right"] as? [String] ?? []) } })
        let engine = QuizEngine.shared
        for m in MuscleStore.shared.muscles where engine.hasExactMesh(m) {
            let scene = try #require(scenes[m.id], "\(m.cleanName): 場面が無い")
            #expect(["front", "back", "side", "top", "bottom"].contains(scene["view"] as? String ?? ""))
            let parts = Set(scene["parts"] as? [String] ?? [])
            #expect(!parts.isDisjoint(with: partsByID[m.id] ?? []), "\(m.cleanName): 出題の筋が場面に無い")
        }
    }

    /// 3Dで学ぶ: 付着マップ・ガイド学習・層めくりのデータが読め、出す筋はすべて公開する筋で3Dのメッシュがある
    @Test func learnContentIsValid() throws {
        let engine = QuizEngine.shared
        let map = try #require(LearnContent.boneMap, "bone_map.json が読めない")
        #expect(!map.regions.isEmpty)
        for region in map.regions {
            for bone in region.bones {
                let entry = try #require(map.bones[bone], "\(bone): 骨の記録が無い")
                #expect(!entry.muscles.isEmpty)
                for m in entry.muscles {
                    #expect(["origin", "insertion"].contains(m.role))
                    #expect(LearnContent.muscle(m.id) != nil, "\(bone): 公開しない筋 \(m.id)")
                }
            }
        }
        #expect(!LearnContent.lessons.isEmpty, "ガイド学習が無い")
        for l in LearnContent.lessons {
            #expect(l.muscles.count >= 2)
            for id in l.muscles { #expect(engine.meshMuscleIDs.contains(id), "\(l.title): \(id) に3Dのメッシュが無い") }
            for p in l.points { #expect(Set(p.focus).isSubset(of: l.muscles), "\(l.title): 要点の筋がレッスンに無い") }
        }
        #expect(!LearnContent.layerRegions.isEmpty, "層めくりが無い")
        for r in LearnContent.layerRegions {
            let all = r.layers.flatMap { $0 }
            #expect(r.layers.count >= 2)
            #expect(Set(all).count == all.count, "\(r.title): 同じ筋が複数の層にある")
            for id in all { #expect(engine.meshMuscleIDs.contains(id), "\(r.title): \(id) に3Dのメッシュが無い") }
        }
    }

    /// 動作ごと: 全動作が読め、筋はすべて3Dで示せ、同じ筋が主動作筋と協力筋に重ならない
    @Test func movementLessonsAreValid() {
        let engine = QuizEngine.shared
        let movements = LearnContent.movements
        #expect(movements.count >= 50, "動作が少ない: \(movements.count)")
        #expect(Set(movements.map(\.id)).count == movements.count)
        for m in movements {
            #expect(!m.primary.isEmpty)
            #expect(Set(m.muscleIDs).count == m.muscleIDs.count, "\(m.title): 同じ筋が2回ある")
            for id in m.muscleIDs {
                #expect(LearnContent.muscle(id) != nil, "\(m.title): 公開しない筋 \(id)")
                #expect(engine.meshMuscleIDs.contains(id), "\(m.title): \(id) に3Dのメッシュが無い")
            }
            let pool = m.primary.compactMap { LearnContent.muscle($0.id) }
            #expect(!engine.makeMuscleTapQuestions(pool: pool, count: min(5, pool.count)).isEmpty, "\(m.title): クイズが作れない")
        }
    }

    /// 神経マップ: 支配筋は支配の対応(muscle_innervation_map)と一致し、3Dのある筋は上から下へ並ぶ
    @Test func nerveMapEntriesAreValid() throws {
        let repo = NerveRepository.shared
        let entries = NerveMapEntry.all()
        #expect(entries.count >= 19, "神経マップの神経が少ない")
        #expect(!LearnContent.muscleHeights.isEmpty, "nerve_map.json が読めない")
        for e in entries {
            #expect(repo.hasMesh(e.nerve), "\(e.nerve.name_ja): 3Dの走行が無い")
            #expect(Set(e.muscles.map(\.id)).count == e.muscles.count, "\(e.nerve.name_ja): 同じ筋が重複")
            for s in e.muscles {
                #expect(repo.innervations.contains { $0.muscle_id == s.muscle.id && $0.nerve_id == s.via.id }, "\(e.nerve.name_ja): \(s.muscle.cleanName) の支配が対応表に無い")
            }
            let ys = e.muscles.filter(\.has3D).compactMap { LearnContent.muscleHeights[$0.muscle.id] }
            #expect(ys == ys.sorted(by: >), "\(e.nerve.name_ja): 上から下へ並んでいない")
        }
        let ob = try #require(entries.first { $0.nerve.id == "obturator" })
        #expect(Set(ob.muscles.map(\.muscle.cleanName)) == ["外閉鎖筋", "大内転筋", "恥骨筋", "短内転筋", "薄筋", "長内転筋"])
    }

    /// 誤答の3D比較: 選択肢の筋名から筋を引ける
    @Test func optionNamesResolveToMuscles() {
        let engine = QuizEngine.shared
        for q in engine.generateQuiz(category: .attachment3D, count: 20) {
            for name in q.options { #expect(engine.muscle(named: name)?.quizName == name, "筋名から引けない: \(name)") }
        }
    }

    @Test func regionFilterIsRespected() {
        let questions = QuizEngine.shared.generateQuiz(category: .originInsertion, region: "下肢", count: 15)
        #expect(!questions.isEmpty)
        #expect(questions.allSatisfy { $0.region == "下肢" })
    }

    @Test func reviewQuestionsFocusOnGivenMuscles() {
        let focus = Array(MuscleStore.shared.muscles.prefix(3)).map(\.id)
        let questions = QuizEngine.shared.generateQuiz(category: .review, count: 6, focusMuscleIDs: focus)
        #expect(questions.count == 6)
        #expect(questions.allSatisfy { focus.contains($0.muscleItem?.id ?? "") })
    }

    @Test func reviewWithoutFocusFallsBackToMixedQuiz() {
        let questions = QuizEngine.shared.generateQuiz(category: .review, count: 5)
        #expect(!questions.isEmpty)
    }

    @Test func distractorsAreDistinctAndExcludeCorrectAnswer() {
        let picked = QuizEngine.shared.pickDistractors(
            correct: "A",
            ranked: ["A", "B", "B", "C"],
            fallback: ["D", "E", "A"])
        #expect(picked.count == 3)
        #expect(Set(picked).count == 3)
        #expect(!picked.contains("A"))
        #expect(picked.contains("B") && picked.contains("C"), "似た筋からの候補が優先される")
    }

    @Test func similarMusclesPreferSameRegion() {
        let muscles = MuscleStore.shared.muscles
        let target = muscles[0]
        let ranked = QuizEngine.shared.similarMuscles(to: target, in: muscles)
        #expect(ranked.count == muscles.count - 1)
        #expect(!ranked.contains { $0.id == target.id })
        // 上位10件のほとんどが同じ四大部位(ランダムに選べば約4分の1)
        let top = ranked.prefix(10)
        let sameRegion = top.filter { $0.fourRegion == target.fourRegion }.count
        #expect(sameRegion >= 8, "上位は同じ部位の筋が多いはず")
    }
}

// MARK: - 習熟度・復習

struct MasteryTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func unansweredIsLevelZero() {
        #expect(MasteryCalculator.level(for: ProgressSnapshot(muscleID: "m")) == 0)
    }

    @Test func singleCorrectAnswerIsNotMastery() {
        let p = MasteryCalculator.applying(answer: true, format: "起始・停止", at: now, to: ProgressSnapshot(muscleID: "m"))
        #expect(p.streak == 1)
        #expect(MasteryCalculator.level(for: p, now: now) <= 2)
    }

    @Test func masteryRequiresDifferentFormats() {
        var p = ProgressSnapshot(muscleID: "m")
        for _ in 0..<5 { p = MasteryCalculator.applying(answer: true, format: "起始・停止", at: now, to: p) }
        #expect(MasteryCalculator.level(for: p, now: now) == 3, "同じ形式だけ何度正解してもレベル3止まり")
        p = MasteryCalculator.applying(answer: true, format: "支配神経", at: now, to: p)
        #expect(MasteryCalculator.level(for: p, now: now) == 4)
        p = MasteryCalculator.applying(answer: true, format: "作用・機能", at: now, to: p)
        #expect(MasteryCalculator.level(for: p, now: now) == 5)
    }

    @Test func wrongAnswerResetsStreakAndSchedulesQuickReview() {
        var p = ProgressSnapshot(muscleID: "m")
        p = MasteryCalculator.applying(answer: true, format: "a", at: now, to: p)
        p = MasteryCalculator.applying(answer: true, format: "a", at: now, to: p)
        p = MasteryCalculator.applying(answer: false, format: "a", at: now, to: p)
        #expect(p.streak == 0)
        #expect(p.lastWrongAt == now)
        #expect(p.nextReviewAt! <= now.addingTimeInterval(15 * 60))
    }

    @Test func reviewIntervalGrowsWithStreak() {
        let one = MasteryCalculator.nextReview(after: now, isCorrect: true, streak: 1)
        let three = MasteryCalculator.nextReview(after: now, isCorrect: true, streak: 3)
        let five = MasteryCalculator.nextReview(after: now, isCorrect: true, streak: 5)
        #expect(one < three && three < five)
    }

    @Test func levelDropsAfterLongPause() {
        var p = ProgressSnapshot(muscleID: "m")
        for f in ["a", "b", "c"] { p = MasteryCalculator.applying(answer: true, format: f, at: now, to: p) }
        p = MasteryCalculator.applying(answer: true, format: "a", at: now, to: p)
        let fresh = MasteryCalculator.level(for: p, now: now)
        let later = MasteryCalculator.level(for: p, now: now.addingTimeInterval(20 * 86_400))
        #expect(later == fresh - 1)
    }

    @Test func schedulerPutsRecentMistakesFirstAndSkipsUnduePlusUnanswered() {
        var recentWrong = ProgressSnapshot(muscleID: "wrong")
        recentWrong = MasteryCalculator.applying(answer: false, format: "a", at: now.addingTimeInterval(-3600), to: recentWrong)

        var oldCorrect = ProgressSnapshot(muscleID: "old")
        oldCorrect = MasteryCalculator.applying(answer: true, format: "a", at: now.addingTimeInterval(-10 * 86_400), to: oldCorrect)

        var notDue = ProgressSnapshot(muscleID: "later")
        notDue = MasteryCalculator.applying(answer: true, format: "a", at: now, to: notDue)
        notDue = MasteryCalculator.applying(answer: true, format: "a", at: now, to: notDue)

        let unanswered = ProgressSnapshot(muscleID: "never")

        let due = ReviewScheduler.dueMuscleIDs([oldCorrect, unanswered, notDue, recentWrong], now: now)
        #expect(due == ["wrong", "old"])
    }
}

// MARK: - ホーム画面の日替わりの図

struct HomeArtTests {
    @Test @MainActor func rotatesDailyThroughAllImages() {
        let calendar = Calendar.current
        let start = Date()
        let names = (0..<HomeArt.count).map { HomeArt.name(for: calendar.date(byAdding: .day, value: $0, to: start)!) }
        #expect(Set(names).count == HomeArt.count)
        #expect(HomeArt.name(for: calendar.date(byAdding: .day, value: HomeArt.count, to: start)!) == names[0])
        for name in names { #expect(UIImage(named: name, in: Bundle(for: MuscleStore.self), with: nil) != nil) }
    }
}

// MARK: - 4択の正解が1つだけであること

@MainActor
struct SingleAnswerTests {
    /// 「、・」で区切った語がすべて相手にも含まれるなら、どちらも正解になり得る(テスト側で独立に判定する)
    private func covers(_ a: String, _ b: String) -> Bool {
        func words(_ s: String) -> [String] {
            s.replacingOccurrences(of: "[（(][^）)]*[）)]", with: "", options: .regularExpression)
                .components(separatedBy: CharacterSet(charactersIn: "、，,・"))
                .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        let x = words(a), y = words(b)
        return !x.isEmpty && !y.isEmpty && x.allSatisfy { w in y.contains { $0.contains(w) } }
    }

    @Test func reverseQuestionsHaveOnlyOneCorrectMuscle() {
        let engine = QuizEngine.shared
        var bad = Set<String>()
        for _ in 0..<8 {
            for q in engine.generateQuiz(category: .originInsertion, count: 160) {
                guard let answer = q.muscleItem, q.prompt.hasPrefix("次の") else { continue }
                let origin = q.prompt.contains("起始をもつ")
                for (i, option) in q.options.enumerated() where i != q.correctIndex {
                    guard let other = MuscleStore.shared.muscles.first(where: { $0.quizName == option }) else { continue }
                    let a = origin ? answer.origin : answer.insertion, b = origin ? other.origin : other.insertion
                    if covers(a, b) { bad.insert("\(answer.quizName)の問題に\(other.quizName)") }
                }
            }
        }
        #expect(bad.isEmpty, "\(bad.count)組: \(bad.sorted().prefix(5))")
    }

    @Test func textOptionsDoNotOverlapTheCorrectOne() {
        let engine = QuizEngine.shared
        var bad = Set<String>()
        for category in [QuizCategory.originInsertion, .innervation, .action] {
            for _ in 0..<4 {
                for q in engine.generateQuiz(category: category, count: 160) where !q.prompt.hasPrefix("次の") {
                    let correct = q.options[q.correctIndex]
                    #expect(q.options.count == 4)
                    // 神経名の置き換えで文字が重複・欠落していないこと
                    #expect(!q.options.contains { $0.contains("下顎神経の下顎神経") || $0.contains("深神経") })
                    for (i, option) in q.options.enumerated() where i != q.correctIndex {
                        if covers(correct, option) || covers(option, correct) { bad.insert("\(correct) / \(option)") }
                    }
                }
            }
        }
        #expect(bad.isEmpty, "\(bad.count)組: \(bad.sorted().prefix(5))")
    }

    @Test func nerveQuestionsHaveOnlyOneCorrectAnswer() {
        let engine = QuizEngine.shared, repo = NerveRepository.shared
        var bad = Set<String>()
        for _ in 0..<15 {
            for q in engine.generateQuiz(category: .nerveMuscle, count: 20) {
                guard let answer = q.muscleItem else { continue }
                let wrong = q.options.enumerated().filter { $0.offset != q.correctIndex }.map(\.element)
                if let nerve = repo.nerves.first(where: { q.prompt.hasPrefix("「\($0.name_ja)」が支配する") }) {
                    for name in wrong where MuscleStore.shared.muscles.contains(where: { $0.quizName == name && $0.innervation.contains(nerve.name_ja) }) {
                        bad.insert("\(nerve.name_ja)の問題に\(name)")
                    }
                } else {
                    for name in wrong where answer.innervation.contains(name) { bad.insert("\(answer.quizName)の問題に\(name)") }
                }
            }
        }
        #expect(bad.isEmpty, "\(bad.count)組: \(bad.sorted().prefix(5))")
    }

    /// 全部の筋について、起始・停止・神経・作用の4形式を何度も作って調べる
    private func everyTextQuestion(rounds: Int = 3) -> [QuizQuestion] {
        let engine = QuizEngine.shared, pool = MuscleStore.shared.muscles
        return (0..<rounds).flatMap { _ in pool.flatMap { engine.makeReviewQuestions(for: [$0], in: pool, count: 4) } }
    }

    @Test func noOptionGivesAwayTheMuscle() {
        var bad = Set<String>()
        for q in everyTextQuestion() {
            #expect(q.options.count == 4, "\(q.prompt)")
            if q.options.contains(where: { $0.contains(QuizEngine.selfMarker) }) || (q.prompt.hasPrefix("次の") && q.prompt.contains(QuizEngine.selfMarker)) {
                bad.insert(q.prompt + " " + q.options.joined(separator: " / "))
            }
            if let m = q.muscleItem, q.prompt.hasPrefix("次の"), q.prompt.contains(m.quizName) { bad.insert(q.prompt) }
        }
        #expect(bad.isEmpty, "\(bad.count)件: \(bad.sorted().prefix(5))")
    }

    @Test func headsAreNamedWithTheirMuscle() {
        // 「長頭」「短頭」だけの選択肢・設問は、どの筋の頭か分からない
        for q in everyTextQuestion(rounds: 2) + QuizEngine.shared.makeNerveQuestions(count: 60) {
            #expect(!q.options.contains { $0 == "長頭" || $0 == "短頭" }, "\(q.prompt)")
            #expect(!q.prompt.contains("「長頭」") && !q.prompt.contains("「短頭」"))
        }
    }

    @Test func nerveDistractorsAreNotPartlyCorrect() {
        let engine = QuizEngine.shared
        var bad = Set<String>()
        for q in everyTextQuestion() where q.category == .innervation {
            guard let m = q.muscleItem else { continue }
            let family = engine.relatedNerveNames(for: m)
            for (i, o) in q.options.enumerated() where i != q.correctIndex {
                if QuizEngine.sharesNerve(o, m.innervation) || family.contains(where: { o.contains($0) }) {
                    bad.insert("\(m.quizName)「\(m.innervation)」に「\(o)」")
                }
            }
        }
        #expect(bad.isEmpty, "\(bad.count)件: \(bad.sorted().prefix(5))")
    }

    @Test func actionDistractorsAreNotPartOfTheAnswer() {
        var bad = Set<String>()
        for q in everyTextQuestion() where q.category == .action {
            guard let m = q.muscleItem else { continue }
            for (i, o) in q.options.enumerated() where i != q.correctIndex && QuizEngine.sameMovements(o, m.action) {
                bad.insert("\(m.quizName)「\(m.action)」に「\(o)」")
            }
        }
        #expect(bad.isEmpty, "\(bad.count)件: \(bad.sorted().prefix(5))")
    }

    @Test func movementWordsAreCompared() {
        // 背屈=伸展、橈屈=外転などの言い換えをそろえる
        #expect(QuizEngine.movementUnits("手関節の伸展（背屈）と外転（橈屈）") == QuizEngine.movementUnits("手関節の背屈（伸展）、橈屈（外転）"))
        #expect(QuizEngine.sameMovements("肩関節の内旋", "肩関節の屈曲・内転・内旋"))
        #expect(QuizEngine.sameMovements("足関節の底屈", "足の底屈・外反"))
        #expect(!QuizEngine.sameMovements("肩関節の外旋", "肩関節の屈曲・内転・内旋"))
        #expect(QuizEngine.movementUnits("肋骨を引き上げる") == nil)
        #expect(QuizEngine.sharesNerve("三叉神経（下顎神経）", "下顎神経"))
        #expect(!QuizEngine.sharesNerve("尺骨神経浅枝（C8〜Th1）", "尺骨神経深枝（C8〜Th1）"))
    }

    @Test func sanitizerKeepsOtherMusclesNames() {
        let engine = QuizEngine.shared, store = MuscleStore.shared
        guard let spinalis = store.muscles.first(where: { $0.quizName == "棘筋" }) else { return }
        let s = engine.sanitizeText("半棘筋内側縁", for: spinalis)
        #expect(s == "半棘筋内側縁")
        if let deltoid = store.muscles.first(where: { $0.quizName == "三角筋" }) {
            #expect(!engine.sanitizeText(deltoid.insertion, for: deltoid).contains("三角筋"))
        }
    }

    @Test func landmarkFindsTheFirstListedMuscle() {
        let muscles = MuscleStore.shared.muscles
        #expect(QuizEngine.firstMuscle(in: "胸鎖乳突筋・頭板状筋", among: muscles)?.quizName == "胸鎖乳突筋")
        #expect(QuizEngine.firstMuscle(in: "ハムストリングス（大腿二頭筋長頭など）", among: muscles)?.quizName == "大腿二頭筋長頭")
    }
}

// MARK: - 筋データの機械的な誤り

@MainActor
struct MuscleTextTests {
    @Test func innervationTextNamesTheMappedNerve() {
        // 筋データの支配神経の記載と、神経の対応表(muscle_innervation_map)が同じ神経を指していること
        let repo = NerveRepository.shared
        var bad: [String] = []
        for e in repo.innervations where !e.nerve_id.contains("unspecified") {
            guard let m = MuscleStore.shared.muscles.first(where: { $0.id == e.muscle_id }), let n = repo.nerve(e.nerve_id) else { continue }
            let name = n.name_ja.replacingOccurrences(of: "[（(][^）)]*[）)]", with: "", options: .regularExpression)
            if !m.innervation.contains(name) { bad.append("\(m.quizName)「\(m.innervation)」/ 対応表「\(n.name_ja)」") }
        }
        #expect(bad.isEmpty, "\(bad)")
    }

    @Test func noReadingsTyposOrFootTermsInHandMuscles() {
        for m in MuscleStore.shared.muscles {
            let fields = [m.name, m.origin, m.insertion, m.innervation, m.action]
            let all = fields.joined(separator: "|")
            // 「伸展シンテン」「(大腿四頭筋)ガイソクコウキン」のように、漢字の後ろに読み仮名が付いていない
            #expect(!fields.contains { $0.range(of: "[一-龥)）][ァ-ヴー]{3,}$", options: .regularExpression) != nil },
                    "読み仮名が混ざっている: \(m.quizName)")
            #expect(!all.contains("進展"), "誤字: \(m.quizName)")
            if m.fourRegion == "上肢" {
                #expect(!m.action.contains("中足") && !m.action.contains("足指"), "手の筋に足の記載: \(m.quizName)")
            }
        }
    }
}
