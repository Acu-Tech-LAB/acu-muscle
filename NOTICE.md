# NOTICE

## Acu-Muscle のコードとデータ — CC BY-SA 4.0

特に記載のないもの(`Kishi-Teishi/`、`tools/`、Xcode プロジェクト)は、Acu-Tech LAB が [CC BY-SA 4.0](LICENSE) で公開します。

このライセンスに従えば、営利目的を含めて、複製・再配布・改変ができます。条件は次の2つです。

- 作者を表示し、ライセンスへのリンクを示し、変更した場合はその旨を示すこと。
- 改変したものも CC BY-SA 4.0 で公開すること。

App Store で配布するアプリの利用規約は、このリポジトリのコードとデータに対する上の権利を制限しません。

## 第三者の素材

| 素材 | 場所 | ライセンス | 表示 |
|---|---|---|---|
| Acu361 v1.0.1 から作った人体モデル | `Kishi-Teishi/Kishi-Teishi/AtlasWeb/models/` | CC BY-SA 4.0 | Zhang Y, Reese TG, He Y, Zhu M. Acu361: Precise, Expert-Consensus Locations of the 361 WHO Standard Acupoints. Version 1.0.1, 2026. doi:10.5281/zenodo.24448101。人体は Z-Anatomy(CC BY-SA 4.0)、さらに BodyParts3D(CC BY-SA 2.1 日本)がもとで、脳神経は University of Dundee, CAHID(CC BY 4.0)。変更内容は `AtlasWeb/ATTRIBUTION.md` |
| 上のモデルから描いたホームの筋肉図 | `Kishi-Teishi/Kishi-Teishi/Assets.xcassets/HomeArt*` | CC BY-SA 4.0 | 同上。描画は `tools/home_figure/` |
| Z-Anatomy から作った神経の形状 | `Kishi-Teishi/Kishi-Teishi/AtlasWeb/nerves/` | CC BY-SA 4.0 | `AtlasWeb/nerves/NERVES-ATTRIBUTION.md` |
| Wikipedia(日本語版・英語版)を参照した記載と照合用の写し | `muscle_book.json`、`nerve_master.json` ほか、`tools/source_cache/` | CC BY-SA 4.0 | 記事ごとの出典はアプリの「教材データの出典一覧」とデータ内の `source_refs` |
| Human Atlas(ashemag/human-atlas)を改変した旧ビューア | `human-atlas/`、`Kishi-Teishi/Kishi-Teishi/AtlasWeb/assets/`、`index.html` | MIT | `human-atlas/LICENSE` |
| three.js | `Kishi-Teishi/Kishi-Teishi/AtlasWeb/three.module.js`、`OrbitControls.js` | MIT | Copyright 2010-2023 Three.js Authors(`three.module.js` 冒頭)。`OrbitControls.js` は three.js の examples から |
| 旧ビューアに組み込んだ npm パッケージ | `Kishi-Teishi/Kishi-Teishi/AtlasWeb/assets/` | MIT・ISC・Apache-2.0 | `Kishi-Teishi/Kishi-Teishi/third_party_licenses.json`(アプリの「ライセンス」画面にも表示) |

腎臓、内耳(蝸牛・前庭)、肺葉、脳のモデルは含めていません。男性外性器とそこへ向かう血管・神経も除いています。

## 含まれていないもの

- アプリアイコンとロゴの画像
- 利用許諾を確認できない資料(Texas Tech University HSC El Paso Anatomy Tables)から写したデータ
- 出所を確認できない人体シルエット画像
- 教材の作成に参照した書籍・講義資料の本文と、そこから取り出したデータ

「Acu-Muscle」「Acu-Tech LAB」の名称とロゴは、このライセンスの対象ではありません。
