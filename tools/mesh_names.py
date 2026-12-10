"""アトラス(BodyParts3D)のメッシュ名を、骨の日本語名から解決する。generate_complete_muscle_bones.py から切り出したもの。"""
import json, re
from pathlib import Path
from acu361_names import legacy_name

ROOT = Path(__file__).resolve().parent.parent

# Load models/atlas.json
with open(ROOT / 'Kishi-Teishi/Kishi-Teishi/AtlasWeb/models/atlas.json') as f:
    atlas = json.load(f)

# Load muscle_book.json
with open(ROOT / 'Kishi-Teishi/Kishi-Teishi/muscle_book.json') as f:
    book = json.load(f)

# 骨の一覧は旧式(BodyParts3D 式)の名前で持つ。NEW_NAME で Acu361 の構造名に戻す
NEW_NAME = {legacy_name(p['name']): p['name'] for p in atlas['parts']
            if p.get('system') == 'skeletal' and not re.search(r'tooth|molar|premolar|incisor|canine|sinus|cells', p['name'], re.I)}
all_skeletal_parts = list(NEW_NAME)

# Map anatomical Japanese bone keywords to atlas mesh name patterns
# Each returns list of mesh names for given side ('right' or 'left')
def resolve_mesh_names(bone_keywords, side='right'):
    matched = []
    prefix = 'Right' if side == 'right' else 'Left'
    
    for kw in bone_keywords:
        kw = kw.strip()
        if not kw:
            continue
        
        # Specific mappings
        if kw in ["肩甲骨"]:
            matched.append(f"{prefix} scapula")
        elif kw in ["上腕骨"]:
            matched.append(f"{prefix} humerus")
        elif kw in ["橈骨"]:
            matched.append(f"{prefix} radius")
        elif kw in ["尺骨"]:
            matched.append(f"{prefix} ulna")
        elif kw in ["鎖骨"]:
            matched.append(f"{prefix} clavicle")
        elif kw in ["大腿骨"]:
            matched.append(f"{prefix} femur")
        elif kw in ["膝蓋骨"]:
            matched.append(f"{prefix} patella")
        elif kw in ["脛骨"]:
            matched.append(f"{prefix} tibia")
        elif kw in ["腓骨"]:
            matched.append(f"{prefix} fibula")
        elif kw in ["踵骨"]:
            matched.append(f"{prefix} calcaneus")
        elif kw in ["距骨"]:
            matched.append(f"{prefix} talus")
        elif kw in ["骨盤", "寛骨", "腸骨", "恥骨", "坐骨"]:
            matched.append(f"{prefix} hip bone")
        elif kw in ["仙骨"]:
            matched.append("Sacrum")
        elif kw in ["尾骨"]:
            matched.append("Sacrum") # atlas uses Sacrum as base
        elif kw in ["胸骨"]:
            matched.extend(["Manubrium", "Body of sternum"])
        elif kw in ["胸骨柄"]:
            matched.append("Manubrium")
        elif kw in ["胸骨体"]:
            matched.append("Body of sternum")
        elif kw in ["剣状突起"]:
            matched.append("Xiphoid process")
        elif kw in ["肋骨"]:
            matched.extend([f"{prefix} fourth rib", f"{prefix} fifth rib", f"{prefix} sixth rib"])
        elif kw in ["第1肋骨"]:
            matched.append(f"{prefix} first rib")
        elif kw in ["第2肋骨"]:
            matched.append(f"{prefix} second rib")
        elif kw in ["第3肋骨"]:
            matched.append(f"{prefix} third rib")
        elif kw in ["第4肋骨"]:
            matched.append(f"{prefix} fourth rib")
        elif kw in ["第5肋骨"]:
            matched.append(f"{prefix} fifth rib")
        elif kw in ["第6肋骨"]:
            matched.append(f"{prefix} sixth rib")
        elif kw in ["第7肋骨"]:
            matched.append(f"{prefix} seventh rib")
        elif kw in ["第8肋骨"]:
            matched.append(f"{prefix} eighth rib")
        elif kw in ["第9肋骨"]:
            matched.append(f"{prefix} ninth rib")
        elif kw in ["第10肋骨"]:
            matched.append(f"{prefix} tenth rib")
        elif kw in ["第11肋骨"]:
            matched.append(f"{prefix} eleventh rib")
        elif kw in ["第12肋骨"]:
            matched.append(f"{prefix} twelfth rib")
        elif kw in ["下顎骨"]:
            matched.append("Mandible")
        elif kw in ["上顎骨"]:
            matched.append(f"{prefix} maxilla")
        elif kw in ["頬骨"]:
            matched.append(f"{prefix} zygomatic bone")
        elif kw in ["鼻骨"]:
            matched.append(f"{prefix} nasal bone")
        elif kw in ["舌骨"]:
            matched.append("Hyoid bone")
        elif kw in ["後頭骨"]:
            matched.append("Occipital bone")
        elif kw in ["頭頂骨"]:
            matched.append(f"{prefix} parietal bone")
        elif kw in ["側頭骨"]:
            matched.append(f"{prefix} temporal bone")
        elif kw in ["前頭骨"]:
            matched.append("Frontal bone")
        elif kw in ["蝶形骨"]:
            matched.append("Sphenoid bone")
        elif kw in ["頚椎"]:
            matched.extend(["Atlas", "Axis", "Fourth cervical vertebra", "Seventh cervical vertebra"])
        elif kw in ["環椎"]:
            matched.append("Atlas")
        elif kw in ["軸椎"]:
            matched.append("Axis")
        elif kw in ["胸椎"]:
            matched.extend(["First thoracic vertebra", "Sixth thoracic vertebra", "Twelfth thoracic vertebra"])
        elif kw in ["腰椎"]:
            matched.extend(["First lumbar vertebra", "Third lumbar vertebra", "Fifth lumbar vertebra"])
        elif kw in ["手根骨", "舟状骨"]:
            matched.append(f"{prefix} scaphoid")
        elif kw in ["大菱形骨"]:
            matched.append(f"{prefix} trapezium")
        elif kw in ["小菱形骨"]:
            matched.append(f"{prefix} trapezoid")
        elif kw in ["有頭骨"]:
            matched.append(f"{prefix} capitate")
        elif kw in ["有鈎骨"]:
            matched.append(f"{prefix} hamate")
        elif kw in ["豆状骨"]:
            matched.append(f"{prefix} pisiform")
        elif kw in ["月状骨"]:
            matched.append(f"{prefix} lunate")
        elif kw in ["三角骨"]:
            matched.append(f"{prefix} triquetral")
        elif kw in ["中手骨"]:
            matched.extend([f"{prefix} first metacarpal bone", f"{prefix} second metacarpal bone", f"{prefix} third metacarpal bone", f"{prefix} fifth metacarpal bone"])
        elif kw in ["第1中手骨"]:
            matched.append(f"{prefix} first metacarpal bone")
        elif kw in ["第2中手骨"]:
            matched.append(f"{prefix} second metacarpal bone")
        elif kw in ["第3中手骨"]:
            matched.append(f"{prefix} third metacarpal bone")
        elif kw in ["第4中手骨"]:
            matched.append(f"{prefix} fourth metacarpal bone")
        elif kw in ["第5中手骨"]:
            matched.append(f"{prefix} fifth metacarpal bone")
        elif kw in ["指骨", "基節骨"]:
            matched.extend([f"Proximal phalanx of {side} index finger", f"Proximal phalanx of {side} thumb"])
        elif kw in ["中節骨"]:
            matched.append(f"Middle phalanx of {side} index finger")
        elif kw in ["末節骨"]:
            matched.extend([f"Distal phalanx of {side} index finger", f"Distal phalanx of {side} thumb"])
        elif kw in ["足根骨", "舟状骨(足)"]:
            matched.append(f"Navicular bone of {side} foot")
        elif kw in ["楔状骨"]:
            matched.extend([f"{prefix} medial cuneiform bone", f"{prefix} lateral cuneiform bone"])
        elif kw in ["立方骨"]:
            matched.append(f"{prefix} cuboid bone")
        elif kw in ["中足骨"]:
            matched.extend([f"{prefix} first metatarsal bone", f"{prefix} second metatarsal bone", f"{prefix} fifth metatarsal bone"])
        elif kw in ["第1中足骨"]:
            matched.append(f"{prefix} first metatarsal bone")
        elif kw in ["第5中足骨"]:
            matched.append(f"{prefix} fifth metatarsal bone")
        elif kw in ["趾骨"]:
            matched.extend([f"Proximal phalanx of {side} big toe", f"Distal phalanx of {side} big toe"])
        elif kw in ["口蓋骨"]:
            matched.append(f"{prefix} palatine bone")
        elif kw in ["甲状軟骨"]:
            matched.append("Thyroid cartilage")
        else:
            # fallback search
            for p in all_skeletal_parts:
                if kw.lower() in p.lower():
                    matched.append(p)

    # Filter to only parts that actually exist in all_skeletal_parts
    valid = [p for p in matched if p in all_skeletal_parts]
    return list(dict.fromkeys(valid))

