//
//  NerveViewerView.swift
//  Kishi-Teishi
//
//  神経の3D表示。実体は3Dスタジオ(StudioView)の神経モード。
//  神経の3D形状は全身モデルと同じ Acu361 v1.0.1(Z-Anatomy, CC BY-SA 4.0)。位置・走行は医学的な監修前。
//

import SwiftUI

struct NerveViewerView: View {
    let nerve: Nerve

    var body: some View {
        StudioView(mode: .nerve(nerve))
    }
}
