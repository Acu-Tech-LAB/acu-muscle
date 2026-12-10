"""起始・停止の文章と、割り当てた骨(origin_bones/insertion_bones, bones_right)の整合を監査する。
使い方: python3 tools/audit_attachments.py  (Acu-muscle/ で実行)
"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
book = json.load(open(APP / "muscle_book.json"))

# 文章中のキーワード -> 期待される骨(アプリ内の骨カテゴリ名)
KW = [
    ("肩甲骨|肩甲棘|肩峰|烏口突起|棘上窩|棘下窩|肩甲下窩|関節上結節|関節下結節|肩甲骨下角|肩甲切痕", "肩甲骨"),
    ("上腕骨|大結節|小結節|結節間溝|三角筋粗面|内側上顆|外側上顆", "上腕骨"),
    ("橈骨", "橈骨"), ("尺骨|肘頭|鈎状突起", "尺骨"), ("鎖骨", "鎖骨"),
    ("大腿骨|大転子|小転子|殿筋粗面|粗線|内転筋結節", "大腿骨"),
    ("膝蓋骨|膝蓋靱帯|膝蓋靭帯", "膝蓋骨"),
    ("脛骨|ヒラメ筋線", "脛骨"), ("腓骨", "腓骨"), ("踵骨|アキレス|踵骨腱", "踵骨"),
    ("腸骨|腸骨稜|上前腸骨棘|下前腸骨棘|腸骨窩", "腸骨"),
    ("恥骨|恥骨結合", "恥骨"), ("坐骨|坐骨結節|坐骨棘", "坐骨"),
    ("仙骨", "仙骨"), ("尾骨", "尾骨"),
    ("胸骨|胸骨柄|胸骨体", "胸骨"), ("剣状突起", "剣状突起"),
    ("肋骨(?!面)|肋軟骨", "肋骨"),
    ("下顎骨|下顎枝|下顎角|オトガイ|筋突起|下顎", "下顎骨"), ("上顎骨", "上顎骨"),
    ("頬骨|頬骨弓", "頬骨"), ("側頭骨|乳様突起", "側頭骨"),
    ("後頭骨|外後頭隆起|上項線|下項線", "後頭骨"), ("前頭骨", "前頭骨"),
    ("蝶形骨|翼状突起", "蝶形骨"), ("舌骨", "舌骨"),
    ("環椎", "環椎"), ("軸椎", "軸椎"), ("頚椎|頸椎", "頚椎"), ("胸椎", "胸椎"), ("腰椎", "腰椎"),
    ("豆状骨", "豆状骨"), ("有鈎骨", "有鈎骨"), ("舟状骨", "舟状骨"), ("大菱形骨", "大菱形骨"),
    ("楔状骨", "楔状骨"), ("立方骨", "立方骨"),
    ("中手骨", "中手骨"), ("中足骨", "中足骨"),
    ("基節骨", "基節骨"), ("中節骨", "中節骨"), ("末節骨", "末節骨"), ("趾骨|指骨", "指趾骨"),
]
RIB_RE = re.compile(r"第\s*(\d+)(?:\s*[〜~～ー-]\s*(\d+))?\s*肋骨")

def expected(text):
    s = set()
    for pat, bone in KW:
        if re.search(pat, text):
            s.add(bone)
    return s

PHAL = {"基節骨", "中節骨", "末節骨", "指趾骨"}
SPINE_SUB = {"環椎": "頚椎", "軸椎": "頚椎"}
def norm_assigned(bones):
    out = set()
    for b in bones:
        out.add(b)
        if re.fullmatch(r"第\d+肋骨", b): out.add("肋骨")
        if re.fullmatch(r"第\d+中手骨", b): out.add("中手骨")
        if re.fullmatch(r"第\d+中足骨", b): out.add("中足骨")
        if b in ("寛骨", "骨盤"): out.update(["腸骨", "恥骨", "坐骨"])
        if b in ("胸骨体", "胸骨柄"): out.add("胸骨")
        if b in ("指骨", "趾骨"): out.update(PHAL)
        if b in SPINE_SUB: out.add(SPINE_SUB[b])
        if b == "舟状骨(足)": out.add("舟状骨")
    return out
SOFT = re.compile(r"腱中心|白線|会陰体|会陰腱中心|尿道|陰茎|腱膜|靭帯|靱帯|筋膜|腱|膜")

issues = []
for m in book:
    for kind, text_key, bone_key in (("起始", "origin", "origin_bones"), ("停止", "insertion", "insertion_bones")):
        text = m[text_key]; assigned = m.get(bone_key, [])
        exp = expected(text); got = norm_assigned(assigned)
        exp_n = set(exp)
        if "頚椎" in exp_n and (got & {"環椎", "軸椎"}): exp_n.discard("頚椎") if (exp_n & {"環椎","軸椎"}) else None
        missing = sorted(b for b in exp_n - got if not (b == "頚椎" and got & {"環椎", "軸椎"}))
        extra = sorted(b for b in got - exp if b not in {"肋骨"} or "肋" not in text)
        # 番号付き肋骨・中手骨が文章どおりなら過剰扱いしない
        extra = [b for b in extra if not (re.fullmatch(r"第\d+(肋骨|中手骨|中足骨)", b) and re.search(b[1:-2] if False else r"第", text))]
        extra = [b for b in extra if not (b in PHAL and exp & PHAL) and not (b == "中手骨" and "中手骨" in exp) and not (b=="胸骨体" and "胸骨" in exp)]
        if SOFT.search(text) and not exp: kind_soft = True
        if missing or extra:
            issues.append((m["name"], kind, text, assigned, missing, extra))

    # 肋骨番号の検査
    for kind, text_key, bone_key in (("起始", "origin", "origin_bones"), ("停止", "insertion", "insertion_bones")):
        if "肋骨" in m.get(bone_key, []) and RIB_RE.search(m[text_key]):
            issues.append((m["name"], kind, m[text_key], m[bone_key], ["肋骨の番号が文章にあるが『肋骨』のまま"], []))

# 3Dメッシュ名の問題(固定の代表メッシュ)
for m in book:
    r = m.get("bones_right", [])
    if "尾骨" in m["bones"] and not any("Coccyx" in x for x in r):
        issues.append((m["name"], "3D", "", m["bones"], ["尾骨のメッシュ無し(仙骨で代用)"], []))
    if "楔状骨" in m["bones"]:
        issues.append((m["name"], "3D", m["insertion"], m["bones"], ["楔状骨が内側・外側の両方になる"], []))

print(f"監査対象: {len(book)}筋 / 指摘: {len(issues)}件\n")
by = {}
for name, kind, text, assigned, missing, extra in issues:
    by.setdefault(name, []).append((kind, text, assigned, missing, extra))
for name, rows in by.items():
    print(f"■ {name}")
    for kind, text, assigned, missing, extra in rows:
        print(f"   [{kind}] 文章: {text}")
        print(f"        割当: {assigned}")
        if missing: print(f"        不足: {missing}")
        if extra:   print(f"        過剰: {extra}")
print(f"\n指摘のある筋: {len(by)}/{len(book)}")
