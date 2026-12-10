"""Z-Anatomy の全身の末梢神経・脳神経(カーブと一部のメッシュ)を、細い管のメッシュとして書き出す。

対象: 「7: Nervous system & Sense organs」のうち「Nerves」コレクションに入るカーブ/メッシュと、
      「Cranial nerves」に入るメッシュ(三叉神経の運動根・感覚根など)。脳・脊髄・髄膜・感覚器は神経の走行ではないため対象外。
使い方: RES_U=6 ZA_OUT=/private/tmp/claude-501/zanat/ blender -b Startup.blend --python tools/zanatomy/blender_export_nerves_all.py
出力: $ZA_OUT/nerves_all.npz(名前|v = ワールド座標の頂点, 名前|t = 三角形)と nerves_all_meta.json
"""
import bpy, json, os, numpy as np

OUT = os.environ.get("ZA_OUT", "/private/tmp/claude-501/zanat/")
RES_U = int(os.environ.get("RES_U", "6"))
NS = "7: Nervous system & Sense organs"
dg = bpy.context.evaluated_depsgraph_get()
MIN_RADIUS_MM = float(os.environ.get("MIN_RADIUS_MM", "0.6"))
ORIG = {}
meta, arrs = {}, {}
for o in bpy.data.objects:
    cols = [c.name for c in o.users_collection]
    if NS not in cols or o.name.endswith(".j"):
        continue
    if not ("Nerves" in cols and o.type in ("CURVE", "MESH")) and not ("Cranial nerves" in cols and o.type == "MESH"):
        continue
    orig = {}
    if o.type == "CURVE":
        c = o.data
        # 注意: 左右(.l/.r)の神経は同じ曲線データを共有している。データを書き換えると、もう一方の「原本の値」も変わってしまう。
        # (以前は太さを書き換えてから右側を読み、右だけ2倍近く太くなっていた) → 原本の値は最初に1回だけ記録し、書き換えは1データにつき1回にする
        if c.name not in ORIG:
            ORIG[c.name] = dict(bevel_depth=c.bevel_depth, bevel_res=c.bevel_resolution, res_u=c.resolution_u, splines=len(c.splines))
            # 太さは、原本のとおり「基準の半径(0.5mm) × 点ごとの倍率」。坐骨神経は最大12倍(半径6mm)で、教科書の「人体で最大の神経」と合う。
            # 基準の半径は上書きしない。細すぎて見えない枝だけ、最小半径 MIN_RADIUS_MM に下限をつける(倍率を引き上げる)
            floor = MIN_RADIUS_MM / 1000.0 / c.bevel_depth
            for sp in c.splines:
                for pt in (sp.bezier_points if sp.type == "BEZIER" else sp.points):
                    pt.radius = max(pt.radius, floor)
            c.bevel_resolution = 2
            c.resolution_u = RES_U
            for sp in c.splines:
                sp.resolution_u = RES_U
            o.update_tag(); bpy.context.view_layer.update(); dg.update()
        orig = ORIG[c.name]
    ev = o.evaluated_get(dg); me = ev.to_mesh(); me.calc_loop_triangles()
    n = len(me.vertices)
    if n == 0 or len(me.loop_triangles) == 0:
        ev.to_mesh_clear(); continue
    co = np.empty(n * 3); me.vertices.foreach_get("co", co); co = co.reshape(n, 3)
    M = np.array(o.matrix_world); w = co @ M[:3, :3].T + M[:3, 3]
    t = np.empty(len(me.loop_triangles) * 3, dtype=np.int32); me.loop_triangles.foreach_get("vertices", t)
    ev.to_mesh_clear()
    meta[o.name] = dict(type=o.type, orig=orig, verts=n, tris=len(t) // 3, cols=cols)
    arrs[o.name + "|v"] = w.astype(np.float32); arrs[o.name + "|t"] = t.reshape(-1, 3)
np.savez_compressed(OUT + "nerves_all.npz", **arrs)
json.dump(meta, open(OUT + "nerves_all_meta.json", "w"), ensure_ascii=False)
print("ALL", len(meta), "tris", sum(m["tris"] for m in meta.values()), "verts", sum(m["verts"] for m in meta.values()))
