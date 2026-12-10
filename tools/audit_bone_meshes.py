"""起始・停止の文章に出てくる骨が、3Dで表示する骨のメッシュ(bones_right / bones_left)に全て入っているかを、メッシュ単位で監査する。

audit_attachments.py は骨の分類名(チップ)で比べるが、こちらは文章から期待されるメッシュを独立に読み取って比べる:
  ・骨の名前・部位名(例: 肩峰→肩甲骨、乳様突起→側頭骨、上顆→上肢なら上腕骨・下肢なら大腿骨)
  ・番号(第2〜5肋骨、第7〜12肋軟骨、第5頚椎〜第2胸椎、第7胸椎以下、第2、3中手骨)
  ・指・趾の骨の段(基節骨・中節骨・末節骨)
  ・左右で骨の数が揃っているか、アトラスに無いメッシュ名が無いか
使い方: python3 tools/audit_bone_meshes.py   (Acu-muscle/ で実行。不足が無ければ終了コード 0)
"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
BOOK = Path(sys.argv[1]) if len(sys.argv) > 1 else APP / "muscle_book.json"   # 引数で別の事典(例: 修正前)を監査できる
book = json.load(open(BOOK))
atlas = {p["name"] for p in json.load(open(APP / "AtlasWeb/models/atlas.json"))["parts"]}
ORD = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]


def vert(region, n):
    if region == "c":
        return {1: "Atlas", 2: "Axis"}.get(n) or f"{ORD[n - 1].capitalize()} cervical vertebra"
    return f"{ORD[n - 1].capitalize()} {'thoracic' if region == 't' else 'lumbar'} vertebra"


def cartilage(n):
    return f"R {ORD[n - 1]} costal cartilage" if n <= 7 else ("R seventh costal cartilage" if n <= 10 else f"R {ORD[n - 1]} rib")


def nums(spec):
    out = []
    for a, b in re.findall(r"(\d+)(?:\s*[〜~～]\s*第?\s*(\d+))?", spec):
        out += list(range(int(a), int(b or a) + 1))
    return out


REG = {"頚": "c", "頸": "c", "胸": "t", "腰": "l"}
LIM = {"c": 7, "t": 12, "l": 5}
ORDER = [("c", n) for n in range(1, 8)] + [("t", n) for n in range(1, 13)] + [("l", n) for n in range(1, 6)]


def expected(text, upper):
    """文章 → 期待されるメッシュ(右側。R は 'Right' に置き換える)の集合のリスト(どれか1つ入っていればよい集合の並び)"""
    req = []
    t = text
    # 部位名・骨名 → メッシュ
    FAMILY = [
        (r"肩甲骨|肩甲棘|肩峰|烏口突起|棘上窩|棘下窩|肩甲下窩|関節上結節|関節下結節|肩甲骨下角", ["R scapula"]),
        (r"上腕骨|大結節|小結節|結節間溝|三角筋粗面", ["R humerus"]),
        (r"橈骨", ["R radius"]), (r"尺骨|肘頭|鈎状突起", ["R ulna"]), (r"鎖骨(?!下筋)", ["R clavicle"]),
        (r"大腿骨|大転子|小転子|殿筋粗面|粗線|転子窩|転子間稜", ["R femur"]),
        (r"膝蓋骨", ["R patella"]), (r"脛骨", ["R tibia"]), (r"腓骨(?!筋)", ["R fibula"]), (r"踵骨", ["R calcaneus"]),
        (r"腸骨|恥骨|坐骨", ["R hip bone"]), (r"仙骨", ["Sacrum"]), (r"尾骨", ["Coccyx"]),
        (r"胸骨柄", ["Manubrium"]), (r"胸骨体", ["Body of sternum"]), (r"剣状突起", ["Xiphoid process"]),
        (r"胸骨(?!柄|体|舌骨|甲状)", ["Manubrium", "Body of sternum", "Xiphoid process"]),
        (r"下顎", ["Mandible"]), (r"上顎骨", ["R maxilla"]), (r"頬骨", ["R zygomatic bone"]), (r"側頭骨|乳様突起|乳突切痕|(?<!橈骨)(?<!尺骨)茎状突起", ["R temporal bone"]),
        (r"後頭骨|外後頭隆起|上項線|下項線", ["Occipital bone"]), (r"前頭骨", ["Frontal bone"]), (r"頭頂骨", ["R parietal bone"]),
        (r"蝶形骨|翼状突起|翼突窩", ["Sphenoid bone"]), (r"舌骨", ["Hyoid bone"]), (r"甲状軟骨", ["Thyroid cartilage"]),
        (r"環椎(?!を除く)", ["Atlas"]), (r"軸椎", ["Axis"]),
        (r"豆状骨", ["R pisiform"]), (r"有鈎骨", ["R hamate"]), (r"大菱形骨", ["R trapezium"]), (r"小菱形骨", ["R trapezoid"]),
        (r"有頭骨", ["R capitate"]), (r"立方骨", ["R cuboid bone"]), (r"内側楔状骨", ["R medial cuneiform bone"]),
        (r"全楔状骨", ["R medial cuneiform bone"]), (r"全楔状骨", ["R intermediate cuneiform bone"]), (r"全楔状骨", ["R lateral cuneiform bone"]),
        (r"(内側|外側)上顆", ["R humerus"] if upper else ["R femur"]),
        (r"舟状骨", ["R scaphoid"] if upper else ["Navicular bone of right foot"]),
    ]
    for pat, meshes in FAMILY:
        if re.search(pat, t):
            req.append(set(meshes))
    # 肋骨・肋軟骨の番号
    for m in re.finditer(r"第\s*([\d〜~～、,\s]+?)\s*[）)]?\s*肋(骨|軟骨)", t):
        for n in nums(m[1]):
            if 1 <= n <= 12:
                req.append({f"R {ORD[n - 1]} rib"} if m[2] == "骨" else {cartilage(n)})
    if re.search(r"(?<!第\d)(?<![\d〜])肋軟骨", t) and not re.search(r"第[\d〜~～、,\s]+肋軟骨", t):
        req.append({cartilage(n) for n in range(1, 8)})
    # 椎骨: 範囲(第5頚椎〜第2胸椎)・以下(第7胸椎以下)・単独
    for m in re.finditer(r"第\s*(\d+)\s*(頚|頸|胸|腰)椎\s*[〜~～]\s*第\s*(\d+)\s*(頚|頸|胸|腰)椎", t):
        a, b = ORDER.index((REG[m[2]], int(m[1]))), ORDER.index((REG[m[4]], int(m[3])))
        req += [{vert(*ORDER[i])} for i in range(a, b + 1)]
    t2 = re.sub(r"第\s*\d+\s*(頚|頸|胸|腰)椎\s*[〜~～]\s*第\s*\d+\s*(頚|頸|胸|腰)椎", "", t)
    for m in re.finditer(r"第\s*(\d+)\s*(頚|頸|胸|腰)椎以下", t2):
        r = REG[m[2]]
        req += [{vert(r, n)} for n in range(int(m[1]), LIM[r] + 1)]
    for m in re.finditer(r"第\s*([\d〜~～、,\s]+?)\s*[）)]?\s*(頚|頸|胸|腰)椎(?!以下)", t2):
        r = REG[m[2]]
        req += [{vert(r, n)} for n in nums(m[1]) if 1 <= n <= LIM[r]]
    if re.search(r"全腰椎", t):
        req += [{vert("l", n)} for n in range(1, 6)]
    if re.search(r"全胸椎", t):
        req += [{vert("t", n)} for n in range(1, 13)]
    # 中手骨・中足骨の番号(第2、3中手骨 / 第2、第3中手骨 / 第2〜4中足骨)
    for m in re.finditer(r"第\s*([\d〜~～、,第\s]+?)\s*(中手骨|中足骨)", t):
        kind = "metacarpal" if m[2] == "中手骨" else "metatarsal"
        for n in nums(m[1].replace("第", "")):
            if 1 <= n <= 5:
                req.append({f"R {ORD[n - 1]} {kind} bone"})
    # 指・趾の骨の段
    for jp, en in (("基節骨", "Proximal"), ("中節骨", "Middle"), ("末節骨", "Distal")):
        if jp in t:
            req.append({"PHAL:" + en})
    return req


def covered(need, meshes):
    for n in need:
        if n.startswith("PHAL:"):
            if any(x.startswith(n[5:] + " phalanx") for x in meshes):
                return True
        elif n.replace("R ", "Right ", 1) in meshes or n in meshes:
            return True
    return False


problems = []
sys.path.insert(0, str(Path(__file__).resolve().parent))
import rebuild_bones as rb   # noqa: E402  付着骨ごとのメッシュの展開を使う(起始・停止を分けて調べる)

for m in book:
    name = rb.clean_key(m["name"])
    upper = m.get("four_region") == "上肢"
    toes = m.get("four_region") == "下肢"
    entry = rb.ATTACH.get(name)
    for side in ("right", "left"):
        bad = [b for b in m[f"bones_{side}"] if b not in atlas]
        if bad:
            problems.append((name, "3D", f"アトラスに無いメッシュ: {bad}"))
    if len(m["bones_right"]) != len(m["bones_left"]):
        problems.append((name, "3D", f"左右で骨の数が違う: 右{len(m['bones_right'])} 左{len(m['bones_left'])}"))
    for kind, tk, bk in (("起始", "origin", "origin_bones"), ("停止", "insertion", "insertion_bones")):
        kws = entry[bk] if entry else []
        # 別の事典を監査するときは、起始・停止を分けず、その事典の bones_right 全体で見る
        meshes = set(rb.expand(kws, m[tk], "right", name, toes)) if len(sys.argv) == 1 else set(m["bones_right"])
        for kw in kws if len(sys.argv) == 1 else []:
            if not rb.expand([kw], m[tk], "right", name, toes):
                problems.append((name, kind, f"付着骨「{kw}」が3Dのメッシュにならない"))
        for need in expected(m[tk], upper):
            if not covered(need, meshes):
                problems.append((name, kind, f"文章「{m[tk]}」の {sorted(need)} が3Dに無い"))
        if len(sys.argv) == 1 and not (meshes <= set(m["bones_right"])):
            problems.append((name, kind, "事典の bones_right が古い(rebuild_bones.py --write を実行)"))

for p in problems:
    print("■", *p)
print(f"\n監査対象: {len(book)}筋 / 不足: {len(problems)}件")
sys.exit(1 if problems else 0)
