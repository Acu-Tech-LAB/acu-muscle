//
//  StudioView.swift
//  Kishi-Teishi
//
//  3Dスタジオ(UI/UX再設計計画 4章)。すべての3D表示はこの画面で行う。
//  ・全画面で開き(fullScreenCover)、下スワイプや画面端のスワイプでは閉じない。閉じるのは「×」だけ
//  ・3Dの上にはネイティブの浮きボタン(44pt)だけを置き、説明は下から引き出す情報パネルに出す
//  ・iPad・横向きでは、3Dを左、情報を右に並べる
//

import SwiftUI

enum PanelDetent: CaseIterable {
    case small, medium, large

    func height(in total: CGFloat) -> CGFloat {
        switch self {
        case .small: return 132
        case .medium: return total * 0.44
        case .large: return total * 0.86
        }
    }
}

struct StudioView: View {
    /// 「続きから」に使う、最後に見た対象(muscle:<id> / nerve:<id>)
    static let lastTargetKey = "studio.lastTarget"
    @AppStorage(StudioView.lastTargetKey) private var lastTarget = ""

    @State var mode: StudioMode
    /// タブに埋め込むとき(閉じるボタンを出さない)
    var embedded = false
    /// Free preview constrains the muscle picker to upper-arm muscles.
    var freeUpperArmPreview = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.colorSchemeContrast) private var contrast
    @StateObject private var engine = StudioEngine.shared
    @ObservedObject private var store = MuscleStore.shared
    @ObservedObject private var nerveRepo = NerveRepository.shared

    @State private var side: StudioSide = .right
    @State private var host = UUID()
    @State private var detent: PanelDetent = .medium
    @State private var dragOffset: CGFloat = 0
    @State private var highlightedBone: String?
    @State private var showingPicker = false
    @State private var showingFullAtlas = false
    /// 筋・神経の画面の名前の札(次に開いたときも同じ設定)
    @AppStorage("studio.detailLabels") private var detailLabels = true
    @State private var display = BodyDisplaySettings()
    /// 狭い画面(iPhone)では、メニューは閉じた状態から始める
    @State private var showDisplayMenu = UIDevice.current.userInterfaceIdiom == .pad
    @State private var showCameraMenu = UIDevice.current.userInterfaceIdiom == .pad
    @State private var showCenterBar = UIDevice.current.userInterfaceIdiom == .pad

    var body: some View {
        GeometryReader { geo in
            let wide = hSize == .regular && geo.size.width > geo.size.height
            ZStack(alignment: .top) {
                Color(.systemBackground).ignoresSafeArea()
                if mode == .body {
                    canvas
                    bodyOverlay(safeBottom: embedded ? geo.safeAreaInsets.bottom : 0)
                } else if wide {
                    HStack(spacing: 0) {
                        canvas
                        Divider()
                        ScrollView { panelContent.padding(Metrics.padding).padding(.top, 60) }
                            .frame(width: min(420, geo.size.width * 0.38))
                            .onAppear { engine.setInsets(top: 64, bottom: 0) }
                            .background(Palette.paper)
                    }
                } else {
                    canvas
                    bottomPanel(total: geo.size.height, safeBottom: embedded ? geo.safeAreaInsets.bottom : 0)
                }
                header
                if engine.isLoading { loadingOverlay }
            }
        }
        .interactiveDismissDisabled()
        .onAppear(perform: configure)
        .onChange(of: mode) { _, new in
            highlightedBone = nil
            remember(new)
            engine.setMode(new)
            if case .body = new { side = .right }
        }
        .onChange(of: side) { _, s in engine.setSide(s) }
        .onChange(of: display) { _, d in engine.setDisplay(d) }
        .onChange(of: detailLabels) { _, on in engine.setLabels(on) }
        .onChange(of: colorScheme) { _, _ in applyTheme() }
        .onChange(of: typeSize) { _, _ in applyTheme() }
        .onChange(of: contrast) { _, _ in applyTheme() }
        .sheet(isPresented: $showingPicker) {
            MusclePickerSheet(onSelect: { mode = .muscle($0) }, upperArmOnly: freeUpperArmPreview)
        }
        .fullScreenCover(isPresented: $showingFullAtlas) { Atlas3DView() }
    }

    // MARK: - 3D
    private var canvas: some View {
        ZStack(alignment: .topTrailing) {
            StudioWebView(engine: engine, host: host)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            // 描画部品(WKWebView)には読み上げ情報が付かないため、透明な要素を重ねて名前と状態を伝える。
            // タッチは下の3Dにそのまま届く(allowsHitTesting(false))
            Color.clear
                .allowsHitTesting(false)
                .accessibilityElement()
                .accessibilityIdentifier("studio.canvas")
                .accessibilityLabel("\(mode.title)の3D表示")
                .accessibilityValue(engine.isLoading ? "読み込み中" : "表示中の筋 \(engine.visibleMuscleParts)")
                .accessibilityHint("3Dは読み上げに対応していません。情報パネルの説明をご利用ください")
            if mode != .body {
                viewButtons
                    .padding(.top, 72)
                    .padding(.trailing, 12)
            }
        }
    }

    // MARK: - 全身(左: 表示 / 右: 視点 / 下: 中央の組織)
    private func bodyOverlay(safeBottom: CGFloat) -> some View {
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 0) {
                if compact {
                    FloatingIconButton(systemImage: "sidebar.left", label: "表示メニューを開く") { showDisplayMenu = true }
                } else {
                    BodyDisplayMenu(settings: $display, isOpen: $showDisplayMenu) { showingFullAtlas = true }
                }
                Spacer(minLength: 8)
                BodyCameraMenu(engine: engine, isOpen: $showCameraMenu)
            }
            .frame(maxHeight: .infinity, alignment: .top)
            // 選択の欄は一覧の上に浮かせる(3Dの中心は動かさない。動くと選ぶたびに順位が入れ替わる)
            if let sel = engine.selection { bodySelectionBar(sel) }
            VStack(alignment: .leading, spacing: 6) {
                if let error = engine.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(Palette.caution)
                }
                BodyCenterBar(lists: engine.centerLists, selectedKey: engine.selection?.key, isOpen: $showCenterBar) { engine.pick($0) }
                MedicalFootnote(text: MedicalNotice.unreviewed3D)
            }
            .frame(maxWidth: 900)
            // 3Dの中心を、下の欄に隠れない範囲の中央へずらす
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { engine.setInsets(top: 64, bottom: $0 + safeBottom + 8) }
        }
        .padding(.horizontal, 12)
        .padding(.top, 64)
        .padding(.bottom, 8)
        .onAppear(perform: applyMargins)
        .onChange(of: showDisplayMenu) { _, _ in applyMargins() }
        .onChange(of: showCameraMenu) { _, _ in applyMargins() }
        // 狭い画面: 表示メニューは下半分のシート。後ろの体を見ながら切り替えられる
        .sheet(isPresented: Binding(get: { compact && showDisplayMenu }, set: { showDisplayMenu = $0 })) {
            NavigationStack {
                BodyDisplayMenu(settings: $display, isOpen: $showDisplayMenu) {
                    showDisplayMenu = false
                    showingFullAtlas = true
                }
                .sheetBody
                .navigationTitle("表示メニュー")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("閉じる") { showDisplayMenu = false } } }
            }
            .presentationDetents([.fraction(0.45), .large])
            .presentationBackgroundInteraction(.enabled(upThrough: .fraction(0.45)))
        }
    }

    private var compact: Bool { hSize == .compact }

    private func applyMargins() { engine.setMargins(left: showDisplayMenu && !compact ? 252 : 8, right: showCameraMenu ? 132 : 8) }

    private func bodySelectionBar(_ sel: StudioSelection) -> some View {
        // 横に収まらない幅や大きい文字では2段にする
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { selectionName(sel); selectionActions(sel) }
                .padding(.leading, 14).padding(.trailing, 4)
                .background(.regularMaterial, in: Capsule())
            VStack(spacing: 4) {
                selectionName(sel)
                HStack(spacing: 10) { selectionActions(sel) }
            }
            .padding(.horizontal, 14).padding(.top, 10)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Metrics.cardRadius))
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .contain)
    }

    private func selectionName(_ sel: StudioSelection) -> some View {
        HStack(spacing: 10) {
            Text(sel.kindTitle).font(.footnote.weight(.bold)).foregroundStyle(.white)
                .padding(.horizontal, 8).padding(.vertical, 3).background(Color.green.opacity(0.9), in: Capsule())
            Text(sel.name).font(.subheadline.bold()).lineLimit(1)
        }
    }

    @ViewBuilder
    private func selectionActions(_ sel: StudioSelection) -> some View {
            if let id = sel.muscleID, let m = store.muscles.first(where: { $0.id == id }) {
                Button("起始・停止を見る") { mode = .muscle(m) }.buttonStyle(.bordered).controlSize(.small)
            }
            if let id = sel.nerveID, let n = nerveRepo.nerve(id) {
                Button("走行と支配筋を見る") { mode = .nerve(n) }.buttonStyle(.bordered).controlSize(.small)
            }
            Button { engine.clearSelection() } label: { Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.secondary) }
                .frame(width: Metrics.minTap, height: Metrics.minTap)
                .accessibilityLabel("選択を解除")
    }

    private var header: some View {
        HStack(spacing: 10) {
            if !embedded {
                FloatingIconButton(systemImage: "xmark", label: "閉じる") { dismiss() }
                    .accessibilityIdentifier("studio.close")
            }
            Text(mode.title)
                .font(.headline)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(minHeight: Metrics.minTap)
                .background(.regularMaterial, in: Capsule())
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if showsLabelToggle {
                FloatingTextButton(title: "ラベル", isOn: detailLabels) { detailLabels.toggle() }
                    .accessibilityIdentifier("studio.detailLabels")
                    .accessibilityValue(detailLabels ? "オン" : "オフ")
            }
            if mode != .body {
                Menu {
                    Picker("左右", selection: $side) {
                        ForEach(StudioSide.allCases) { Text($0.title).tag($0) }
                    }
                } label: {
                    Text(side.title)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .frame(minWidth: Metrics.minTap, minHeight: Metrics.minTap)
                        .background(.regularMaterial, in: Capsule())
                }
                .accessibilityLabel("表示する側: \(side.title)")
            }
            if case .muscle = mode {
                FloatingIconButton(systemImage: "list.bullet", label: "筋を切り替える") { showingPicker = true }
            }
            if embedded {
                FloatingTextButton(title: freeUpperArmPreview ? "視点を戻す" : "初期化") {
                    if freeUpperArmPreview { engine.resetView() } else { resetAll() }
                }
                    .accessibilityIdentifier("studio.reset")
                    .accessibilityHint(freeUpperArmPreview ? "上腕モデルの視点を正面に戻します" : "表示と視点を最初の状態に戻します")
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private var showsLabelToggle: Bool {
        switch mode {
        case .muscle, .nerve: return true
        default: return false
        }
    }

    private var viewButtons: some View {
        VStack(spacing: 10) {
            FloatingTextButton(title: "前") { engine.setView("front") }
            FloatingTextButton(title: "後") { engine.setView("back") }
            FloatingTextButton(title: "側") { engine.setView("side") }
            FloatingIconButton(systemImage: "arrow.counterclockwise", label: "視点を戻す") { engine.resetView() }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("視点")
    }

    private var loadingOverlay: some View {
        VStack(spacing: 10) {
            if let p = engine.progress { ProgressView(value: p).frame(width: 160) } else { ProgressView() }
            Text("3Dを準備しています").font(.subheadline)
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Metrics.cardRadius))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }

    // MARK: - 情報パネル(下から引き出す)
    /// safeBottom: タブに埋め込んだとき、タブバーで隠れる高さ(3Dの中心をその分上げる)
    private func bottomPanel(total: CGFloat, safeBottom: CGFloat) -> some View {
        let height = max(110, detent.height(in: total) - dragOffset)
        return VStack(spacing: 0) {
            Spacer(minLength: 0)
                .onAppear { engine.setInsets(top: 64, bottom: detent.height(in: total) + safeBottom) }
                .onChange(of: detent) { _, d in engine.setInsets(top: 64, bottom: d.height(in: total) + safeBottom) }
            VStack(spacing: 0) {
                Capsule().fill(Color.secondary.opacity(0.5)).frame(width: 40, height: 5).padding(.top, 8).padding(.bottom, 6)
                ScrollView { panelContent.padding(.horizontal, Metrics.padding).padding(.bottom, embedded ? 96 : 24) }
                    .scrollDisabled(detent == .small)
            }
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .background(Color(.systemBackground).opacity(0.97), in: UnevenRoundedRectangle(topLeadingRadius: 20, topTrailingRadius: 20))
            .shadow(color: .black.opacity(0.15), radius: 12, y: -2)
            // パネル上部(つまみの周辺)だけでドラッグを受け付ける。3Dの回転とは干渉しない
            .overlay(alignment: .top) {
                Color.clear.frame(height: 36).contentShape(Rectangle())
                    .gesture(DragGesture()
                        .onChanged { dragOffset = $0.translation.height }
                        .onEnded { value in
                            let target = detent.height(in: total) - value.predictedEndTranslation.height
                            detent = PanelDetent.allCases.min { abs($0.height(in: total) - target) < abs($1.height(in: total) - target) } ?? .medium
                            withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { dragOffset = 0 }
                        })
                    .onTapGesture {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.3)) { detent = detent == .small ? .medium : (detent == .medium ? .large : .small) }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("情報パネル")
                    .accessibilityValue(["small": "小", "medium": "中", "large": "大"]["\(detent)"] ?? "")
                    .accessibilityHint("タップで大きさを切り替えます")
                    .accessibilityAddTraits(.isButton)
            }
        }
        .ignoresSafeArea(edges: embedded ? [] : .bottom)
    }

    @ViewBuilder
    private var panelContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let sel = engine.selection { selectionCard(sel) }
            if let error = engine.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(Palette.caution)
            }
            if !engine.legend.isEmpty {
                FlowLayout(spacing: 10) {
                    ForEach(engine.legend) { item in
                        HStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 3).fill(item.color).frame(width: 12, height: 12)
                            Text(item.name).font(.footnote.weight(.semibold))
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .accessibilityLabel("3Dの色分け")
            }
            switch mode {
            case .muscle(let m):
                titleBlock(m.cleanName, sub: "\(m.fourRegion)・\(m.primaryRegion)")
                MuscleInfoCard(muscle: m, onBoneTap: toggleBone,
                               onNerveTap: freeUpperArmPreview ? nil : { mode = .nerve($0) },
                               highlightedBone: highlightedBone)
                if let n = engine.highlightCount, let bone = highlightedBone {
                    Text(n > 0 ? "\(bone)を青く表示しています" : "\(bone)は、この3D表示には含まれていません")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            case .nerve(let n):
                nerveContent(n)
            case .body, .attach, .tap, .compare, .scene, .boneMap, .nerveMap:   // クイズ・学ぶ専用の表示。3Dスタジオでは使わない
                EmptyView()
            }
            VStack(alignment: .leading, spacing: 6) {
                MedicalFootnote(text: MedicalNotice.unreviewed3D)
                MedicalFootnote(text: "操作: 1本指で回転、2本指で移動、ピンチで拡大。タップで名前を表示し、同じ構造をもう一度タップすると寄ります。")
            }
        }
    }

    private func titleBlock(_ title: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title2.bold())
            Text(sub).font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private func selectionCard(_ sel: StudioSelection) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(sel.kindTitle).font(.footnote.weight(.bold)).foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(sel.kind == "nerve" ? Palette.nerve : (sel.kind == "muscle" ? Palette.muscle : Color.gray), in: Capsule())
                Text(sel.name).font(.headline)
                Spacer()
                Button { engine.clearSelection() } label: { Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.secondary) }
                    .frame(width: Metrics.minTap, height: Metrics.minTap)
                    .accessibilityLabel("選択を解除")
            }
            if let id = sel.muscleID, mode.targetID != id, let m = store.muscles.first(where: { $0.id == id }) {
                Button { mode = .muscle(m) } label: { Label("この筋の起始・停止を見る", systemImage: "arrow.right.circle.fill").font(.body.weight(.semibold)) }
                    .frame(minHeight: Metrics.minTap)
            }
            if let id = sel.nerveID, mode.targetID != id, let n = nerveRepo.nerve(id) {
                Button { mode = .nerve(n) } label: { Label("この神経の走行と支配筋を見る", systemImage: "arrow.right.circle.fill").font(.body.weight(.semibold)) }
                    .frame(minHeight: Metrics.minTap)
            }
        }
        .padding(14)
        .background(Palette.select.opacity(0.10), in: RoundedRectangle(cornerRadius: Metrics.cardRadius))
        .accessibilityElement(children: .contain)
    }

    private func nerveContent(_ n: Nerve) -> some View {
        let muscles = nerveRepo.muscles(of: n, in: store)
        let fields = nerveRepo.fields(of: n)
        return VStack(alignment: .leading, spacing: 14) {
            titleBlock(n.name_ja, sub: [n.name_en, n.segments].compactMap { $0 }.joined(separator: "・"))
            if !n.origin.isEmpty { LabeledContent("起始", value: n.origin).font(.body) }
            if !n.note.isEmpty { Text(n.note).font(.body) }
            HStack(spacing: 12) {
                legendDot(Palette.nerve, "神経"); if engine.legend.isEmpty { legendDot(Palette.muscle.opacity(0.6), "支配筋") }; legendDot(.gray, "他の神経")
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("支配する筋(タップで起始・停止へ)").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                if muscles.isEmpty { Text("直接支配する筋は登録されていません").font(.body).foregroundStyle(.secondary) }
                FlowLayout(spacing: 8) {
                    ForEach(muscles, id: \.entry) { item in
                        Button { mode = .muscle(item.muscle) } label: {
                            Text(item.muscle.cleanName + (item.entry.isPartial ? "(一部)" : ""))
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12).frame(minHeight: 36)
                                .background(Palette.muscle.opacity(0.15), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            let branches = nerveRepo.branches(of: n)
            if !branches.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("枝").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                    FlowLayout(spacing: 8) {
                        ForEach(branches) { b in
                            Button { mode = .nerve(b) } label: {
                                Text(b.name_ja).font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 12).frame(minHeight: 36)
                                    .background(Palette.nerve.opacity(0.22), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            if !fields.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("皮膚の感覚領域(別の情報)").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                    ForEach(fields) { f in Text("・\(f.region_ja)").font(.body) }
                    MedicalFootnote(text: MedicalNotice.nerveVsSensory)
                }
            }
        }
    }

    private func legendDot(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 4) { Circle().fill(color).frame(width: 10, height: 10); Text(text).font(.footnote) }
            .accessibilityElement(children: .combine)
    }

    // MARK: - 操作
    private func remember(_ m: StudioMode) {
        switch m {
        case .muscle(let x): lastTarget = "muscle:\(x.id)"
        case .nerve(let n): lastTarget = "nerve:\(n.id)"
        case .body, .attach, .tap, .compare, .scene, .boneMap, .nerveMap: break
        }
    }

    private func configure() {
        remember(mode)
        applyTheme()
        engine.setReduceMotion(reduceMotion)
        engine.setLabels(detailLabels)
        if case .body = mode { engine.setDisplay(display) }
        engine.activate(host: host, mode: mode)
        if mode != .body { engine.setSide(side) }
    }

    private func applyTheme() {
        let scale: Double = typeSize >= .accessibility1 ? 1.6 : (typeSize >= .xLarge ? 1.25 : 1.0)
        engine.setTheme(dark: colorScheme == .dark, scale: scale, highContrast: contrast == .increased)
    }

    /// 「初期化」: 全身・骨/筋/神経すべて表示・右側・選択と強調なし・正面の視点(タブを開いた最初の状態)
    private func resetAll() {
        if freeUpperArmPreview { engine.resetView(); return }
        display = BodyDisplaySettings()
        side = .right
        highlightedBone = nil
        engine.highlight(category: nil)
        engine.clearSelection()
        withAnimation(reduceMotion ? nil : .spring(response: 0.3)) { detent = .medium }
        engine.setDisplay(display)
        if mode != .body { mode = .body } else { engine.resetView() }
    }

    private func toggleBone(_ bone: String) {
        highlightedBone = highlightedBone == bone ? nil : bone
        engine.highlight(category: highlightedBone)
        if detent == .large { detent = .medium }
    }
}

/// 筋の切り替え(3Dスタジオ内)
struct MusclePickerSheet: View {
    let onSelect: (MuscleItem) -> Void
    var upperArmOnly = false
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = MuscleStore.shared
    @State private var searchText = ""
    @State private var region = "すべて"
    private let regions = ["すべて", "上肢", "頭頸部", "体幹", "下肢"]

    private var list: [MuscleItem] {
        store.muscles.filter { m in
            (!upperArmOnly || (m.fourRegion == "上肢" && m.primaryRegion.contains("上腕"))) &&
            (region == "すべて" || m.fourRegion == region) &&
            (searchText.isEmpty || m.name.contains(searchText) || m.origin.contains(searchText) || m.insertion.contains(searchText))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("部位", selection: $region) { ForEach(regions, id: \.self) { Text($0).tag($0) } }
                    .pickerStyle(.segmented)
                ForEach(list) { m in
                    Button {
                        onSelect(m); dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(m.cleanName).font(.body.weight(.semibold)).foregroundStyle(.primary)
                            Text("\(m.origin) → \(m.insertion)").font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("筋を切り替える")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "筋名・付着部で検索")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("閉じる") { dismiss() } } }
        }
    }
}
