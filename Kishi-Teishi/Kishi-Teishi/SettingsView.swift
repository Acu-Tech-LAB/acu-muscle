//
//  SettingsView.swift
//  Kishi-Teishi
//
//  設定・ライセンス画面。素材の出典(Acu361: CC BY-SA 4.0)とデータの版を表示する。
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = MuscleStore.shared

    private var appVersion: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "-"
        return "\(v) (\(b))"
    }

    var body: some View {
        List {
                Section("アプリ") {
                    LabeledContent("バージョン", value: appVersion)
                    LabeledContent("収録筋数", value: "\(store.muscles.count) 筋")
                    LabeledContent("骨指標データ", value: "\(LandmarkRepository.all.count) か所")
                }

                Section("3D人体モデル・神経の出典") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Acu361 v1.0.1")
                            .font(.headline)
                        Text("Zhang Y, Reese TG, He Y, Zhu M. Acu361: Precise, Expert-Consensus Locations of the 361 WHO Standard Acupoints. Version 1.0.1, 2026. doi:10.5281/zenodo.24448101 — CC BY-SA 4.0")
                            .font(.subheadline)
                        Text("元になった素材の指定クレジット：\nZ-Anatomy - The libre 3D atlas of anatomy - CC-BY-SA 4.0\nBodyParts3D - The Database Center for Life Science - CC-BY-SA 2.1 Japan\nCranial Nerves and Foramina - by University of Dundee, CAHID - CC-BY 4.0")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    Link("Acu361(配布元)", destination: URL(string: "https://github.com/Elwyn921/Acu361/tree/v1.0.1")!)
                    Link("Z-Anatomy(配布元)", destination: URL(string: "https://github.com/Z-Anatomy/Models-of-human-anatomy")!)
                    Link("ライセンス(CC BY-SA 4.0)", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")!)
                    Link("ライセンス(CC BY-SA 2.1 日本)", destination: URL(string: "https://creativecommons.org/licenses/by-sa/2.1/jp/")!)
                    Link("ライセンス(CC BY 4.0)", destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!)
                    Text("改変: 地域ごとに分けたデータをまとめ、座標系と単位を変換し、表示用に分類と色を設定しています。男性外性器とそこへ入る血管・神経は取り除き、皮膚の開口部は閉じています。腎臓・蝸牛と前庭・肺葉・脳は、利用条件が非商用または未確定のため収録していません。改変した3Dデータには CC BY-SA 4.0 を適用します。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("成人男性の標準的な解剖モデルで、すべての個人差を表すものではありません。作者はこのアプリを推奨・保証していません。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("ソースコードとライセンス") {
                    Text("このアプリのソースコードとデータは、Acu-Tech LAB が CC BY-SA 4.0 で公開しています。Z-Anatomyの権利者が、モデルを読むアプリのコードを公開するよう求めているためです。App Store の利用規約は、公開したコードとデータに対するこの権利を制限しません。")
                        .font(.footnote)
                    Link("ソースコード(GitHub)", destination: URL(string: "https://github.com/Acu-Tech-LAB/acu-muscle")!)
                    Link("アプリコード公開条件に関する上流記録", destination: URL(string: "https://github.com/Z-Anatomy/Models-of-human-anatomy/issues/12")!)
                    Text("筋肉マスターは、ユーザー本人がWikipediaを参照して作成したオリジナルデータセットとして、本人の許可に基づき収録しています。Wikipedia由来の翻訳・表現・派生データは、出典、変更内容、CC BY-SA 4.0の継承条件を表示しています。")
                        .font(.footnote)
                    Text("TTUHSC由来と記録された神経33件、支配対応54件、皮膚感覚領域11件は収録していません。所有者許可済みの筋肉マスター160件を収録し、内容確認が未完了の25件（draft）はReleaseから除外します。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Link("TTUHSC Anatomy Tables 利用条件表示", destination: URL(string: "https://anatomy.ttuhscep.edu/anatomytables/anatomy_tables.html")!)
                    Link("Wikipediaの利用条件(CC BY-SA 4.0)", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")!)
                    Text("出所未確認の人体シルエット画像3点は収録していません。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    NavigationLink("教材データの出典一覧") { DataSourceAttributionView() }
                }

                Section("神経と感覚領域について") {
                    Text(MedicalNotice.nerveVsSensory)
                        .font(.footnote)
                    Text(MedicalNotice.notYetAvailable)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("医学的な監修について") {
                    Text(MedicalNotice.unreviewed3D)
                        .font(.footnote)
                    Text("起始・停止・支配神経・作用の記載は、公開資料との照合を進めています。教科書での最終確認は途中です。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("参考資料") {
                    ForEach(MedicalNotice.references, id: \.url) { ref in
                        if let url = URL(string: ref.url) {
                            Link(ref.title, destination: url)
                                .font(.footnote)
                        }
                    }
                }

                Section("ライセンス") {
                    NavigationLink("オープンソースライセンス") { LicensesView() }
                }

                Section("ご利用にあたって") {
                    Text("本アプリは学習用です。起始・停止・支配神経・作用の記載は教科書によって異なる場合があります。試験対策には、お使いの教科書・国家試験の出題基準もあわせてご確認ください。臨床判断には使用しないでください。")
                        .font(.footnote)
                }
            }
        .atlasList()
            .navigationTitle("設定・ライセンス")
            .navigationBarTitleDisplayMode(.inline)
    }
}
