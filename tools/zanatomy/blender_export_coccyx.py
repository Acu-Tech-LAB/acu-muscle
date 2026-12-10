"""Z-Anatomy の Startup.blend から、尾骨と仙骨のメッシュ(ワールド座標)を書き出す。tools/split_coccyx.py が、アトラスの Sacrum を仙骨と尾骨に分ける目安に使う。
ZA_OUT=$ZA_DIR/ blender -b Startup.blend --python blender_export_coccyx.py   (出力: coccyx_za.json)
"""
import bpy, json, numpy as np, os
OUT = os.environ.get("ZA_OUT", "/tmp/zanat/")
dg = bpy.context.evaluated_depsgraph_get()
res = {}
for name in ("Coccyx", "Sacrum"):
    o = bpy.data.objects[name]
    oe = o.evaluated_get(dg); me = oe.to_mesh()
    me.calc_loop_triangles()
    co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co)
    M = np.array(o.matrix_world); w = co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
    tri = np.empty(len(me.loop_triangles) * 3, dtype=np.int32); me.loop_triangles.foreach_get("vertices", tri)
    res[name] = {"v": w.tolist(), "f": tri.tolist()}
    oe.to_mesh_clear()
json.dump(res, open(OUT + "coccyx_za.json", "w"))
print("EXPORTED", {k: (len(v["v"]), len(v["f"]) // 3) for k, v in res.items()})
