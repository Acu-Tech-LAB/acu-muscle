//
//  StudioEngine.swift
//  Kishi-Teishi
//
//  3Dスタジオの描画エンジン(WKWebView + studio.html)。アプリ全体で1つだけ作り、起動直後に裏で準備しておく。
//  3Dを開くたびに作り直さないため、2回目以降はすぐ表示できる。
//  Web 側は描画とタップ判定だけを担当し、ボタン・文字・一覧はすべて SwiftUI 側にある。
//

import SwiftUI
import WebKit
import Combine

/// 3Dスタジオで表示する対象
enum StudioMode: Equatable {
    case body
    case muscle(MuscleItem)
    case nerve(Nerve)
    /// 付着クイズ: 筋は出さず、起始・停止の骨と、筋の走行をなぞる点線だけ
    case attach(MuscleItem)
    /// 筋タップクイズ: 出題の筋と周りの筋を同じ色で出し、タップで答える
    case tap(MuscleItem)
    /// 比較: 正解の筋(緑)と選んだ筋(橙)を並べて出す
    case compare(correct: MuscleItem, chosen: MuscleItem)
    /// 学ぶ(ガイド学習・層めくり): 筋のまとまりを出し、強調・表示する筋を切り替える
    case scene(String)
    /// 学ぶ(付着マップ): 部位の骨を出し、タップした骨につく筋を出す
    case boneMap(String)
    /// 学ぶ(神経マップ): 神経の走行と支配筋を出す
    case nerveMap(String)

    var jsMode: String {
        switch self {
        case .body: return "body"
        case .muscle: return "muscle"
        case .nerve: return "nerve"
        case .attach: return "attach"
        case .tap: return "tap"
        case .compare: return "compare"
        case .scene: return "scene"
        case .boneMap: return "bonemap"
        case .nerveMap: return "nervemap"
        }
    }

    var targetID: String? {
        switch self {
        case .body: return nil
        case .muscle(let m): return m.id
        case .nerve(let n): return n.id
        case .attach(let m): return m.id
        case .tap(let m): return m.id
        case .compare(let a, let b): return "\(a.id),\(b.id)"
        case .scene(let key), .boneMap(let key), .nerveMap(let key): return key
        }
    }

    var title: String {
        switch self {
        case .body: return "全身"
        case .muscle(let m): return m.cleanName
        case .nerve(let n): return n.name_ja
        case .attach: return "付着クイズ"   // 筋名は答えなので出さない
        case .tap: return "筋タップクイズ"
        case .compare(let a, let b): return "\(a.cleanName)と\(b.cleanName)"
        case .scene, .boneMap, .nerveMap: return "3Dで学ぶ"
        }
    }

    static func == (a: StudioMode, b: StudioMode) -> Bool { a.jsMode == b.jsMode && a.targetID == b.targetID }
}

enum StudioSide: String, CaseIterable, Identifiable {
    case right, left, both
    var id: String { rawValue }
    var title: String { ["right": "右", "left": "左", "both": "両側"][rawValue]! }
}

/// 3D上でタップして選んだ構造
struct StudioSelection: Equatable {
    let key: String
    let kind: String          // bone / muscle / nerve
    let name: String
    let muscleID: String?
    let nerveID: String?

    var kindTitle: String { ["bone": "骨", "muscle": "筋", "nerve": "神経", "artery": "動脈", "vein": "静脈", "skin": "皮膚", "fascia": "筋膜"][kind] ?? "構造" }
}

/// 色分けした筋(または筋の部分)の色と名前
struct StudioLegendItem: Equatable, Identifiable {
    let id: Int
    let name: String
    let rgb: Int
    var color: Color { Color(red: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255) }
}

/// 学ぶ(ガイド学習・層めくり)の場面。同じ key のあいだは読み直さず、表示・強調・視点だけを変える
struct StudioScene: Encodable, Equatable {
    let key: String
    /// 場面で使う筋すべて
    let all: [String]
    /// 表示する筋(nil ならすべて)
    var show: [String]? = nil
    /// 強調する筋
    var focus: [String] = []
    /// 強調しない筋を薄くする
    var dimOthers = false
    /// 強調する筋に名前の札を付ける
    var labels = true
    /// 筋をタップしたときに名前を出す(層めくりの予想中は出さない)
    var tapNames = true
    var view: String? = nil
    /// 視点を合わせる範囲: focus(強調する筋) / show(表示する筋すべて)
    var frame = "focus"
}

/// 付着マップでタップした骨
struct StudioBoneTap: Equatable {
    /// 同じ骨をもう一度タップしたときも変化として伝えるため、タップごとに変える
    let id = UUID()
    /// メッシュ名(bone_map.json のキー)
    let bone: String
    let name: String
}

/// 筋タップクイズでタップした筋(答えるまで名前は画面に出さない)
struct StudioTap: Equatable {
    /// 選んだ筋のID。タップした部品が複数の筋に属するときは、出題の筋を優先する
    let muscleID: String
    /// タップした部品が属する筋すべて(正誤はこれに出題の筋が含まれるかで決める)
    let muscleIDs: [String]
    let name: String
}

@MainActor
final class StudioEngine: NSObject, ObservableObject {
    static let shared = StudioEngine()
    /// クイズ用(3Dスタジオと同時に使うため別の描画部品。初めて使うときに作る)
    static let quiz = StudioEngine()
    /// 学ぶ(ガイド学習・付着マップ・層めくり)用。クイズを開いても学習中の表示を残すため別の描画部品
    static let learn = StudioEngine()

    let webView: WKWebView
    @Published private(set) var isReady = false
    @Published private(set) var isLoading = false
    @Published private(set) var progress: Double?
    @Published private(set) var selection: StudioSelection?
    @Published private(set) var tapped: StudioTap?
    @Published private(set) var tappedBone: StudioBoneTap?
    @Published private(set) var lastLoadMilliseconds: Int?
    /// 表示中の筋の部品数(筋が表示されているかの確認・テスト用)
    @Published private(set) var visibleMuscleParts: Int = 0
    @Published private(set) var errorMessage: String?
    @Published private(set) var highlightCount: Int?
    /// 全身: 画面の中央にある構造(種類ごとに近い順。最大20件)
    @Published private(set) var centerLists: [BodyKind: [CenterStructure]] = [:]
    /// いま描画を表示している画面(3Dスタジオは1つの描画部品を使い回す)
    @Published private(set) var activeHost: UUID?

    /// 筋・神経の画面で色を分けたときの、色と名前の対応
    @Published private(set) var legend: [StudioLegendItem] = []
    private var pending: [String] = []
    private var currentMode: StudioMode?

    /// 描画の処理(WebContent プロセス)が落ちたときに、同じ表示へ戻すための最後の命令(種類ごとに1つ)。
    /// 3D はメモリを多く使うため、OS が描画の処理を止めることがある。止まったら読み直して、これを順に送り直す
    private enum Replay: Int, CaseIterable { case theme, motion, side, layers, insets, margins, labels, mode, detail, focus }
    private var replay: [Replay: String] = [:]
    /// 続けて落ちたときに読み直しを繰り返さないための回数(正常に読み込めたら 0 に戻す)
    private var recoveries = 0

    override init() {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(AtlasURLSchemeHandler(), forURLScheme: "atlas")
        let controller = WKUserContentController()
        // 公開基準: リリース版では未確認(draft)の神経の3Dを出さない(ReviewGate と同じ規則を Web 側に伝える)
        let hideDraft = !ReviewGate.isPublishable("draft")
        controller.addUserScript(WKUserScript(source: "window.STUDIO_HIDE_DRAFT = \(hideDraft);", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController = controller
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        controller.add(WeakMessageHandler(self), name: "studio")
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.load(URLRequest(url: URL(string: "atlas://localhost/studio.html")!))
    }

    /// 起動直後に呼び、裏でデータを読み込んでおく
    func prepare() { _ = webView }

    /// 画面が表示されたときに呼ぶ。描画部品をその画面へ移し、表示対象を戻す
    func activate(host: UUID, mode: StudioMode, force: Bool = false) {
        activeHost = host
        setMode(mode, force: force)
    }

    /// 表示対象を変えずに、描画部品をこの画面へ移す(学ぶの画面は showScene / showBoneMap で表示対象を渡す)
    func attach(host: UUID) { activeHost = host }

    // MARK: - 命令(ネイティブ → Web)
    func setMode(_ mode: StudioMode, force: Bool = false) {
        guard force || mode != currentMode else { return }
        currentMode = mode
        selection = nil
        tapped = nil
        highlightCount = nil
        legend = []
        call("studio.setMode(\(js(mode.jsMode)), \(js(mode.targetID)))", keep: .mode)
    }

    func setSide(_ side: StudioSide) { call("studio.setSide(\(js(side.rawValue)))", keep: .side) }
    func setView(_ preset: String) { call("studio.setView(\(js(preset)))") }
    /// 読み込んだときの全体が収まる正面の視点に戻す
    func resetView() { call("studio.resetView()") }
    /// 筋・神経の画面: 名前の札を出すか
    func setLabels(_ on: Bool) { call("studio.setLabels(\(on))", keep: .labels) }
    /// 全身: 層の表示・濃さと、名前の札の設定
    func setDisplay(_ settings: BodyDisplaySettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        call("studio.setDisplay(\(String(decoding: data, as: UTF8.self)))", keep: .layers)
    }
    /// 全身: 左右のメニューで隠れる幅(pt)。名前の札を重ねないようにする
    func setMargins(left: Int, right: Int) { call("studio.setMargins(\(left), \(right))", keep: .margins) }
    /// 全身: 視点を回す(度)
    func orbit(azimuth: Int, polar: Int) { call("studio.orbit(\(azimuth), \(polar))") }
    /// 全身: 視点までの距離を factor 倍にする
    func zoom(_ factor: Double) { call("studio.zoom(\(factor))") }
    /// 全身: 中央の一覧で選んだ構造を強調する(もう一度選ぶと寄る)
    func pick(_ key: String) { call("studio.pick(\(js(key)))") }
    func setTheme(dark: Bool, scale: Double, highContrast: Bool = false) {
        call("studio.setTheme({dark:\(dark),scale:\(scale),highContrast:\(highContrast)})", keep: .theme)
    }
    func setReduceMotion(_ on: Bool) { call("studio.setReduceMotion(\(on))", keep: .motion) }
    func highlight(category: String?) { call("studio.highlightCategory(\(js(category)))") }
    func clearSelection() { call("studio.clearSelection()") }
    /// 学ぶ: 場面を出す(同じ key なら読み直さない)
    func showScene(_ scene: StudioScene) {
        if currentMode != .scene(scene.key) { selection = nil; tappedBone = nil }
        currentMode = .scene(scene.key)
        guard let data = try? JSONEncoder().encode(scene) else { return }
        call("studio.showScene(\(String(decoding: data, as: UTF8.self)))", keep: .mode)
    }
    /// 付着マップ: 部位の骨を出す
    func showBoneMap(key: String, bones: [String], view: String) {
        guard currentMode != .boneMap(key) else { return }
        currentMode = .boneMap(key); selection = nil; tappedBone = nil
        let spec: [String: Any] = ["key": key, "bones": bones, "view": view]
        guard let data = try? JSONSerialization.data(withJSONObject: spec) else { return }
        call("studio.showBoneMap(\(String(decoding: data, as: UTF8.self)))", keep: .mode)
    }
    /// 付着マップ: 骨を強調し、その骨から起こる筋(橙)・停止する筋(青緑)を出す
    func showBoneAttachments(bone: String, muscles: [(id: String, role: String)]) {
        let items = muscles.map { ["id": $0.id, "role": $0.role] }
        guard let data = try? JSONSerialization.data(withJSONObject: items) else { return }
        call("studio.showBoneAttachments(\(js(bone)), \(String(decoding: data, as: UTF8.self)))", keep: .detail)
    }
    /// 一覧で選んだ筋を青くして名前を出す。zoom: その筋に寄る
    func focusMuscle(_ id: String, zoom: Bool = false) { call("studio.focusMuscle(\(js(id)), \(zoom))", keep: .focus) }
    /// 筋の強調を消して、全体が収まる視点に戻す
    func clearFocus() { call("studio.clearFocus()", keep: .focus) }
    /// 神経マップ: 神経の走行(筋の手前に金色)と、主に支配する筋(赤)・一部を支配する筋(薄い赤)を出す
    func showNerveMap(nerveID: String, main: [String], partial: [String]) {
        let key = "nervemap:" + nerveID
        guard currentMode != .nerveMap(key) else { return }
        currentMode = .nerveMap(key); selection = nil
        let spec: [String: Any] = ["key": key, "nerve": nerveID, "main": main, "partial": partial]
        guard let data = try? JSONSerialization.data(withJSONObject: spec) else { return }
        call("studio.showNerveMap(\(String(decoding: data, as: UTF8.self)))", keep: .mode)
    }

    /// 答え合わせ: 正解の筋を緑、選んだ筋(誤答のとき)を橙にして名前を出す
    func reveal(correctID: String, chosenID: String?) { call("studio.reveal(\(js(correctID)), \(js(chosenID)))", keep: .detail) }
    /// 見出し・情報パネルで隠れる高さ(pt)。3Dの中心を見えている範囲に合わせる
    func setInsets(top: Double, bottom: Double) { call("studio.setInsets({top:\(Int(top)),bottom:\(Int(bottom))})", keep: .insets) }

    /// keep: 描画の処理が落ちたときに送り直す命令の種類。表示対象(mode)が変わったら、その上の操作(detail・focus)は捨てる
    private func call(_ script: String, keep: Replay? = nil) {
        if let keep {
            replay[keep] = script
            if keep == .mode { replay[.detail] = nil; replay[.focus] = nil }
            if keep == .detail { replay[.focus] = nil }
        }
        if isReady { webView.evaluateJavaScript(script, completionHandler: nil) } else { pending.append(script) }
    }

    /// 利用者が「もう一度読み込む」を押したとき(続けて落ちて諦めた後)
    func retryAfterCrash() {
        errorMessage = nil
        recoveries = 0
        recoverFromCrash()
    }

    /// 描画の処理が落ちたとき: ページを読み直し、最後の表示を送り直す。続けて3回落ちたら諦めて、エラーを出す
    fileprivate func recoverFromCrash() {
        isReady = false
        isLoading = true
        progress = nil
        guard recoveries < 3 else {
            isLoading = false
            errorMessage = "3Dの表示が続けて止まりました。画面を開き直してください"
            return
        }
        recoveries += 1
        print("[Studio] 描画の処理が止まったため読み直します(\(recoveries)回目)")
        pending = Replay.allCases.compactMap { replay[$0] }
        webView.load(URLRequest(url: URL(string: "atlas://localhost/studio.html")!))
    }

    private func js(_ value: String?) -> String {
        guard let value else { return "null" }
        let data = (try? JSONSerialization.data(withJSONObject: [value])) ?? Data("[\"\"]".utf8)
        return String(String(decoding: data, as: UTF8.self).dropFirst().dropLast())
    }

    // MARK: - 通知(Web → ネイティブ)
    fileprivate func receive(_ body: [String: Any]) {
        guard let type = body["type"] as? String else { return }
        switch type {
        case "ready":
            isReady = true
            let queued = pending; pending.removeAll()
            queued.forEach { webView.evaluateJavaScript($0, completionHandler: nil) }
        case "loading":
            isLoading = true; progress = nil; errorMessage = nil
        case "progress":
            progress = body["value"] as? Double
        case "loaded":
            isLoading = false; progress = nil
            lastLoadMilliseconds = body["ms"] as? Int
            recoveries = 0
            visibleMuscleParts = body["visibleMuscles"] as? Int ?? 0
            print("[Studio] loaded \(body["mode"] ?? "") \(body["id"] ?? "") in \(lastLoadMilliseconds ?? -1) ms")
        case "selected":
            guard let key = body["key"] as? String else { selection = nil; return }
            selection = StudioSelection(key: key, kind: body["kind"] as? String ?? "", name: body["name"] as? String ?? key,
                                        muscleID: body["muscleId"] as? String, nerveID: body["nerveId"] as? String)
            UISelectionFeedbackGenerator().selectionChanged()
        case "boneTapped":
            guard let bone = body["bone"] as? String else { return }
            tappedBone = StudioBoneTap(bone: bone, name: body["name"] as? String ?? bone)
            UISelectionFeedbackGenerator().selectionChanged()
        case "tapped":
            guard let id = body["muscleId"] as? String else { tapped = nil; return }
            tapped = StudioTap(muscleID: id, muscleIDs: body["muscleIds"] as? [String] ?? [id], name: body["name"] as? String ?? "")
            UISelectionFeedbackGenerator().selectionChanged()
        case "legend":
            legend = (body["items"] as? [[String: String]] ?? []).enumerated().compactMap { i, item in
                guard let name = item["name"], let hex = item["color"], let rgb = Int(hex.dropFirst(), radix: 16) else { return nil }
                return StudioLegendItem(id: i, name: name, rgb: rgb)
            }
        case "center":
            let lists = body["lists"] as? [String: [[String: String]]] ?? [:]
            centerLists = Dictionary(uniqueKeysWithValues: BodyKind.allCases.map { kind in
                (kind, (lists[kind.rawValue] ?? []).compactMap { item in
                    guard let key = item["key"], let name = item["name"] else { return nil }
                    return CenterStructure(key: key, name: name)
                })
            })
        case "highlighted":
            highlightCount = body["count"] as? Int
        case "error":
            isLoading = false
            errorMessage = body["message"] as? String
            print("[Studio] \(errorMessage ?? "")")
        default:
            break
        }
    }
}

extension StudioEngine: WKNavigationDelegate {
    /// 描画の処理(WebContent プロセス)が落ちた(メモリ不足・WebKit 内部の不具合)。何もしないと3Dが白いままになる
    nonisolated func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        Task { @MainActor in self.recoverFromCrash() }
    }
}

/// WKUserContentController が強参照するため、弱参照で中継する
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var engine: StudioEngine?
    init(_ engine: StudioEngine) { self.engine = engine }

    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        Task { @MainActor in self.engine?.receive(body) }
    }
}

/// 共有の WKWebView を画面に載せる。表示中の3Dスタジオは常に1つだけ
struct StudioWebView: UIViewRepresentable {
    @ObservedObject var engine: StudioEngine
    let host: UUID

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .clear
        attach(to: container)
        return container
    }

    func updateUIView(_ container: UIView, context: Context) {
        if engine.activeHost == host, engine.webView.superview !== container { attach(to: container) }
    }

    private func attach(to container: UIView) {
        let web = engine.webView
        web.removeFromSuperview()
        web.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(web)
        NSLayoutConstraint.activate([
            web.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            web.topAnchor.constraint(equalTo: container.topAnchor),
            web.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
    }
}
