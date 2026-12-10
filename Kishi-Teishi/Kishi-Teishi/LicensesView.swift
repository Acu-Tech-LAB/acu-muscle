//
//  LicensesView.swift
//  Kishi-Teishi
//
//  オープンソースライセンス(同梱しているサードパーティ製ソフトウェアの著作権表示とライセンス文)。
//  一覧は tools/generate_licenses.py で third_party_licenses.json を生成する。
//

import SwiftUI

struct ThirdPartyLicense: Codable, Identifiable {
    let name: String
    let version: String?
    let license: String?
    let url: String?
    let note: String?
    let text: String
    var id: String { name }

    static let all: [ThirdPartyLicense] = {
        guard let url = Bundle.main.url(forResource: "third_party_licenses", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([ThirdPartyLicense].self, from: data) else { return [] }
        return list
    }()
}

struct LicensesView: View {
    var body: some View {
        List {
            Section {
                Text("このアプリは、次のオープンソースソフトウェアを利用しています。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if ThirdPartyLicense.all.isEmpty {
                Text("ライセンス情報を読み込めませんでした。")
                    .foregroundStyle(.secondary)
            }
            ForEach(ThirdPartyLicense.all) { item in
                NavigationLink {
                    LicenseDetailView(item: item)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                        Text([item.version, item.license].compactMap { $0 }.joined(separator: " ・ "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .atlasList()
        .navigationTitle("オープンソースライセンス")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct LicenseDetailView: View {
    let item: ThirdPartyLicense

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let note = item.note, !note.isEmpty {
                    Text(note).font(.footnote).foregroundStyle(.secondary)
                }
                if let s = item.url, let url = URL(string: s), !s.isEmpty {
                    Link(s, destination: url).font(.footnote)
                }
                Text(item.text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
