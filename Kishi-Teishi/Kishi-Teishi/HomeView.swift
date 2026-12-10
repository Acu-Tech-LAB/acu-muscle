//
//  HomeView.swift
//  Kishi-Teishi
//
//  「学ぶ」タブ(UI/UX再設計計画 5-1)。今日やることを上から順に置く。
//  ・今日の5問(復習待ちがあれば今日の復習) … 思い出す練習
//  ・3Dで学ぶ(ガイド学習・付着マップ・神経マップ・3D起始・停止・3D骨指標・層めくり)
//    … 見て覚える教材と、3Dで答えるクイズ。教材は各画面の最後にクイズで確かめる
//  ・続きから(最後に3Dで見た筋・神経)
//  ・習熟度の要約(タップで「記録」タブへ)
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Binding var selectedTab: AppTab
    @Environment(PurchaseManager.self) private var purchases
    @ObservedObject private var store = MuscleStore.shared
    @ObservedObject private var nerveRepo = NerveRepository.shared
    @Query private var progress: [MuscleProgress]
    @AppStorage(StudioView.lastTargetKey) private var lastTarget = ""
    @State private var dailySession: QuizSession?
    @State private var studio: StudioCoverItem?
    @State private var showPlans = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var hSize
    @ScaledMetric(relativeTo: .largeTitle) private var titleBase: CGFloat = 38
    private var titleSize: CGFloat { regular ? titleBase * 1.55 : titleBase }

    private var snapshots: [ProgressSnapshot] { progress.map(\.snapshot) }
    private var dueIDs: [String] { ReviewScheduler.dueMuscleIDs(snapshots) }
    private var masteredCount: Int { snapshots.filter { MasteryCalculator.level(for: $0) >= 4 }.count }
    private var studiedCount: Int { snapshots.filter { $0.answeredCount > 0 }.count }
    private var freeUpperArmMuscles: [MuscleItem] {
        ["muscle_0051", "muscle_0052", "muscle_0050", "muscle_0053", "muscle_0054"]
            .compactMap { id in store.muscles.first { $0.id == id } }
    }

    /// 最後に見た3Dの対象
    private var continueMode: StudioMode? {
        let parts = lastTarget.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        if parts[0] == "muscle", let m = store.muscles.first(where: { $0.id == parts[1] }) { return .muscle(m) }
        if parts[0] == "nerve", let n = nerveRepo.nerve(parts[1]) { return .nerve(n) }
        return nil
    }

    private var regular: Bool { hSize == .regular }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                // 横向きは2列にして、中央の体の図を挟む(文字をとても大きくする設定では1列のまま)
                let wide = geo.size.width > geo.size.height && geo.size.width >= 700 && !typeSize.isAccessibilitySize
                ScrollView {
                    Group {
                        if wide { wideLayout(width: geo.size.width, height: geo.size.height) } else { tallLayout }
                    }
                    .environment(\.colorScheme, .dark)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background { HomeBackdrop(regular: regular).ignoresSafeArea() }
            .toolbar(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .tabBar)
            .sheet(isPresented: $showPlans) { NavigationStack { PremiumOfferView() } }
            .fullScreenCover(item: $dailySession) { s in
                QuizPlayView(category: s.category, region: s.region, questions: s.questions)
            }
            .fullScreenCover(item: $studio) { StudioView(mode: $0.mode, freeUpperArmPreview: !purchases.hasAccess) }
        }
    }

    /// 縦向き: 上から順に1列
    private var tallLayout: some View {
        VStack(alignment: .leading, spacing: 20) {
            header(wide: false)
            notices
            todaySection
                // 広い画面では左に寄せ、右の体の図を見せる
                .frame(maxWidth: regular ? 430 : .infinity)
            lockedPreview(learnSection(columns: typeSize.isAccessibilitySize ? 1 : (regular ? 3 : 2)), feature: "3D教材・ガイド学習")
                .padding(.top, regular ? 150 : 12)
            continueSection
        }
        .padding(regular ? 32 : Metrics.padding)
        .frame(maxWidth: 900, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    /// 横向き: 左に今日の学習、右に教材。高さが足りる画面ではスクロールなしで全部見える
    private func wideLayout(width: CGFloat, height: CGFloat) -> some View {
        let roomy = height >= 600
        return HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                header(wide: true)
                notices
                todaySection
                continueSection
            }
            .frame(width: min(380, width * 0.36))
            Spacer(minLength: 12)
            lockedPreview(learnSection(columns: 2), feature: "3D教材・ガイド学習")
                .frame(width: min(430, width * 0.40))
                .frame(minHeight: roomy ? height - 40 : nil, alignment: .bottom)
        }
        .padding(.horizontal, roomy ? 32 : Metrics.padding)
        .padding(.vertical, roomy ? 20 : 8)
    }

    @ViewBuilder private var notices: some View {
        if let error = store.loadError {
            DataLoadErrorView(message: error) { store.loadMuscles() }.frame(height: 220)
        }
        if !purchases.hasAccess {
            freePreviewCard
        }
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            lockedPreview(todayCard, feature: "今日の全身クイズと復習")
            lockedPreview(summaryCard, feature: "学習記録と習熟度")
        }
    }

    @ViewBuilder private var continueSection: some View {
        if let mode = continueMode {
            lockedPreview(continueCard(mode), feature: "前回の学習を続ける")
        }
    }

    private func header(wide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ACU-MUSCLE").font(.footnote.weight(.bold)).foregroundStyle(HomeStyle.accent).tracking(3)
            Text("今日、\nどの筋を\n制する？")
                .font(.system(size: wide ? min(titleSize, regular ? titleBase * 1.35 : 30) : titleSize, weight: .heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.8), radius: 12, y: 3)
                .accessibilityLabel("今日の学習")
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.top, regular ? (wide ? 8 : 48) : (wide ? 0 : 8))
        .padding(.bottom, regular ? (wide ? 4 : 12) : 4)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private func lockedPreview<Content: View>(_ content: Content, feature: String) -> some View {
        content
            .accessibilityHidden(!purchases.hasAccess)
            .overlay {
                if !purchases.hasAccess {
                    Button { showPlans = true } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "lock.fill").font(.title2)
                            Text("購入後に利用できます").font(.headline)
                            Text(feature).font(.subheadline)
                            Text("タップして買い切りを見る").font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.ultraThinMaterial)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(feature)。買い切り後に利用できます。買い切りを見る")
                }
            }
    }

    private var freePreviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("上腕の筋肉を3Dで体験", systemImage: "cube.transparent")
                .font(.headline).foregroundStyle(Palette.brand)
            Text("上腕の5筋モデルと、上肢の3D起始・停止クイズを無料で使えます。")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(freeUpperArmMuscles) { muscle in
                Button { studio = StudioCoverItem(mode: .muscle(muscle)) } label: {
                    HStack {
                        Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(Palette.muscle)
                        Text(muscle.cleanName).foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Button { selectedTab = .quiz } label: {
                Label("上肢の3D起始・停止クイズ", systemImage: QuizCategory.attachment3D.icon)
                    .frame(maxWidth: .infinity, minHeight: 46)
            }
            .buttonStyle(.bordered)
            NavigationLink { PremiumOfferView() } label: {
                Label("買い切りを見る", systemImage: "lock.open")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: Metrics.cardRadius)
    }

    private var todayCard: some View {
        Button(action: startDailyFive) {
            VStack(alignment: .leading, spacing: 12) {
                Text(dueIDs.isEmpty ? "今日の5問 ・ 3〜5分" : "今日の復習 5問")
                    .font(.footnote.weight(.bold)).tracking(1.5).foregroundStyle(HomeStyle.accentSoft)
                Text(dueIDs.isEmpty ? "起始・停止・神経・作用" : "復習の時期が来た筋が \(dueIDs.count) 筋")
                    .font(.title2.bold()).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Label("はじめる", systemImage: "play.fill")
                    .font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(LinearGradient(colors: [HomeStyle.buttonTop, HomeStyle.buttonBottom], startPoint: .leading, endPoint: .trailing),
                                in: RoundedRectangle(cornerRadius: 16))
                    .shadow(color: HomeStyle.buttonTop.opacity(0.45), radius: 16, y: 6)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(radius: 26)
        }
        .buttonStyle(.plain)
        .accessibilityHint("5問の学習を始めます")
    }

    // MARK: - 3Dで学ぶ
    /// 見て覚えるための3D教材。リリース版では、監修前(draft)の教材は出さない(空なら項目ごと出さない)
    @ViewBuilder
    private func learnSection(columns: Int) -> some View {
        let movements = LearnContent.movements
        let lessons = LearnContent.lessons, layers = LearnContent.layerRegions, map = LearnContent.boneMap
        let nerveMaps = NerveMapEntry.all()
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("3Dで学ぶ").font(.title3.bold()).foregroundStyle(.white)
                Text("見て覚えて、最後にクイズで確かめます").font(.subheadline).foregroundStyle(.secondary)
            }
            .shadow(color: .black, radius: 6)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: columns), spacing: 12) {
                if !lessons.isEmpty {
                    NavigationLink { GuidedLessonListView(lessons: lessons) } label: {
                        learnCard(icon: "play.rectangle.on.rectangle", tint: Palette.select, title: "ガイド学習",
                                  text: movements.isEmpty ? "部位ごとに3分のレッスン" : "部位ごと・動作ごとに学ぶ",
                                  meta: movements.isEmpty ? "\(lessons.count)レッスン" : "\(lessons.count)レッスン・\(movements.count)動作")
                    }
                    .buttonStyle(.plain)
                }
                if let map {
                    NavigationLink { AttachmentMapView(data: map) } label: {
                        learnCard(icon: "point.3.filled.connected.trianglepath.dotted", tint: Palette.origin, title: "付着マップ",
                                  text: "骨から起こる筋・停止する筋", meta: "\(map.bones.count)骨")
                    }
                    .buttonStyle(.plain)
                }
                if !nerveMaps.isEmpty {
                    NavigationLink { NerveMapListView(entries: nerveMaps) } label: {
                        learnCard(icon: "point.3.connected.trianglepath.dotted", tint: Palette.nerve, title: "神経マップ",
                                  text: "神経の走行と支配筋", meta: "\(nerveMaps.count)神経")
                    }
                    .buttonStyle(.plain)
                }
                // 3Dで答えるクイズ(クイズタブと同じ出題。ここからは全身・10問で始める)
                quizCard(.attachment3D, text: "点線の走行から筋を当てる")
                quizCard(.landmark3D, text: "骨指標をタップで答える")
                if !layers.isEmpty {
                    NavigationLink { LayerPeelListView(regions: layers) } label: {
                        learnCard(icon: "square.3.layers.3d", tint: Palette.insertion, title: "層めくり",
                                  text: "表層から深層へ1層ずつ", meta: "\(layers.count)部位")
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func quizCard(_ category: QuizCategory, text: String) -> some View {
        Button { startQuiz(category) } label: {
            learnCard(icon: category.icon, tint: category.themeColor, title: category.title, text: text, meta: "10問")
        }
        .buttonStyle(.plain)
        .accessibilityHint("クイズを始めます")
    }

    private func startQuiz(_ category: QuizCategory) {
        let qs = QuizEngine.shared.generateQuiz(category: category, region: "全身", count: 10)
        guard !qs.isEmpty else { return }
        dailySession = QuizSession(category: category, region: "全身", questions: qs)
    }

    private func learnCard(icon: String, tint: Color, title: String, text: String, meta: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon).font(.title3).foregroundStyle(tint)
                    .shadow(color: tint.opacity(0.8), radius: 8)
                    .accessibilityHidden(true)
                Spacer()
                Text(meta).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(title).font(.headline).foregroundStyle(.white)
            Text(text).font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Metrics.padding)
        .frame(maxWidth: .infinity, minHeight: 128, alignment: .leading)
        .glassCard(radius: 22)
        .accessibilityElement(children: .combine)
    }

    private func continueCard(_ mode: StudioMode) -> some View {
        Button { studio = StudioCoverItem(mode: mode) } label: {
            HStack(spacing: 14) {
                Image(systemName: "cube.transparent")
                    .font(.title2)
                    .frame(width: 52, height: 52)
                    .background(Palette.brand.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(Palette.brand)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("続きから").font(.subheadline).foregroundStyle(.secondary)
                    Text(mode.title).font(.title3.bold()).foregroundStyle(.primary)
                    Text({ if case .nerve = mode { return "神経の走行を3Dで" } else { return "起始・停止を3Dで" } }())
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary).accessibilityHidden(true)
            }
            .padding(Metrics.padding)
            .glassCard(radius: Metrics.cardRadius)
        }
        .buttonStyle(.plain)
    }

    private var summaryCard: some View {
        Button { selectedTab = .record } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("これまでの学習").font(.headline).foregroundStyle(.primary)
                    Spacer()
                    Text("記録を見る").font(.subheadline).foregroundStyle(HomeStyle.accentSoft)
                }
                HStack(spacing: 10) {
                    stat("\(dueIDs.count)", "復習待ち")
                    stat("\(masteredCount)", "習得(Lv.4以上)")
                    stat("\(studiedCount)", "学習した筋")
                }
            }
            .padding(Metrics.padding)
            .glassCard(radius: Metrics.cardRadius)
        }
        .buttonStyle(.plain)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title2.bold().monospacedDigit()).foregroundStyle(.primary)
            Text(label).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    /// 復習待ちがあればそれを優先し、なければ総合模試を5問出す
    private func startDailyFive() {
        let due = Array(dueIDs.prefix(5))
        let qs = due.isEmpty
            ? QuizEngine.shared.generateQuiz(category: .all, count: 5)
            : QuizEngine.shared.generateQuiz(category: .review, count: 5, focusMuscleIDs: due)
        guard !qs.isEmpty else { return }
        dailySession = QuizSession(category: due.isEmpty ? .all : .review, region: "全身", questions: qs)
    }
}
