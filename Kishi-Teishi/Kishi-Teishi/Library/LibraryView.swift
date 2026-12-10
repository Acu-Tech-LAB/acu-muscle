//
//  LibraryView.swift
//  Kishi-Teishi
//
//  事典タブ(UI/UX再設計計画 5-2)。筋・骨・神経を1か所で検索して調べる。
//  旧「起始停止事典」「筋肉3D(部位別一覧)」「神経ガイド」を統合した。
//  ナビゲーションはこの画面の根に1つだけ持ち、遷移先では持たない。3Dは常に全画面の3Dスタジオで開く。
//

import SwiftUI

enum LibrarySection: String, CaseIterable, Identifiable {
    case muscles = "筋", bones = "骨", nerves = "神経"
    var id: String { rawValue }
}

struct LibraryView: View {
    @ObservedObject private var store = MuscleStore.shared
    @ObservedObject private var nerveRepo = NerveRepository.shared
    @State private var section: LibrarySection = .muscles
    @State private var searchText = ""
    @State private var region = "すべて"
    private let regions = ["すべて", "上肢", "頭頸部", "体幹", "下肢"]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("種類", selection: $section) {
                        ForEach(LibrarySection.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                if let error = store.loadError ?? nerveRepo.loadError {
                    DataLoadErrorView(message: error) { store.loadMuscles(); nerveRepo.load() }.frame(height: 220)
                }
                switch section {
                case .muscles: muscleSection
                case .bones: boneSection
                case .nerves: nerveSection
                }
            }
            .listStyle(.insetGrouped)
            .atlasList()
            .navigationTitle("事典")
            .searchable(text: $searchText, prompt: prompt)
            .contentMargins(.bottom, 24, for: .scrollContent)
        }
    }

    private var prompt: String {
        switch section {
        case .muscles: return "筋名・付着部・神経・作用で検索"
        case .bones: return "骨の名前で検索"
        case .nerves: return "神経名・髄節で検索"
        }
    }

    private var query: String { searchText.trimmingCharacters(in: .whitespaces) }

    // MARK: - 筋
    private var muscles: [MuscleItem] {
        store.muscles.filter { m in
            (region == "すべて" || m.fourRegion == region) &&
            (query.isEmpty || [m.name, m.origin, m.insertion, m.innervation, m.action].contains { $0.localizedCaseInsensitiveContains(query) }
                || m.bones.contains { $0.contains(query) })
        }
    }

    @ViewBuilder private var muscleSection: some View {
        Section {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(regions, id: \.self) { r in
                        Button { region = r } label: {
                            Text(r).font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14).frame(minHeight: 36)
                                .background(region == r ? Palette.select : Color(.tertiarySystemFill), in: Capsule())
                                .foregroundStyle(region == r ? Color.white : Color.primary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(region == r ? .isSelected : [])
                    }
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
        }
        Section("\(muscles.count) 筋") {
            if muscles.isEmpty { Text("該当する筋が見つかりません").foregroundStyle(.secondary) }
            ForEach(muscles) { m in
                NavigationLink { MuscleDetailScreen(muscle: m) } label: { MuscleRow(muscle: m) }
            }
            .listRowBackground(Palette.surface)
        }
    }

    // MARK: - 骨
    private var bones: [(name: String, count: Int)] {
        var c: [String: Int] = [:]
        for m in store.muscles { for b in m.bones { c[b, default: 0] += 1 } }
        return c.map { ($0.key, $0.value) }
            .filter { query.isEmpty || $0.name.contains(query) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.name < $1.name }
    }

    @ViewBuilder private var boneSection: some View {
        Section("付着する筋の多い順") {
            ForEach(bones, id: \.name) { b in
                NavigationLink { BoneDetailScreen(bone: b.name) } label: {
                    HStack {
                        Text(b.name).font(.body)
                        Spacer()
                        Text("\(b.count) 筋").font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(minHeight: Metrics.minTap)
                }
            }
            .listRowBackground(Palette.surface)
        }
    }

    // MARK: - 神経
    @ViewBuilder private var nerveSection: some View {
        Section {
            NavigationLink { BrachialPlexusDiagramView() } label: {
                Label("腕神経叢の図から選ぶ", systemImage: "point.3.filled.connected.trianglepath.dotted")
                    .font(.body.weight(.semibold))
                    .frame(minHeight: Metrics.minTap)
            }
            MedicalFootnote(text: MedicalNotice.nerveVsSensory)
        }
        .listRowBackground(Palette.surface)
        let order = ["上肢", "体幹", "下肢", "頭頸部"]
        let list = nerveRepo.guideNerves.filter { n in
            query.isEmpty || n.name_ja.contains(query) || n.name_en.localizedCaseInsensitiveContains(query) || (n.segments ?? "").contains(query)
        }
        ForEach(order, id: \.self) { g in
            let items = list.filter { $0.group == g }
            if !items.isEmpty {
                Section(g) {
                    ForEach(items) { n in
                        NavigationLink { NerveDetailView(nerve: n) } label: { NerveRow(nerve: n) }
                    }
                    .listRowBackground(Palette.surface)
                }
            }
        }
    }
}

/// 筋の一覧の1行(名前17pt＋起始→停止15pt。詰め込まない)
struct MuscleRow: View {
    let muscle: MuscleItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(muscle.cleanName).font(.body.weight(.semibold))
                if muscle.mesh_status == "unavailable" {
                    Image(systemName: "cube.transparent").font(.footnote).foregroundStyle(.secondary)
                        .accessibilityLabel("3Dモデルなし")
                }
            }
            Text("\(muscle.origin) → \(muscle.insertion)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// 筋の詳細(共通の筋カード＋3Dで見る)
struct MuscleDetailScreen: View {
    let muscle: MuscleItem
    @State private var studio: StudioMode?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(muscle.cleanName).font(.mincho(34, relativeTo: .largeTitle))
                    Text("\(muscle.fourRegion)・\(muscle.primaryRegion)").font(.subheadline).foregroundStyle(.secondary)
                }
                Button { studio = .muscle(muscle) } label: {
                    Label("3Dで見る", systemImage: "cube.transparent")
                        .accessibilityIdentifier("muscle.open3D")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Palette.brand, in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
                        .foregroundStyle(.white)
                }
                .accessibilityHint("全画面の3Dスタジオで、起始・停止の骨と一緒に表示します")
                MuscleInfoCard(muscle: muscle, onNerveTap: { studio = .nerve($0) })
                    .padding(Metrics.padding)
                    .atlasCard()
            }
            .padding(Metrics.padding)
        }
        .background(Palette.paper)
        .navigationTitle(muscle.cleanName)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: Binding(get: { studio.map(StudioCoverItem.init) }, set: { studio = $0?.mode })) { item in
            StudioView(mode: item.mode)
        }
    }
}

/// fullScreenCover(item:) 用の識別子つき入れ物
struct StudioCoverItem: Identifiable {
    let mode: StudioMode
    var id: String { "\(mode.jsMode):\(mode.targetID ?? "")" }
}

/// 骨の詳細: その骨に付く筋を、起始と停止に分けて表示する
struct BoneDetailScreen: View {
    let bone: String
    @ObservedObject private var store = MuscleStore.shared

    var body: some View {
        let origin = store.muscles.filter { ($0.origin_bones ?? []).contains(bone) }
        let insertion = store.muscles.filter { ($0.insertion_bones ?? []).contains(bone) }
        List {
            Section("\(bone)から起こる筋(起始) \(origin.count)") {
                if origin.isEmpty { Text("なし").foregroundStyle(.secondary) }
                ForEach(origin) { m in NavigationLink { MuscleDetailScreen(muscle: m) } label: { MuscleRow(muscle: m) } }
            }
            .listRowBackground(Palette.surface)
            Section("\(bone)に付く筋(停止) \(insertion.count)") {
                if insertion.isEmpty { Text("なし").foregroundStyle(.secondary) }
                ForEach(insertion) { m in NavigationLink { MuscleDetailScreen(muscle: m) } label: { MuscleRow(muscle: m) } }
            }
            .listRowBackground(Palette.surface)
        }
        .atlasList()
        .navigationTitle(bone)
        .navigationBarTitleDisplayMode(.inline)
    }
}
