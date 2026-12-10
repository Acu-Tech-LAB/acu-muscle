"""筋肉 → 骨(起始・停止)の対応を再生成し、3つのデータへ反映する。

使い方 (Acu-muscle/ で実行):
    python3 tools/rebuild_bones.py          # 変更内容だけ表示(書き込まない)
    python3 tools/rebuild_bones.py --write  # muscle_book.json / muscle_mesh_index.json / muscle_viewer.html に反映

generate_complete_muscle_bones.py の対応表(ANATOMICAL_MAP)を土台にして、
  ・肋骨/椎骨は起始・停止の文章から番号を読み取る(例: 第9〜12肋骨 → 第9〜12肋骨のメッシュ)
  ・指骨/趾骨は指ごと(母指・小指など)に絞る
  ・楔状骨は内側・中間・外側を区別する
  ・骨に付かない付着(皮膚・腱膜・靭帯)は骨の対応から外す
  ・文章のほうが誤っている筋(広頚筋の起始・停止の逆転)は文章も直す
"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
BOOK = APP / "muscle_book.json"
INDEX = APP / "AtlasWeb/muscle_mesh_index.json"
VIEWER = APP / "AtlasWeb/muscle_viewer.html"
ATLAS = APP / "AtlasWeb/models/atlas.json"
LEGACY = ROOT / "generate_complete_muscle_bones.py"
WRITE = "--write" in sys.argv

# ---- メッシュ名の解決(切り出したモジュール)と、付着骨の対応表(正本: data/muscle_attachment_map.json) ----
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
import mesh_names
legacy_resolve = mesh_names.resolve_mesh_names
ALL_PARTS = set(mesh_names.all_skeletal_parts)
ATTACH = json.loads((ROOT / "data/muscle_attachment_map.json").read_text(encoding="utf-8"))["muscles"]

# 付着骨の対応は data/muscle_attachment_map.json を編集する(以前ここにあった上書き辞書は JSON へ移した)
# 筋の文章そのものが逆になっている筋(教科書: 広頚筋 起始=胸部上部の皮下組織 / 停止=下顎骨下縁)
TEXT_FIXES = {
    "小菱形筋": {"origin": "第6、7頚椎棘突起"},
    "広頚筋": {"origin": "胸部上部の皮下組織（大胸筋・三角筋の筋膜）", "insertion": "下顎骨の下縁、口角周囲の皮膚"},
}
# 椎骨・肋骨の番号を文章から読まず、領域全体を示す筋

ORD = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]
FINGERS = ["thumb", "index finger", "middle finger", "ring finger", "little finger"]
TOES = ["big toe", "second toe", "third toe", "fourth toe", "little toe"]


def noparse(name):
    """椎骨・肋骨の番号を文章から読まず、領域全体を示す筋"""
    return ATTACH.get(name, {}).get("parse_vertebra_rib_numbers") is False


def side_prefix(side):
    return "Right" if side == "right" else "Left"


def cervical(n):
    return {1: "Atlas", 2: "Axis"}.get(n) or f"{ORD[n - 1].capitalize()} cervical vertebra"


def thoracic(n):
    return f"{ORD[n - 1].capitalize()} thoracic vertebra"


def lumbar(n):
    return f"{ORD[n - 1].capitalize()} lumbar vertebra"


def parse_numbers(spec):
    nums = []
    for tok in re.split(r"[、,，\s]+", spec.strip()):
        if not tok:
            continue
        m = re.fullmatch(r"(\d+)[〜~～](\d+)", tok)
        if m:
            nums += list(range(int(m[1]), int(m[2]) + 1))
        elif tok.isdigit():
            nums.append(int(tok))
    return nums


RIB_RE = re.compile(r"第\s*([\d〜~～、,\s]+?)\s*[）)]?\s*肋(?:骨|軟骨)")
VERT_RE = re.compile(r"第\s*([\d〜~～、,\s]+?)\s*[）)]?\s*(頚|頸|胸|腰)椎")


def rib_numbers(text):
    out = []
    for m in RIB_RE.finditer(text):
        out += [n for n in parse_numbers(m[1]) if 1 <= n <= 12]
    return sorted(set(out))


CARTILAGE_RE = re.compile(r"第\s*([\d〜~～、,\s]+?)\s*[）)]?\s*肋軟骨")


def cartilage_numbers(text):
    out = []
    for m in CARTILAGE_RE.finditer(text):
        out += [n for n in parse_numbers(m[1]) if 1 <= n <= 12]
    return sorted(set(out))


def costal_cartilage(P, nums):
    """肋軟骨のメッシュ。アトラスには第1〜7肋軟骨があり、第8〜10肋軟骨は第7肋軟骨のメッシュ(肋骨弓)に含まれる。
    第11・12肋骨の先端は軟骨が小さく、メッシュが無い(肋骨で示す)"""
    out = []
    for n in nums:
        if n <= 7:
            out.append(f"{P} {ORD[n - 1]} costal cartilage")
        elif n <= 10:
            out.append(f"{P} seventh costal cartilage")
        else:
            out.append(f"{P} {ORD[n - 1]} rib")
    return out


def vertebra_numbers(text, region):
    out = []
    for m in VERT_RE.finditer(text):
        kind = {"頚": "c", "頸": "c", "胸": "t", "腰": "l"}[m[2]]
        if kind == region:
            out += parse_numbers(m[1])
    lim = {"c": 7, "t": 12, "l": 5}[region]
    return sorted({n for n in out if 1 <= n <= lim})


def finger_set(text, toes, name):
    names = TOES if toes else FINGERS
    thumb, little = names[0], names[-1]
    # 筋名で指が決まる筋(例: 長母指屈筋=母指, 小指外転筋=小指, 示指伸筋=示指)
    if re.search(r"母[指趾]", name):
        return [thumb]
    if re.search(r"小[指趾]", name):
        return [little]
    if "示指" in name:
        return [names[1]]
    if "底側骨間筋" in name:
        return names[2:]
    # 文章に指の指定がある場合
    kw = ("母趾", "小趾") if toes else ("母指", "小指")
    if kw[0] in text:
        return [thumb]
    if kw[1] in text:
        return [little]
    if re.search(r"第\s*2\s*[〜~～]\s*5", text) or re.search(r"(長|短|浅|深|総)[指趾]|足底方形筋", name):
        return names[1:]   # 第2〜5指(趾)
    return names


def expand(bones, text, side, name, toes):
    """骨キーワード列 → アトラスのメッシュ名(重複なし)"""
    P = side_prefix(side)
    out = []
    pending_legacy = []
    for kw in bones:
        kw = kw.strip()
        m = re.fullmatch(r"([CTL])(\d+)", kw)
        num = re.fullmatch(r"第(\d+)(肋骨|肋軟骨|中手骨|中足骨)", kw)
        digits = re.fullmatch(r"(基節骨|中節骨|末節骨)\[([\d,]+)\]", kw)
        if m:  # 椎骨を直接指定: T12, L1 …
            out.append({"C": cervical, "T": thoracic, "L": lumbar}[m[1]](int(m[2])))
        elif num:  # 番号を直接指定: 第3中手骨, 第5肋軟骨 …
            n = int(num[1])
            out += {"肋骨": lambda: [f"{P} {ORD[n - 1]} rib"], "肋軟骨": lambda: costal_cartilage(P, [n]),
                    "中手骨": lambda: [f"{P} {ORD[n - 1]} metacarpal bone"], "中足骨": lambda: [f"{P} {ORD[n - 1]} metatarsal bone"]}[num[2]]()
        elif digits:  # 指(趾)を番号で指定: 基節骨[2,4,5] (1=母指/母趾 … 5=小指/小趾)
            lvl = {"基節骨": "Proximal", "中節骨": "Middle", "末節骨": "Distal"}[digits[1]]
            names = TOES if toes else FINGERS
            out += [f"{lvl} phalanx of {side} {names[int(i) - 1]}" for i in digits[2].split(",")]
        elif kw == "肋軟骨":
            nums = cartilage_numbers(text) or ATTACH.get(name, {}).get("cartilage_default") or range(1, 8)
            out += costal_cartilage(P, nums)
        elif kw == "肋骨":
            nums = [] if noparse(name) else rib_numbers(text)
            nums = nums or ATTACH.get(name, {}).get("rib_default") or range(1, 13)
            out += [f"{P} {ORD[n - 1]} rib" for n in nums]
        elif kw in ("頚椎", "胸椎", "腰椎"):
            reg = {"頚椎": "c", "胸椎": "t", "腰椎": "l"}[kw]
            nums = [] if noparse(name) else vertebra_numbers(text, reg)
            full = {"c": range(1, 8), "t": range(1, 13), "l": range(1, 6)}[reg]
            fn = {"c": cervical, "t": thoracic, "l": lumbar}[reg]
            out += [fn(n) for n in (nums or full)]
        elif kw == "胸骨柄":
            out.append("Manubrium")
        elif kw == "楔状骨":
            out += [f"{P} medial cuneiform bone", f"{P} intermediate cuneiform bone", f"{P} lateral cuneiform bone"]
        elif kw == "内側楔状骨":
            out.append(f"{P} medial cuneiform bone")
        elif kw == "中手骨":
            out += [f"{P} {ORD[i]} metacarpal bone" for i in range(5)]
        elif kw == "中足骨":
            out += [f"{P} {ORD[i]} metatarsal bone" for i in range(5)]
        elif kw in ("基節骨", "中節骨", "末節骨", "指骨", "趾骨"):
            lvl = {"基節骨": ["Proximal"], "中節骨": ["Middle"], "末節骨": ["Distal"], "指骨": ["Proximal"], "趾骨": ["Proximal"]}[kw]
            for f in finger_set(text, toes, name):
                for l in lvl:
                    out.append(f"{l} phalanx of {side} {f}")
        elif kw == "手根骨":
            out += [f"{P} {x}" for x in ("scaphoid", "lunate", "triquetral", "pisiform", "trapezium", "trapezoid", "capitate", "hamate")]
        elif kw == "尾骨":
            out.append("Coccyx")  # BodyParts3D の Sacrum から切り出した尾骨(tools/split_coccyx.py)
        else:
            pending_legacy.append(kw)
    if pending_legacy:
        out += legacy_resolve(pending_legacy, side)
    return list(dict.fromkeys(mesh_names.NEW_NAME[p] for p in out if p in ALL_PARTS))


def display_name(b):
    """事典の骨別索引に出す名前。細かい指定(T12, 内側楔状骨など)は3Dメッシュ側だけで使う"""
    if re.fullmatch(r"C\d", b):
        return "頚椎"
    if re.fullmatch(r"T\d+", b):
        return "胸椎"
    if re.fullmatch(r"L\d", b):
        return "腰椎"
    if re.fullmatch(r"(第\d+)?肋軟骨", b):   # 肋骨は肋硬骨と肋軟骨からなる(チップは「肋骨」)
        return "肋骨"
    m = re.fullmatch(r"(基節骨|中節骨|末節骨)\[[\d,]+\]", b)
    if m:
        return m[1]
    return {"胸骨柄": "胸骨", "内側楔状骨": "楔状骨"}.get(b, b)


def display_list(bones):
    return list(dict.fromkeys(display_name(b) for b in bones))


def clean_key(n):
    c = n.split("\n")[0].strip()
    c = re.sub(r"[\(（].*?[\)）]", "", c).strip()
    return c or n.strip()


def lookup(name):
    e = ATTACH.get(clean_key(name))
    return (e["origin_bones"], e["insertion_bones"]) if e else None


def build(m):
    ck = clean_key(m["name"])
    pair = lookup(m["name"])
    if pair is None:
        return None
    o_b, i_b = pair
    fix = TEXT_FIXES.get(ck, {})
    o_text = fix.get("origin", m["origin"])
    i_text = fix.get("insertion", m["insertion"])
    res = {"origin": o_text, "insertion": i_text, "origin_bones": display_list(o_b), "insertion_bones": display_list(i_b)}
    res["bones"] = list(dict.fromkeys(res["origin_bones"] + res["insertion_bones"]))
    for side in ("right", "left"):
        toes = m.get("four_region") == "下肢"
        meshes = expand(o_b, o_text, side, ck, toes) + expand(i_b, i_text, side, ck, toes)
        res[f"bones_{side}"] = list(dict.fromkeys(meshes))
    return res


CORR = json.loads((ROOT / "tools/corrections.json").read_text(encoding="utf-8"))
CROSS_PATH = ROOT / "tools/crosscheck_result.json"
SCHEMA_VERSION = "1.1.0"
MESH_PATH = ROOT / "data/mesh_status.json"
MESH = json.loads(MESH_PATH.read_text(encoding="utf-8"))


def toe_terms(s):
    """下肢の筋は解剖学用語の「趾」を使う(例: 母指 → 母趾、第2〜5指 → 第2〜5趾)"""
    s = s.replace("指", "趾")
    return s.replace("趾背腱膜（趾背腱膜）", "趾背腱膜").replace("鶩足", "鵞足")


def apply_corrections(book):
    by_name = {}
    for key, c in CORR["corrections"].items():
        by_name[key] = c
        if c["fields"].get("name"):
            by_name[c["fields"]["name"]] = c
    cross = json.loads(CROSS_PATH.read_text(encoding="utf-8")) if CROSS_PATH.exists() else {}
    for m in book:
        key_name = m["name"]
        corr = by_name.get(key_name)
        # 下肢の用語統一(修正データより先に行い、修正データの記載を優先する)
        if m.get("four_region") == "下肢":
            for k in ("name", "origin", "insertion", "action", "innervation"):
                m[k] = toe_terms(m[k])
        for k in ("origin", "insertion", "action", "innervation"):
            m[k] = m[k].replace("鶩足", "鵞足")
        if corr:
            m.update(corr["fields"])
        ck = clean_key(m["name"])
        disputed = CORR["disputed"].get(ck)
        cr = cross.get(m["id"], {})
        notes = []
        if corr:
            notes.append("修正: " + corr["note"])
        if disputed:
            status, notes = "draft", notes + ["判断保留: " + disputed]
        elif corr and corr["basis"] == "knowledge":
            status = "draft"
        elif cr.get("status") == "nosource":
            status = "draft"
            notes.append("公開資料から取得できなかった。教科書で確認")
        else:
            status = "source_checked"
            if cr.get("status") == "diff" and not corr:
                notes.append("資料との差は略記・併記による表記ゆれ(目視で確認)")
        m["review_status"] = status          # draft / source_checked / anatomy_reviewed(教科書で確認済み)
        m["review_notes"] = notes
        m["source_refs"] = cr.get("sources", [])
        m["schema_version"] = SCHEMA_VERSION
        ms = MESH["muscles"].get(ck)
        m["mesh_status"] = ms["status"] if ms else "ok"
        m["mesh_note"] = ms["note"] if ms else ""


def main():
    book = json.loads(BOOK.read_text(encoding="utf-8"))
    apply_corrections(book)
    changes = []
    new = {}
    for m in book:
        r = build(m)
        if r is None:
            print("⚠️ 未対応:", m["name"])
            continue
        new[m["id"]] = r
        b_old, b_new = set(m.get("bones_right", [])), set(r["bones_right"])
        if b_old != b_new or m["origin"] != r["origin"] or m["insertion"] != r["insertion"]:
            changes.append((clean_key(m["name"]), sorted(b_old - b_new), sorted(b_new - b_old), m["origin"] != r["origin"]))

    print(f"対象 {len(book)}筋 / 3D表示の骨が変わる筋 {len(changes)}")
    lines = []
    for name, rem, add, txt in changes:
        lines.append(f"■ {name}" + ("  [起始・停止の文章も修正]" if txt else ""))
        if rem:
            lines.append("   外す: " + ", ".join(rem))
        if add:
            lines.append("   足す: " + ", ".join(add))
    report = "\n".join(lines)
    (ROOT / "tools/bone_mapping_changes.txt").write_text(report + "\n", encoding="utf-8")
    print(report[:3000])

    if not WRITE:
        print("\n(--write を付けると反映します)")
        return

    keys = ["origin", "insertion", "origin_bones", "insertion_bones", "bones", "bones_right", "bones_left"]
    for m in book:
        if m["id"] in new:
            m.update({k: new[m["id"]][k] for k in keys})
    BOOK.write_text(json.dumps(book, ensure_ascii=False, indent=2), encoding="utf-8")

    by_id = {b["id"]: b for b in book}

    def sync(m):
        b = by_id[m["id"]]
        m.update({k: new[m["id"]][k] for k in keys})
        m["name"] = b["name"]
        m["cleanName"] = clean_key(b["name"])
        m["innervation"] = b["innervation"]
        m["action"] = b["action"]
        m["mesh_status"] = b["mesh_status"]
        m["mesh_note"] = b["mesh_note"]
        ov = MESH["muscles"].get(clean_key(b["name"]), {}).get("parts_override")
        if ov:
            m["parts_right"], m["parts_left"] = ov["parts_right"], ov["parts_left"]
        if b["mesh_status"] == "unavailable":
            entry = MESH["muscles"][clean_key(b["name"])]
            if "replaced_parts" not in entry and (m["parts_right"] or m["parts_left"]):
                entry["replaced_parts"] = {"parts_right": m["parts_right"], "parts_left": m["parts_left"]}
            m["parts_right"], m["parts_left"] = [], []

    raw = INDEX.read_text(encoding="utf-8")
    idx = json.loads(raw)
    for m in idx["muscles"]:
        if m["id"] in new:
            sync(m)
    indent = 2 if raw.startswith("{\n") else None
    INDEX.write_text(json.dumps(idx, ensure_ascii="\\u" in raw, indent=indent), encoding="utf-8")

    if not VIEWER.exists():   # 旧ビューアは3Dスタジオに統合して廃止(索引は muscle_mesh_index.json を読む)
        MESH_PATH.write_text(json.dumps(MESH, ensure_ascii=False, indent=1), encoding="utf-8")
        print("反映しました: muscle_book.json / muscle_mesh_index.json")
        return
    html = VIEWER.read_text(encoding="utf-8")
    head = "const MUSCLE_CATALOG = "
    i = html.index(head)
    j = html.index(";\n", i)
    cat = json.loads(html[i + len(head):j])
    for m in cat["muscles"]:
        if m["id"] in new:
            sync(m)
    VIEWER.write_text(html[:i + len(head)] + json.dumps(cat, ensure_ascii=True) + html[j:], encoding="utf-8")
    MESH_PATH.write_text(json.dumps(MESH, ensure_ascii=False, indent=1), encoding="utf-8")
    print("反映しました: muscle_book.json / muscle_mesh_index.json / muscle_viewer.html")


if __name__ == "__main__":
    main()
