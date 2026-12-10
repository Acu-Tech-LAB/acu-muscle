"""3D骨指標のピン(landmarks.json の pos/normal)が、骨の表面に乗っているかを測り、必要なら表面に吸着させる。

  python3 tools/snap_landmarks.py          # 測定のみ(距離の一覧)
  python3 tools/snap_landmarks.py --write  # 閾値を超えるピンを、期待する骨の最寄りの表面へ移して landmarks.json を更新

期待する骨は EXPECT に書く(骨が違うと意味が変わるため、最寄りの骨を自動で選ばない)。
座標はアトラスの座標系(メートル, Y上向き)。メッシュは tools の mesh_names と同じ atlas.json / body-N.bin を読む。
"""
import json, sys
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
LM = APP / "AtlasWeb/landmarks.json"
ATLAS = json.load(open(APP / "AtlasWeb/models/atlas.json"))
PARTS = {p["name"]: p for p in ATLAS["parts"]}
THRESH_MM = 4.0
WRITE = "--write" in sys.argv

# ピンが乗るべき骨(アトラスのメッシュ名)
EXPECT = {
    "supraspinous": "Scapula.r", "infraspinous": "Scapula.r", "subscapular-fossa": "Scapula.r",
    "lateral-border": "Scapula.r", "acromion": "Scapula.r", "coracoid": "Scapula.r",
    "greater-tubercle": "Humerus.r", "lesser-tubercle": "Humerus.r", "deltoid-tuberosity": "Humerus.r",
    "medial-epicondyle": "Humerus.r", "lateral-epicondyle": "Humerus.r",
    "olecranon": "Ulna.r", "ulnar-tuberosity": "Ulna.r", "radial-tuberosity": "Radius.r", "radial-styloid": "Radius.r",
    "iliac-crest": "Hip bone.r", "asis": "Hip bone.r", "aiis": "Hip bone.r", "ischial-tuberosity": "Hip bone.r",
    "pubic-tubercle": "Hip bone.r", "median-sacral-crest": "Sacrum",
    "greater-trochanter": "Femur.r", "lesser-trochanter": "Femur.r", "gluteal-tuberosity": "Femur.r",
    "femur-medial-epicondyle": "Femur.r", "femur-lateral-epicondyle": "Femur.r", "patella": "Patella.r",
    "tibial-tuberosity": "Tibia.r", "fibular-head": "Fibula.r", "calcaneal-tuberosity": "Calcaneus.r",
    "sternal-manubrium": "Manubrium of sternum", "sternal-body": "Body of sternum", "xiphoid-process": "Xiphoid process",
    "spinous-process": "Vertebra L5",
    "angle-of-mandible": "Mandible", "coronoid-process-mandible": "Mandible",
    "mastoid-process": "Temporal bone.r", "ext-occipital": "Occipital bone",
}
# ---- 解剖学的な条件による配置(右側。x: 外側ほど小さい、y: 上、z: 前ほど大きい) ----
# 単に最寄りの頂点へ寄せると別の部位に移りうるため、ずれの大きい指標は部位の定義に沿って選び直す。
def band(v, lo, hi, axis=1, ref=None):
    """骨の高さ(axis)の割合 lo〜hi(0=下端, 1=上端)の頂点の添字"""
    lo_v, hi_v = v[:, axis].min(), v[:, axis].max()
    t = (v[:, axis] - lo_v) / (hi_v - lo_v)
    return np.where((t >= lo) & (t <= hi))[0]


def pick(v, idx, key):
    return idx[int(np.argmax(key(v[idx])))]


def rule_medial_epicondyle(v, n):      # 上腕骨の遠位端で最も内側(+x)
    return pick(v, band(v, 0.0, 0.12), lambda x: x[:, 0])


def rule_greater_tubercle(v, n):       # 上腕骨の近位端で最も外側(-x)
    return pick(v, band(v, 0.88, 1.0), lambda x: -x[:, 0])


def rule_lesser_tubercle(v, n):        # 上腕骨の近位端で最も前方(+z)で、大結節より内側
    top = band(v, 0.86, 0.99)
    gt = v[rule_greater_tubercle(v, n)]
    idx = top[v[top, 0] > gt[0] + 0.012]
    return pick(v, idx, lambda x: x[:, 2])


def rule_deltoid_tuberosity(v, n):     # 上腕骨幹の外側面(近位から40〜55%)で最も外側
    return pick(v, band(v, 0.45, 0.60), lambda x: -x[:, 0])


def rule_lateral_border(v, n):         # 肩甲骨体の外側縁(高さ25〜50%)で最も外側
    return pick(v, band(v, 0.25, 0.50), lambda x: -x[:, 0])


def rule_coracoid(v, n):               # 肩甲骨の上部で最も前方(+z)
    return pick(v, band(v, 0.70, 1.0), lambda x: x[:, 2])


def rule_subscapular_fossa(v, n):      # 肩甲骨の前面(肋骨面)の窩: 前向きの面の中心に最も近い頂点
    idx = np.where((n[:, 2] > 0.6) & band_mask(v, 0.15, 0.75))[0]
    c = v[idx].mean(axis=0)
    return idx[int(np.argmin(np.linalg.norm(v[idx] - c, axis=1)))]


def band_mask(v, lo, hi, axis=1):
    m = np.zeros(len(v), dtype=bool)
    m[band(v, lo, hi, axis)] = True
    return m


def rule_aiis(v, n, asis):             # 下前腸骨棘: 上前腸骨棘の約38〜60mm下で、前縁が再び前方へ突出する点(上前腸骨棘より内側)
    idx = np.where((v[:, 1] < asis[1] - 0.038) & (v[:, 1] > asis[1] - 0.060) & (v[:, 0] > asis[0] + 0.010))[0]
    return pick(v, idx, lambda x: x[:, 2])


def rule_spinous(v, n):                # 第5腰椎棘突起: 正中付近で最も後方(-z)
    idx = np.where(abs(v[:, 0] - np.median(v[:, 0])) < 0.008)[0]
    return pick(v, idx, lambda x: -x[:, 2])


def rule_median_sacral_crest(v, n):    # 正中仙骨稜: 仙骨後面の正中で、高さ中央
    idx = np.where((abs(v[:, 0]) < 0.006) & (n[:, 2] < -0.4))[0]
    mid = np.median(v[idx, 1])
    return idx[int(np.argmin(abs(v[idx, 1] - mid)))]


def rule_sternal_body(v, n):           # 胸骨体の前面中央
    idx = np.where(n[:, 2] > 0.6)[0]
    c = v[idx].mean(axis=0)
    return idx[int(np.argmin(np.linalg.norm(v[idx] - c, axis=1)))]


def rule_femur_medial_epicondyle(v, n):   # 大腿骨の遠位1/5で最も内側(+x)
    return pick(v, band(v, 0.0, 0.20), lambda x: x[:, 0])


def rule_femur_lateral_epicondyle(v, n):  # 大腿骨の遠位1/5で最も外側(-x)
    return pick(v, band(v, 0.0, 0.20), lambda x: -x[:, 0])


def rule_ulnar_tuberosity(v, n):       # 尺骨粗面: 鈎状突起の先端(近位端で最も前方)の約12〜30mm遠位の前面
    tip = v[pick(v, band(v, 0.86, 1.0), lambda x: x[:, 2])]
    idx = np.where((v[:, 1] < tip[1] - 0.012) & (v[:, 1] > tip[1] - 0.030) & (n[:, 2] > 0.4))[0]
    return idx[int(np.argmin(abs(v[idx, 0] - tip[0])))]


RULES = {
    "femur-medial-epicondyle": rule_femur_medial_epicondyle, "femur-lateral-epicondyle": rule_femur_lateral_epicondyle,
    "ulnar-tuberosity": rule_ulnar_tuberosity,
    "medial-epicondyle": rule_medial_epicondyle, "greater-tubercle": rule_greater_tubercle, "lesser-tubercle": rule_lesser_tubercle,
    "deltoid-tuberosity": rule_deltoid_tuberosity, "lateral-border": rule_lateral_border, "coracoid": rule_coracoid,
    "subscapular-fossa": rule_subscapular_fossa, "spinous-process": rule_spinous, "median-sacral-crest": rule_median_sacral_crest,
    "sternal-body": rule_sternal_body,
}
# 上記のルールで決められず、目視で確認が必要な指標(測定値だけ表示し、自動では動かさない)
MANUAL = set()
_cache = {}


def mesh(name):
    if name in _cache:
        return _cache[name]
    p = PARTS[name]
    buf = (APP / "AtlasWeb/models" / f"body-{p['chunk']}.bin").read_bytes()
    n = p["vertexCount"]
    pos = np.frombuffer(buf, dtype="<f4", count=n * 3, offset=p["positions"]).reshape(n, 3).astype(np.float64)
    nor = np.frombuffer(buf, dtype="<i2", count=n * 3, offset=p["normals"]).reshape(n, 3).astype(np.float64) / 32767.0
    _cache[name] = (pos, nor)
    return _cache[name]


def nearest(pos, part):
    v, nv = mesh(part)
    d = np.linalg.norm(v - pos, axis=1)
    i = int(d.argmin())
    return float(d[i]) * 1000.0, v[i], nv[i]


lms = json.load(open(LM, encoding="utf-8"))
rows, changed = [], 0
for lm in lms:
    part = EXPECT[lm["id"]]
    pos = np.array(lm["pos"])
    dist, snap, nrm = nearest(pos, part)
    # 骨の名前が違う場合に備え、他の骨も測る(別の骨のほうが近ければ警告)
    best_other = min(((nearest(pos, other)[0], other) for other in set(EXPECT.values()) if other != part and other in PARTS), default=(1e9, ""))
    flag = "OK" if dist <= THRESH_MM else "要補正"
    rows.append((lm["id"], part, dist, best_other, flag))
    if WRITE and lm["id"] not in MANUAL and (dist > THRESH_MM or lm["id"] in RULES or lm["id"] == "aiis"):   # ルールのある指標は常にルールで決める
        v, nv = mesh(part)
        if lm["id"] == "aiis":
            i = rule_aiis(v, nv, np.array(next(x for x in lms if x["id"] == "asis")["pos"]))
        elif lm["id"] in RULES:
            i = RULES[lm["id"]](v, nv)
        else:   # 最寄りの頂点のうち、表面の向きがヒントの法線に近いもの
            hint = np.array(lm["normal"]) / (np.linalg.norm(lm["normal"]) or 1)
            cand = np.where(nv @ hint > 0.3)[0]
            cand = cand if len(cand) else np.arange(len(v))
            i = cand[int(np.argmin(np.linalg.norm(v[cand] - pos, axis=1)))]
        n = nv[i] / (np.linalg.norm(nv[i]) or 1)
        lm["pos"] = [round(float(x), 4) for x in v[i]]
        lm["normal"] = [round(float(x), 3) for x in n]
        changed += 1
print(f"{'id':28s}{'期待する骨':24s}{'表面までの距離':>12s}  最寄りの他の骨")
for id_, part, dist, (od, on), flag in rows:
    warn = f"  ⚠ {on} のほうが近い({od:.1f}mm)" if od < dist else ""
    print(f"{id_:28s}{part:24s}{dist:9.1f} mm  {flag}{warn}")
print(f"\n閾値 {THRESH_MM}mm 超: {sum(1 for r in rows if r[4] != 'OK')} / {len(rows)}")
if WRITE:
    json.dump(lms, open(LM, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{changed} 件を表面へ移動して landmarks.json を更新")
