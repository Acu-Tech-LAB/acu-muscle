//
//  MuscleInfoCard.swift
//  Kishi-Teishi
//
//  筋の情報(起始・停止・付着骨・支配神経・作用)の共通部品。
//  3Dスタジオの情報パネル・事典の詳細・クイズの解説で、同じ見た目・同じ並びにする。
//

import SwiftUI

struct MuscleInfoCard: View {
    let muscle: MuscleItem
    /// 付着骨のチップをタップしたとき(3Dで該当する骨を強調する)
    var onBoneTap: ((String) -> Void)? = nil
    /// 支配神経のチップをタップしたとき
    var onNerveTap: ((Nerve) -> Void)? = nil
    var highlightedBone: String? = nil

    @ObservedObject private var nerveRepo = NerveRepository.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            row(title: "起始", text: muscle.origin, tint: Palette.origin)
            row(title: "停止", text: muscle.insertion, tint: Palette.insertion)

            if !muscle.bones.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(onBoneTap == nil ? "付着する骨" : "付着する骨(タップで3D上に表示)")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                    FlowLayout(spacing: 8) {
                        ForEach(muscle.bones, id: \.self) { bone in
                            let on = highlightedBone == bone
                            Button { onBoneTap?(bone) } label: {
                                Text(bone)
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 12).frame(minHeight: 36)
                                    .background(on ? Palette.select : Palette.bone.opacity(0.35), in: Capsule())
                                    .foregroundStyle(on ? Color.white : Color.primary)
                            }
                            .buttonStyle(.plain)
                            .disabled(onBoneTap == nil)
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("支配神経").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                Text(muscle.innervation.isEmpty ? "情報なし" : muscle.innervation).font(.body)
                let linked = nerveRepo.nerves(for: muscle.id)
                if !linked.isEmpty, let onNerveTap {
                    FlowLayout(spacing: 8) {
                        ForEach(linked, id: \.entry) { item in
                            Button { onNerveTap(item.nerve) } label: {
                                Label(item.nerve.name_ja, systemImage: "point.3.connected.trianglepath.dotted")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 12).frame(minHeight: 36)
                                    .background(Palette.nerve.opacity(0.22), in: Capsule())
                                    .foregroundStyle(.primary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("この神経の走行と支配筋を見る")
                        }
                    }
                }
                MedicalFootnote(text: MedicalNotice.nerveShort)
            }

            if !muscle.action.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("作用").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                    Text(muscle.action).font(.body)
                }
            }

            if let status = muscle.mesh_status, status != "ok" {
                Label(status == "unavailable"
                      ? "この筋の3Dモデルは収録されていません。付着する骨だけを表示しています。"
                      : "この筋の3D表示は近似です。\(muscle.mesh_note ?? "")",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.caution.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func row(title: String, text: String, tint: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(tint, in: RoundedRectangle(cornerRadius: 6))
            Text(text.isEmpty ? "情報なし" : text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// 折り返して並べるレイアウト(チップ用)
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            x += size.width + spacing; rowH = max(rowH, size.height); maxX = max(maxX, x)
        }
        return CGSize(width: min(maxX, width), height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing; rowH = max(rowH, size.height)
        }
    }
}
