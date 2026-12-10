import bpy, json, re, numpy as np
dg = bpy.context.evaluated_depsgraph_get()
OUT = "/private/tmp/claude-501/zanat/"
NAME = re.compile(r"^(roots of brachial|.*trunk of brachial|.*cord of brachial|axillary nerve|muscular branches of (axillary|median|radial|ulnar)|superior lateral brachial|musculocutaneous|lateral antebrachial|radial nerve|deep branch of (radial|ulnar)|superficial branch of (radial|ulnar)|inferior lateral brachial|posterior antebrachial|dorsal digital branches of (radial|ulnar)|median nerve|anterior interosseous|palmar branch of (median|ulnar)|common palmar digital|proper palmar digital|\(communicating branch of median|ulnar nerve|dorsal branch of ulnar|suprascapular|dorsal scapular|long thoracic|lateral pectoral|medial pectoral|superior subscapular|inferior subscapular|thoracodorsal|medial brachial|medial antebrachial|anterior branch of medial|posterior branch of medial|subclavian nerve|posterior interosseous|anterior division|posterior division)", re.I)
RES = dict(bevel_res=2, res_u=int(__import__('os').environ.get('RES_U', '6')), sides=1)
meta, arrs = {}, {}
for o in bpy.data.objects:
    if o.type != 'CURVE' or not re.search(r'\.[lr]$', o.name): continue
    cols = [c.name for c in o.users_collection]
    if '7: Nervous system & Sense organs' not in cols: continue
    base = re.sub(r'\.[lr]$', '', o.name)
    if not NAME.match(base) or 'mandibular' in base.lower(): continue
    c = o.data
    orig = dict(bevel_depth=c.bevel_depth, bevel_res=c.bevel_resolution, res_u=c.resolution_u, splines=len(c.splines))
    c.bevel_depth = 0.0022 if orig['bevel_depth'] >= 0.001 else 0.0012; c.bevel_resolution = RES['bevel_res']; c.resolution_u = RES['res_u']
    for sp in c.splines: sp.resolution_u = RES['res_u']
    o.update_tag(); bpy.context.view_layer.update(); dg.update()
    ev = o.evaluated_get(dg); me = ev.to_mesh(); me.calc_loop_triangles()
    n = len(me.vertices); co = np.empty(n * 3); me.vertices.foreach_get("co", co); co = co.reshape(n, 3)
    M = np.array(o.matrix_world); w = co @ M[:3, :3].T + M[:3, 3]
    t = np.empty(len(me.loop_triangles) * 3, dtype=np.int32); me.loop_triangles.foreach_get("vertices", t)
    ev.to_mesh_clear()
    meta[o.name] = dict(orig=orig, verts=n, tris=len(t) // 3, cols=cols)
    arrs[o.name + "|v"] = w.astype(np.float32); arrs[o.name + "|t"] = t.reshape(-1, 3)
np.savez_compressed(OUT + "nerves_ul.npz", **arrs)
json.dump(meta, open(OUT + "nerves_ul_meta.json", "w"), ensure_ascii=False)
print("UL", len(meta), "tris", sum(m['tris'] for m in meta.values()), "verts", sum(m['verts'] for m in meta.values()))
