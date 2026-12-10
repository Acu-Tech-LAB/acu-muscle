//
//  Atlas3DView.swift
//  Kishi-Teishi
//
//  3D Human Anatomy Explorer Screen powered by Human Atlas & Three.js
//

import SwiftUI

struct Atlas3DView: View {
    @Environment(\.dismiss) private var dismiss
    var targetMuscle: String? = nil
    var isEmbeddedInTab: Bool = false
    @State private var selectedPart: AtlasSelectedPart?
    @State private var showingInfo = true

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                // 3D Canvas
                AtlasWebView(targetMuscle: targetMuscle) { part in
                    selectedPart = part
                }
                .ignoresSafeArea(edges: .bottom)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("全身の3Dアトラス。画面の読み上げには対応していません。起始停止事典の一覧をご利用ください")

                // Top Guide Banner
                if showingInfo {
                    guideBanner
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .navigationTitle("3D人体アトラス")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !isEmbeddedInTab {
                        Button("閉じる") {
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation {
                            showingInfo.toggle()
                        }
                    } label: {
                        Image(systemName: showingInfo ? "info.circle.fill" : "info.circle")
                    }
                }
            }
        }
    }

    private var guideBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "hand.draw.fill")
                .font(.subheadline)
                .foregroundStyle(.blue)
            Text("ドラッグで360°回転、ピンチで拡大、タップで部位を選択・分解できます")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Button {
                withAnimation {
                    showingInfo = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
    }

    private func selectedPartCard(part: AtlasSelectedPart) -> some View {
        let muscle = findMuscle(for: part.name)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: systemIcon(for: part.system))
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(systemColor(for: part.system), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text(part.name)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Text(part.system.isEmpty ? "解剖部位" : part.system)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    withAnimation {
                        selectedPart = nil
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }

            if let muscle = muscle {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 6) {
                        Text("起始")
                            .font(.footnote.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Color.orange, in: RoundedRectangle(cornerRadius: 4))
                        Text(muscle.origin)
                            .font(.caption)
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                    }

                    HStack(alignment: .top, spacing: 6) {
                        Text("停止")
                            .font(.footnote.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Color.teal, in: RoundedRectangle(cornerRadius: 4))
                        Text(muscle.insertion)
                            .font(.caption)
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                    }

                    if !muscle.bones.isEmpty {
                        HStack(spacing: 4) {
                            Text("付着骨:")
                                .font(.footnote.bold())
                                .foregroundStyle(.secondary)
                            ForEach(muscle.bones, id: \.self) { bone in
                                Text(bone)
                                    .font(.system(.footnote, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 4))
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.primary.opacity(0.08), lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }

    private func findMuscle(for name: String) -> MuscleItem? {
        let cleanName = name.replacingOccurrences(of: "（右）", with: "")
                            .replacingOccurrences(of: "（左）", with: "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
        return MuscleStore.shared.muscles.first { m in
            cleanName.contains(m.name) || m.name.contains(cleanName)
        }
    }

    private func systemIcon(for system: String) -> String {
        switch system.lowercased() {
        case "muscular":
            return "figure.walk"
        case "skeletal":
            return "cross.case.fill"
        case "nervous":
            return "bolt.horizontal.fill"
        default:
            return "waveform.path.ecg"
        }
    }

    private func systemColor(for system: String) -> Color {
        switch system.lowercased() {
        case "muscular":
            return .red
        case "skeletal":
            return .gray
        case "nervous":
            return .yellow
        default:
            return .blue
        }
    }
}
