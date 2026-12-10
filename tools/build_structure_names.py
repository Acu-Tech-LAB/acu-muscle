"""3Dスタジオで、タップした構造に日本語名を出すための対応表を作る。

出力: Kishi-Teishi/Kishi-Teishi/structure_names_ja.json
  { アトラスのメッシュ名(小文字): {"ja": 表示名, "kind": "bone|muscle|nerve|other", "categories": [骨の分類名…], "muscle_id"?: …} }
  categories は、筋の「付着する骨」のチップ(例: 肋骨・頚椎・寛骨)と照合して、3Dで該当する骨を強調するのに使う。
使い方: python3 tools/build_structure_names.py
"""
import json, re
from pathlib import Path
from acu361_names import legacy_name

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
atlas = json.load(open(APP / "AtlasWeb/models/atlas.json"))
index = json.load(open(APP / "AtlasWeb/muscle_mesh_index.json"))["muscles"]
nerves = json.load(open(APP / "AtlasWeb/nerves/nerves.json"))["parts"]
master = {n["id"]: n for n in json.load(open(APP / "nerve_master.json"))["nerves"]}

ORD = {"first": 1, "second": 2, "third": 3, "fourth": 4, "fifth": 5, "sixth": 6, "seventh": 7, "eighth": 8, "ninth": 9, "tenth": 10, "eleventh": 11, "twelfth": 12}
BONE = {
    "clavicle": "鎖骨", "scapula": "肩甲骨", "humerus": "上腕骨", "radius": "橈骨", "ulna": "尺骨", "femur": "大腿骨", "patella": "膝蓋骨",
    "tibia": "脛骨", "fibula": "腓骨", "calcaneus": "踵骨", "talus": "距骨", "hip bone": "寛骨", "sacrum": "仙骨", "coccyx": "尾骨", "manubrium": "胸骨柄",
    "body of sternum": "胸骨体", "xiphoid process": "剣状突起", "mandible": "下顎骨", "maxilla": "上顎骨", "zygomatic bone": "頬骨",
    "nasal bone": "鼻骨", "frontal bone": "前頭骨", "parietal bone": "頭頂骨", "temporal bone": "側頭骨", "occipital bone": "後頭骨",
    "sphenoid bone": "蝶形骨", "ethmoid": "篩骨", "vomer": "鋤骨", "palatine bone": "口蓋骨", "hyoid bone": "舌骨",
    "thyroid cartilage": "甲状軟骨", "cricoid cartilage": "輪状軟骨", "arytenoid cartilage": "披裂軟骨", "corniculate cartilage": "小角軟骨",
    "cuneiform cartilage": "楔状軟骨", "major alar cartilage": "大鼻翼軟骨", "capitate": "有頭骨", "hamate": "有鈎骨", "lunate": "月状骨",
    "pisiform": "豆状骨", "scaphoid": "舟状骨", "trapezium": "大菱形骨", "trapezoid": "小菱形骨", "triquetral": "三角骨",
    "cuboid bone": "立方骨", "medial cuneiform bone": "内側楔状骨", "intermediate cuneiform bone": "中間楔状骨", "lateral cuneiform bone": "外側楔状骨",
    "atlas": "環椎（第1頚椎）", "axis": "軸椎（第2頚椎）",
}
CATEGORY = {  # 筋の付着骨のチップ名との対応
    "胸骨柄": ["胸骨", "胸骨柄"], "胸骨体": ["胸骨", "胸骨体"], "寛骨": ["寛骨", "腸骨", "恥骨", "坐骨", "骨盤"],
    "内側楔状骨": ["楔状骨", "内側楔状骨"], "中間楔状骨": ["楔状骨"], "外側楔状骨": ["楔状骨"],
    "環椎（第1頚椎）": ["頚椎", "環椎"], "軸椎（第2頚椎）": ["頚椎", "軸椎"], "舟状骨": ["舟状骨", "手根骨"],
}
for carpal in ("有頭骨", "有鈎骨", "月状骨", "豆状骨", "大菱形骨", "小菱形骨", "三角骨"):
    CATEGORY[carpal] = [carpal, "手根骨"]
DIGIT = {"thumb": "母指", "index finger": "示指", "middle finger": "中指", "ring finger": "薬指", "little finger": "小指",
         "big toe": "母趾", "second toe": "第2趾", "third toe": "第3趾", "fourth toe": "第4趾", "little toe": "小趾"}
PHAL = {"proximal": "基節骨", "middle": "中節骨", "distal": "末節骨"}


def side_of(name):
    n = name.lower()
    if re.search(r"\bright\b", n):
        return "右"
    if re.search(r"\bleft\b", n):
        return "左"
    return ""


def bone_ja(name):
    n = re.sub(r"\b(right|left)\b ?", "", name.lower()).strip()
    s = side_of(name)
    if n in BONE:
        ja = BONE[n]
        return s + ja, CATEGORY.get(ja, [ja])
    m = re.fullmatch(r"(\w+) (rib|costal cartilage|metacarpal bone|metatarsal bone)", n)
    if m and m.group(1) in ORD:
        k = ORD[m.group(1)]
        ja = {"rib": f"第{k}肋骨", "costal cartilage": f"第{k}肋軟骨", "metacarpal bone": f"第{k}中手骨", "metatarsal bone": f"第{k}中足骨"}[m.group(2)]
        cat = {"rib": ["肋骨", ja], "costal cartilage": ["肋骨", "肋軟骨"], "metacarpal bone": ["中手骨", ja], "metatarsal bone": ["中足骨", ja]}[m.group(2)]
        return s + ja, cat
    m = re.fullmatch(r"(\w+) (cervical|thoracic|lumbar) vertebra", n)
    if m and m.group(1) in ORD:
        reg = {"cervical": "頚椎", "thoracic": "胸椎", "lumbar": "腰椎"}[m.group(2)]
        return f"第{ORD[m.group(1)]}{reg}", [reg]
    if n.startswith("intervertebral disk"):
        return "椎間円板", []
    m = re.fullmatch(r"(proximal|middle|distal) phalanx of (.+)", n)
    if m and m.group(2) in DIGIT:
        d = DIGIT[m.group(2)]
        foot = "趾" in d
        return f"{s}{d}の{PHAL[m.group(1)]}", ["趾骨" if foot else "指骨", PHAL[m.group(1)]]
    if n.startswith("navicular bone of"):
        return f"{s}舟状骨（足）", ["舟状骨", "足根骨"]
    if n.startswith("sesamoid bone of"):
        return f"{s}種子骨（足）", []
    if "tooth" in n:
        return s + "歯", []
    if n.startswith("gingiva"):
        return "歯肉", []
    return None, []


pack_ja = {s["nameEN"]: s["nameJA"]
           for f in (ROOT.parent / "Acu-Echo/Content/AnatomyPacks").glob("*/manifest.json")
           for s in json.loads(f.read_text())["structures"] if s.get("nameJA")}

out = {}
# 筋: 筋の索引のメッシュ名 → 筋名
for m in index:
    for side, key in (("右", "parts_right"), ("左", "parts_left")):
        for part in m.get(key) or []:
            out[part.lower()] = {"ja": f"{m['cleanName']}（{side}）", "kind": "muscle", "categories": [], "muscle_id": m["id"]}
# 骨
for p in atlas["parts"]:
    if p["name"].lower() in out:
        continue
    ja, cats = bone_ja(legacy_name(p["name"])) if p["system"] == "skeletal" else (None, [])
    if ja:
        out[p["name"].lower()] = {"ja": ja, "kind": "bone", "categories": cats}
        continue
    # それ以外は Acu-Echo のパックの日本語名を使う
    if p["name"] in pack_ja:
        side = {".r": "（右）", ".l": "（左）"}.get(p["name"][-2:], "")
        kind = "bone" if p["system"] == "skeletal" else "other"
        out[p["name"].lower()] = {"ja": pack_ja[p["name"]] + side, "kind": kind, "categories": []}
# 神経
for p in nerves:
    nm = master.get(p["nerve_id"])
    if nm:
        side = {"r": "（右）", "l": "（左）"}.get(p["side"], "")
        out[f"nerve:{p['id']}".lower()] = {"ja": (p.get("name_ja") or nm["name_ja"]) + side, "kind": "nerve", "categories": [], "nerve_id": p["nerve_id"]}

(APP / "structure_names_ja.json").write_text(json.dumps(out, ensure_ascii=False, indent=0), encoding="utf-8")
sk = [p for p in atlas["parts"] if p["system"] == "skeletal"]
print("骨:", sum(1 for p in sk if p["name"].lower() in out), "/", len(sk), " 筋:", sum(1 for v in out.values() if v["kind"] == "muscle"), " 神経:", sum(1 for v in out.values() if v["kind"] == "nerve"))
print("日本語名の無い骨(例):", [p["name"] for p in sk if p["name"].lower() not in out][:12])
