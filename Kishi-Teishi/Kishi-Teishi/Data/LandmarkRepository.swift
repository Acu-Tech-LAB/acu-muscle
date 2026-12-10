//
//  LandmarkRepository.swift
//  Kishi-Teishi
//
//  3D骨指標クイズの出題データ(landmarks.json)を読み込む。
//  同じファイルを quiz.html(3D表示のピン位置)も読むため、データの二重管理は不要。
//

import Foundation

struct LandmarkDefinition: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let muscle: String
    let isOrigin: Bool
    let boneGroup: String
    let region: String
}

enum LandmarkRepository {
    /// 読み込みに失敗した場合は空配列になり、`loadError` に理由が入る
    static let all: [LandmarkDefinition] = load()
    private(set) static var loadError: String?

    static func load(from data: Data) throws -> [LandmarkDefinition] {
        try JSONDecoder().decode([LandmarkDefinition].self, from: data)
    }

    private static func load() -> [LandmarkDefinition] {
        let url = Bundle.main.url(forResource: "landmarks", withExtension: "json")
            ?? Bundle.main.url(forResource: "landmarks", withExtension: "json", subdirectory: "AtlasWeb")
        guard let url, let data = try? Data(contentsOf: url) else {
            loadError = "landmarks.json が見つかりません"
            return []
        }
        do {
            return try load(from: data)
        } catch {
            loadError = "landmarks.json を読み込めません: \(error.localizedDescription)"
            return []
        }
    }
}
