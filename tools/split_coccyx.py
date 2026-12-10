"""アトラス(BodyParts3D)の「Sacrum」メッシュを、仙骨と尾骨の2つに分ける。

BodyParts3D の Sacrum(FMA16202)には尾骨まで含まれていて、尾骨に付く筋(尾骨筋・肛門挙筋・外肛門括約筋)の
停止を3Dで示せなかった。Z-Anatomy の仙骨・尾骨(別々のメッシュ)を Sacrum に重ねて(相似変換の ICP)、
アトラスの各三角形を近いほうの骨に振り分ける。形はアトラスのまま(BodyParts3D CC BY 4.0)で、
Z-Anatomy は境界を決める目安にだけ使う(Z-Anatomy の形状はアプリに入れない)。

手順:
  1. Blender で Z-Anatomy の Coccyx / Sacrum をワールド座標で書き出す(tools/zanatomy/blender_export_coccyx.py)
       ZA_OUT=$ZA_DIR/ blender -b Startup.blend --python tools/zanatomy/blender_export_coccyx.py
  2. ZA_DIR=... python3 tools/split_coccyx.py [--write]
       --write で models/body-15.bin を書き、atlas.json の Sacrum を差し替えて Coccyx を足す
       (元の body-13.bin の Sacrum は使わなくなるだけで、消さない)
"""
import json, os, sys
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parent.parent
MODELS = ROOT / "Kishi-Teishi/Kishi-Teishi/AtlasWeb/models"
ATLAS = MODELS / "atlas.json"
ZA = Path(os.environ.get("ZA_DIR", "/tmp/zanat"))
WRITE = "--write" in sys.argv
NEW_CHUNK = "body-15.bin"

atlas = json.loads(ATLAS.read_text())
parts = {p["name"]: p for p in atlas["parts"]}
if "Coccyx" in parts:
    sys.exit("既に分割済み(atlas.json に Coccyx がある)")
sac = parts["Sacrum"]
buf = (MODELS / Path(atlas["chunks"][sac["chunk"]]["url"]).name).read_bytes()
V = np.frombuffer(buf, np.float32, sac["vertexCount"] * 3, sac["positions"]).reshape(-1, 3).astype(np.float64)
N = np.frombuffer(buf, np.int16, sac["vertexCount"] * 3, sac["normals"]).reshape(-1, 3)
F = np.frombuffer(buf, np.uint32, sac["indexCount"], sac["indices"]).reshape(-1, 3)

za = json.load(open(ZA / "coccyx_za.json"))
zs, zc = np.array(za["Sacrum"]["v"]), np.array(za["Coccyx"]["v"])
Z = np.vstack([zs, zc])
label_z = np.r_[np.zeros(len(zs), bool), np.ones(len(zc), bool)]   # True = 尾骨

# ---- 軸の対応(Z-Anatomy は Z 上向き・Y 後ろ向き、アトラスは Y 上向き・Z 前向き)を回転24通りから選び、相似変換の ICP で合わせる
import itertools
def rotations():
    for perm in itertools.permutations(range(3)):
        for sg in itertools.product([1, -1], repeat=3):
            A = np.zeros((3, 3))
            for i in range(3):
                A[i, perm[i]] = sg[i]
            if np.linalg.det(A) > 0:
                yield A


def umeyama(src, dst):
    """src → dst の相似変換(s, R, t)"""
    mu_s, mu_d = src.mean(0), dst.mean(0)
    a, b = src - mu_s, dst - mu_d
    U, S, Vt = np.linalg.svd(b.T @ a / len(src))
    D = np.eye(3)
    if np.linalg.det(U @ Vt) < 0:
        D[2, 2] = -1
    R = U @ D @ Vt
    s = np.trace(np.diag(S) @ D) / (a ** 2).sum(1).mean()
    return s, R, mu_d - s * R @ mu_s


tree_atlas = cKDTree(V)
best = None
for A in rotations():
    X = Z @ A.T
    s, R, t = 1.0, np.eye(3), V.mean(0) - X.mean(0)
    for _ in range(60):
        Y = s * X @ R.T + t
        d, j = tree_atlas.query(Y)
        keep = d < np.percentile(d, 90)          # 外れ値(形の違い)を除いて当てはめる
        s, R, t = umeyama(X[keep], V[j[keep]])
    Y = s * X @ R.T + t
    err = tree_atlas.query(Y)[0].mean()
    # 逆向き(アトラス→Z-Anatomy)の距離も見る(向きを取り違えた解を避ける)
    err2 = cKDTree(Y).query(V)[0].mean()
    if best is None or err + err2 < best[0]:
        best = (err + err2, Y, s)
_, Y, scale = best

# ---- アトラスの頂点を、近いほうの Z-Anatomy の骨に振り分ける → 三角形は多数決
_, j = cKDTree(Y).query(V, k=5)
vote = label_z[j].mean(1) > 0.5
tri_c = vote[F].sum(1) >= 2

# 尾骨と判定された三角形のうち、最も大きいつながり(1つの塊)と、そこから 1cm 以内の小片(メッシュの切れ端)を尾骨にする。
# 離れた小片は仙骨に戻す
def components(tris):
    parent = {}
    def find(a):
        while parent.setdefault(a, a) != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for t in tris:
        a = find(int(t[0]))
        for b in t[1:]:
            parent[find(int(b))] = a
    return find


idx_c = np.where(tri_c)[0]
find = components(F[idx_c])
roots = np.array([find(int(F[i][0])) for i in idx_c])
main = np.bincount(np.unique(roots, return_inverse=True)[1]).argmax()
main_root = np.unique(roots)[main]
main_tree = cKDTree(V[np.unique(F[idx_c[roots == main_root]])])
tri_c[:] = False
for r in np.unique(roots):
    sel = idx_c[roots == r]
    if r == main_root or main_tree.query(V[np.unique(F[sel])])[0].min() < 0.01:
        tri_c[sel] = True

# 境界の細長い三角形(縁から突き出て、とげのように見える)は仙骨に戻す
def slender(tris):
    p = V[tris]
    e = np.linalg.norm(p - p[:, [1, 2, 0]], axis=2)
    area2 = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
    return area2 / e.max(1) ** 2 < 0.2      # 最長辺に対する高さの比 < 0.2


for _ in range(3):
    border = np.isin(F, np.unique(F[~tri_c])).any(1) & tri_c
    tri_c[border & slender(F)] = False

cy = V[np.unique(F[tri_c])]
sy = V[np.unique(F[~tri_c])]
print(f"ICP: 平均距離 {best[0] / 2 * 1000:.1f}mm, 尺度 {scale:.3f}")
print(f"尾骨: 三角形 {tri_c.sum()} / {len(F)}, 高さ {cy[:, 1].min():.3f}〜{cy[:, 1].max():.3f}, 幅 {np.ptp(cy[:, 0]) * 1000:.0f}mm")
print(f"仙骨: 高さ {sy[:, 1].min():.3f}〜{sy[:, 1].max():.3f}, 幅 {np.ptp(sy[:, 0]) * 1000:.0f}mm")
if not WRITE:
    print("(--write を付けると反映します)")
    sys.exit()


def pack(tris):
    """三角形の部分集合を、頂点を詰め直したバッファにする(位置 float32 / 法線 int16 / 添字 uint32)"""
    used, inv = np.unique(tris, return_inverse=True)
    pos = V[used].astype(np.float32).tobytes()
    nor = N[used].astype(np.int16).tobytes()
    pad = b"\0" * ((-len(nor)) % 4)
    ind = inv.astype(np.uint32).tobytes()
    v = V[used]
    return len(used), len(tris) * 3, pos, nor + pad, ind, [v.min(0).tolist(), v.max(0).tolist()]


out = bytearray()
new_parts = {}
for name, tris in (("Sacrum", F[~tri_c]), ("Coccyx", F[tri_c])):
    vc, ic, pos, nor, ind, bounds = pack(tris)
    off_p = len(out); out += pos
    off_n = len(out); out += nor
    off_i = len(out); out += ind
    new_parts[name] = dict(vertexCount=vc, indexCount=ic, positions=off_p, normals=off_n, indices=off_i, bounds=bounds)
(MODELS / NEW_CHUNK).write_bytes(bytes(out))
chunk_no = len(atlas["chunks"])
atlas["chunks"].append({"url": f"/models/{NEW_CHUNK}", "bytes": len(out)})
sac.update(new_parts["Sacrum"], chunk=chunk_no)
coccyx = dict(id="FJ3393-coccyx", name="Coccyx", conceptId="FMA20229", system="skeletal", chunk=chunk_no, **new_parts["Coccyx"],
              note="BodyParts3D の Sacrum(FJ3393)から尾骨の部分を切り出した(境界は Z-Anatomy の仙骨・尾骨で決めた)")
atlas["parts"].insert(atlas["parts"].index(sac) + 1, coccyx)
ATLAS.write_text(json.dumps(atlas, ensure_ascii=False, separators=(",", ":")))
print(f"反映しました: models/{NEW_CHUNK} ({len(out)} bytes) / atlas.json (Sacrum を差し替え・Coccyx を追加)")
