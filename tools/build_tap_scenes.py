"""「3D筋タップ」クイズの場面(出題の筋と一緒に出す周りの筋・最初の視点)を、筋ごとに前もって決める。

3D画面(studio.html の loadTap)が出題のたびに行っていた計算と同じ規則で、ここで1回だけ計算して書き出す。
iPhone では出題のたびに光線の当たり判定を数百回行うと重い(Mac でも最大0.5秒)ため。
  1. 出題の筋の範囲の近く(筋の大きさの25%、2〜5cm)に部品がある筋を、近い順に最大24筋選ぶ
  2. 正面・後面・側面それぞれで、出題の筋を隠す筋(調べた点の1割以上を隠すもの)を外したと仮定する
     (出題の筋の頂点から視点の方向へ光線を出し、何かに当たれば「隠れている」)
  3. 外した後に出題の筋がいちばん見える向きを選ぶ。骨は外さないが、隠すものとして数える
     (背部の筋を胸側から肋骨越しに見せるような、不自然な向きを選ばないため)
右側だけを書き出す(クイズは右側で出題する)。書き出していない筋は、3D画面がその場で計算する。
使い方: python3 tools/build_tap_scenes.py
出力: Kishi-Teishi/Kishi-Teishi/AtlasWeb/tap_scenes.json
"""
import json
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
MODELS = APP / "AtlasWeb/models"
OUT = APP / "AtlasWeb/tap_scenes.json"

atlas = json.loads((MODELS / "atlas.json").read_text())
parts = {}
for p in atlas["parts"]:   # 名前は完全一致で引き、無ければ小文字で引く(studio.html の partOf と同じ)
    parts[p["name"]] = p
    parts.setdefault(p["name"].lower(), p)
book = json.loads((APP / "muscle_book.json").read_text(encoding="utf-8"))
names = json.loads((APP / "structure_names_ja.json").read_text(encoding="utf-8"))
index = json.loads((APP / "AtlasWeb/muscle_mesh_index.json").read_text(encoding="utf-8"))["muscles"]
by_id = {m["id"]: m for m in index}
region_of = {m["id"]: m.get("four_region") for m in book}
chunks = {}

MAX_NEIGHBORS = 24
SAMPLES = 36
VIEWS = {"front": (0, .05, 1), "back": (0, .05, -1), "side": (-1, .05, 0)}   # side は右側を外から見る向き
# 下・上からの視点(足底の筋など)。見慣れない向きなので、前・後・側より15%以上よく見えるときだけ選ぶ。
# 縦に長い筋(下腿の筋など)は端から見ることになり形が分からないので、使わない。
# 使うのは下肢(足底の筋)と頭頸部(舌骨の筋)だけ。体幹・上肢(大円筋・棘上筋など)は真下・真上から見ても位置が分からない
EXTRA_REGIONS = {"下肢", "頭頸部"}
EXTRA_VIEWS = {"bottom": (0, -1, .001), "top": (0, 1, .001)}
EXTRA_MARGIN = 0.15


def is_bone(p):
    """骨か。アトラスでは一部の筋・腱(前脛骨筋・肩甲下筋・腸脛靭帯など16部品)が骨格系に入っているため、名前の種類で判定する"""
    return p["system"] == "skeletal" and names.get(p["name"].lower(), {}).get("kind", "bone") == "bone"


def part_of(n):
    return parts.get(n) or parts.get(n.lower())


def chunk(i):
    if i not in chunks:
        chunks[i] = (MODELS / Path(atlas["chunks"][i]["url"]).name).read_bytes()
    return chunks[i]


def geometry(p):
    buf = chunk(p["chunk"])
    v = np.frombuffer(buf, np.float32, p["vertexCount"] * 3, p["positions"]).reshape(-1, 3).astype(float)
    f = np.frombuffer(buf, np.uint32, p["indexCount"], p["indices"]).reshape(-1, 3)
    return v, f


# 部品名 → その部品を含む筋のID(1つの部品が複数の筋に属することがある)
part_muscles = {}
for m in index:
    for n in (m.get("parts_right") or []) + (m.get("parts_left") or []):
        part_muscles.setdefault(n, [])
        if m["id"] not in part_muscles[n]:
            part_muscles[n].append(m["id"])


def near(lo, hi, b, pad):
    return all(b[0][k] <= hi[k] + pad and b[1][k] >= lo[k] - pad for k in range(3))


def gap(lo, hi, b):
    return float(np.linalg.norm([max(0, b[0][k] - hi[k], lo[k] - b[1][k]) for k in range(3)]))


def hits(origins, d, tri):
    """各光線(起点 origins、向き d)が三角形の集まりに当たるか(Möller–Trumbore、両面、距離 0〜3m)"""
    v0, e1, e2 = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]
    pv = np.cross(d, e2)
    det = (e1 * pv).sum(1)
    ok = np.abs(det) > 1e-12
    v0, e1, e2, pv, det = v0[ok], e1[ok], e2[ok], pv[ok], det[ok]
    out = np.zeros(len(origins), bool)
    if not len(det):
        return out
    inv = 1 / det
    for i, o in enumerate(origins):
        tv = o - v0
        u = (tv * pv).sum(1) * inv
        m = (u >= 0) & (u <= 1)
        if not m.any():
            continue
        qv = np.cross(tv[m], e1[m])
        v = (qv @ d) * inv[m]
        t = (qv * e2[m]).sum(1) * inv[m]
        out[i] = bool(((v >= 0) & (u[m] + v <= 1) & (t > 0) & (t <= 3)).any())
    return out


def scene(mid):
    target = [n for n in by_id[mid]["parts_right"] if part_of(n)]
    tv = np.vstack([geometry(part_of(n))[0] for n in target])
    lo, hi = tv.min(0), tv.max(0)
    pad = min(0.05, max(0.02, float(np.linalg.norm(hi - lo)) * 0.25))
    cands = []
    for m in index:
        if m["id"] == mid:
            continue
        ds = [gap(lo, hi, part_of(n)["bounds"]) for n in (m.get("parts_right") or [])
              if part_of(n) and part_of(n).get("bounds") and near(lo, hi, part_of(n)["bounds"], pad)]
        if ds:
            cands.append((min(ds), m["id"]))
    cands.sort()
    meshes = list(dict.fromkeys(target))
    for _, cid in cands[:MAX_NEIGHBORS]:
        meshes += [n for n in by_id[cid]["parts_right"] if part_of(n) and n not in meshes]
    owns = lambda n: mid in part_muscles.get(n, [mid])
    others = [n for n in meshes if not owns(n)]
    pts = tv[::max(1, len(tv) // SAMPLES)]
    tris = {n: (lambda g: g[0][g[1]])(geometry(part_of(n))) for n in others}
    # 3D画面で一緒に出す骨(出題の筋の3cm以内。studio.html の loadTap と同じ条件)
    bones = [(lambda g: g[0][g[1]])(geometry(b)) for b in atlas["parts"] if is_bone(b)
             and not any(w in b["name"].lower() for w in ("tooth", "gingiva", "intervertebral")) and near(lo, hi, b["bounds"], 0.03)]
    bone_tris = np.vstack(bones) if bones else np.zeros((0, 3, 3))
    results = {}
    for view, d in {**VIEWS, **EXTRA_VIEWS}.items():
        d = np.array(d, float) / np.linalg.norm(d)
        origins = pts + d * 0.002
        blocked = {n: hits(origins, d, tris[n]) for n in others}
        drop = {i for n, b in blocked.items() if b.sum() >= max(2, len(pts) * 0.1) for i in part_muscles.get(n, [])}
        kept = [n for n in meshes if owns(n) or not set(part_muscles.get(n, [])) & drop]
        hidden = hits(origins, d, bone_tris) if len(bone_tris) else np.zeros(len(pts), bool)
        for n in kept:
            if n in blocked:
                hidden |= blocked[n]
        results[view] = (1 - float(hidden.mean()), kept)
    view = max(VIEWS, key=lambda v: results[v][0])   # 同じなら前・後・側の順
    extra = max(EXTRA_VIEWS, key=lambda v: results[v][0])
    size = hi - lo
    if (region_of.get(mid) in EXTRA_REGIONS and size[1] < 1.5 * max(size[0], size[2])
            and results[extra][0] > results[view][0] + EXTRA_MARGIN):
        view = extra
    visible, kept = results[view]
    return {"view": view, "parts": kept}, visible, len(pts)


def main():
    targets = [m["id"] for m in book if m.get("mesh_status") == "ok" and by_id.get(m["id"], {}).get("parts_right")]
    out, report = {}, []
    for mid in targets:
        sc, vis, n = scene(mid)
        out[mid] = sc
        report.append((vis, by_id[mid]["cleanName"], sc["view"], len(sc["parts"])))

    OUT.write_text(json.dumps({"version": 1, "side": "right",
                               "note": "3D筋タップ用。出題の筋と一緒に出す部品(parts)と最初の視点(view)。tools/build_tap_scenes.py で生成",
                               "muscles": out}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    report.sort()
    print(f"書き出した筋: {len(out)}  出題の筋が見える割合(選んだ視点、骨も隠すものとして数える): 中央値 {np.median([r[0] for r in report]):.0%}、最小 {report[0][0]:.0%}")
    print("見えにくい筋(上位8):")
    for vis, name, view, k in report[:8]:
        print(f"  {name:12s} {vis:4.0%}  視点 {view}  部品 {k}")


if __name__ == "__main__":   # build_learn_content.py から関数だけを使えるようにする
    main()
