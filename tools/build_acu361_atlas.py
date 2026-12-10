#!/usr/bin/env python3
"""Convert Acu-Echo's Acu361 v1.0.1 packs into the viewer's atlas.json + models/body-*.bin.

The geometry is CC BY-SA 4.0 (Acu361 / Z-Anatomy). Vertices are not edited: the packs are merged
(a structure shared by several packs is taken once) and moved back to the viewer frame
(metres, +x = the body's left, +y = up, +z = front). The packs are only read.
"""
import collections
import hashlib
import json
import re
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
PACKS = ROOT.parent / "Acu-Echo" / "Content" / "AnatomyPacks"
OUT = ROOT / "Kishi-Teishi" / "Kishi-Teishi" / "AtlasWeb" / "models"
CHUNK_BYTES = 4_500_000

SYSTEMS = {"bone": "skeletal", "muscle": "muscular", "tendon": "muscular", "fascia": "connective",
           "artery": "arterial", "vein": "venous", "nerve": "nervous", "air": "respiratory",
           "organ": "digestive", "fluid": "lymphatic", "skin": "integumentary"}
# 筋の層に入っているが、全身の筋としては描かないもの
NOT_MUSCLE = re.compile(r"bursa|sheath|retinacul|ligament|membrane|fascia|septum|trochlea", re.I)


def system_of(s):
    kind, name = s["tissueKind"], s["nameEN"]
    if name.startswith("Tensor fasciae latae"):   # 名前の fascia で筋膜に分類されているが、筋
        return "muscular"
    if kind == "cartilage":
        # 肋軟骨と甲状軟骨は筋の起始・停止になるので、骨と同じに扱う
        return "skeletal" if "costal cartilage" in name.lower() or name == "Thyroid cartilage" else "connective"
    if kind in ("muscle", "tendon") and NOT_MUSCLE.search(name):
        return "connective"
    return SYSTEMS.get(kind, "connective")


def read_structures():
    found = {}
    for path in sorted(PACKS.glob("*/manifest.json")):
        manifest = json.loads(path.read_text())
        blob = (path.parent / manifest["computeFile"]).read_bytes()
        assert hashlib.sha256(blob).hexdigest() == manifest["computeSHA256"], f"{path.parent.name}: compute.bin mismatch"
        for s in manifest["structures"]:
            ref = s["compute"]
            v = np.frombuffer(blob, "<f4", ref["vertexCount"] * 3, ref["vertexByteOffset"]).reshape(-1, 3)
            i = np.frombuffer(blob, "<u4", ref["triangleCount"] * 3, ref["indexByteOffset"]).reshape(-1, 3)
            key = s["structureID"]
            if key in found:
                assert np.array_equal(found[key][1], v) and np.array_equal(found[key][2], i), f"{key}: differs between packs"
                continue
            found[key] = (s, v, i)
    return found


def normals_of(v, tri):
    face = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, tri[:, k], face)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    return np.round(n * 32767).astype("<i2")


def main():
    structures = read_structures()
    parts, chunks, buf = [], [], bytearray()
    names = collections.Counter(s["nameEN"] for s, _, _ in structures.values())
    assert max(names.values()) == 1, [n for n, c in names.items() if c > 1]

    def add(array):
        buf.extend(b"\0" * (-len(buf) % 4))
        offset = len(buf)
        buf.extend(array.tobytes())
        return offset

    def flush():
        if buf:
            name = f"body-{len(chunks)}.bin"
            (OUT / name).write_bytes(buf)
            chunks.append({"url": f"/models/{name}", "bytes": len(buf)})
            buf.clear()

    for old in OUT.glob("body-*.bin"):
        old.unlink()
    for key, (s, mm, tri) in sorted(structures.items(), key=lambda kv: (system_of(kv[1][0]), kv[0])):
        # パックの座標(mm: X=左, Y=後, Z=上) → ビューアの座標(m: x=左, y=上, z=前)
        v = np.stack([mm[:, 0], mm[:, 2], -mm[:, 1]], axis=1).astype("<f4") / np.float32(1000)
        parts.append({"id": key, "name": s["nameEN"], "conceptId": key, "system": system_of(s),
                      "chunk": len(chunks), "positions": add(v), "normals": add(normals_of(v, tri)),
                      "indices": add(tri.astype("<u4")), "vertexCount": len(v), "indexCount": tri.size,
                      "bounds": [v.min(axis=0).tolist(), v.max(axis=0).tolist()]})
        if len(buf) >= CHUNK_BYTES:
            flush()
    flush()

    triangles = sum(p["indexCount"] // 3 for p in parts)
    atlas = {"version": "acu361-1.0.1", "sex": "male",
             "source": "Acu361 v1.0.1 (Z-Anatomy), CC BY-SA 4.0",
             "scope": "Kidneys, inner ear, lung lobes, brain and male external genitalia are excluded.",
             "triangles": triangles, "parts": parts, "chunks": chunks, "concepts": []}
    (OUT / "atlas.json").write_text(json.dumps(atlas, ensure_ascii=False, separators=(",", ":")))
    print(f"{len(parts)} structures, {triangles} triangles, {len(chunks)} chunks, "
          f"{sum(c['bytes'] for c in chunks) / 1e6:.1f} MB")
    print(collections.Counter(p["system"] for p in parts))


if __name__ == "__main__":
    main()
