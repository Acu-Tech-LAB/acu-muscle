//
//  Muscle3DView.swift
//  Kishi-Teishi
//
//  筋の3D表示。実体は3Dスタジオ(StudioView)の筋モード。
//  呼び出し側は fullScreenCover で開くこと(下スワイプ・画面端のスワイプで閉じないため)。
//

import SwiftUI

struct Muscle3DView: View {
    let muscle: MuscleItem

    init(muscle: MuscleItem) {
        self.muscle = muscle
    }

    init(muscleName: String) {
        self.muscle = MuscleStore.shared.muscles.first { $0.name == muscleName || $0.cleanName == muscleName }
            ?? MuscleStore.shared.muscles.first { $0.name.contains(muscleName) }
            ?? MuscleStore.shared.muscles[0]
    }

    var body: some View {
        StudioView(mode: .muscle(muscle))
    }
}
