#!/usr/bin/env python3
"""全身モデル(Acu361 v1.0.1)の中の神経を、神経ビューア用の nerves.json / nerves.bin に書き出す。

神経は全身モデルと同じ座標なので、位置合わせはしない(以前の薄板スプライン変形は不要)。頂点は変えない。
神経ID と日本語名は tools/zanatomy/nerve_catalog.py。脊髄の中の伝導路・核と脊髄神経節は対象にしない。
使い方: python3 tools/build_acu361_atlas.py の後に python3 tools/build_acu361_nerves.py
"""
import hashlib
import json
import re
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "Kishi-Teishi/Kishi-Teishi/AtlasWeb"
OUT = WEB / "nerves"
sys.path.insert(0, str(ROOT / "tools/zanatomy"))
from nerve_catalog import PARTS   # noqa: E402

CNS = re.compile(r"tract|fascicul|horn of spinal|canal|nucleus|intermediate substance|reticular process|"
                 r"matter of spinal|Spinal ganglion", re.I)


def main():
    atlas = json.loads((WEB / "models/atlas.json").read_text())
    chunks = {}
    parts, vbuf, ibuf, unmapped = [], bytearray(), bytearray(), []
    for p in sorted((p for p in atlas["parts"] if p["system"] == "nervous"), key=lambda p: p["name"]):
        m = re.search(r"\.([lr])$", p["name"])
        base = re.sub(r"\.[lr]$", "", p["name"])
        if base not in PARTS:
            if not CNS.search(base):
                unmapped.append(p["name"])
            continue
        nid, ja = PARTS[base]
        i = p["chunk"]
        if i not in chunks:
            chunks[i] = (WEB / "models" / Path(atlas["chunks"][i]["url"]).name).read_bytes()
        v = np.frombuffer(chunks[i], "<f4", p["vertexCount"] * 3, p["positions"]).reshape(-1, 3)
        f = np.frombuffer(chunks[i], "<u4", p["indexCount"], p["indices"])
        assert len(v) < 65536, p["name"]   # ビューアのインデックスは uint16
        cx = float(v[:, 0].mean())
        side = m.group(1) if m else "c" if abs(cx) < 0.02 else "r" if cx < 0 else "l"
        parts.append({"id": f"{nid}:{side}:{len(parts)}", "name_en": base, "name_ja": ja, "nerve_id": nid, "side": side,
                      "vertexCount": len(v), "indexCount": int(f.size), "positions": len(vbuf), "indices": len(ibuf),
                      "bounds": [v.min(0).astype(float).round(5).tolist(), v.max(0).astype(float).round(5).tolist()]})
        vbuf += v.tobytes()
        ib = f.astype("<u2").tobytes()
        ibuf += ib + bytes(len(ib) % 4)   # 4バイト境界
    assert not unmapped, unmapped
    for p in parts:
        p["indices"] += len(vbuf)   # インデックスは全頂点の後ろ

    data = bytes(vbuf) + bytes(ibuf)
    (OUT / "nerves.bin").write_bytes(data)
    (OUT / "nerves.json").write_text(json.dumps({
        "version": "2.0", "coordinate": "atlas.json と同じ (meters, Y-up, right side = -x)", "indicesBase": 0,
        "note": "positions・indices は nerves.bin の先頭からのバイト位置。頂点は float32 x3(全部品分が先頭に続き)、インデックスは uint16(その後ろ)。side は r/l/c(c=正中)。name_ja は3Dで出す部品名。",
        "parts": parts}, ensure_ascii=False), encoding="utf-8")
    (OUT / "nerve_registration.json").write_text(json.dumps({
        "schema_version": "2.0.0",
        "source": {"name": "Acu361 v1.0.1 (Z-Anatomy)", "url": "https://github.com/Elwyn921/Acu361",
                   "revision": "9a5ccc1dd5b9458bf624e7be539d5cc87d81f33b", "license": "CC BY-SA 4.0"},
        "method": "全身モデル(models/)の神経をそのまま抜き出した。位置合わせ・変形なし。",
        "nerves_bin_sha256": hashlib.sha256(data).hexdigest(),
        "limitations": ["走行・太さ・位置は医学的な監修前"]}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"神経パーツ {len(parts)} / 神経ID {len({p['nerve_id'] for p in parts})} / {len(data) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
