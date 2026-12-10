//
//  QuizEngine.swift
//  Kishi-Teishi
//
//  解剖学クイズ出題エンジン
//  全160筋肉のデータベースから、起始・停止・神経・作用・3D骨指標の問題を動的生成
//

import SwiftUI

@MainActor
class QuizEngine {
    static let shared = QuizEngine()

    private let store = MuscleStore.shared

    // 代表的な末梢神経プール（誤答選択肢として高品質なものを生成）
    private let commonNerves = [
        "腋窩神経", "筋皮神経", "橈骨神経", "正中神経", "尺骨神経",
        "肩甲上神経", "肩甲下神経", "肩甲背神経", "長胸神経", "胸背神経",
        "大腿神経", "閉鎖神経", "上殿神経", "下殿神経", "坐骨神経",
        "脛骨神経", "深腓骨神経", "浅腓骨神経", "外側足底神経", "内側足底神経",
        "副神経", "顔面神経", "三叉神経（下顎神経）", "肋間神経", "仙骨神経叢"
    ]

    // 3D骨指標の定義は landmarks.json(LandmarkRepository)から読み込む
    private var landmarksData: [LandmarkDefinition] { LandmarkRepository.all }

    /// クイズセッションを生成
    /// - Parameter focusMuscleIDs: `.review` のときに優先して出題する筋肉ID(復習期限が来ているもの)
    func generateQuiz(category: QuizCategory, region: String = "全身", count: Int = 10, focusMuscleIDs: [String] = []) -> [QuizQuestion] {
        if store.muscles.isEmpty {
            store.loadMuscles()
        }
        var pool = store.muscles

        // 部位フィルター
        if region != "全身" {
            let filtered = pool.filter { $0.fourRegion == region }
            if !filtered.isEmpty {
                pool = filtered
            }
        }

        if pool.isEmpty {
            pool = store.muscles
        }

        var questions: [QuizQuestion] = []

        switch category {
        case .originInsertion:
            let shuffled = pool.shuffled()
            for (idx, m) in shuffled.enumerated() {
                if questions.count >= count { break }
                // 偶数は起始、奇数は停止
                if idx % 2 == 0 {
                    questions.append(makeOriginQuestion(for: m, in: pool))
                } else {
                    questions.append(makeInsertionQuestion(for: m, in: pool))
                }
            }

        case .innervation:
            var valid = pool.filter { !($0.innervation.isEmpty || $0.innervation.contains("精査中")) }.shuffled()
            if valid.isEmpty {
                valid = store.muscles.filter { !($0.innervation.isEmpty || $0.innervation.contains("精査中")) }.shuffled()
            }
            for m in valid {
                if questions.count >= count { break }
                questions.append(makeInnervationQuestion(for: m, in: pool.isEmpty ? store.muscles : pool))
            }

        case .action:
            var valid = pool.filter { !($0.action.isEmpty || $0.action.contains("精査中")) }.shuffled()
            if valid.isEmpty {
                valid = store.muscles.filter { !($0.action.isEmpty || $0.action.contains("精査中")) }.shuffled()
            }
            for m in valid {
                if questions.count >= count { break }
                questions.append(makeActionQuestion(for: m, in: pool.isEmpty ? store.muscles : pool))
            }

        case .landmark3D:
            questions = make3DLandmarkQuestions(region: region, count: count)

        case .nerveMuscle:
            questions = makeNerveQuestions(count: count)

        case .attachment3D:
            questions = makeAttachmentQuestions(pool: pool, count: count)

        case .muscleTap3D:
            questions = makeMuscleTapQuestions(pool: pool, count: count)

        case .review:
            let focus = focusMuscleIDs.compactMap { id in store.muscles.first { $0.id == id } }
            if focus.isEmpty {
                return generateQuiz(category: .all, region: region, count: count)
            }
            questions = makeReviewQuestions(for: focus, in: store.muscles, count: count)

        case .all:
            // 総合模試: 起始停止、神経、作用、3D骨指標をバランスよくミックス
            var candidates: [QuizQuestion] = []
            let shuffled = pool.shuffled()

            // 1. 起始・停止
            for m in shuffled.prefix(count) {
                candidates.append(makeOriginQuestion(for: m, in: pool))
                candidates.append(makeInsertionQuestion(for: m, in: pool))
            }

            // 2. 支配神経
            let nerveValid = pool.filter { !$0.innervation.contains("精査中") }.shuffled()
            for m in nerveValid.prefix(count) {
                candidates.append(makeInnervationQuestion(for: m, in: pool))
            }

            // 3. 作用
            let actionValid = pool.filter { !$0.action.contains("精査中") }.shuffled()
            for m in actionValid.prefix(count) {
                candidates.append(makeActionQuestion(for: m, in: pool))
            }

            // 4. 3D骨指標
            candidates.append(contentsOf: make3DLandmarkQuestions(region: region, count: 3))

            // 5. 3D起始・停止(骨と点線から筋を当てる)
            candidates.append(contentsOf: makeAttachmentQuestions(pool: pool, count: 2))

            // 5b. 3D筋タップ(名前から3Dで位置を探す)
            candidates.append(contentsOf: makeMuscleTapQuestions(pool: pool, count: 2))

            // 6. 神経と支配筋(部位を絞っていない出題のときだけ)
            if region == "全身" {
                candidates.append(contentsOf: makeNerveQuestions(count: 2))
            }

            candidates.shuffle()
            questions = Array(candidates.prefix(count))
        }

        return questions
    }

    // MARK: - 3D起始・停止(骨と点線から筋を当てる)
    /// 3Dで出題できる筋(tools/build_attachment_lines.py が、筋のメッシュから付着点を求められた筋だけを書き出す)
    lazy var attachableMuscleIDs: Set<String> = {
        guard let url = Bundle.main.url(forResource: "attachment_lines", withExtension: "json")
                ?? Bundle.main.url(forResource: "AtlasWeb/attachment_lines", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let muscles = obj["muscles"] as? [String: Any] else { return [] }
        return Set(muscles.keys)
    }()

    /// 筋のモデルは出さず、起始の骨(橙)・停止の骨(青緑)と、筋の走行をなぞる点線を見せて筋名を4択で答える。
    /// 誤答は、同じ部位・共通の骨をもつ紛らわしい筋から選ぶ(3Dで出題できない筋も誤答には使う)
    func makeAttachmentQuestions(pool: [MuscleItem], count: Int) -> [QuizQuestion] {
        let ids = attachableMuscleIDs
        var targets = pool.filter { ids.contains($0.id) }
        if targets.isEmpty { targets = store.muscles.filter { ids.contains($0.id) } }
        return targets.shuffled().prefix(count).compactMap { m in
            let correct = m.quizName
            let distractors = pickDistractors(correct: correct,
                                              ranked: similarMuscles(to: m, in: pool).map(\.quizName),
                                              fallback: pool.map(\.quizName))
            guard distractors.count == 3 else { return nil }
            var options = distractors + [correct]
            options.shuffle()
            return QuizQuestion(
                category: .attachment3D,
                region: m.fourRegion,
                muscleName: m.cleanName,
                prompt: "3Dの骨と点線が示す筋はどれか？",
                subtitle: "起始(橙) → 停止(青緑)",
                options: options,
                correctIndex: options.firstIndex(of: correct) ?? 0,
                explanation: "【正解: \(correct)】\n・起始: \(m.origin)\n・停止: \(m.insertion)\n点線は3Dモデルの筋をなぞった走行の目安です(筋の太さや広がりは表していません)。",
                muscleItem: m,
                attachmentMuscleID: m.id
            )
        }
    }

    // MARK: - 3D筋タップ(名前から3Dで位置を探してタップ)
    /// 3Dに筋のメッシュがある筋(muscle_mesh_index の parts_right があるもの)
    lazy var meshMuscleIDs: Set<String> = {
        guard let url = Bundle.main.url(forResource: "muscle_mesh_index", withExtension: "json")
                ?? Bundle.main.url(forResource: "AtlasWeb/muscle_mesh_index", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let muscles = obj["muscles"] as? [[String: Any]] else { return [] }
        return Set(muscles.compactMap { m in
            guard let id = m["id"] as? String, let parts = m["parts_right"] as? [String], !parts.isEmpty else { return nil }
            return id
        })
    }()

    /// 3Dで位置を示せる筋(メッシュがあり、近似ではないもの)
    func hasExactMesh(_ m: MuscleItem) -> Bool {
        m.mesh_status == "ok" && meshMuscleIDs.contains(m.id)
    }

    /// 選択肢の文字列から筋を引く(誤答の3D比較に使う)。quizName を優先し、無ければ cleanName
    func muscle(named name: String) -> MuscleItem? {
        store.muscles.first { $0.quizName == name } ?? store.muscles.first { $0.cleanName == name }
    }

    /// 筋の名前を見せ、3Dの周りの筋の中から位置を探してタップさせる。
    /// 選択肢(4択)は VoiceOver で3Dを操作できない人のための代わりの答え方で、誤答は紛らわしい筋から選ぶ
    func makeMuscleTapQuestions(pool: [MuscleItem], count: Int) -> [QuizQuestion] {
        var targets = pool.filter(hasExactMesh)
        if targets.isEmpty { targets = store.muscles.filter(hasExactMesh) }
        let all = store.muscles
        return targets.shuffled().prefix(count).compactMap { m in
            let correct = m.quizName
            let distractors = pickDistractors(correct: correct,
                                              ranked: similarMuscles(to: m, in: all).map(\.quizName),
                                              fallback: all.map(\.quizName))
            guard distractors.count == 3 else { return nil }
            var options = distractors + [correct]
            options.shuffle()
            return QuizQuestion(
                category: .muscleTap3D,
                region: m.fourRegion,
                muscleName: m.cleanName,
                prompt: "「\(correct)」を3Dモデル上でタップしてください",
                subtitle: "回転して探す → タップ → 回答",
                options: options,
                correctIndex: options.firstIndex(of: correct) ?? 0,
                explanation: "【正解: \(correct)】\n・起始: \(m.origin)\n・停止: \(m.insertion)\n・作用: \(m.action)\n位置は周りの筋・骨との関係(どの筋の深層にあるか、どの骨の間を走るか)で覚えましょう。",
                muscleItem: m,
                tapMuscleID: m.id
            )
        }
    }

    // MARK: - 神経と支配筋(構造化データ muscle_innervation_map から出題)
    /// 神経→筋、筋→神経の2形式。運動支配の問題で、皮膚の感覚領域や症状からの推定は出題しない。
    func makeNerveQuestions(count: Int) -> [QuizQuestion] {
        let repo = NerveRepository.shared
        let muscles = store.muscles
        var list: [QuizQuestion] = []
        // 主な支配を持つ筋が2つ以上ある神経
        let candidates = repo.nerves.filter { n in
            repo.innervations.filter { $0.nerve_id == n.id && !$0.isPartial }.count >= 2
        }.shuffled()
        guard !candidates.isEmpty else { return [] }
        var i = 0
        while list.count < count && i < count * 4 {
            defer { i += 1 }
            let nerve = candidates[i % candidates.count]
            if i % 2 == 0 {
                if let q = makeNerveToMuscleQuestion(nerve: nerve, repo: repo, muscles: muscles) { list.append(q) }
            } else if let e = repo.innervations.filter({ $0.nerve_id == nerve.id && !$0.isPartial }).randomElement(),
                      let m = muscles.first(where: { $0.id == e.muscle_id }),
                      let q = makeMuscleToNerveQuestion(muscle: m, repo: repo) {
                list.append(q)
            }
        }
        return Array(list.prefix(count))
    }

    /// 指定した神経と、その上位(親)・下位(枝)の神経
    private func lineage(of ids: Set<String>, repo: NerveRepository) -> Set<String> {
        let parents = Dictionary(repo.nerves.map { ($0.id, $0.parent) }, uniquingKeysWith: { a, _ in a })
        func ancestors(_ id: String) -> [String] {
            var out: [String] = [], current = parents[id] ?? nil
            while let c = current, !out.contains(c) { out.append(c); current = parents[c] ?? nil }
            return out
        }
        var result = ids.union(ids.flatMap(ancestors))
        result.formUnion(repo.nerves.map(\.id).filter { !ids.isDisjoint(with: ancestors($0)) })
        return result
    }

    private func makeNerveToMuscleQuestion(nerve: Nerve, repo: NerveRepository, muscles: [MuscleItem]) -> QuizQuestion? {
        let supplied = repo.innervations.filter { $0.nerve_id == nerve.id }
        let suppliedIDs = Set(supplied.map(\.muscle_id))
        guard let target = supplied.filter({ !$0.isPartial }).randomElement().flatMap({ e in muscles.first { $0.id == e.muscle_id } })
        else { return nil }
        // この神経が支配しない筋(部分的な支配も除く)を、似た筋から優先して誤答にする
        let family = lineage(of: [nerve.id], repo: repo)
        let related = Set(repo.innervations.filter { family.contains($0.nerve_id) }.map(\.muscle_id))
        func isWrong(_ m: MuscleItem) -> Bool {
            !suppliedIDs.contains(m.id) && !related.contains(m.id) && !m.innervation.contains(nerve.name_ja)
        }
        let others = similarMuscles(to: target, in: muscles).filter(isWrong)
        let distractors = pickDistractors(correct: target.quizName,
                                          ranked: others.map(\.quizName),
                                          fallback: muscles.filter(isWrong).map(\.quizName))
        guard distractors.count == 3 else { return nil }
        var options = distractors + [target.quizName]
        options.shuffle()
        let list = supplied.compactMap { e in muscles.first { $0.id == e.muscle_id }?.quizName }.joined(separator: "、")
        return QuizQuestion(
            category: .nerveMuscle,
            region: target.fourRegion,
            muscleName: target.cleanName,
            prompt: "「\(nerve.name_ja)」が支配する筋はどれか？",
            subtitle: "運動支配",
            options: options,
            correctIndex: options.firstIndex(of: target.quizName) ?? 0,
            explanation: "【正解: \(target.quizName)】\n\(nerve.name_ja)の支配筋: \(list)。\n\(MedicalNotice.nerveShort)",
            muscleItem: target
        )
    }

    private func makeMuscleToNerveQuestion(muscle: MuscleItem, repo: NerveRepository) -> QuizQuestion? {
        let mine = repo.nerves(for: muscle.id)
        guard let correct = mine.first(where: { !$0.entry.isPartial })?.nerve else { return nil }
        // この筋の神経と、その親・枝にあたる神経は誤答にしない
        let mineIDs = lineage(of: Set(mine.map { $0.nerve.id }), repo: repo)
        // 同じ部位の、この筋を支配しない神経から誤答を選ぶ(枝や神経叢そのものは除く)
        let pool = repo.nerves.filter { !mineIDs.contains($0.id) && $0.group == correct.group && $0.id != "brachial_plexus" && $0.parent == correct.parent }
        let wide = repo.nerves.filter { !mineIDs.contains($0.id) && $0.group == correct.group && $0.id != "brachial_plexus" }
        let distractors = pickDistractors(correct: correct.name_ja, ranked: pool.map(\.name_ja), fallback: wide.map(\.name_ja),
                                          excluding: { muscle.innervation.contains($0) })
        guard distractors.count == 3 else { return nil }
        var options = distractors + [correct.name_ja]
        options.shuffle()
        let names = mine.map { $0.nerve.name_ja }.joined(separator: "、")
        return QuizQuestion(
            category: .nerveMuscle,
            region: muscle.fourRegion,
            muscleName: muscle.cleanName,
            prompt: "「\(muscle.quizName)」を支配する神経はどれか？",
            subtitle: "運動支配",
            options: options,
            correctIndex: options.firstIndex(of: correct.name_ja) ?? 0,
            explanation: "【正解: \(correct.name_ja)】\n\(muscle.quizName)の支配神経: \(names)。\n\(MedicalNotice.nerveShort)",
            muscleItem: muscle
        )
    }

    // MARK: - 復習問題
    /// 復習対象の筋肉を、毎回違う出題形式(起始→停止→神経→作用)で出す。
    /// 同じ筋肉を繰り返す場合も形式を変えて、丸暗記ではなく別の方向から思い出させる。
    func makeReviewQuestions(for focus: [MuscleItem], in pool: [MuscleItem], count: Int) -> [QuizQuestion] {
        var list: [QuizQuestion] = []
        var round = 0
        while list.count < count && round < 4 {
            for m in focus {
                if list.count >= count { break }
                let kinds = availableKinds(for: m)
                guard !kinds.isEmpty else { continue }
                list.append(makeQuestion(kind: kinds[round % kinds.count], for: m, in: pool))
            }
            round += 1
        }
        return list
    }

    private enum Kind { case origin, insertion, innervation, action }

    private func availableKinds(for m: MuscleItem) -> [Kind] {
        var kinds: [Kind] = []
        if !m.origin.isEmpty { kinds.append(.origin) }
        if !m.insertion.isEmpty { kinds.append(.insertion) }
        if !m.innervation.isEmpty && !m.innervation.contains("精査中") { kinds.append(.innervation) }
        if !m.action.isEmpty && !m.action.contains("精査中") { kinds.append(.action) }
        return kinds
    }

    private func makeQuestion(kind: Kind, for m: MuscleItem, in pool: [MuscleItem]) -> QuizQuestion {
        switch kind {
        case .origin: return makeOriginQuestion(for: m, in: pool)
        case .insertion: return makeInsertionQuestion(for: m, in: pool)
        case .innervation: return makeInnervationQuestion(for: m, in: pool)
        case .action: return makeActionQuestion(for: m, in: pool)
        }
    }

    // MARK: - 誤答選択肢(紛らわしい筋を優先)
    /// 同じ部位・同じ神経・共通する骨をもつ筋ほど上位にする(同点はランダム)
    func similarMuscles(to muscle: MuscleItem, in pool: [MuscleItem]) -> [MuscleItem] {
        func score(_ o: MuscleItem) -> Int {
            var s = 0
            if o.primaryRegion == muscle.primaryRegion { s += 3 }
            if o.fourRegion == muscle.fourRegion { s += 1 }
            if !muscle.innervation.isEmpty && o.innervation == muscle.innervation { s += 3 }
            s += Set(o.bones).intersection(muscle.bones).count
            return s
        }
        return pool
            .filter { $0.id != muscle.id }
            .map { ($0, score($0) * 2 + Int.random(in: 0...1)) }
            .sorted { $0.1 > $1.1 }
            .map { $0.0 }
    }

    // MARK: - 正解が2つにならないための判定
    /// 付着部・神経・作用の記載を語に分ける(かっこ内の補足は除いて比べる)
    private static func words(_ text: String) -> [String] {
        text.replacingOccurrences(of: "[（(][^）)]*[）)]", with: "", options: .regularExpression)
            .components(separatedBy: CharacterSet(charactersIn: "、，,・"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// 片方の語がすべてもう片方に含まれる記載は、どちらも正解になり得る
    static func overlaps(_ a: String, _ b: String) -> Bool {
        let x = words(a), y = words(b)
        guard !x.isEmpty, !y.isEmpty else { return false }
        func covered(_ p: [String], _ q: [String]) -> Bool { p.allSatisfy { w in q.contains { $0.contains(w) } } }
        return covered(x, y) || covered(y, x)
    }

    /// 似た筋由来の候補(上位12件からランダム)を優先し、足りなければ全体から補う。正解と同じ文言は除く
    func pickDistractors(correct: String, ranked: [String], fallback: [String], count: Int = 3,
                         excluding: (String) -> Bool = { _ in false }) -> [String] {
        var seen: Set<String> = [correct]
        var out: [String] = []
        for c in Array(ranked.prefix(12)).shuffled() + fallback.shuffled() {
            if out.count == count { break }
            if c.isEmpty || seen.contains(c) || excluding(c) { continue }
            seen.insert(c)
            out.append(c)
        }
        return out
    }

    // MARK: - 解答ネタバレ防止サニタイザー
    /// 設問文や選択肢の中に筋肉名や固有ランドマークが含まれ、答えが推測できてしまうのを防ぐ
    static let selfMarker = "【この筋肉】"

    /// 筋の名前を含む解剖用語を、名前の出ない言い方にする(長い語を先に置き換える)
    static let neutralTerms: [(String, String)] = [
        ("上腕骨の三角筋粗面", "上腕骨外側面中央の粗面"), ("三角筋粗面", "上腕骨外側面中央の粗面"),
        ("（回内筋粗面）", "（粗面）"), ("円回内筋粗面", "橈骨外側面中央の粗面"), ("回内筋粗面", "橈骨外側面中央の粗面"),
        ("脛骨のヒラメ筋線", "脛骨後面の斜めの線"), ("ヒラメ筋線", "脛骨後面の斜めの線"),
        ("大腿骨の恥骨筋線", "大腿骨後面の小転子下方の線"), ("恥骨筋線", "大腿骨後面の小転子下方の線"),
        ("第1肋骨の前斜角筋結節", "第1肋骨上面の結節"), ("前斜角筋結節", "第1肋骨上面の結節"),
        ("大腿骨の内転筋結節", "大腿骨内側上顆の上方の結節"), ("内転筋結節", "大腿骨内側上顆の上方の結節"),
        ("尺骨の回外筋稜", "尺骨後面上部の稜"), ("尺骨回外筋稜", "尺骨後面上部の稜"), ("回外筋稜", "尺骨後面上部の稜"),
        ("棘上窩", "肩甲骨後面の肩甲棘より上の窩"), ("棘下窩", "肩甲骨後面の肩甲棘より下の窩"),
        ("肩甲下窩", "肩甲骨前面（肋骨面）の窩"), ("腸骨窩", "腸骨内面の窩"), ("側頭筋膜", "側頭窩を覆う筋膜"),
        ("（鎖骨下筋溝）", "（溝）"),
        ("鎖骨下筋神経", "腕神経叢の小枝"),
        ("上肩甲下神経・下肩甲下神経", "腕神経叢後神経束の枝"),
        ("上肩甲下神経", "腕神経叢後神経束の枝"), ("下肩甲下神経", "腕神経叢後神経束の枝"), ("肩甲下神経", "腕神経叢後神経束の枝"),
        ("内閉鎖筋神経", "筋枝"), ("大腿方形筋神経", "筋枝"),
        ("外側翼突筋神経", "筋枝"), ("内側翼突筋神経", "筋枝"), ("顎舌骨筋神経", "下歯槽神経の枝"), ("深側頭神経", "側頭部への筋枝"),
        ("頬筋枝", "頬への枝"), ("第1・2虫様筋は", "第1・2は"), ("第3・4虫様筋は", "第3・4は"),
        ("小指伸筋腱", "小指の指背腱膜"), ("長指伸筋腱", "趾背腱膜")
    ]

    private var longerNameCache: [String: [String]] = [:]
    private var relatedNerveCache: [String: [String]] = [:]

    /// この名前を一部に含む、別の筋の名前(長い順)。問題を作るたびに全筋を調べると遅いので覚えておく
    private func longerNames(than name: String) -> [String] {
        if let cached = longerNameCache[name] { return cached }
        let names = store.muscles.map(\.quizName).filter { $0 != name && $0.contains(name) }.sorted { $0.count > $1.count }
        longerNameCache[name] = names
        return names
    }

    /// 設問文や選択肢に筋の名前や、名前を含む付着部・神経が出て、答えが推測できてしまうのを防ぐ
    func sanitizeText(_ text: String, for muscle: MuscleItem) -> String {
        var s = text
        for (target, rep) in Self.neutralTerms { s = s.replacingOccurrences(of: target, with: rep) }

        // 筋の名前。別の筋の名前の一部(「半棘筋」の中の「棘筋」)は残す
        let name = muscle.quizName
        guard !name.isEmpty else { return s }
        let longer = longerNames(than: name)
        for (i, l) in longer.enumerated() { s = s.replacingOccurrences(of: l, with: "\u{E000}\(i)\u{E001}") }
        s = s.replacingOccurrences(of: name, with: Self.selfMarker)

        // 語幹(「〜筋」の「筋」を除いた語)+ 粗面・結節など
        if name.hasSuffix("筋") && name.count >= 3 {
            let stem = String(name.dropLast())
            for suffix in ["粗面", "結節", "稜", "線", "神経", "窩", "腱"] {
                s = s.replacingOccurrences(of: stem + suffix, with: suffix)
            }
        }
        for (i, l) in longer.enumerated() { s = s.replacingOccurrences(of: "\u{E000}\(i)\u{E001}", with: l) }
        return s
    }

    /// 「胸鎖乳突筋・頭板状筋」のような記載から、最初に書かれた筋を引く。
    /// 先に出てくる名前、同じ位置なら長い名前(「頭板状筋」の中の「板状筋」より「胸鎖乳突筋」、「長頭」より「大腿二頭筋長頭」)
    static func firstMuscle(in text: String, among muscles: [MuscleItem]) -> MuscleItem? {
        muscles.compactMap { m -> (MuscleItem, Int, Int)? in
            guard let r = text.range(of: m.quizName) else { return nil }
            return (m, text.distance(from: text.startIndex, to: r.lowerBound), m.quizName.count)
        }
        .min { ($0.1, -$0.2) < ($1.1, -$1.2) }?.0
    }

    // MARK: - 支配神経の比較
    /// 記載の中の神経名(かっこの中も含む)
    static func nerveTokens(_ text: String) -> [String] {
        text.components(separatedBy: CharacterSet(charactersIn: "、，,・（）()：:　 "))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.contains("神経") }
    }

    /// 同じ神経(枝の書き方違いを含む)が両方に出る。誤答にすると「一部は正しい」選択肢になる
    static func sharesNerve(_ a: String, _ b: String) -> Bool {
        let x = nerveTokens(a), y = nerveTokens(b)
        return x.contains { p in y.contains { q in p.contains(q) || q.contains(p) } }
    }

    /// この筋の神経と、その親(神経叢など)・枝の名前。誤答に出すと正解とも言えてしまう
    func relatedNerveNames(for muscle: MuscleItem) -> [String] {
        if let cached = relatedNerveCache[muscle.id] { return cached }
        let repo = NerveRepository.shared
        func plain(_ n: Nerve) -> String {
            n.name_ja.replacingOccurrences(of: "[（(][^）)]*[）)]", with: "", options: .regularExpression)
        }
        var ids = Set(repo.nerves(for: muscle.id).map { $0.nerve.id })
        ids.formUnion(repo.nerves.filter { muscle.innervation.contains(plain($0)) }.map(\.id))
        let family = lineage(of: ids, repo: repo)
        let names = repo.nerves.filter { family.contains($0.id) }.map(plain).filter { $0.count >= 3 }
        relatedNerveCache[muscle.id] = names
        return names
    }

    // MARK: - 作用の比較
    private static let movementWords = "屈曲|伸展|外転|内転|内旋|外旋|回内|回外|挙上|下制|背屈|底屈|掌屈|橈屈|尺屈|外反|内反|外返し|内返し|側屈|後屈|前屈|回旋|対立"
    private static let movementSynonyms = ["背屈": "伸展", "掌屈": "屈曲", "橈屈": "外転", "尺屈": "内転",
                                           "外反": "外返し", "内反": "内返し", "後屈": "伸展", "前屈": "屈曲"]
    private static let clauseRegex = try! NSRegularExpression(pattern: "^(.*?)の?((?:(?:\(movementWords))[・と]?)+)$")
    private static let movementRegex = try! NSRegularExpression(pattern: movementWords)

    /// 「肩関節の屈曲・内転」を「肩関節:屈曲」「肩関節:内転」に分ける。言い換え(背屈=伸展など)はそろえる。
    /// 関節と運動の形で書かれていない作用は nil
    static func movementUnits(_ text: String) -> Set<String>? {
        let body = text.replacingOccurrences(of: "[（(][^）)]*[）)]", with: "", options: .regularExpression)
        var out = Set<String>(), joint: String?
        for raw in body.components(separatedBy: CharacterSet(charactersIn: "、。，,")) {
            let clause = raw.trimmingCharacters(in: .whitespaces)
            if clause.isEmpty { continue }
            let ns = clause as NSString
            guard let m = clauseRegex.firstMatch(in: clause, range: NSRange(location: 0, length: ns.length)) else { return nil }
            var j = ns.substring(with: m.range(at: 1)).trimmingCharacters(in: .whitespaces)
            while j.hasSuffix("の") { j.removeLast() }
            if j.isEmpty { guard let previous = joint else { return nil }; j = previous }
            joint = j
            j = ["足": "足関節", "手": "手関節"][j] ?? j
            let moves = ns.substring(with: m.range(at: 2)) as NSString
            for r in movementRegex.matches(in: moves as String, range: NSRange(location: 0, length: moves.length)) {
                let w = moves.substring(with: r.range)
                out.insert(j + ":" + (movementSynonyms[w] ?? w))
            }
        }
        return out.isEmpty ? nil : out
    }

    /// 片方の動きがすべてもう片方に含まれる(「肩関節の内旋」と「肩関節の屈曲・内転・内旋」)
    static func sameMovements(_ a: String, _ b: String) -> Bool {
        guard let x = movementUnits(a), let y = movementUnits(b) else { return false }
        return x.isSubset(of: y) || y.isSubset(of: x)
    }

    // MARK: - 起始問題の生成
    private func makeOriginQuestion(for muscle: MuscleItem, in pool: [MuscleItem]) -> QuizQuestion {
        // 筋肉名や語幹が付着部テキストに含まれている場合は、ネタバレを防ぐため必ず順問題（筋名→起始）で出題
        let stem = muscle.quizName.hasSuffix("筋") && muscle.quizName.count >= 3 ? String(muscle.quizName.dropLast()) : muscle.quizName
        let hasLeakRisk = muscle.origin.contains(muscle.quizName) || muscle.origin.contains(stem)
        let isReverse = hasLeakRisk ? false : Bool.random()

        if isReverse {
            // 「〜から起始する筋肉はどれか？」
            let correct = muscle.quizName
            let distractors = pickDistractors(
                correct: correct,
                ranked: similarMuscles(to: muscle, in: pool).filter { !Self.overlaps($0.origin, muscle.origin) }.map { $0.quizName },
                fallback: pool.filter { $0.id != muscle.id && !Self.overlaps($0.origin, muscle.origin) }.map { $0.quizName })

            var options = distractors + [correct]
            options.shuffle()
            let correctIdx = options.firstIndex(of: correct) ?? 0

            let sanitizedOrigin = sanitizeText(muscle.origin, for: muscle)

            return QuizQuestion(
                category: .originInsertion,
                region: muscle.fourRegion,
                muscleName: muscle.cleanName,
                prompt: "次の起始をもつ筋肉はどれか？\n「\(sanitizedOrigin)」",
                subtitle: "起始から筋肉を同定",
                options: options,
                correctIndex: correctIdx,
                explanation: "【正解: \(correct)】\n・起始: \(muscle.origin)\n・停止: \(muscle.insertion)\n・支配神経: \(muscle.innervation)\n・作用: \(muscle.action)",
                muscleItem: muscle
            )
        } else {
            // 「〜の起始はどれか？」
            let correct = sanitizeText(muscle.origin, for: muscle)
            let distractors = pickDistractors(
                correct: correct,
                ranked: similarMuscles(to: muscle, in: pool).filter { !$0.origin.isEmpty && !Self.overlaps($0.origin, muscle.origin) }.map { sanitizeText($0.origin, for: muscle) },
                fallback: pool.filter { $0.id != muscle.id && !$0.origin.isEmpty && !Self.overlaps($0.origin, muscle.origin) }.map { sanitizeText($0.origin, for: muscle) },
                excluding: { Self.overlaps($0, correct) || $0.contains(Self.selfMarker) })

            var options = distractors + [correct]
            options.shuffle()
            let correctIdx = options.firstIndex(of: correct) ?? 0

            return QuizQuestion(
                category: .originInsertion,
                region: muscle.fourRegion,
                muscleName: muscle.cleanName,
                prompt: "「\(muscle.quizName)」の起始はどれか？",
                subtitle: "\(muscle.fourRegion) | 付着部",
                options: options,
                correctIndex: correctIdx,
                explanation: "【正解: \(muscle.origin)】\n・起始: \(muscle.origin)\n・停止: \(muscle.insertion)\n・支配神経: \(muscle.innervation)\n・作用: \(muscle.action)",
                muscleItem: muscle
            )
        }
    }

    // MARK: - 停止問題の生成
    private func makeInsertionQuestion(for muscle: MuscleItem, in pool: [MuscleItem]) -> QuizQuestion {
        let stem = muscle.quizName.hasSuffix("筋") && muscle.quizName.count >= 3 ? String(muscle.quizName.dropLast()) : muscle.quizName
        let hasLeakRisk = muscle.insertion.contains(muscle.quizName) || muscle.insertion.contains(stem)
        let isReverse = hasLeakRisk ? false : Bool.random()

        if isReverse {
            let correct = muscle.quizName
            let distractors = pickDistractors(
                correct: correct,
                ranked: similarMuscles(to: muscle, in: pool).filter { !Self.overlaps($0.insertion, muscle.insertion) }.map { $0.quizName },
                fallback: pool.filter { $0.id != muscle.id && !Self.overlaps($0.insertion, muscle.insertion) }.map { $0.quizName })

            var options = distractors + [correct]
            options.shuffle()
            let correctIdx = options.firstIndex(of: correct) ?? 0

            let sanitizedInsertion = sanitizeText(muscle.insertion, for: muscle)

            return QuizQuestion(
                category: .originInsertion,
                region: muscle.fourRegion,
                muscleName: muscle.cleanName,
                prompt: "次の停止をもつ筋肉はどれか？\n「\(sanitizedInsertion)」",
                subtitle: "停止から筋肉を同定",
                options: options,
                correctIndex: correctIdx,
                explanation: "【正解: \(correct)】\n・停止: \(muscle.insertion)\n・起始: \(muscle.origin)\n・支配神経: \(muscle.innervation)\n・作用: \(muscle.action)",
                muscleItem: muscle
            )
        } else {
            let correct = sanitizeText(muscle.insertion, for: muscle)
            let distractors = pickDistractors(
                correct: correct,
                ranked: similarMuscles(to: muscle, in: pool).filter { !$0.insertion.isEmpty && !Self.overlaps($0.insertion, muscle.insertion) }.map { sanitizeText($0.insertion, for: muscle) },
                fallback: pool.filter { $0.id != muscle.id && !$0.insertion.isEmpty && !Self.overlaps($0.insertion, muscle.insertion) }.map { sanitizeText($0.insertion, for: muscle) },
                excluding: { Self.overlaps($0, correct) || $0.contains(Self.selfMarker) })

            var options = distractors + [correct]
            options.shuffle()
            let correctIdx = options.firstIndex(of: correct) ?? 0

            return QuizQuestion(
                category: .originInsertion,
                region: muscle.fourRegion,
                muscleName: muscle.cleanName,
                prompt: "「\(muscle.quizName)」の停止はどれか？",
                subtitle: "\(muscle.fourRegion) | 付着部",
                options: options,
                correctIndex: correctIdx,
                explanation: "【正解: \(muscle.insertion)】\n・停止: \(muscle.insertion)\n・起始: \(muscle.origin)\n・支配神経: \(muscle.innervation)\n・作用: \(muscle.action)",
                muscleItem: muscle
            )
        }
    }

    // MARK: - 支配神経問題の生成
    private func makeInnervationQuestion(for muscle: MuscleItem, in pool: [MuscleItem]) -> QuizQuestion {
        let correct = sanitizeText(muscle.innervation, for: muscle)

        // 同じ部位の筋の神経を優先し、足りなければプール全体と一般的な神経から補う
        let ranked = similarMuscles(to: muscle, in: pool)
            .map { sanitizeText($0.innervation, for: muscle) }
            .filter { !$0.isEmpty && !$0.contains("精査中") }
        let fallback = pool.map { sanitizeText($0.innervation, for: muscle) }.filter { !$0.isEmpty && !$0.contains("精査中") }
            + commonNerves
        let family = relatedNerveNames(for: muscle)
        let distractors = pickDistractors(correct: correct, ranked: ranked, fallback: fallback,
                                          excluding: { d in
            Self.overlaps(d, correct) || Self.overlaps(d, muscle.innervation)
                || Self.sharesNerve(d, muscle.innervation) || Self.sharesNerve(d, correct)
                || family.contains { d.contains($0) } || d.contains(Self.selfMarker)
        })
        var options = distractors + [correct]
        options.shuffle()
        let correctIdx = options.firstIndex(of: correct) ?? 0

        return QuizQuestion(
            category: .innervation,
            region: muscle.fourRegion,
            muscleName: muscle.cleanName,
            prompt: "「\(muscle.quizName)」を支配する神経はどれか？",
            subtitle: "\(muscle.fourRegion) | 国家試験頻出",
            options: options,
            correctIndex: correctIdx,
            explanation: "【正解: \(muscle.innervation)】\n「\(muscle.quizName)」の支配神経は【\(muscle.innervation)】です。\n・起始: \(muscle.origin)\n・停止: \(muscle.insertion)\n・作用: \(muscle.action)",
            muscleItem: muscle
        )
    }

    // MARK: - 作用問題の生成
    private func makeActionQuestion(for muscle: MuscleItem, in pool: [MuscleItem]) -> QuizQuestion {
        let correct = sanitizeText(muscle.action, for: muscle)

        let valid: (MuscleItem) -> Bool = {
            !$0.action.isEmpty && !$0.action.contains("精査中")
                && !Self.overlaps($0.action, muscle.action) && !Self.sameMovements($0.action, muscle.action)
        }
        let distractors = pickDistractors(
            correct: correct,
            ranked: similarMuscles(to: muscle, in: pool).filter(valid).map { sanitizeText($0.action, for: muscle) },
            fallback: pool.filter { $0.id != muscle.id && valid($0) }.map { sanitizeText($0.action, for: muscle) },
            excluding: { Self.overlaps($0, correct) || $0.contains(Self.selfMarker) })

        var options = distractors + [correct]
        options.shuffle()
        let correctIdx = options.firstIndex(of: correct) ?? 0

        return QuizQuestion(
            category: .action,
            region: muscle.fourRegion,
            muscleName: muscle.cleanName,
            prompt: "「\(muscle.quizName)」の主な作用はどれか？",
            subtitle: "\(muscle.fourRegion) | 運動学・関節動作",
            options: options,
            correctIndex: correctIdx,
            explanation: "【正解: \(muscle.action)】\n「\(muscle.quizName)」の作用は【\(muscle.action)】です。\n・起始: \(muscle.origin)\n・停止: \(muscle.insertion)\n・支配神経: \(muscle.innervation)",
            muscleItem: muscle
        )
    }

    // MARK: - 3D骨指標問題の生成（全ての骨に対応）
    private func make3DLandmarkQuestions(region: String = "全身", count: Int) -> [QuizQuestion] {
        var pool = landmarksData
        if region != "全身" {
            let filtered = pool.filter { $0.region == region }
            if !filtered.isEmpty {
                pool = filtered
            }
        }

        var list: [QuizQuestion] = []
        let shuffled = pool.shuffled()

        for item in shuffled.prefix(count) {
            let role = item.isOrigin ? "起始部" : "停止部"
            let prompt = "「\(item.muscle)」の\(role)である【\(item.name)】を3Dモデル上でタップしてください。"

            // その骨グループに属するランドマークを候補ピンとして抽出
            let groupLandmarks = landmarksData.filter { $0.boneGroup == item.boneGroup }
            let landmarks = groupLandmarks.map {
                Landmark(id: $0.id, name: $0.name, subtitle: $0.subtitle, position: .zero)
            }

            let correctIndex = landmarks.firstIndex(where: { $0.id == item.id }) ?? 0
            let correctLetter = String(UnicodeScalar(65 + correctIndex)!)

            let lq = LandmarkQuestion(
                prompt: prompt,
                landmarks: landmarks,
                correctID: item.id,
                explanation: "【正解: \(correctLetter)（\(item.name)）】\(item.muscle)の\(role)です（\(item.subtitle)）。3D骨格上で位置と向きを確認しましょう。",
                boneGroup: item.boneGroup
            )

            let muscleItem = Self.firstMuscle(in: item.muscle, among: store.muscles)

            list.append(QuizQuestion(
                category: .landmark3D,
                region: item.region,
                muscleName: item.muscle,
                prompt: prompt,
                subtitle: "3Dモデルを回転してピンをタップ",
                options: [item.name],
                correctIndex: 0,
                explanation: lq.explanation,
                muscleItem: muscleItem,
                landmarkQuestion: lq
            ))
        }

        return list
    }
}
