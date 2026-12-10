# Acu-Muscle

3D の人体で筋の起始・停止・支配神経・作用を学び、クイズで確かめる、iPad・iPhone 用の学習アプリです。

- SwiftUI + WKWebView(three.js)、iOS / iPadOS 18 以降
- 3D スタジオ、付着マップ、神経マップ、ガイド学習(部位ごと・動作ごと)、層めくり、筋の事典
- クイズ: 起始・停止、支配神経、作用、3D 起始・停止、3D 筋タップ、3D 骨指標
- 人体モデル: [Acu361 v1.0.1](https://github.com/Elwyn921/Acu361)(Z-Anatomy・BodyParts3D がもと)

## ビルド

1. Xcode で `Kishi-Teishi/Kishi-Teishi.xcodeproj` を開きます。
2. スキーム `Kishi-Teishi` を選び、シミュレータで実行します。

アプリアイコンとロゴの画像は含まれていません。デバッグ版では内容確認が済んでいない(draft)データも表示し、リリース版では表示しません。

## テスト

```sh
xcodebuild test -project Kishi-Teishi/Kishi-Teishi.xcodeproj -scheme Kishi-Teishi \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5)'
```

## フォルダ

| フォルダ | 内容 |
|---|---|
| `Kishi-Teishi/Kishi-Teishi/` | アプリのコード、筋・神経・教材のデータ |
| `Kishi-Teishi/Kishi-Teishi/AtlasWeb/` | 3D 表示(`studio.html`、`quiz.html`、旧ビューア `index.html`)、人体モデル、神経の形状 |
| `Kishi-Teishi/Kishi-TeishiTests/` | データの整合とクイズの生成のテスト |
| `tools/` | 人体モデル・神経・教材データを作り直すスクリプト |
| `human-atlas/` | 旧ビューア `index.html` の Web ソース(ビルド結果は `AtlasWeb/assets/`) |

旧ビューアは `human-atlas/` で `npm ci && npm run build` を実行し、`dist/assets/` を `Kishi-Teishi/Kishi-Teishi/AtlasWeb/assets/` に置いて作ります。出典表示と初期表示は `tools/patch_atlas_viewer_credits.py` で、ソースとビルド結果の両方を Acu361 向けに直しています。人体モデルは `AtlasWeb/models/` のものを読みます(`human-atlas/public/models` は含めていません)。

## ライセンス

コードとデータは [CC BY-SA 4.0](LICENSE) です。第三者の素材は、それぞれのライセンスに従います。詳しくは [NOTICE.md](NOTICE.md) を見てください。

このアプリは学習を支援するためのものです。診断・治療・施術の判断には使わないでください。
