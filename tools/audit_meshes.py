"""筋の3D表示に使っているメッシュが、筋の名前と合っているかを監査する。

英語版Wikipediaの記事名(tools/source_cache/en_wikipedia.json)と、muscle_mesh_index.json の parts_right を比較する。
一致しない筋は、同義の別名(例: obturator internus)か、別の筋のメッシュを流用している(例: 咬筋に platysma)かを目視で判断し、
後者は data/mesh_status.json に unavailable として登録する(筋の3D表示をやめ、付着する骨のみ表示)。
使い方: python3 tools/audit_meshes.py
"""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
book = json.load(open(APP / "muscle_book.json", encoding="utf-8"))
idx = {m["id"]: m for m in json.load(open(APP / "AtlasWeb/muscle_mesh_index.json", encoding="utf-8"))["muscles"]}
en = json.load(open(ROOT / "tools/source_cache/en_wikipedia.json", encoding="utf-8"))
status = json.load(open(ROOT / "data/mesh_status.json", encoding="utf-8"))["muscles"]


def norm(s):
    s = re.sub(r"\b(right|left)\b", "", s.lower())
    s = re.sub(r"\bmuscle\b|\(.*?\)|,.*", "", s)
    return re.sub(r"\s+", " ", s).strip()


rows = []
for m in book:
    ck = re.sub(r"[\(（].*?[\)）]", "", m["name"].split("\n")[0]).strip()
    parts = idx[m["id"]]["parts_right"]
    t = norm(en.get(m["id"], {}).get("title", ""))
    ok = bool(t) and any(t == norm(p) or t in norm(p) or norm(p) in t for p in parts)
    if not ok and ck not in status:
        rows.append((ck, t, parts[:3]))
print(f"メッシュ名と英語名が一致せず、mesh_status.json にも登録されていない筋: {len(rows)}")
for r in rows:
    print("  ", r)
print("(同義の別名なら問題なし。別の筋のメッシュなら data/mesh_status.json に追加する)")
