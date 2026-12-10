#!/usr/bin/env python3
"""旧3Dビューア(詳細な全身アトラス)の出典表示と初期表示を Acu361 向けに直す。

ビューアは human-atlas のビルド結果を同梱しているので、元のコードとビルド結果の両方を同じ内容に置き換える。
一度適用したファイルは変わらない。
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUNDLE = next((ROOT / "Kishi-Teishi/Kishi-Teishi/AtlasWeb/assets").glob("index-*.js"))
SOURCES = [ROOT / "human-atlas/app/page.tsx", ROOT / "human-atlas/app/anatomy.ts"]

TEXT = {
    "系統概要 · BodyParts3D解剖データより同定": "系統概要 · Acu361解剖データより同定",
    "https://lifesciencedb.jp/bp3d/": "https://github.com/Elwyn921/Acu361/tree/v1.0.1",
    "BodyParts3D 解剖データベース ": "Acu361 配布元 ",
    "BodyParts3Dの成人男性標準解剖モデルに基づいた対話型3Dビュアーです。": "Acu361 v1.0.1(Z-Anatomy由来)の成人男性解剖モデルを使った3Dビュアーです。",
    "成人男性 · BodyParts3D": "成人男性 · Acu361 v1.0.1",
    "2,234個の3Dメッシュと3,432個の解剖概念で構成されています。": "腎臓・蝸牛と前庭・肺葉・脳・男性外性器は収録していません。",
    "BodyParts3D, © ライフサイエンス統合データベースセンター (DBCLS) CC Attribution 4.0 International":
        "Acu361 v1.0.1 - CC BY-SA 4.0 / Z-Anatomy - CC-BY-SA 4.0 / BodyParts3D - The Database Center for Life Science - "
        "CC-BY-SA 2.1 Japan / Cranial Nerves and Foramina - University of Dundee, CAHID - CC-BY 4.0。改変内容は設定画面の出典をご覧ください。",
    "https://dbarchive.biosciencedbc.jp/en/bodyparts3d/lic.html": "https://creativecommons.org/licenses/by-sa/4.0/",
    "https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html": "https://github.com/Z-Anatomy/Models-of-human-anatomy",
    "3Dデータダウンロード ": "Z-Anatomy 配布元 ",
    "2,234": "2,513",
    " BodyParts3D</div>": " Acu361</div>",   # 見出し下(元のコード)
    "` BodyParts3D`": "` Acu361`",           # 見出し下(ビルド結果)
}
# 結合組織(筋膜)が全身の筋を覆うので、初期表示から外す(画面の切り替えで表示できる)
DEFAULTS = ["'reproductive','connective'", "`reproductive`,`connective`]"]

for path in [BUNDLE, *SOURCES]:
    s = path.read_text()
    for old, new in TEXT.items():
        s = s.replace(old, new)
    for old in DEFAULTS:
        s = s.replace(old, old.replace(",'connective'", "").replace(",`connective`", ""))
    path.write_text(s)
    print(path.name, "BodyParts3D:", s.count("BodyParts3D"))
