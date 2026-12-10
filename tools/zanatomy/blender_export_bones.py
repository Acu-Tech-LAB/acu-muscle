"""Z-Anatomy の Startup.blend から、骨と椎間円板のバウンディングボックス(ワールド座標)を書き出す(位置合わせ用)。
椎間円板は骨の分類に入っていないが、脊柱に沿う神経(馬尾・脊髄神経根・交感神経幹)の位置合わせの目印として使う。
blender -b Startup.blend --python blender_export_bones.py   (出力先は OUT)
"""
import bpy, json, numpy as np, os
OUT = os.environ.get("ZA_OUT", "/tmp/zanat/")
bones = {}
for o in bpy.data.objects:
    disc = o.name.startswith('Intervertebral disc ')
    if o.type == 'MESH' and (disc or '1: Skeletal system' in [c.name for c in o.users_collection]) and len(o.data.vertices) > 0 and not o.name.startswith('('):
        co = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("co", co)
        M = np.array(o.matrix_world); w = co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
        bones[o.name] = dict(min=w.min(0).tolist(), max=w.max(0).tolist(), n=len(w))
json.dump(bones, open(OUT + "bones_za.json", "w"), ensure_ascii=False)
print("EXPORTED bones", len(bones))
