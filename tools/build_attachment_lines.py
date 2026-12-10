"""「3D付着クイズ」用に、筋ごとの起始・停止の位置(3D座標)と、それを結ぶ線を作る。

筋のメッシュが起始の骨・停止の骨に接している部分(筋の頂点のうち骨に近いもの)を付着部とみなし、
その中心を付着点にする。付着部が広い筋(僧帽筋・広背筋など)は、範囲の広さに応じて2〜3か所に分け、
起始の各点を近い停止の点と結ぶ。3Dの筋メッシュは表示せず、骨と点線だけでどの筋かを当てる問題に使う。
線は直線ではなく、筋のメッシュの上をたどった走行(paths)にする(骨を回り込む筋・曲がる筋の形が分かるように)。

出題できない筋は書き出さない:
  ・筋のメッシュが無い(mesh_status = unavailable)… 付着部の位置を決められない
  ・起始か停止に骨が無い(皮筋・腱中心に停止する筋など)
  ・起始と停止の骨が同じ(肋間筋・回旋筋など)… 骨だけでは向きが示せない
使い方: python3 tools/build_attachment_lines.py   (rebuild_bones.py --write の後に実行)
出力: Kishi-Teishi/Kishi-Teishi/AtlasWeb/attachment_lines.json
"""
import json, sys
from pathlib import Path
import numpy as np
from scipy.cluster.vq import kmeans2
from scipy.optimize import linear_sum_assignment
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
MODELS = APP / "AtlasWeb/models"
OUT = APP / "AtlasWeb/attachment_lines.json"
sys.path.insert(0, str(Path(__file__).resolve().parent))
import rebuild_bones as rb   # noqa: E402  起始・停止ごとの骨メッシュの展開

atlas = json.loads((MODELS / "atlas.json").read_text())
parts = {p["name"]: p for p in atlas["parts"]}
chunks = {}
book = {m["id"]: m for m in json.loads((APP / "muscle_book.json").read_text(encoding="utf-8"))}
index = json.loads((APP / "AtlasWeb/muscle_mesh_index.json").read_text(encoding="utf-8"))["muscles"]

CONTACT = 0.008      # 骨から 8mm 以内の筋の頂点を付着部とみなす
MIN_CONTACT = 12     # 付着部の頂点がこれより少なければ、骨に最も近い頂点から補う


def mesh_data(name):
    p = parts[name]
    if p["chunk"] not in chunks:
        chunks[p["chunk"]] = (MODELS / Path(atlas["chunks"][p["chunk"]]["url"]).name).read_bytes()
    data = chunks[p["chunk"]]
    v = np.frombuffer(data, np.float32, p["vertexCount"] * 3, p["positions"]).reshape(-1, 3).astype(float)
    f = np.frombuffer(data, np.uint32, p["indexCount"], p["indices"]).reshape(-1, 3).astype(np.int32)
    return v, f


def verts(name):
    return mesh_data(name)[0]


def muscle_mesh(names, side):
    """Join BodyParts3D muscle parts and weld duplicate surface vertices."""
    vertices, faces = [], []
    offset = 0
    for name in names:
        if name not in parts:
            continue
        v, f = mesh_data(name)
        vertices.append(v)
        faces.append(f + offset)
        offset += len(v)
    if not vertices:
        return np.empty((0, 3)), np.empty((0, 3), dtype=np.int32)
    v, f = np.vstack(vertices), np.vstack(faces)

    # BodyParts3D duplicates vertices at some normal/material seams.
    v, inverse = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    f = inverse[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]

    # A few catalog meshes include both sides in one part. Keep the requested half.
    keep = v[:, 0] <= 0.01 if side == "right" else v[:, 0] >= -0.01
    if keep.sum() >= 0.3 * len(v):
        remap = np.full(len(v), -1, dtype=np.int32)
        remap[keep] = np.arange(keep.sum())
        f = f[np.all(keep[f], axis=1)]
        f = remap[f]
        v = v[keep]
    return v, f


def per_bone(muscle_v, bone_names):
    """筋の各頂点から、各骨までの距離(列 = 骨)"""
    return np.stack([cKDTree(verts(b)).query(muscle_v)[0] for b in bone_names], axis=1)


def contact_groups(muscle_v, D, other):
    """骨ごとの付着部(筋の頂点のうち、その骨に最も近く、8mm以内で、反対側の骨よりも近いもの)。
    骨ごとに分けるのは、大きな骨の広い付着部に小さな骨(例: 尺側手根伸筋の上腕骨外側上顆)が埋もれないようにするため"""
    d = D.min(1)
    nearest = D.argmin(1)
    mine = d <= other
    groups = []
    for j in range(D.shape[1]):
        sel = muscle_v[(nearest == j) & (d <= CONTACT) & mine]
        if len(sel) >= 4:
            groups.append(sel)
    if not groups:   # どの骨にも 8mm 以内で接していない(近似メッシュなど)。骨に最も近い頂点を使う
        cand = np.where(mine)[0] if mine.sum() >= MIN_CONTACT else np.arange(len(d))
        groups = [muscle_v[cand[np.argsort(d[cand])[:max(MIN_CONTACT, len(muscle_v) // 50)]]]]
    return groups


def kmeans_centers(pts, k, weights=None):
    if k <= 1 or len(pts) <= k:
        return [np.average(pts, axis=0, weights=weights)]
    np.random.seed(0)
    c, lab = kmeans2(pts, k, minit="++", seed=0)
    return [c[i] for i in range(k) if (lab == i).sum() >= 1]


def k_for(pts):
    """広さに応じた点の数(7cm 未満は1点、15cm 未満は2点、それ以上は3点)"""
    span = float(np.linalg.norm(np.ptp(pts, axis=0)))
    return 1 if span < 0.07 else (2 if span < 0.15 else 3)


def centers(groups):
    """骨ごとの付着部を点にする。1つの骨の付着部が広ければ分け、全体で3点を超えれば(椎骨が並ぶ筋など)近いものをまとめる"""
    pts = []
    for g in groups:
        pts += kmeans_centers(g, min(2, k_for(g)))
    if len(pts) > 3:
        allp = np.vstack(groups)
        pts = kmeans_centers(np.array(pts), k_for(allp))
    return pts


def pair(o, i):
    """起始の点と停止の点を結ぶ。数が同じなら総距離が最小の組み合わせ、違えば多いほうの各点を最寄りへ"""
    D = np.linalg.norm(np.array(o)[:, None] - np.array(i)[None], axis=2)
    if len(o) == len(i):
        r, c = linear_sum_assignment(D)
        return [(o[a], i[b]) for a, b in zip(r, c)]
    if len(o) > len(i):
        return [(o[a], i[int(D[a].argmin())]) for a in range(len(o))]
    return [(o[int(D[:, b].argmin())], i[b]) for b in range(len(i))]


PATH_POINTS = 24     # 書き出す走行の点の数(長さが等しくなるよう並べ直す)
MAX_SEAM_GAP = 0.006 # 頂点が重複しないメッシュ片を接続する最大距離(6mm)
MAX_PART_GAP = 0.025 # 起始・停止側のメッシュ片を補助接続する最大距離(25mm)


def resample(poly, n):
    """折れ線を、長さが等しい n 点に並べ直す"""
    seg = np.linalg.norm(np.diff(poly, axis=0), axis=1)
    cum = np.concatenate([[0], np.cumsum(seg)])
    s = np.linspace(0, cum[-1], n)
    return np.stack([np.interp(s, cum, poly[:, k]) for k in range(3)], axis=1)


def mesh_graph(v, faces):
    """Build a graph from triangle edges, with only tiny bridges for mesh seams."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(v)
    if not len(faces):
        d, nb = cKDTree(v).query(v, k=min(4, n))
        pairs = np.stack([np.repeat(np.arange(n), nb.shape[1] - 1), nb[:, 1:].ravel()], axis=1)
    else:
        pairs = np.vstack((faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]))
    pairs = np.sort(pairs, axis=1)
    pairs = pairs[pairs[:, 0] != pairs[:, 1]]
    pairs = np.unique(pairs, axis=0)

    # The old unrestricted nearest-neighbour graph jumped across nearby surfaces.
    # Here only bridge vertices within 6mm to repair duplicate-vertex seams.
    near_pairs = cKDTree(v).query_pairs(MAX_SEAM_GAP, output_type="ndarray")
    if len(near_pairs):
        pairs = np.unique(np.vstack((pairs, np.sort(near_pairs, axis=1))), axis=0)
    weight = np.linalg.norm(v[pairs[:, 0]] - v[pairs[:, 1]], axis=1)
    rows = np.concatenate((pairs[:, 0], pairs[:, 1]))
    cols = np.concatenate((pairs[:, 1], pairs[:, 0]))
    weights = np.concatenate((weight, weight))
    graph = coo_matrix((weights, (rows, cols)), shape=(n, n)).tocsr()
    _, labels = connected_components(graph, directed=False)
    return graph, labels


def section_center(point, tangent, v, faces, triangle_tree):
    """Estimate the centroid of the local muscle cross-section at a path station."""
    tangent = tangent / max(float(np.linalg.norm(tangent)), 1e-12)
    tri_ids = triangle_tree.query_ball_point(point, 0.075)
    if tri_ids:
        triangles = v[faces[np.asarray(tri_ids, dtype=np.int32)]]
        signed = (triangles - point) @ tangent
        centers, lengths = [], []
        # Triangle-plane cuts form short contour segments. Their weighted center
        # is a stable cross-section estimate even for coarse BodyParts3D meshes.
        for tri, ds in zip(triangles, signed):
            hits = []
            for a, b in ((0, 1), (1, 2), (2, 0)):
                da, db = float(ds[a]), float(ds[b])
                if abs(da) < 1e-7:
                    hits.append(tri[a])
                if da * db < -1e-14:
                    hits.append(tri[a] + (da / (da - db)) * (tri[b] - tri[a]))
            if len(hits) >= 2:
                h = np.unique(np.round(hits, 6), axis=0)
                if len(h) >= 2:
                    delta = h[:, None, :] - h[None, :, :]
                    pair_dist = np.linalg.norm(delta, axis=2)
                    a, b = np.unravel_index(int(pair_dist.argmax()), pair_dist.shape)
                    length = float(pair_dist[a, b])
                    midpoint = 0.5 * (h[a] + h[b])
                    if length > 1e-7 and np.linalg.norm(midpoint - point) <= 0.075:
                        centers.append(midpoint)
                        lengths.append(length)
        if centers:
            center = np.average(np.asarray(centers), axis=0, weights=np.asarray(lengths))
            # Keep the estimate in the same longitudinal station as the route.
            offset = center - point
            return point + offset - np.dot(offset, tangent) * tangent
    # Sparse or open cut: average nearby mesh vertices in a narrow cross-section slab.
    local_ids = cKDTree(v).query_ball_point(point, 0.05)
    if len(local_ids) >= 3:
        local = v[np.asarray(local_ids)]
        axial = (local - point) @ tangent
        slab = local[np.abs(axial) <= 0.008]
        if len(slab) >= 3:
            offset = (slab - point).mean(axis=0)
            return point + offset - np.dot(offset, tangent) * tangent
    return point


def trace(v, faces, lines):
    """Follow triangle-connected muscle surfaces, then place dots along section centers."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    if not len(v):
        return []
    graph, labels = mesh_graph(v, faces)
    tree = cKDTree(v)
    triangles = v[faces] if len(faces) else np.empty((0, 3, 3))
    triangle_tree = cKDTree(triangles.mean(axis=1)) if len(triangles) else None
    out = []
    for a, b in lines:
        ia, ib = int(tree.query(a)[1]), int(tree.query(b)[1])
        route_graph = graph
        if labels[ia] != labels[ib]:
            comp_a = np.flatnonzero(labels == labels[ia])
            comp_b = np.flatnonzero(labels == labels[ib])
            gap, nearest = cKDTree(v[comp_b]).query(v[comp_a])
            i = int(gap.argmin())
            if float(gap[i]) <= MAX_PART_GAP:
                ja, jb = int(comp_a[i]), int(comp_b[int(nearest[i])])
                bridge = coo_matrix(
                    (np.asarray([gap[i], gap[i]]),
                     (np.asarray([ja, jb]), np.asarray([jb, ja]))),
                    shape=graph.shape,
                ).tocsr()
                route_graph = graph + bridge
        dist, pred = dijkstra(route_graph, directed=False, indices=ia, return_predecessors=True)
        if not np.isfinite(dist[ib]):
            path = [v[ia], v[ib]]
        else:
            path, k = [], ib
            while k != ia and k >= 0:
                path.append(v[k])
                k = int(pred[k])
            path.append(v[ia])
            path.reverse()
        q = resample(np.vstack(([a], path, [b])), PATH_POINTS)
        if triangle_tree is not None:
            for i in range(1, len(q) - 1):
                tangent = q[min(i + 1, len(q) - 1)] - q[max(i - 1, 0)]
                q[i] = section_center(q[i], tangent, v, faces, triangle_tree)
        for _ in range(2):
            q[1:-1] = 0.2 * q[:-2] + 0.6 * q[1:-1] + 0.2 * q[2:]
        out.append(q)
    return out


def r3(p):
    return [round(float(x), 4) for x in p]


out, skipped, path_off = {}, {}, []
for mi in index:
    m = book[mi["id"]]
    name = rb.clean_key(m["name"])
    entry = rb.ATTACH.get(name)
    if mi.get("mesh_status") == "unavailable" or not mi.get("parts_right"):
        skipped[name] = "筋のメッシュが無い"; continue
    rec = {}
    for side in ("right", "left"):
        toes = m.get("four_region") == "下肢"
        allowed = set(mi[f"bones_{side}"])
        o_b = [b for b in rb.expand(entry["origin_bones"], m["origin"], side, name, toes) if b in allowed]
        i_b = [b for b in rb.expand(entry["insertion_bones"], m["insertion"], side, name, toes) if b in allowed]
        if not o_b or not i_b:
            break
        if set(o_b) == set(i_b):
            break
        mv, mf = muscle_mesh([p for p in mi[f"parts_{side}"] if p in parts], side)
        if not len(mv):
            break
        Do, Di = per_bone(mv, o_b), per_bone(mv, i_b)
        o_pts = centers(contact_groups(mv, Do, Di.min(1)))
        i_pts = centers(contact_groups(mv, Di, Do.min(1)))
        lines = [(a, b) for a, b in pair(o_pts, i_pts) if np.linalg.norm(a - b) >= 0.005]
        if not lines:
            break
        paths = trace(mv, mf, lines)
        tree = cKDTree(mv)
        for p in paths:
            interior = p[2:-2] if len(p) > 4 else p
            path_off.append((float(tree.query(interior)[0].max()), name, side))
        rec[side] = {"origin_bones": o_b, "insertion_bones": i_b, "lines": [[r3(a), r3(b)] for a, b in lines],
                     "paths": [[r3(q) for q in p] for p in paths]}
    if len(rec) == 2:
        out[mi["id"]] = rec
    elif name not in skipped:
        e = entry or {"origin_bones": [], "insertion_bones": []}
        skipped[name] = "起始か停止に骨が無い" if not (e["origin_bones"] and e["insertion_bones"]) else "起始と停止の骨が同じ・または付着部を決められない"

OUT.write_text(json.dumps({"version": 2, "note": "3D付着クイズ用。起始・停止の骨と、筋のメッシュから求めた付着点を結ぶ線(lines: 直線、paths: 筋の走行をたどった線)(右/左)。tools/build_attachment_lines.py で生成",
                           "muscles": out}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(f"出題できる筋: {len(out)} / {len(index)}  (線の数: 平均 {np.mean([len(v['right']['lines']) for v in out.values()]):.1f})")
from collections import Counter
print("除外:", dict(Counter(skipped.values())))
path_off.sort(reverse=True)
print(f"筋腹区間(端点を除く)の点線とメッシュ頂点の距離: 最大 {path_off[0][0] * 1000:.1f}mm ({path_off[0][1]}・{path_off[0][2]})")
far = [x for x in path_off if x[0] > 0.04]
if far:
    print("要確認(40mm超): " + "、".join(f"{n}({s}) {d * 1000:.0f}mm" for d, n, s in far[:20]))
for k, v in sorted(skipped.items()):
    print("  -", k, ":", v)
