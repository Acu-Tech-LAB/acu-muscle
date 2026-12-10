#!/usr/bin/env python3
"""骨指標のピン(landmarks.json)を、旧モデル(BodyParts3D)の骨から Acu361 の同じ骨へ移す。

骨ごとに、旧メッシュを新メッシュへ相似変換で重ね合わせ(ICP)、ピンを同じ変換で移してから表面に乗せる。
旧モデルは git の履歴から読む。一度だけ実行する: python3 tools/transfer_landmarks.py <旧モデルのあるコミット>
"""
import ast
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

from acu361_names import bone_base

ROOT = Path(__file__).resolve().parent.parent
APP = "Kishi-Teishi/Kishi-Teishi/AtlasWeb"
OLD = sys.argv[1]


def old_file(path):
    return subprocess.check_output(["git", "show", f"{OLD}:{APP}/{path}"], cwd=ROOT)


def load(read):
    atlas = json.loads(read("models/atlas.json"))
    parts, cache = {p["name"]: p for p in atlas["parts"]}, {}

    def mesh(name):
        p = parts[name]
        if p["chunk"] not in cache:
            cache[p["chunk"]] = read(f"models/body-{p['chunk']}.bin")
        buf, n = cache[p["chunk"]], p["vertexCount"]
        v = np.frombuffer(buf, "<f4", n * 3, p["positions"]).reshape(-1, 3).astype(float)
        nv = np.frombuffer(buf, "<i2", n * 3, p["normals"]).reshape(-1, 3) / 32767.0
        return v, nv

    return parts, mesh


def similarity(a, b):
    """a の点を b の点へ重ねる相似変換(Umeyama)"""
    ma, mb = a.mean(0), b.mean(0)
    A, B = a - ma, b - mb
    U, S, Vt = np.linalg.svd(B.T @ A / len(a))
    D = np.diag([1, 1, np.sign(np.linalg.det(U @ Vt))])
    R = U @ D @ Vt
    scale = np.trace(np.diag(S) @ D) / (A ** 2).sum(1).mean()
    return scale, R, mb - scale * R @ ma


def register(src, dst):
    """外形の箱を合わせてから ICP。双方向の最寄り点を使い、片側だけが長いメッシュに引きずられないようにする"""
    s = np.linalg.norm(np.ptp(dst, axis=0)) / np.linalg.norm(np.ptp(src, axis=0))
    R, t = np.eye(3), (dst.max(0) + dst.min(0)) / 2 - s * (src.max(0) + src.min(0)) / 2
    dst_tree = cKDTree(dst)
    for _ in range(60):
        moved = s * src @ R.T + t
        _, i = dst_tree.query(moved)
        _, j = cKDTree(moved).query(dst)
        a, b = np.vstack((src, src[j])), np.vstack((dst[i], dst))
        keep = np.linalg.norm(s * a @ R.T + t - b, axis=1)
        mask = keep <= np.percentile(keep, 90)
        s, R, t = similarity(a[mask], b[mask])
    residual = float(np.median(dst_tree.query(s * src @ R.T + t)[0]))
    return s, R, t, residual


def main():
    old_parts, old_mesh = load(old_file)
    new_parts, new_mesh = load(lambda p: (ROOT / APP / p).read_bytes())
    path = ROOT / APP / "landmarks.json"
    landmarks = json.loads(old_file("landmarks.json"))
    # どの骨に乗るかは snap_landmarks.py の表で決める
    table = (ROOT / "tools/snap_landmarks.py").read_text()
    start = table.index("EXPECT = {") + len("EXPECT = ")
    expect = ast.literal_eval(table[start:table.index("\n}\n", start) + 2])
    fits = {}
    for lm in landmarks:
        pos = np.array(lm["pos"])
        new_name = expect[lm["id"]]
        base = new_name[:-2] if new_name.endswith(".r") else new_name
        bone = next(n for n in old_parts if not n.startswith("Left ") and bone_base(n) == base)
        if bone not in fits:
            fits[bone] = register(old_mesh(bone)[0], new_mesh(new_name)[0])
        s, R, t, residual = fits[bone]
        moved = s * R @ pos + t
        v, nv = new_mesh(new_name)
        i = int(np.linalg.norm(v - moved, axis=1).argmin())
        gap = float(np.linalg.norm(v[i] - moved))
        lm["pos"] = [round(float(x), 4) for x in v[i]]
        lm["normal"] = [round(float(x), 3) for x in nv[i] / (np.linalg.norm(nv[i]) or 1)]
        print(f"{lm['id']:28s}{new_name:26s}骨の残差 {residual * 1000:5.1f}mm  表面まで {gap * 1000:5.1f}mm")
    path.write_text(json.dumps(landmarks, ensure_ascii=False, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
