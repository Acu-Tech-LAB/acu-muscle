# 神経の3Dデータの出典 / Attribution for nerve 3D data

`nerves.json` / `nerves.bin` は、Z-Anatomy の全身の神経（末梢神経・脳神経・交感神経幹）を改変したものです。
These files are adapted from the nerves (peripheral, cranial and sympathetic trunk) of Z-Anatomy.

## 出典 / Sources

- **Acu361 v1.0.1**（Z-Anatomy を元にした全身モデル）— CC BY-SA 4.0
  https://github.com/Elwyn921/Acu361
  リビジョン / revision: `9a5ccc1dd5b9458bf624e7be539d5cc87d81f33b`
- **Z-Anatomy — The libre 3D atlas of anatomy — CC-BY-SA 4.0**
  Gauthier Kervyn (design, 3D, anatomy), Marcin Zielinski (Blender add-on), and contributors.
  https://github.com/Z-Anatomy/Models-of-human-anatomy
- **BodyParts3D — The Database Center for Life Science — CC-BY-SA 2.1 Japan**（Z-Anatomy の元になったモデル。Z-Anatomy の表記に従い記載）
  https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html

## ライセンス / License

神経の3Dデータ（`nerves.json`・`nerves.bin`）と、その位置合わせの記録（`nerve_registration.json`）は、
**Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0)** で提供します。
全文: `LICENSE-CC-BY-SA-4.0.txt` / https://creativecommons.org/licenses/by-sa/4.0/

このデータを再配布・改変する場合は、出典を表示し、同じライセンス（CC BY-SA 4.0）で公開してください。
神経データの改変物にはCC BY-SA 4.0を適用します。アプリのプログラムと神経データは別の成果物として管理しています。Z-Anatomyの権利者は「モデルを読むアプリのコードを公開アクセスにする必要がある」と公に表明しています（https://github.com/Z-Anatomy/Models-of-human-anatomy/issues/12）。所有者の方針により、全ソースコードを販売前に公開し、公開リポジトリと適用ライセンスを確認します。これは権利者の見解として記録しています。

## 改変内容 / Changes made

1. Acu361 v1.0.1 の神経を、全身モデルと同じ座標系（メートル、Y軸上向き）へ軸変換した。頂点の形は変えていない。
2. 脊髄の中の伝導路・核と脊髄神経節は含めていない。
3. 各メッシュに、このアプリの神経ID（`nerve_master.json`）と日本語名を対応づけた。

記録: `nerve_registration.json`

## 注意 / Limitations

- 位置・走行・太さは医学的な監修を受けていません。
- Z-Anatomy・Acu361・BodyParts3D の作者は、このアプリおよびこの改変物を推奨・保証していません。
