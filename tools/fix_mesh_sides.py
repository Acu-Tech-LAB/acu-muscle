"""muscle_mesh_index.json の左右(parts_right/left・bones_right/left)を、メッシュの実際の位置で正す。

BodyParts3D のメッシュ名の左右と、索引の左右が入れ違っている筋があった(大腿二頭筋短頭・腓腹筋・短母指屈筋・頚長筋)。
アトラスの座標は右が -x なので、メッシュの範囲(bounds)が丸ごと反対側にあるものだけを、正しい側へ移す。
  ・正中をまたぐもの(名前は Right でも左右を含むメッシュがある。胸鎖乳突筋・骨盤底の筋など)は動かさない
  ・名前の左右は使わない(名前自体が逆のメッシュもあるため。例: Right flexor pollicis brevis が x>0)
  ・アトラスでは大文字小文字だけ違う別メッシュがある(肋間筋)ため、名前は完全一致で引く
使い方: python3 tools/fix_mesh_sides.py [--write]   rebuild_bones.py --write の後にも実行する
"""
import json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
INDEX = APP / "AtlasWeb/muscle_mesh_index.json"
atlas = {p["name"]: p for p in json.load(open(APP / "AtlasWeb/models/atlas.json"))["parts"]}
MARGIN = 0.005   # 正中から 5mm までのはみ出しは、その側とみなす
MIDLINE = 0.02   # 正中から 2cm 以内に収まる構造は、片側とみなさない


def side(name):
    """丸ごと右(x<0)なら r、丸ごと左なら l、正中をまたぐ・不明なら None"""
    p = atlas.get(name)
    if not p:
        return None
    lo, hi = p["bounds"][0][0], p["bounds"][1][0]
    if hi <= MARGIN and lo < -MIDLINE:
        return "r"
    if lo >= -MARGIN and hi > MIDLINE:
        return "l"
    return None                     # 正中をまたぐ、または正中付近の小さな構造(会陰の筋・外肛門括約筋など)


raw = INDEX.read_text(encoding="utf-8")
idx = json.loads(raw)
changes = []
for m in idx["muscles"]:
    for kind in ("parts", "bones"):
        R, L = list(m.get(f"{kind}_right") or []), list(m.get(f"{kind}_left") or [])
        nr = [n for n in R if side(n) != "l"] + [n for n in L if side(n) == "r" and n not in R]
        nl = [n for n in L if side(n) != "r"] + [n for n in R if side(n) == "l" and n not in L]
        if nr != R or nl != L:
            changes.append((m["id"], m.get("cleanName", ""), kind, "右:", R, "→", nr, "左:", L, "→", nl))
            m[f"{kind}_right"], m[f"{kind}_left"] = nr, nl

for c in changes:
    print(*c)
print("修正する筋:", len({c[0] for c in changes}))
if "--write" in sys.argv:
    indent = 2 if raw.startswith("{\n") else None
    INDEX.write_text(json.dumps(idx, ensure_ascii="\\u" in raw, indent=indent), encoding="utf-8")
    print("反映しました:", INDEX)
