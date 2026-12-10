//
//  NerveDetailView.swift
//  Kishi-Teishi
//
//  神経の詳細。筋を動かす神経(運動支配)と、皮膚の感覚領域は別の欄に分ける。
//

import SwiftUI

/// 神経の一覧の1行
struct NerveRow: View {
    let nerve: Nerve

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(nerve.name_ja).font(.body.weight(.semibold))
            Text([nerve.name_en, nerve.segments].compactMap { $0 }.joined(separator: "・"))
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

struct NerveDetailView: View {
    let nerve: Nerve
    @ObservedObject private var repo = NerveRepository.shared
    @ObservedObject private var store = MuscleStore.shared
    @State private var studio: StudioCoverItem?

    var body: some View {
        let muscles = repo.muscles(of: nerve, in: store)
        let fields = repo.fields(of: nerve)
        let branches = repo.branches(of: nerve)

        List {
            if repo.hasMesh(nerve) {
                Section {
                    Button { studio = StudioCoverItem(mode: .nerve(nerve)) } label: {
                        Label("3Dで神経の走行を見る", systemImage: "cube.transparent")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Palette.brand, in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } footer: {
                    Text("神経の走行・支配筋・骨を重ねて表示します。位置・走行は医学的な監修前です。").font(.footnote)
                }
            }

            Section("基本") {
                LabeledContent("英名", value: nerve.name_en)
                if let seg = nerve.segments { LabeledContent("髄節", value: seg) }
                if !nerve.origin.isEmpty { LabeledContent("起始", value: nerve.origin) }
                if let parent = nerve.parent, let p = repo.nerve(parent) {
                    NavigationLink { NerveDetailView(nerve: p) } label: { LabeledContent("親", value: p.name_ja) }
                }
                if !nerve.note.isEmpty { Text(nerve.note).font(.body) }
            }

            Section {
                if muscles.isEmpty {
                    Text("この神経が直接支配する筋は登録されていません").foregroundStyle(.secondary)
                }
                ForEach(muscles, id: \.entry) { item in
                    NavigationLink { MuscleDetailScreen(muscle: item.muscle) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.muscle.cleanName).font(.body.weight(.semibold))
                            let detail = [item.entry.isPartial ? "一部" : nil, item.entry.note.isEmpty ? nil : item.entry.note]
                                .compactMap { $0 }.joined(separator: "・")
                            if !detail.isEmpty { Text(detail).font(.subheadline).foregroundStyle(.secondary) }
                        }
                    }
                }
            } header: {
                Text("運動支配(支配する筋)")
            } footer: {
                Text("筋を動かす神経の情報です。").font(.footnote)
            }

            if !branches.isEmpty {
                Section("枝") {
                    ForEach(branches) { b in
                        NavigationLink { NerveDetailView(nerve: b) } label: { NerveRow(nerve: b) }
                    }
                }
            }

            Section {
                if fields.isEmpty {
                    Text("この神経の皮膚の感覚領域は登録されていません").foregroundStyle(.secondary)
                }
                ForEach(fields) { f in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(f.region_ja).font(.body)
                        Text(f.description).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("皮膚の感覚領域(別の情報)")
            } footer: {
                Text("\(MedicalNotice.nerveVsSensory)\n感覚領域の体表図は、まだ作成していません。").font(.footnote)
            }
        }
        .atlasList()
        .navigationTitle(nerve.name_ja)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $studio) { StudioView(mode: $0.mode) }
    }
}
