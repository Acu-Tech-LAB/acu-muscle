"""3Dのある未確認(draft)の神経を、公開資料(英語版・日本語版 Wikipedia)と突き合わせる。
取得した記載は tools/source_cache/nerves_en.json, nerves_ja.json に保存する。
使い方: python3 tools/verify_nerves.py
"""
import json, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import time, urllib.parse, urllib.request

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
OUT = ROOT / "tools/source_cache"
master = json.load(open(APP / "nerve_master.json", encoding="utf-8"))["nerves"]
mesh = {p["nerve_id"] for p in json.load(open(APP / "AtlasWeb/nerves/nerves.json"))["parts"]}
EXTRA = {"lumbar_plexus", "sacral_plexus"}   # 3Dは無いが、昇格する神経の親になる神経叢
targets = [n for n in master if n["review_status"] == "draft" and (n["id"] in mesh or n["id"] in EXTRA)]

def api_batch(host, titles):
    """複数タイトルをまとめて取得(1回50件まで)。{入力タイトル: (本文, 正規化後タイトル)} を返す"""
    q = urllib.parse.urlencode({"action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main",
                                "format": "json", "titles": "|".join(titles), "redirects": 1})
    req = urllib.request.Request(f"https://{host}/w/api.php", data=q.encode(), headers={"User-Agent": "KishiTeishi-research/1.0 (study app data check)"})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                d = json.load(r)
            break
        except Exception as e:
            print("再試行", attempt, e); time.sleep(3 * (attempt + 1))
    else:
        return {}
    qd = d["query"]
    redirect = {x["from"]: x["to"] for x in qd.get("redirects", [])}
    norm = {x["from"]: x["to"] for x in qd.get("normalized", [])}
    pages = {p["title"]: p for p in qd["pages"].values()}
    out = {}
    for t in titles:
        t1 = norm.get(t, t); t2 = redirect.get(t1, t1)
        p = pages.get(t2)
        out[t] = (p["revisions"][0]["slots"]["main"]["*"], t2) if p and "revisions" in p else (None, t2)
    return out


EN = {
    "lumbar_plexus": "Lumbar plexus", "sacral_plexus": "Sacral plexus",  # 英語版の記事名(アプリの英語名と異なるもの)
    "olfactory": "Olfactory nerve", "optic": "Optic nerve", "oculomotor": "Oculomotor nerve", "trochlear": "Trochlear nerve",
    "trigeminal": "Trigeminal nerve", "ophthalmic": "Ophthalmic nerve", "maxillary": "Maxillary nerve", "mandibular": "Mandibular nerve",
    "buccal": "Buccal nerve", "lingual": "Lingual nerve", "inferior_alveolar": "Inferior alveolar nerve", "mental": "Mental nerve",
    "mylohyoid_nerve": "Nerve to mylohyoid", "abducens": "Abducens nerve", "facial": "Facial nerve", "chorda_tympani": "Chorda tympani",
    "vestibulocochlear": "Vestibulocochlear nerve", "vestibular": "Vestibular nerve", "cochlear": "Cochlear nerve",
    "glossopharyngeal": "Glossopharyngeal nerve", "vagus": "Vagus nerve", "accessory": "Accessory nerve", "hypoglossal": "Hypoglossal nerve",
    "spinal_nerve_roots": "Dorsal root of spinal nerve", "cauda_equina": "Cauda equina", "sympathetic_trunk": "Sympathetic trunk",
    "iliohypogastric": "Iliohypogastric nerve", "ilioinguinal": "Ilioinguinal nerve", "genitofemoral": "Genitofemoral nerve",
    "pudendal": "Pudendal nerve", "lateral_femoral_cutaneous": "Lateral cutaneous nerve of thigh", "femoral": "Femoral nerve",
    "saphenous": "Saphenous nerve", "obturator": "Obturator nerve", "superior_gluteal": "Superior gluteal nerve",
    "nerve_to_piriformis": "Nerve to piriformis", "nerve_to_quadratus_femoris": "Nerve to quadratus femoris",
    "posterior_femoral_cutaneous": "Posterior cutaneous nerve of thigh", "sciatic": "Sciatic nerve", "tibial": "Tibial nerve",
    "medial_sural_cutaneous": "Medial sural cutaneous nerve", "sural": "Sural nerve", "common_fibular": "Common fibular nerve",
    "deep_fibular": "Deep fibular nerve", "superficial_fibular": "Superficial fibular nerve", "medial_plantar": "Medial plantar nerve",
    "lateral_plantar": "Lateral plantar nerve",
}
JA = {
    "lumbar_plexus": "腰神経叢", "sacral_plexus": "仙骨神経叢",  # 日本語版の記事名(アプリの日本語名と異なるもの)
    "spinal_nerve_roots": "脊髄神経", "cauda_equina": "馬尾", "sympathetic_trunk": "交感神経幹", "mylohyoid_nerve": "顎舌骨筋神経",
    "lateral_femoral_cutaneous": "外側大腿皮神経", "ophthalmic": "眼神経", "maxillary": "上顎神経", "mandibular": "下顎神経",
    "mental": "オトガイ神経", "medial_plantar": "内側足底神経", "lateral_plantar": "外側足底神経",
}
for lang, host, names, fn in (("en", "en.wikipedia.org", EN, "nerves_en.json"), ("ja", "ja.wikipedia.org", JA, "nerves_ja.json")):
    titles = {n["id"]: names.get(n["id"]) or (n["name_en"].capitalize() if lang == "en" else re.sub(r"\(.*?\)", "", n["name_ja"])) for n in targets}
    got = {}
    ts = list(titles.values())
    for i in range(0, len(ts), 40):
        got.update(api_batch(host, ts[i:i + 40]))
    out = {nid: {"query": t, "title": got[t][1], "text": got[t][0]} for nid, t in titles.items() if t in got}
    if (OUT / fn).exists():                       # 既存の取得結果は残し、今回の分を上書きして足す
        old = json.load(open(OUT / fn, encoding="utf-8"))
        old.update({k: v for k, v in out.items() if v["text"] or k not in old})
        out = old
    json.dump(out, open(OUT / fn, "w", encoding="utf-8"), ensure_ascii=False)
    print(lang, "取得", sum(1 for v in out.values() if v["text"]), "/", len(titles), "  無し:", [k for k, v in out.items() if not v["text"]])
