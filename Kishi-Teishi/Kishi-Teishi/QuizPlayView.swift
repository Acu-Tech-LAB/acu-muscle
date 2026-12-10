//
//  QuizPlayView.swift
//  Kishi-Teishi
//
//  クイズ解答画面
//  - 4択クイズ & 3D骨指標タップクイズ
//  - 即時解説 & 骨付き3Dモデル直接確認シート連動
//

import SwiftUI
import Combine
import SwiftData

struct QuizPlayView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let category: QuizCategory
    let region: String
    let initialQuestions: [QuizQuestion]

    @State private var questions: [QuizQuestion]
    @State private var currentIndex: Int = 0
    @State private var selectedOptionIndex: Int? = nil
    @State private var selectedLandmarkID: String? = nil
    /// 3D筋タップで選んだ筋
    @State private var tapChoice: StudioTap? = nil
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var isAnswered: Bool = false
    @State private var isCorrect: Bool = false
    @State private var records: [UserAnswerRecord] = []

    @State private var startTime: Date = Date()
    @State private var questionStartTime: Date = Date()
    @State private var elapsedTime: TimeInterval = 0
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    @State private var showing3DMuscleSheet: Bool = false
    @State private var muscleFor3DSheet: MuscleItem? = nil

    @State private var showingResult: Bool = false

    init(category: QuizCategory, region: String, questions: [QuizQuestion]) {
        self.category = category
        self.region = region
        self.initialQuestions = questions
        _questions = State(initialValue: questions)
    }

    private static let quiz3DAnchor = "quiz3D"
    /// 問題を表示できる高さ(解説パネルが出ると低くなる)
    @State private var scrollAreaHeight: CGFloat = 0
    /// クイズ画面全体の高さ(解説パネルの上限に使う)
    @State private var screenHeight: CGFloat = 800
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 答えた後の3Dの高さ。解説パネルの上に収まるよう縮め、正解(緑)と選んだ筋(橙)が隠れないようにする。答える前は既定の高さ
    private var answered3DHeight: CGFloat? {
        guard isAnswered, scrollAreaHeight > 0 else { return nil }
        return max(180, min(400, scrollAreaHeight - 12))
    }
    private static let questionAnchor = "question"

    var currentQuestion: QuizQuestion {
        guard currentIndex < questions.count else { return questions[0] }
        return questions[currentIndex]
    }

    var progress: Double {
        guard !questions.isEmpty else { return 0 }
        return Double(currentIndex + 1) / Double(questions.count)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper
                    .ignoresSafeArea()

                if questions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.orange)
                        Text("問題が見つかりませんでした")
                            .font(.headline)
                        Button("戻る") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    VStack(spacing: 0) {
                        // Top Progress & Timer Bar
                        topHeaderBar

                        // Question & Options Area
                        ScrollViewReader { scroller in
                        ScrollView {
                            VStack(spacing: 16) {
                                // Question Card
                                questionCard
                                    .id(Self.questionAnchor)

                                // Answer Options
                                if currentQuestion.is3DLandmark {
                                    landmark3DView
                                } else if currentQuestion.isMuscleTap3D, let m = currentQuestion.muscleItem {
                                    // 3D筋タップ: 名前の筋を3Dで探してタップする。VoiceOver のときは4択で答える
                                    MuscleTapQuiz3DView(muscle: m, choice: $tapChoice, revealed: isAnswered,
                                                        chosenID: isCorrect ? nil : (tapChoice?.muscleID ?? wrongChoiceMuscle?.id),
                                                        height: answered3DHeight)
                                        .id(Self.quiz3DAnchor)
                                    if voiceOverEnabled { optionsListView } else { tapAnswerControls }
                                } else {
                                    // 3D起始・停止: 骨と点線の3Dを見て、筋名を4択で答える。答えた後は筋のモデルを重ねる
                                    if currentQuestion.isAttachment3D, let m = currentQuestion.muscleItem {
                                        AttachmentQuiz3DView(muscle: m, revealed: isAnswered && QuizEngine.shared.hasExactMesh(m),
                                                             chosenID: comparableWrongChoice?.id, height: answered3DHeight)
                                            .id(Self.quiz3DAnchor)
                                    }
                                    optionsListView
                                }

                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 14)
                            .padding(.bottom, 90)
                        }
                        // 解説パネルを除いた、問題を表示できる高さ(答えた後の3Dの高さに使う)
                        .background(GeometryReader { geo in
                            Color.clear
                                .onAppear { scrollAreaHeight = geo.size.height }
                                .onChange(of: geo.size.height) { _, h in scrollAreaHeight = h }
                        })
                        // 答えた後は解説パネルで3Dが隠れるので、答え合わせの3Dが見える位置まで送る
                        .onChange(of: isAnswered) { _, answered in
                            guard answered, currentQuestion.isMuscleTap3D || currentQuestion.isAttachment3D else { return }
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) { scroller.scrollTo(Self.quiz3DAnchor, anchor: .top) }
                        }
                        // 次の問題は問題文から読めるよう、先頭に戻す
                        .onChange(of: currentIndex) { _, _ in scroller.scrollTo(Self.questionAnchor, anchor: .top) }
                        }

                        // Bottom Action Bar
                        bottomActionBar
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }

                ToolbarItem(placement: .principal) {
                    Text(category.title)
                        .font(.headline)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.caption)
                        Text(formatTime(elapsedTime))
                            .font(.caption.monospacedDigit().bold())
                    }
                    .foregroundStyle(.secondary)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { screenHeight = $0 }
            // 答えた瞬間だけ手応えを返す
            .sensoryFeedback(trigger: isAnswered) { _, answered in answered ? (isCorrect ? .success : .error) : nil }
            .onReceive(timer) { _ in
                if !showingResult {
                    elapsedTime = Date().timeIntervalSince(startTime)
                }
            }
            .onAppear {
                if questions.isEmpty && !initialQuestions.isEmpty {
                    questions = initialQuestions
                    startTime = Date()
                    questionStartTime = Date()
                }
            }
            .fullScreenCover(isPresented: $showing3DMuscleSheet) {
                if let muscle = muscleFor3DSheet {
                    Muscle3DView(muscle: muscle)
                }
            }
            .navigationDestination(isPresented: $showingResult) {
                QuizResultView(summary: QuizResultSummary(
                    category: category,
                    region: region,
                    totalQuestions: questions.count,
                    correctCount: records.filter { $0.isCorrect }.count,
                    timeSpent: elapsedTime,
                    records: records
                ), onRestart: {
                    restartQuiz()
                }, onRetryMistakes: { incorrectQuestions in
                    retryMistakes(questions: incorrectQuestions)
                })
            }
        }
    }

    // MARK: - Top Header Bar
    private var topHeaderBar: some View {
        VStack(spacing: 8) {
            HStack {
                Text("第 \(currentIndex + 1) 問 / \(questions.count) 問")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)

                Spacer()

                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Palette.correct)
                    Text("\(records.filter { $0.isCorrect }.count)")
                        .font(.caption.bold())

                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Palette.incorrect)
                    Text("\(records.filter { !$0.isCorrect }.count)")
                        .font(.caption.bold())
                }
            }
            .padding(.horizontal, 16)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("第\(currentIndex + 1)問、全\(questions.count)問。正解\(records.filter { $0.isCorrect }.count)、不正解\(records.filter { !$0.isCorrect }.count)")

            // Animated Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.quaternarySystemFill))
                        .frame(height: 6)

                    Capsule()
                        .fill(category.gradient)
                        .frame(width: geo.size.width * CGFloat(progress), height: 6)
                        .animation(.easeInOut(duration: 0.3), value: progress)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
        .background(Palette.surface)
    }

    // MARK: - Question Card
    private var questionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                // Category Tag
                Text(currentQuestion.category.title)
                    .font(.footnote.bold())
                    .foregroundStyle(category.themeColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(category.themeColor.opacity(0.12), in: Capsule())

                // Region Tag
                Text(currentQuestion.region)
                    .font(.footnote.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill), in: Capsule())

                Spacer()

                if let sub = currentQuestion.subtitle {
                    Text(sub)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Text(currentQuestion.prompt)
                .font(.system(.title3, weight: .bold))
                .foregroundStyle(.primary)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    // MARK: - 4 Options List
    private var optionsListView: some View {
        VStack(spacing: 10) {
            ForEach(0..<currentQuestion.options.count, id: \.self) { idx in
                optionButton(index: idx, text: currentQuestion.options[idx])
            }
        }
    }

    @ViewBuilder
    private func optionButton(index: Int, text: String) -> some View {
        let isCorrectChoice = index == currentQuestion.correctIndex
        let isSelected = selectedOptionIndex == index

        Button {
            guard !isAnswered else { return }
            selectOption(index: index)
        } label: {
            HStack(spacing: 12) {
                // Letter Badge (A, B, C, D)
                ZStack {
                    Circle()
                        .fill(badgeBackground(isCorrect: isCorrectChoice, isSelected: isSelected))
                        .frame(width: 32, height: 32)

                    if isAnswered && isCorrectChoice {
                        Image(systemName: "checkmark")
                            .font(.system(.subheadline, weight: .bold))
                            .foregroundStyle(.white)
                    } else if isAnswered && isSelected && !isCorrectChoice {
                        Image(systemName: "xmark")
                            .font(.system(.subheadline, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Text(optionLetter(for: index))
                            .font(.subheadline.bold())
                            .foregroundStyle(isSelected ? .white : .secondary)
                    }
                }

                Text(text)
                    .font(.body)
                    .fontWeight(isSelected || (isAnswered && isCorrectChoice) ? .semibold : .regular)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if isAnswered && isCorrectChoice {
                    Text("正解")
                        .font(.footnote.bold())
                        .foregroundStyle(Palette.correct)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Palette.correct.opacity(0.12), in: Capsule())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(cardBackground(isCorrect: isCorrectChoice, isSelected: isSelected), in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(borderStroke(isCorrect: isCorrectChoice, isSelected: isSelected), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .disabled(isAnswered)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("選択肢 \(optionLetter(for: index))、\(text)")
        .accessibilityValue(optionAccessibilityValue(isCorrectChoice: isCorrectChoice, isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func optionAccessibilityValue(isCorrectChoice: Bool, isSelected: Bool) -> String {
        guard isAnswered else { return isSelected ? "選択中" : "" }
        if isCorrectChoice { return isSelected ? "あなたの回答、正解" : "正解" }
        return isSelected ? "あなたの回答、不正解" : ""
    }

    // MARK: - 3D Landmark View Mode
    @ViewBuilder
    private var landmark3DView: some View {
        if let lq = currentQuestion.landmarkQuestion {
            VStack(spacing: 8) {
                ZStack {
                    AtlasQuizWebView(
                        question: lq,
                        selectedID: selectedLandmarkID,
                        quizState: isAnswered ? (isCorrect ? .correct : .incorrect) : .answering
                    ) { landmarkId in
                        guard !isAnswered else { return }
                        selectedLandmarkID = landmarkId
                        submitLandmarkAnswer(landmarkId: landmarkId)
                    }
                    .containerRelativeFrame(.vertical) { length, _ in min(440, length * 0.52) }
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(.separator), lineWidth: 0.5)
                    )

                    // 操作の説明は問題文の上にあるため、ピンを隠す帯は表示しない
                }

                // Alphabet Candidate Selection Buttons (A, B, C, D...)
                VStack(alignment: .leading, spacing: 6) {
                    Text("3Dピン または 記号をタップ")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    FlowLayout(spacing: 8) {
                            ForEach(Array(lq.landmarks.enumerated()), id: \.element.id) { index, lm in
                                let letter = String(UnicodeScalar(65 + index)!)
                                let isSelected = selectedLandmarkID == lm.id
                                let isCorrectChoice = lm.id == lq.correctID
                                Button {
                                    guard !isAnswered else { return }
                                    selectedLandmarkID = lm.id
                                    submitLandmarkAnswer(landmarkId: lm.id)
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(letter)
                                            .font(.headline.bold())
                                        if isAnswered && isCorrectChoice {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                        } else if isAnswered && isSelected && !isCorrectChoice {
                                            Image(systemName: "xmark")
                                                .font(.caption.bold())
                                        }
                                    }
                                    .frame(minWidth: 44, minHeight: 44)
                                    .padding(.horizontal, 14)
                                    .background(
                                        badgeBackground(isCorrect: isCorrectChoice, isSelected: isSelected),
                                        in: RoundedRectangle(cornerRadius: 12)
                                    )
                                    .foregroundStyle(isSelected || (isAnswered && isCorrectChoice) ? .white : .primary)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(borderStroke(isCorrect: isCorrectChoice, isSelected: isSelected), lineWidth: 1.5)
                                    )
                                }
                                .disabled(isAnswered)
                                // 3D画面は読み上げできないため、候補は名称つきで読み上げる
                                .accessibilityLabel("候補 \(letter)、\(lm.name)")
                                .accessibilityValue(optionAccessibilityValue(isCorrectChoice: isCorrectChoice, isSelected: isSelected))
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                            }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // MARK: - Explanation Card
    private var explanationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header Result
            HStack(spacing: 10) {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(isCorrect ? Palette.correct : Palette.incorrect)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isCorrect ? "正解！" : "不正解")
                        .font(.headline)
                        .foregroundStyle(isCorrect ? Palette.correct : Palette.incorrect)
                    Text(isCorrect ? "素晴らしい知識です！" : "正解は「\(currentQuestion.correctAnswer)」です")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Direct 3D Muscle Viewer Jump Button
                if let item = currentQuestion.muscleItem {
                    Button {
                        muscleFor3DSheet = item
                        showing3DMuscleSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "cube.transparent")
                                .font(.footnote.bold())
                            Text("3Dで確認")
                                .font(.footnote.bold())
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Palette.brand, in: Capsule())
                    }
                }
            }

            Divider()

            // 誤答の3D比較: 選んだ筋(橙)と正解の筋(緑)の位置を並べる
            if let chosenName = wrongChoiceName {
                Text("あなたが選んだのは「\(chosenName)」です。\(hasWrongChoice3D ? "3Dで正解(緑)と選んだ筋(橙)の位置を比べましょう。" : "")")
                    .font(.subheadline.bold())
                    .foregroundStyle(Palette.incorrect)
            }
            if !currentQuestion.isMuscleTap3D, !currentQuestion.isAttachment3D,
               let correct = currentQuestion.muscleItem, let chosen = comparableWrongChoice {
                MuscleCompare3DView(correct: correct, chosen: chosen)
            }
            // 取り違えた2つの筋の、起始・停止・神経・作用の違い
            if let correct = currentQuestion.muscleItem, let chosen = wrongChoiceItem, chosen.id != correct.id {
                MuscleDifferenceCard(correct: correct, chosen: chosen)
            }

            // Explanation Body
            Text(currentQuestion.explanation)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineSpacing(4)

            // 筋の情報(事典・3Dスタジオと同じ部品)
            if let m = currentQuestion.muscleItem {
                MuscleInfoCard(muscle: m)
                    .padding(12)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isCorrect ? Palette.correct.opacity(0.4) : Palette.incorrect.opacity(0.4), lineWidth: 1.5)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(isCorrect ? "結果: 正解" : "結果: 不正解。正解は\(currentQuestion.correctAnswer)")
    }

    private func infoRow(label: String, val: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.footnote.bold())
                .foregroundStyle(color)
                .frame(width: 28, alignment: .leading)
            Text(val)
                .font(.caption)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Bottom Action Bar
    private var bottomActionBar: some View {
        VStack(spacing: 0) {
            if isAnswered {
                // 解説は下からせり上がるパネルに出す(スクロールしなくても読める)
                ScrollView {
                    explanationCard.padding(.horizontal, 16).padding(.top, 12)
                }
                .frame(maxHeight: screenHeight * 0.42)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                Button {
                    goToNextQuestion()
                } label: {
                    HStack {
                        Text(currentIndex + 1 < questions.count ? "次の問題へ" : "結果を見る")
                            .font(.headline)
                        Image(systemName: currentIndex + 1 < questions.count ? "arrow.right" : "trophy.fill")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.blue, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
        }
        .background(Palette.surface)
    }

    // MARK: - 3D筋タップ
    private var tapAnswerControls: some View {
        VStack(spacing: 6) {
            if !isAnswered {
                Button {
                    submitTapAnswer(giveUp: false)
                } label: {
                    Label(tapChoice == nil ? "3Dで筋をタップして選んでください" : "選んだ筋で回答する", systemImage: "hand.tap.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(tapChoice == nil ? Color(.tertiarySystemFill) : Color.blue, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(tapChoice == nil ? Color.secondary : Color.white)
                }
                .buttonStyle(.plain)
                .disabled(tapChoice == nil)
                Button("わからない(正解を見る)") { submitTapAnswer(giveUp: true) }
                    .font(.subheadline)
                    .frame(minHeight: Metrics.minTap)
            }
        }
    }

    private func submitTapAnswer(giveUp: Bool) {
        guard !isAnswered, let target = currentQuestion.tapMuscleID else { return }
        if giveUp { tapChoice = nil }
        let correct = tapChoice?.muscleIDs.contains(target) ?? false
        isCorrect = correct
        isAnswered = true

        let spent = Date().timeIntervalSince(questionStartTime)
        QuizStatsManager.shared.record(isCorrect: correct)
        ProgressStore.record(in: modelContext, question: currentQuestion, isCorrect: correct, responseTime: spent)

        records.append(UserAnswerRecord(
            question: currentQuestion,
            selectedIndex: nil,
            selectedLandmarkID: nil,
            selectedMuscleName: correct ? nil : (tapChoice?.name ?? "わからない"),
            isCorrect: correct,
            timeSpent: spent
        ))

        UINotificationFeedbackGenerator().notificationOccurred(correct ? .success : .error)
    }

    // MARK: - 誤答の3D比較
    /// 4択で選んだ誤答の筋(選択肢が筋名の問題のときだけ。起始・神経などを選ぶ問題では nil)
    private var wrongChoiceMuscle: MuscleItem? {
        guard isAnswered, !isCorrect, let i = selectedOptionIndex, currentQuestion.options.indices.contains(i),
              let correct = currentQuestion.muscleItem,
              [correct.quizName, correct.cleanName].contains(currentQuestion.correctAnswer) else { return nil }
        return QuizEngine.shared.muscle(named: currentQuestion.options[i])
    }

    /// 正解の筋と並べて3Dで比べられる誤答の筋(両方に筋のモデルがあるとき)
    private var comparableWrongChoice: MuscleItem? {
        guard let chosen = wrongChoiceMuscle, let correct = currentQuestion.muscleItem,
              QuizEngine.shared.hasExactMesh(chosen), QuizEngine.shared.hasExactMesh(correct) else { return nil }
        return chosen
    }

    /// 誤答で選んだ筋(3D筋タップでタップした筋、または4択で選んだ筋)。公開しない(未確認の)筋は出さない
    private var wrongChoiceItem: MuscleItem? {
        guard isAnswered, !isCorrect else { return nil }
        if currentQuestion.isMuscleTap3D, let id = tapChoice?.muscleID {
            return MuscleStore.shared.muscles.first { $0.id == id }
        }
        return wrongChoiceMuscle
    }

    /// 誤答で選んだ筋の名前(解説に出す)
    private var wrongChoiceName: String? {
        guard isAnswered, !isCorrect else { return nil }
        if currentQuestion.isMuscleTap3D, let tap = tapChoice { return tap.name }
        return wrongChoiceMuscle?.quizName
    }

    private var hasWrongChoice3D: Bool {
        currentQuestion.isMuscleTap3D ? tapChoice != nil || comparableWrongChoice != nil : comparableWrongChoice != nil
    }

    // MARK: - Helper Methods
    private func selectOption(index: Int) {
        selectedOptionIndex = index
        let correct = index == currentQuestion.correctIndex
        isCorrect = correct
        isAnswered = true

        let spent = Date().timeIntervalSince(questionStartTime)
        QuizStatsManager.shared.record(isCorrect: correct)
        ProgressStore.record(in: modelContext, question: currentQuestion, isCorrect: correct, responseTime: spent)

        records.append(UserAnswerRecord(
            question: currentQuestion,
            selectedIndex: index,
            selectedLandmarkID: nil,
            isCorrect: correct,
            timeSpent: spent
        ))

        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(correct ? .success : .error)
    }

    private func submitLandmarkAnswer(landmarkId: String) {
        guard let lq = currentQuestion.landmarkQuestion else { return }
        let correct = landmarkId == lq.correctID
        isCorrect = correct
        isAnswered = true

        let spent = Date().timeIntervalSince(questionStartTime)
        QuizStatsManager.shared.record(isCorrect: correct)
        ProgressStore.record(in: modelContext, question: currentQuestion, isCorrect: correct, responseTime: spent)

        records.append(UserAnswerRecord(
            question: currentQuestion,
            selectedIndex: nil,
            selectedLandmarkID: landmarkId,
            isCorrect: correct,
            timeSpent: spent
        ))

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(correct ? .success : .error)
    }

    private func goToNextQuestion() {
        if currentIndex + 1 < questions.count {
            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8)) {
                currentIndex += 1
                selectedOptionIndex = nil
                selectedLandmarkID = nil
                tapChoice = nil
                isAnswered = false
                isCorrect = false
                questionStartTime = Date()
            }
        } else {
            showingResult = true
        }
    }

    private func restartQuiz() {
        questions = QuizEngine.shared.generateQuiz(category: category, region: region, count: initialQuestions.count)
        currentIndex = 0
        selectedOptionIndex = nil
        selectedLandmarkID = nil
        tapChoice = nil
        isAnswered = false
        isCorrect = false
        records = []
        startTime = Date()
        questionStartTime = Date()
        elapsedTime = 0
        showingResult = false
    }

    private func retryMistakes(questions: [QuizQuestion]) {
        self.questions = questions.shuffled()
        currentIndex = 0
        selectedOptionIndex = nil
        selectedLandmarkID = nil
        tapChoice = nil
        isAnswered = false
        isCorrect = false
        records = []
        startTime = Date()
        questionStartTime = Date()
        elapsedTime = 0
        showingResult = false
    }

    private func optionLetter(for index: Int) -> String {
        let letters = ["A", "B", "C", "D"]
        return index < letters.count ? letters[index] : "\(index + 1)"
    }

    private func badgeBackground(isCorrect: Bool, isSelected: Bool) -> Color {
        if isAnswered {
            if isCorrect { return Palette.correct }
            if isSelected { return Palette.incorrect }
            return Color(.tertiarySystemFill)
        }
        return isSelected ? .blue : Color(.tertiarySystemFill)
    }

    private func cardBackground(isCorrect: Bool, isSelected: Bool) -> Color {
        if isAnswered {
            if isCorrect { return Palette.correct.opacity(0.12) }
            if isSelected { return Palette.incorrect.opacity(0.12) }
        }
        return isSelected ? Color.blue.opacity(0.08) : Palette.surface
    }

    private func borderStroke(isCorrect: Bool, isSelected: Bool) -> Color {
        if isAnswered {
            if isCorrect { return Palette.correct }
            if isSelected { return Palette.incorrect }
        }
        return isSelected ? Color.blue : Color.clear
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let m = Int(time) / 60
        let s = Int(time) % 60
        return String(format: "%02d:%02d", m, s)
    }
}
