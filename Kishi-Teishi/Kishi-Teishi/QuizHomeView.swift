//
//  QuizHomeView.swift
//  Kishi-Teishi
//
//  クイズタブ(UI/UX再設計計画 5-3)
//  ・出題モードは2列のグリッドで、1画面に収める
//  ・部位・問題数と「開始」ボタンは画面下に固定し、常に見える位置に置く
//  ・成績・習熟度は「記録」タブへ移した
//

import SwiftUI
import SwiftData

struct QuizHomeView: View {
    var isEmbeddedInTab: Bool = false
    var freePreview: Bool = false

    @ObservedObject private var store = MuscleStore.shared
    @Query private var progress: [MuscleProgress]
    @State private var showingNoReviewAlert = false
    @State private var selectedCategory: QuizCategory = .all
    @State private var selectedRegion: String = "全身"
    @State private var questionCount: Int = 10
    @State private var activeSession: QuizSession?
    @State private var showingPlans = false

    private let regions = ["全身", "上肢", "頭頸部", "体幹", "下肢"]
    private let countOptions = [5, 10, 20]
    private var availableCategories: [QuizCategory] { QuizCategory.allCases }
    private var dueCount: Int { ReviewScheduler.dueMuscleIDs(progress.map(\.snapshot)).count }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let error = store.loadError ?? LandmarkRepository.loadError {
                        DataLoadErrorView(message: error) { store.loadMuscles() }.frame(height: 220)
                    }
                    if freePreview {
                        Text("無料プレビュー · 上肢の3D起始・停止").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    AtlasHeading(title: "出題モード")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(availableCategories) { modeTile($0) }
                    }
                }
                .padding(Metrics.padding)
                .atlasColumn()
            }
            .background(Palette.paper)
            .navigationTitle("クイズ")
            .safeAreaInset(edge: .bottom) { startBar }
            .alert("復習する問題はまだありません", isPresented: $showingNoReviewAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("クイズに答えると、間違えた筋や時間が空いた筋がここに出てきます。")
            }
            .fullScreenCover(item: $activeSession) { s in
                QuizPlayView(category: s.category, region: s.region, questions: s.questions)
            }
            .sheet(isPresented: $showingPlans) {
                NavigationStack { PremiumOfferView() }
            }
        .onAppear {
            if freePreview { selectedCategory = .attachment3D; selectedRegion = "上肢" }
        }
        }
    }

    private func modeTile(_ cat: QuizCategory) -> some View {
        let selected = selectedCategory == cat
        let locked = freePreview && cat != .attachment3D
        return Button {
            if locked { showingPlans = true }
            else { selectedCategory = cat }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: cat.icon)
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(cat.gradient, in: RoundedRectangle(cornerRadius: 10))
                        .accessibilityHidden(true)
                    Spacer()
                    Image(systemName: locked ? "lock.fill" : (selected ? "checkmark.circle.fill" : "circle"))
                        .font(.title3)
                        .foregroundStyle(locked ? Color(.secondaryLabel) : (selected ? Palette.select : Color(.tertiaryLabel)))
                        .accessibilityHidden(true)
                }
                Text(cat.title).font(.headline).foregroundStyle(.primary)
                Text(cat == .review ? (dueCount > 0 ? "復習待ち \(dueCount) 筋" : "復習待ちはありません") : cat.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .atlasCard()
            .overlay(RoundedRectangle(cornerRadius: Metrics.cardRadius).stroke(selected ? Palette.select : .clear, lineWidth: 2))
            .overlay {
                if locked {
                    RoundedRectangle(cornerRadius: Metrics.cardRadius)
                        .fill(Color(.systemBackground).opacity(0.38))
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(locked ? "\(cat.title)、買い切り後に利用できます。買い切りを見る" : cat.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var startBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(regions, id: \.self) { r in
                        let locked = freePreview && r != "上肢"
                        Button {
                            if locked { showingPlans = true }
                            else { selectedRegion = r }
                        } label: {
                            HStack(spacing: 5) {
                                Text(r)
                                if locked { Image(systemName: "lock.fill").font(.caption2) }
                            }
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14).frame(minHeight: 36)
                                .background(selectedRegion == r ? Palette.select : Color(.tertiarySystemFill), in: Capsule())
                                .foregroundStyle(selectedRegion == r ? Color.white : (locked ? Color.secondary : Color.primary))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(locked ? "出題部位 \(r)、購入後に利用できます" : "出題部位 \(r)")
                        .accessibilityAddTraits(selectedRegion == r ? .isSelected : [])
                    }
                }
                .padding(.horizontal, Metrics.padding)
            }
            HStack(spacing: 10) {
                if freePreview {
                    Text("上肢・5問").font(.subheadline.weight(.semibold)).frame(maxWidth: 160)
                } else {
                    Picker("問題数", selection: $questionCount) {
                        ForEach(countOptions, id: \.self) { Text("\($0)問").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 160)
                }
                Button { startQuiz(category: selectedCategory) } label: {
                    Label(freePreview ? "クイズを開始" : "\(selectedCategory.title)を開始", systemImage: "play.fill")
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(selectedCategory.gradient, in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, Metrics.padding)
        }
        .padding(.vertical, 10)
        .background(.bar)
    }

    private func startQuiz(category: QuizCategory) {
        guard !freePreview || (category == .attachment3D && selectedRegion == "上肢") else {
            showingPlans = true
            return
        }
        var focus: [String] = []
        if category == .review {
            focus = ReviewScheduler.dueMuscleIDs(progress.map(\.snapshot), limit: questionCount)
            guard !focus.isEmpty else { showingNoReviewAlert = true; return }
        }
        let region = freePreview ? "上肢" : selectedRegion
        let count = freePreview ? 5 : questionCount
        let qs = QuizEngine.shared.generateQuiz(category: category, region: region, count: count, focusMuscleIDs: focus)
        guard !qs.isEmpty else { return }
        activeSession = QuizSession(category: category, region: region, questions: qs)
    }
}
