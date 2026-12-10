"""Z-Anatomy の全身の神経(末梢神経・脳神経のカーブと一部のメッシュ)を、BodyParts3D のアトラスの座標系へ位置合わせして、アプリ用に書き出す。

手順(再現できるよう、入力のハッシュと条件を registration.json に残す):
  1. Z-Anatomy.zip を取得して Startup.blend を取り出す(原本。リビジョンを固定)
  2. Blender で tools/zanatomy/blender_export_nerves_all.py と blender_export_bones.py を実行し、
     神経(カーブを評価したメッシュ)と骨・椎間円板の位置を $ZA_DIR に書き出す
       RES_U=6 ZA_OUT=$ZA_DIR/ blender -b Startup.blend --python tools/zanatomy/blender_export_nerves_all.py
       ZA_OUT=$ZA_DIR/ blender -b Startup.blend --python tools/zanatomy/blender_export_bones.py
  3. このスクリプトを実行: ZA_DIR=... python3 tools/build_nerve_meshes.py
       ・名前が対応する骨(約110個)と椎間円板・環椎・軸椎のバウンディングボックス中心を使い、軸変換+平滑な変形(薄板スプライン)で位置合わせ
       ・神経IDと日本語名は tools/zanatomy/nerve_catalog.py。nerve_master.json に無い神経は未確認(draft)として追加する
       ・変形の検査(局所的な反転・伸び)と、検証用の骨での残差を記録

出力(アプリに同梱): Kishi-Teishi/Kishi-Teishi/AtlasWeb/nerves/
  nerves.json / nerves.bin   位置合わせ後の神経メッシュ(CC BY-SA 4.0。Z-Anatomy 由来の改変物)
  nerve_registration.json    位置合わせの記録(入力ハッシュ・対応骨・残差)
  NERVES-ATTRIBUTION.md / LICENSE-CC-BY-SA-4.0.txt

重要: 残差は骨の位置のもので、神経の走行精度を保証しない。走行は医学的な監修前。
"""
import hashlib, json, os, re, sys
sys.exit("使わなくなりました(旧 BodyParts3D モデル用)。tools/build_acu361_nerves.py を使ってください")
from pathlib import Path
import numpy as np
from scipy.interpolate import RBFInterpolator

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
OUT = APP / "AtlasWeb/nerves"
ZA = Path(os.environ.get("ZA_DIR", "/tmp/zanat"))
REVISION = os.environ.get("ZA_REVISION", "ded1a55381328f3f242426f0e8e711c5fca62c14")
ZIP_SHA = os.environ.get("ZA_ZIP_SHA256", "e029688545627bd0214b269e1063143abb580aad72b2c2445d6d8a9a0d9da736")
BLEND_SHA = os.environ.get("ZA_BLEND_SHA256", "9f08a17ea0115fed80b2a73ecdf0a1bc2ab2f6956f37c593ce23d513ea35afcd")

sys.path.insert(0, str(Path(__file__).resolve().parent / "zanatomy"))
from nerve_catalog import PARTS, NEW_NERVES, REPARENT, DRAFT_NOTE   # noqa: E402

MAP = {k: v[0] for k, v in PARTS.items()}
NPZ = os.environ.get("NERVE_NPZ", "nerves_all.npz")
RES_U = os.environ.get("RES_U", "6")


def norm_bp(n):
    s = n.lower()
    side = "r" if s.startswith("right ") else ("l" if s.startswith("left ") else "")
    s = re.sub(r"^(right|left) ", "", s).replace(" bone", "")
    s = re.sub(r"(proximal|middle|distal) phalanx of (right|left) (.*)", r"\1 phalanx \3", s)
    return side, s.strip()


def norm_za(n):
    m = re.search(r"\.([lr])$", n)
    return (m.group(1) if m else ""), re.sub(r"\.[lr]$", "", n).lower().replace(" bone", "").strip()


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


# ---------------------------------------------------------------- 骨の対応と位置合わせ
atlas = json.load(open(APP / "AtlasWeb/models/atlas.json"))
bp = {p["name"]: p for p in atlas["parts"] if p["system"] == "skeletal"}
atlas_names = {p["name"]: p for p in atlas["parts"]}
bp_idx = {}
for n in bp:
    bp_idx.setdefault(norm_bp(n), n)
za_bones = json.load(open(ZA / "bones_za.json"))
EXCLUDE = ("cartilage", "malleus", "incus", "stapes", "ear")
pairs = []
for n, v in za_bones.items():
    key = norm_za(n)
    if key in bp_idx and not any(x in n.lower() for x in EXCLUDE):
        pairs.append((n, bp_idx[key]))
# 骨の分類に名前が対応しない目印: 環椎・軸椎と椎間円板(Z-Anatomy「C2-C3」= アトラス「軸椎の椎間円板」。上の椎骨の名前で呼ぶ)
ORD = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]
REGION = {"C": "cervical", "T": "thoracic", "L": "lumbar"}
extra = [("Atlas (C1)", "Atlas"), ("Axis (C2)", "Axis")]
for n in za_bones:
    m = re.fullmatch(r"Intervertebral disc ([CTL])(\d+)-\w+", n)
    if not m:
        continue
    r, k = m.group(1), int(m.group(2))
    a = "Intervertebral disk of axis" if (r, k) == ("C", 2) else f"Intervertebral disk of {ORD[k]} {REGION[r]} vertebra"
    if a in atlas_names:
        extra.append((n, a))
pairs += [(a, b) for a, b in extra if a in za_bones and b in atlas_names]
P = np.array([(np.array(za_bones[a]["min"]) + np.array(za_bones[a]["max"])) / 2 for a, b in pairs])
Q = np.array([(np.array(atlas_names[b]["bounds"][0]) + np.array(atlas_names[b]["bounds"][1])) / 2 for a, b in pairs])

# 軸変換: Z-Anatomy(Z上向き) → アトラス(Y上向き)。全ての符号付き軸入れ替え(回転のみ)から、残差が最小のものを選ぶ
import itertools
best = None
for perm in itertools.permutations(range(3)):
    for sg in itertools.product([1, -1], repeat=3):
        A = np.zeros((3, 3))
        for i in range(3):
            A[i, perm[i]] = sg[i]
        if np.linalg.det(A) < 0:
            continue
        X = P @ A.T
        t = (Q - X).mean(0)
        r = np.linalg.norm(Q - X - t, axis=1).mean()
        if best is None or r < best[0]:
            best = (r, A, t)
_, A, t = best
X = P @ A.T + t
D = Q - X                                   # 残りのずれ(平滑な変形で補正する)
SMOOTH = 1e-4


def fit(idx):
    return RBFInterpolator(X[idx], D[idx], kernel="thin_plate_spline", smoothing=SMOOTH)


# 1つずつ除いて当てはめ、除いた骨での残差を測る(Leave-one-out)。上肢の骨は別に集計
loo = np.zeros(len(P))
for i in range(len(P)):
    idx = np.array([j for j in range(len(P)) if j != i])
    loo[i] = np.linalg.norm(D[i] - fit(idx)(X[i:i + 1])[0])
UL_KEYS = ("clavicle", "scapula", "humerus", "radius", "ulna", "capitate", "hamate", "lunate", "pisiform", "scaphoid", "trapezi", "triquetral", "metacarpal", "phalanx of fifth finger of hand", "first rib", "second rib", "third rib")
is_ul = np.array([any(k in a.lower() for k in UL_KEYS) for a, b in pairs])
stats = {
    "pairs": len(pairs),
    "rigid_residual_mm": {"mean": float(np.linalg.norm(D, axis=1).mean() * 1000), "max": float(np.linalg.norm(D, axis=1).max() * 1000)},
    "leave_one_out_mm": {"mean": float(loo.mean() * 1000), "max": float(loo.max() * 1000), "p95": float(np.percentile(loo, 95) * 1000)},
    "leave_one_out_upper_limb_mm": {"n": int(is_ul.sum()), "mean": float(loo[is_ul].mean() * 1000), "max": float(loo[is_ul].max() * 1000)},
}
REGIONS = {
    "head": ("frontal", "parietal", "occipital", "temporal", "sphenoid", "ethmoid", "maxilla", "mandible", "zygomatic", "nasal", "palatine", "vomer", "hyoid", "atlas", "axis"),
    "spine_trunk": ("intervertebral disc", "rib", "sternum", "xiphoid", "sacrum", "hip bone"),
    "lower_limb": ("femur", "patella", "tibia", "fibula", "talus", "calcaneus", "cuboid", "cuneiform", "metatarsal"),
}
for rname, keys in REGIONS.items():
    mask = np.array([any(k in a.lower() for k in keys) for a, b in pairs])
    if mask.any():
        stats[f"leave_one_out_{rname}_mm"] = {"n": int(mask.sum()), "mean": float(loo[mask].mean() * 1000), "max": float(loo[mask].max() * 1000)}
rbf = fit(np.arange(len(P)))


def warp(p):
    q = p @ A.T + t
    return q + rbf(q)


# ---------------------------------------------------------------- 神経メッシュの変換
raw = np.load(ZA / NPZ)
names = sorted({k.split("|")[0] for k in raw.files})
parts, vbuf, ibuf = [], bytearray(), bytearray()
dmax, dets, stretch = 0.0, [], []
unmapped = []
rng = np.random.default_rng(1)
for name in names:
    m = re.search(r"\.([lr])$", name)
    base = re.sub(r"\.[lr]$", "", name)
    if base not in MAP:
        unmapped.append(name)
        continue
    v = raw[name + "|v"].astype(np.float64)
    f = raw[name + "|t"].astype(np.int64)
    w = warp(v)
    # 左右: 名前の接尾辞(.l/.r)。無ければ位置で決める(アトラスは右が -x。正中付近は c)
    if m:
        side = m.group(1)
    else:
        cx = float(w[:, 0].mean())
        side = "c" if abs(cx) < 0.02 else ("r" if cx < 0 else "l")
    dmax = max(dmax, float(np.linalg.norm(w - (v @ A.T + t), axis=1).max()))
    # 変形の検査: 局所的な体積変化(ヤコビ行列式)と辺の伸び
    sample = v[rng.choice(len(v), min(60, len(v)), replace=False)]
    h = 0.002
    J = np.stack([(warp(sample + np.eye(3)[k] * h) - warp(sample - np.eye(3)[k] * h)) / (2 * h) for k in range(3)], axis=2)
    dets += list(np.linalg.det(J))
    e0 = np.linalg.norm(v[f[:, 0]] - v[f[:, 1]], axis=1) + 1e-12
    e1 = np.linalg.norm(w[f[:, 0]] - w[f[:, 1]], axis=1)
    stretch += list(e1 / e0)
    assert len(v) < 65536, (name, len(v))
    voff, ioff = len(vbuf), len(ibuf)
    vbuf += w.astype("<f4").tobytes()
    ib = f.astype("<u2").tobytes()
    ibuf += ib + (b"\x00\x00" if (len(ib) // 2) % 2 else b"")     # 4バイト境界
    parts.append({"id": f"{MAP[base]}:{side}:{len(parts)}", "name_en": base, "name_ja": PARTS[base][1], "nerve_id": MAP[base], "side": side,
                  "vertexCount": len(v), "indexCount": int(f.size), "positions": voff, "indices": ioff,
                  "bounds": [w.min(0).round(5).tolist(), w.max(0).round(5).tolist()]})
assert not unmapped, unmapped
# インデックスは頂点の後ろにまとめて置くため、頂点を全部積んだ後で位置を確定する
# (以前は途中の頂点数で計算しており、最後の部品以外のインデックス位置がずれていた)
for p in parts:
    p["indices"] += len(vbuf)
dets, stretch = np.array(dets), np.array(stretch)
check = {"displacement_max_mm": dmax * 1000, "jacobian_det": {"min": float(dets.min()), "max": float(dets.max())},
         "edge_stretch": {"min": float(stretch.min()), "max": float(stretch.max()), "p99": float(np.percentile(stretch, 99))}}
ok = dets.min() > 0 and stretch.max() < 3.0
print("対応した骨", len(pairs), "/ 神経パーツ", len(parts), "/ 三角形", sum(p["indexCount"] for p in parts) // 3)
print("残差(mm):", json.dumps(stats, ensure_ascii=False))
print("変形の検査:", json.dumps(check), "→", "合格" if ok else "要確認")
if not ok:
    sys.exit("変形が破綻している可能性があるため、書き出しを中止")

# ---------------------------------------------------------------- nerve_master.json に無い神経を未確認(draft)で追加
mpath = APP / "nerve_master.json"
master = json.load(open(mpath, encoding="utf-8"))
byid = {n["id"]: n for n in master["nerves"]}
template = byid["femoral"]
added = []
for nid, ja, en, parent, group in NEW_NERVES:
    if nid in byid:
        continue
    n = {k: template[k] for k in template}
    n.update(id=nid, name_ja=ja, name_en=en, segments=None, origin="", parent=parent, branches=[], group=group, note="",
             review_status="draft", review_notes=[DRAFT_NOTE], source_refs=[])
    master["nerves"].append(n); byid[nid] = n; added.append(nid)
for nid, parent in REPARENT.items():
    if byid[nid]["review_status"] == "draft" and byid[nid]["parent"] is None:
        byid[nid]["parent"] = parent
for n in master["nerves"]:                       # 親 → 枝の一覧を、親の記載と食い違わないようにそろえる
    if n["parent"] and n["id"] not in byid[n["parent"]]["branches"]:
        byid[n["parent"]]["branches"].append(n["id"])
missing = {p["nerve_id"] for p in parts} - set(byid)
assert not missing, missing
json.dump(master, open(mpath, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("神経を追加(draft):", len(added), added)

OUT.mkdir(parents=True, exist_ok=True)
(OUT / "nerves.bin").write_bytes(bytes(vbuf) + bytes(ibuf))
json.dump({"version": "1.0", "coordinate": "BodyParts3D atlas frame (meters, Y-up, right side = -x)", "indicesBase": 0,
           "note": "positions・indices は nerves.bin の先頭からのバイト位置。頂点は float32 x3(全部品分が先頭に続き)、インデックスは uint16(その後ろ)。side は r/l/c(c=正中)。name_ja は3Dで出す部品名。",
           "parts": parts}, open(OUT / "nerves.json", "w"), ensure_ascii=False)
json.dump({
    "schema_version": "1.0.0",
    "source": {"name": "Z-Anatomy (Models-of-human-anatomy)", "url": "https://github.com/Z-Anatomy/Models-of-human-anatomy",
               "revision": REVISION, "Z-Anatomy.zip_sha256": ZIP_SHA, "Startup.blend_sha256": BLEND_SHA, "license": "CC BY-SA 4.0"},
    "method": {"summary": "Z-Anatomy の全身の神経(末梢神経・脳神経)のカーブを、細い管のメッシュへ評価し(太さは原本の比率のまま、細い枝のみ下限あり)、名前が対応する骨・椎間円板の位置から、軸変換と薄板スプライン変形でアトラス(BodyParts3D)の座標系へ合わせた",
               "axis_transform_matrix": A.tolist(), "translation_m": t.tolist(), "rbf": {"kernel": "thin_plate_spline", "smoothing": SMOOTH},
               "tube": f"bevel_resolution=2, spline resolution_u={RES_U}, 太さは原本どおり「基準の半径0.5mm × 点ごとの倍率」(坐骨神経が最大の12倍=半径6mm。教科書の「人体で最大の神経」と一致)。細すぎる枝だけ最小半径0.6mmに下限をつけた",
               "control_points": "骨のバウンディングボックス中心(位置の代理であり、解剖学的ランドマークではない)"},
    "residuals": stats, "deformation_check": check,
    "bone_pairs": [{"za": a, "atlas": b, "leave_one_out_mm": round(float(l * 1000), 2)} for (a, b), l in zip(pairs, loo)],
    "limitations": ["残差は骨の位置のもので、神経の走行精度ではない",
                    "神経根・神経孔・手根管・関節周囲・細い枝の位置関係は専門家の確認前",
                    "筋の区画や筋の形が原本と異なるため、神経と筋の位置関係がずれることがある",
                    "神経の太さは原本(Z-Anatomy)の相対的な比率に従う。実測値ではなく、細い枝は見えるよう最小半径0.6mmに下限をつけている",
                    "骨盤(仙骨・寛骨)の検証残差は15〜19mmと大きく、腰仙骨神経叢・陰部神経・馬尾の位置は目安",
                    "脳神経・脊髄神経根・交感神経幹の走行は、頭蓋内・脊柱管内の構造(脳・脊髄)を含めて合わせていない"],
}, open(OUT / "nerve_registration.json", "w"), ensure_ascii=False, indent=1)
print("書き出し:", OUT, f"({(OUT / 'nerves.bin').stat().st_size / 1024:.0f} KB)")
