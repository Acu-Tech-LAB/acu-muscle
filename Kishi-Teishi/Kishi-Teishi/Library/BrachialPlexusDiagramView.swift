//
//  BrachialPlexusDiagramView.swift
//  Kishi-Teishi
//
//  腕神経叢の2D模式図(神経根 → 神経幹 → 神経束 → 枝)。枝をタップすると神経の詳細へ移る。
//  学習用に簡略化した図(前部・後部の区分は省略)。神経の走行の位置関係を表すものではない。
//

import SwiftUI

private struct PlexusNode: Identifiable {
    let id: String
    let label: String
    let column: Int        // 0=根 1=幹 2=束 3=枝
    let row: Double        // 列の中の位置(0〜1)
    var nerveID: String? = nil
}

struct BrachialPlexusDiagramView: View {
    @ObservedObject private var repo = NerveRepository.shared

    private let nodes: [PlexusNode] = {
        var n: [PlexusNode] = []
        let roots = ["C5", "C6", "C7", "C8", "T1"]
        for (i, r) in roots.enumerated() { n.append(PlexusNode(id: r, label: r, column: 0, row: 0.10 + Double(i) * 0.19)) }
        n += [PlexusNode(id: "sup", label: "上神経幹", column: 1, row: 0.18),
              PlexusNode(id: "mid", label: "中神経幹", column: 1, row: 0.48),
              PlexusNode(id: "inf", label: "下神経幹", column: 1, row: 0.80),
              PlexusNode(id: "lat", label: "外側神経束", column: 2, row: 0.22),
              PlexusNode(id: "post", label: "後神経束", column: 2, row: 0.52),
              PlexusNode(id: "med", label: "内側神経束", column: 2, row: 0.82)]
        let branches: [(String, String)] = [
            ("dorsal_scapular", "肩甲背神経"), ("long_thoracic", "長胸神経"), ("suprascapular", "肩甲上神経"),
            ("lateral_pectoral", "外側胸筋神経"), ("musculocutaneous", "筋皮神経"), ("median", "正中神経"),
            ("upper_subscapular", "上肩甲下神経"), ("thoracodorsal", "胸背神経"), ("lower_subscapular", "下肩甲下神経"),
            ("axillary", "腋窩神経"), ("radial", "橈骨神経"), ("medial_pectoral", "内側胸筋神経"),
            ("medial_brachial_cutaneous", "内側上腕皮神経"), ("medial_antebrachial_cutaneous", "内側前腕皮神経"), ("ulnar", "尺骨神経"),
        ]
        for (i, b) in branches.enumerated() {
            n.append(PlexusNode(id: b.0, label: b.1, column: 3, row: 0.03 + Double(i) * 0.067, nerveID: b.0))
        }
        return n
    }()

    /// 線でつなぐ組(簡略化)
    private let edges: [(String, String)] = [
        ("C5", "sup"), ("C6", "sup"), ("C7", "mid"), ("C8", "inf"), ("T1", "inf"),
        ("sup", "lat"), ("mid", "lat"), ("sup", "post"), ("mid", "post"), ("inf", "post"), ("inf", "med"),
        ("C5", "dorsal_scapular"), ("C5", "long_thoracic"), ("C6", "long_thoracic"), ("C7", "long_thoracic"), ("sup", "suprascapular"),
        ("lat", "lateral_pectoral"), ("lat", "musculocutaneous"), ("lat", "median"), ("med", "median"),
        ("post", "upper_subscapular"), ("post", "thoracodorsal"), ("post", "lower_subscapular"), ("post", "axillary"), ("post", "radial"),
        ("med", "medial_pectoral"), ("med", "medial_brachial_cutaneous"), ("med", "medial_antebrachial_cutaneous"), ("med", "ulnar"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("神経根(C5〜T1)から神経幹・神経束を経て、各神経に分かれます。右の神経名をタップすると、支配筋や3Dの走行を見られます。")
                    .font(.body)
                GeometryReader { geo in
                    let pos = positions(in: geo.size)
                    ZStack(alignment: .topLeading) {
                        Canvas { ctx, _ in
                            for (a, b) in edges {
                                guard let p = pos[a], let q = pos[b] else { continue }
                                var path = Path()
                                path.move(to: CGPoint(x: p.x + 30, y: p.y))
                                path.addCurve(to: CGPoint(x: q.x - 8, y: q.y),
                                              control1: CGPoint(x: (p.x + q.x) / 2, y: p.y),
                                              control2: CGPoint(x: (p.x + q.x) / 2, y: q.y))
                                ctx.stroke(path, with: .color(Palette.nerve.opacity(0.85)), lineWidth: 2.5)
                            }
                        }
                        .accessibilityHidden(true)
                        ForEach(nodes) { node in
                            if let p = pos[node.id] { label(for: node).position(x: p.x + labelOffset(node), y: p.y) }
                        }
                    }
                }
                .frame(height: 760)
                MedicalFootnote(text: "学習用に簡略化した図です(神経幹の前部・後部の区分を省略)。個人差があり、実際の走行の位置関係を表すものではありません。")
            }
            .padding(Metrics.padding)
        }
        .navigationTitle("腕神経叢")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func positions(in size: CGSize) -> [String: CGPoint] {
        let xs: [CGFloat] = [0.06, 0.22, 0.42, 0.60].map { $0 * size.width }
        return Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, CGPoint(x: xs[$0.column], y: $0.row * size.height)) })
    }

    private func labelOffset(_ node: PlexusNode) -> CGFloat { node.column == 3 ? 70 : 12 }

    @ViewBuilder private func label(for node: PlexusNode) -> some View {
        if let id = node.nerveID, let nerve = repo.nerve(id) {
            NavigationLink { NerveDetailView(nerve: nerve) } label: {
                Text(node.label)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 10)
                    .frame(minHeight: Metrics.minTap)
                    .background(Palette.nerve.opacity(0.18), in: Capsule())
                    .foregroundStyle(.primary)
                    .fixedSize()
            }
            .accessibilityHint("\(node.label)の詳細を開く")
        } else {
            Text(node.label)
                .font(node.column == 0 ? .subheadline.weight(.bold) : .footnote.weight(.semibold))
                .padding(.horizontal, 6).padding(.vertical, 4)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 6))
                .fixedSize()
        }
    }
}
