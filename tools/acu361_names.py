#!/usr/bin/env python3
"""筋・骨の名前を Acu361 の構造名に対応付けて、muscle_mesh_index.json と muscle_book.json を書き換える。

右側の名前(「.r」を除いた形)を下の表に持ち、左側は「.l」にする。正中の構造は左右とも同じ。
何度実行しても同じ結果になる。使い方: python3 tools/acu361_names.py
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi" / "Kishi-Teishi"


def _m(*names):
    return [n + " muscle" for n in names]


# 筋ID(番号) → 3Dに出す構造
PARTS = {
    1: ["Clavicular head of pectoralis major muscle", "Sternocostal head of pectoralis major muscle"],
    2: _m("Pectoralis minor"), 3: _m("Subclavius"), 4: _m("Serratus anterior"),
    5: ["External intercostal muscles"], 6: ["Internal intercostal muscles"], 7: ["Innermost intercostal muscles"],
    9: _m("Transversus thoracis"), 10: ["Levatores breves costarum", "Levatores longi costarum"], 11: ["Diaphragm"],
    12: _m("Rectus abdominis"), 13: _m("Pyramidalis"), 14: _m("External abdominal oblique"),
    15: _m("Internal abdominal oblique"), 16: _m("Transversus abdominis"), 17: _m("Quadratus lumborum"),
    18: _m("Pubococcygeus"), 19: _m("Iliococcygeus"), 20: _m("Coccygeus"), 21: ["External anal sphincter"],
    26: ["Ascending part of trapezius muscle", "Descending part of trapezius muscle", "Transverse part of trapezius muscle"],
    27: _m("Latissimus dorsi"), 28: ["Levator scapulae"], 29: _m("Rhomboid minor"), 30: _m("Rhomboid major"),
    31: _m("Serratus posterior superior"), 32: _m("Serratus posterior inferior"), 33: _m("Splenius capitis", "Splenius colli"),
    34: _m("Iliocostalis colli", "Iliocostalis lumborum", "Iliocostalis thoracis"),
    35: _m("Longissimus capitis", "Longissimus colli", "Longissimus thoracis"),
    36: _m("Spinalis capitis", "Spinalis colli", "Spinalis thoracis"),
    37: _m("Semispinalis colli", "Semispinalis thoracis"),
    38: _m("Multifidus colli", "Multifidus thoracis", "Multifidus lumborum"), 39: ["Rotatores"],
    40: _m("Rectus posterior minor capitis"), 41: _m("Rectus posterior major capitis"),
    42: _m("Obliquus superior capitis"), 43: _m("Obliquus inferior capitis"),
    44: _m("Supraspinatus"), 45: _m("Infraspinatus"), 46: _m("Teres minor"),
    47: ["Acromial part of deltoid muscle", "Clavicular part of deltoid muscle", "Scapular spinal part of deltoid muscle"],
    48: _m("Subscapularis"), 49: _m("Teres major"), 50: _m("Coracobrachialis"),
    51: ["Long head of biceps brachii", "Short head of biceps brachii"], 52: _m("Brachialis"),
    53: ["Lateral head of triceps brachii", "Long head of triceps brachii", "Medial head of triceps brachii"],
    54: _m("Anconeus"), 55: ["Superficial head of pronator teres", "Deep head of pronator teres"],
    56: ["Flexor carpi radialis"], 57: _m("Palmaris longus"),
    58: ["Humero-ulnar head of flexor digitorum superficialis", "Radial head of flexor digitorum superficialis"],
    59: ["Humeral head of flexor carpi ulnaris", "Ulnar head of flexor carpi ulnaris"],
    60: ["Flexor digitorum profundus"], 61: ["Flexor pollicis longus"], 62: ["Pronator quadratus"],
    63: _m("Brachioradialis"), 64: ["Extensor carpi radialis longus"], 65: ["Extensor carpi radialis brevis"],
    66: ["Extensor digitorum"], 67: ["Extensor digiti minimi"],
    68: ["Humeral head of extensor carpi ulnaris", "Ulnar head of extensor carpi ulnaris"], 69: ["Supinator"],
    70: ["Abductor pollicis longus"], 71: ["Extensor pollicis brevis"], 72: ["Extensor pollicis longus"],
    73: ["Extensor indicis"], 74: ["Abductor pollicis brevis"], 75: _m("Opponens pollicis"),
    76: ["Superficial head of flexor pollicis brevis", "Deep head of flexor pollicis brevis"],
    77: ["Oblique head of adductor pollicis", "Transverse head of adductor pollicis"],
    79: ["Abductor digiti minimi of hand"], 80: ["Flexor digiti minimi of hand"],
    81: ["Opponens digiti minimi muscle of hand"], 82: ["Lumbrical muscles of hand"], 83: ["Palmar interossei muscles"],
    84: ["Dorsal interossei muscles of hand"], 85: _m("Iliacus"), 86: ["Psoas major"],
    87: _m("Gluteus maximus"), 88: _m("Gluteus medius"), 89: _m("Gluteus minimus"),
    90: ["Tensor fasciae latae", "Iliotibial tract"], 91: _m("Piriformis"), 92: ["Obturator internus"],
    93: _m("Superior gemellus"), 94: _m("Inferior gemellus"), 95: _m("Quadratus femoris"), 96: _m("Sartorius"),
    97: _m("Rectus femoris"), 98: _m("Vastus lateralis"), 99: _m("Vastus intermedius"), 100: _m("Vastus medialis"),
    102: _m("Pectineus"), 103: ["Adductor longus"], 104: ["Adductor brevis"], 105: ["Adductor magnus"],
    106: _m("Gracilis"), 107: ["Obturator externus"], 108: ["Long head of biceps femoris"],
    109: ["Short head of biceps femoris"], 110: _m("Semitendinosus"), 111: _m("Semimembranosus"),
    112: _m("Tibialis anterior"), 113: ["Extensor hallucis longus"], 114: ["Extensor digitorum longus"],
    115: _m("Fibularis tertius"), 116: _m("Fibularis longus"), 117: _m("Fibularis brevis"),
    118: ["Medial head of gastrocnemius"], 119: ["Lateral head of gastrocnemius"],
    120: _m("Soleus") + ["Calcaneal tendon"], 121: _m("Plantaris"), 122: _m("Popliteus"), 123: _m("Tibialis posterior"),
    124: ["Flexor digitorum longus"], 125: ["Extensor digitorum brevis", "Extensor hallucis brevis"],
    126: ["Abductor hallucis"], 127: ["Flexor digitorum brevis"], 128: _m("Quadratus plantae"),
    129: ["Plantar interossei muscles"], 130: _m("Frontalis"), 131: _m("Occipitalis"),
    132: ["Orbital part of orbicularis oculi", "Palpebral part of orbicularis oculi"], 133: _m("Nasalis"),
    134: _m("Orbicularis oris"), 135: ["Levator labii superioris"], 136: _m("Zygomaticus major"),
    137: _m("Zygomaticus minor"), 138: _m("Risorius"), 139: ["Depressor anguli oris"], 140: ["Bucinator"],
    141: ["Superficial part of masseter", "Deep part of masseter"], 142: _m("Temporalis"),
    143: ["Superior head of lateral pterygoid muscle", "Inferior head of lateral pterygoid muscle"],
    144: _m("Medial pterygoid"), 145: ["Platysma"], 146: _m("Sternocleidomastoid"),
    147: ["Anterior belly of digastric muscle", "Posterior belly of digastric muscle", "Intermediate tendon of digastric muscle"],
    148: _m("Mylohyoid"), 149: _m("Stylohyoid"), 150: _m("Sternohyoid"), 151: _m("Omohyoid"), 152: _m("Sternothyroid"),
    153: _m("Thyrohyoid"), 154: _m("Scalenus anterior"), 155: _m("Scalenus medius"), 156: _m("Scalenus posterior"),
    157: _m("Longus colli"), 158: _m("Longus capitis"), 159: _m("Rectus anterior capitis"), 160: _m("Rectus lateralis capitis"),
}
# Acu361 に構造が無い筋: 8 肋下筋, 22〜25 会陰の筋, 78 短掌筋, 101 膝関節筋

ORD = "first second third fourth fifth sixth seventh eighth ninth tenth eleventh twelfth".split()
REGION = {"cervical": "C", "thoracic": "T", "lumbar": "L"}
CARPALS = {"scaphoid": "Scaphoid bone", "lunate": "Lunate bone", "triquetral": "Triquetrum bone", "pisiform": "Pisiform bone",
           "trapezium": "Trapezium bone", "trapezoid": "Trapezoid bone", "capitate": "Capitate bone", "hamate": "Hamate bone"}
HAND = ["thumb", "index finger", "middle finger", "ring finger", "little finger"]
FOOT = ["big toe", "second toe", "third toe", "fourth toe", "little toe"]
MIDLINE = {"Atlas": "Atlas (C1)", "Axis": "Axis (C2)", "Manubrium": "Manubrium of sternum"}


def bone_base(old):
    """旧アトラス(BodyParts3D)の右側の骨名 → Acu361 の名前(「.r」なし)。新しい名前はそのまま返す。"""
    old = re.sub(r"\.[rl]$", "", old)
    if old in MIDLINE:
        return MIDLINE[old]
    m = re.fullmatch(r"(\w+) (cervical|thoracic|lumbar) vertebra", old.lower())
    if m:
        return f"Vertebra {REGION[m.group(2)]}{ORD.index(m.group(1)) + 1}"
    m = re.fullmatch(r"(proximal|middle|distal) phalanx of (?:right|left) (.+)", old.lower())
    if m and m.group(2) in HAND + FOOT:
        row, where = (HAND, "hand") if m.group(2) in HAND else (FOOT, "foot")
        return f"{m.group(1).capitalize()} phalanx of {ORD[row.index(m.group(2))]} finger of {where}"
    if re.fullmatch(r"Navicular bone of (right|left) foot", old):
        return "Navicular bone"
    name = re.sub(r"^(Right|Left) ", "", old)
    if name != old:
        name = name[0].upper() + name[1:]
    if name.lower() in CARPALS:
        return CARPALS[name.lower()]
    m = re.fullmatch(r"(\w+) costal cartilage", name.lower())
    if m:
        return f"Costal cartilage of {m.group(1)} rib"
    return name


def legacy_name(name):
    """Acu361 の骨名 → 旧アトラス式の名前(日本語名とチップ名の組み立てに使う)。"""
    side = {".r": "right", ".l": "left"}.get(name[-2:], "")
    base = name[:-2] if side else name
    for old, new in MIDLINE.items():
        if base == new:
            return old
    m = re.fullmatch(r"Vertebra ([CTL])(\d+)", base)
    if m:
        region = {v: k for k, v in REGION.items()}[m.group(1)]
        return f"{ORD[int(m.group(2)) - 1].capitalize()} {region} vertebra"
    m = re.fullmatch(r"(Proximal|Middle|Distal) phalanx of (\w+) finger of (hand|foot)", base)
    if m:
        row = HAND if m.group(3) == "hand" else FOOT
        return f"{m.group(1)} phalanx of {side} {row[ORD.index(m.group(2))]}"
    if base == "Navicular bone" and side:
        return f"Navicular bone of {side} foot"
    for old, new in CARPALS.items():
        if base == new:
            base = old
    m = re.fullmatch(r"Costal cartilage of (\w+) rib", base)
    if m:
        base = f"{m.group(1)} costal cartilage"
    if not side:
        return base
    return f"{side.capitalize()} {base[0].lower()}{base[1:]}"


def resolve(base, suffix, atlas):
    for name in (base + suffix, base):
        if name in atlas:
            return name
    raise KeyError(f"アトラスに無い: {base}{suffix}")


def main():
    atlas = {p["name"] for p in json.loads((APP / "AtlasWeb/models/atlas.json").read_text())["parts"]}
    index_path, book_path = APP / "AtlasWeb/muscle_mesh_index.json", APP / "muscle_book.json"
    index, book = json.loads(index_path.read_text()), json.loads(book_path.read_text())
    bones = {}
    for m in index["muscles"]:
        number = int(m["id"].split("_")[1])
        parts = PARTS.get(number, [])
        right = list(dict.fromkeys(bone_base(b) for b in m["bones_right"]))
        for side, suffix in (("right", ".r"), ("left", ".l")):
            m[f"parts_{side}"] = [resolve(p, suffix, atlas) for p in parts]
            m[f"bones_{side}"] = [resolve(b, suffix, atlas) for b in right]
        m["mesh_status"], m["mesh_note"] = ("ok", "") if parts else ("unavailable", "")
        bones[m["id"]] = (m["bones_right"], m["bones_left"])
    for m in book:
        m["bones_right"], m["bones_left"] = bones[m["id"]]
        if "mesh_status" in m:
            row = next(i for i in index["muscles"] if i["id"] == m["id"])
            m["mesh_status"], m["mesh_note"] = row["mesh_status"], row["mesh_note"]
    index_path.write_text(json.dumps(index, ensure_ascii=False, indent=2), encoding="utf-8")
    book_path.write_text(json.dumps(book, ensure_ascii=False, indent=2), encoding="utf-8")
    print("3Dあり:", sum(1 for m in index["muscles"] if m["parts_right"]), "/", len(index["muscles"]))
    print("無し:", [m["cleanName"].split()[0] for m in index["muscles"] if not m["parts_right"]])


if __name__ == "__main__":
    main()
