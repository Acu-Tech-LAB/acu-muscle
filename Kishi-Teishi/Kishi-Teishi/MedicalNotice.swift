//
//  MedicalNotice.swift
//  Kishi-Teishi
//
//  医学的な注意書きと参考資料。文言を1か所にまとめ、設定・事典・3D画面で共通に使う。
//

import SwiftUI

enum MedicalNotice {
    /// 神経の情報の読み方(運動支配と感覚領域は別)
    static let nerveVsSensory = "ここに載せているのは、筋を動かす神経(運動支配)の情報です。皮膚の感覚領域は別の情報で、隣り合う神経と重なり合い、個人差もあります。症状だけで障害の部位を特定せず、評価は専門家による検査とあわせて行ってください。"

    /// 短い版(各画面の脚注)
    static let nerveShort = "※筋を動かす運動神経の情報です。皮膚の感覚領域とは別で、領域には重なりと個人差があります。症状だけで障害部位を決めつけないでください。"

    /// 3D表示・走行の監修状況
    static let unreviewed3D = "3Dモデル上の位置、付着部の表示、神経の走行は、医学的な監修を受けていません。学習の目安としてご利用ください。"

    static let notYetAvailable = "皮膚の感覚領域の3D表示と、検査点の座標は、まだ作成していません。"

    static let references: [(title: String, url: String)] = [
        ("Texas Tech University HSC El Paso: Anatomy Tables — Axilla, Posterior Shoulder & Arm",
         "https://anatomy.ttuhscep.edu/musculoskeletal_system/axilla_tables.html"),
    ]
}

/// 各画面の脚注に使う小さな注意書き
struct MedicalFootnote: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "info.circle")
                .font(.footnote)
                .accessibilityHidden(true)
            Text(text)
                .font(.footnote)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
