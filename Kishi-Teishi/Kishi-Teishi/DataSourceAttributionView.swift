import SwiftUI

private struct DataSourceReference: Identifiable, Hashable {
    let label: String
    let url: String
    var id: String { url }

    static let all: [DataSourceReference] = {
        var found: [String: DataSourceReference] = [:]
        for name in ["muscle_book", "nerve_master"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let root = try? JSONSerialization.jsonObject(with: data) else { continue }
            collect(root, into: &found)
        }
        return found.values.sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }()

    private static func collect(_ value: Any, into found: inout [String: DataSourceReference]) {
        if let dictionary = value as? [String: Any] {
            if let label = dictionary["label"] as? String,
               let url = dictionary["url"] as? String,
               URL(string: url)?.scheme == "https" {
                found[url] = DataSourceReference(label: label, url: url)
            }
            for child in dictionary.values { collect(child, into: &found) }
        } else if let array = value as? [Any] {
            for child in array { collect(child, into: &found) }
        }
    }
}

struct DataSourceAttributionView: View {
    private var wikipediaSources: [DataSourceReference] {
        DataSourceReference.all.filter { URL(string: $0.url)?.host?.contains("wikipedia.org") == true }
    }

    private var otherSources: [DataSourceReference] {
        DataSourceReference.all.filter { URL(string: $0.url)?.host?.contains("wikipedia.org") != true }
    }

    var body: some View {
        List {
            Section("ホーム画面の筋肉図") {
                Text("Acu361 v1.0.1(Z-Anatomy)の3Dモデルから書き出した画像です。角度や筋の層を変えた10枚で、筋ごとの色分けと筋線維の模様を加えて改変しています(線維の向きは模式的です)。画像は CC BY-SA 4.0 です。")
                Link("CC BY-SA 4.0利用条件", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")!)
            }
            Section("Wikipedia由来データ") {
                Text("筋肉マスターはユーザー本人がWikipediaを参照して作成したオリジナルデータセットとして、本人の許可に基づいて収録しています。下記記事を参照した翻訳・表現・派生データには出典と変更内容を示し、該当する派生データをCC BY-SA 4.0で共有します。各リンクはレコードの参照元として記録された記事です。")
                    .font(.footnote)
                Link("CC BY-SA 4.0利用条件", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")!)
                ForEach(wikipediaSources) { source in
                    Link(source.label, destination: URL(string: source.url)!)
                        .font(.footnote)
                }
            }
            Section("個別許諾が必要な資料") {
                Text("Texas Tech University HSC El Paso Anatomy Tables由来と記録された神経33件、支配対応54件、皮膚感覚領域11件はアプリから除外しました。元データはアプリに含めない保管資料に残しています。")
                    .font(.footnote)
                Link("TTUHSC Anatomy Tables", destination: URL(string: "https://anatomy.ttuhscep.edu/anatomytables/anatomy_tables.html")!)
                Text("出所未確認のシルエット画像3点は収録していません。筋肉マスターの内容確認が未完了の25件は公開ビルドに表示しません。")
                    .font(.footnote)
                ForEach(otherSources) { source in
                    Link(source.label, destination: URL(string: source.url)!)
                        .font(.footnote)
                }
            }
            Section("収録データの状態") {
                Text("Excel由来の筋肉マスターはユーザーの使用許可に基づき収録しています。内容確認が完了した項目だけを公開対象にします。BodyFront / BodyBack / BodySideの画像は出所確認ができていないため収録していません。")
                    .font(.footnote)
            }
        }
        .atlasList()
        .navigationTitle("教材データの出典")
        .navigationBarTitleDisplayMode(.inline)
    }
}
