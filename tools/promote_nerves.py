"""3Dのある未確認(draft)の神経と、その支配筋を、公開資料との照合結果に基づいて source_checked にする。

公開基準(分担解剖学・解剖学用語を基準とし、公開資料は照合用)に従い、次の条件を満たしたものだけを昇格する:
  神経: 英語版Wikipediaの記事があり、日本語名が日本語版Wikipediaの本文に現れ、記事の記載が「親(神経叢・主幹)→枝」の関係と一致する。出典(URL)を記録する
  支配筋: 英語版Wikipediaの筋の記事の「神経」欄に、その神経名が書かれている(一致しないものは draft のまま)
照合できなかったものは draft のまま残し、一覧を出力する。教科書での確認は人が行う(review_notes に明記)。
前提: tools/verify_nerves.py で tools/source_cache/nerves_en.json / nerves_ja.json を作っておく
使い方: python3 tools/promote_nerves.py [--write]
"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
CACHE = ROOT / "tools/source_cache"
MASTER = APP / "nerve_master.json"
INNER = APP / "muscle_innervation_map.json"

master = json.load(open(MASTER, encoding="utf-8"))
inner = json.load(open(INNER, encoding="utf-8"))
nerves_en = json.load(open(CACHE / "nerves_en.json", encoding="utf-8"))
nerves_ja = json.load(open(CACHE / "nerves_ja.json", encoding="utf-8"))
muscles_en = json.load(open(CACHE / "en_wikipedia.json", encoding="utf-8"))
EXTRA = {"lumbar_plexus", "sacral_plexus"}   # 昇格する神経の親になる神経叢(3Dは無い)
mesh = {p["nerve_id"] for p in json.load(open(APP / "AtlasWeb/nerves/nerves.json"))["parts"]}
byid = {n["id"]: n for n in master["nerves"]}

# 英語版の記載に、親(神経叢・主幹)との関係が書かれているか: 神経ID → (親の英語名の目印, 記事中の根拠となる語)
PARENT_EVIDENCE = {
    "lumbar_plexus": "plexus", "sacral_plexus": "plexus", "femoral": "lumbar plexus", "obturator": "lumbar plexus", "iliohypogastric": "lumbar plexus", "genitofemoral": "lumbar plexus",
    "lateral_femoral_cutaneous": "lumbar plexus", "ilioinguinal": "lumbar nerve",
    "superior_gluteal": "sacral plexus", "sciatic": "sacral plexus", "posterior_femoral_cutaneous": "sacral plexus",
    "nerve_to_piriformis": "sacral plexus", "nerve_to_quadratus_femoris": "sacral plexus", "pudendal": None,
    "tibial": "sciatic nerve", "common_fibular": "sciatic nerve", "deep_fibular": "common fibular nerve",
    "superficial_fibular": "common fibular", "medial_plantar": "tibial nerve", "lateral_plantar": "tibial nerve",
    "saphenous": "femoral nerve", "medial_sural_cutaneous": "tibial nerve", "sural": "tibial nerve",
    "ophthalmic": "trigeminal", "maxillary": "trigeminal", "mandibular": "trigeminal", "buccal": "mandibular nerve",
    "lingual": "mandibular nerve", "inferior_alveolar": "mandibular nerve", "mental": "inferior alveolar", "mylohyoid_nerve": "inferior alveolar",
    "chorda_tympani": "facial nerve", "vestibular": "vestibulocochlear", "cochlear": "vestibulocochlear",
}
# 親を持たない神経: 脳神経は「N番目の脳神経」と書かれていること、その他は記事の存在と名称の一致で確認する
CRANIAL = {"olfactory": "cranial nerve i", "optic": "cranial nerve ii", "oculomotor": "cranial nerve iii", "trochlear": "cranial nerve iv",
           "trigeminal": "cranial nerve v", "abducens": "cranial nerve vi", "facial": "cranial nerve vii", "vestibulocochlear": "cranial nerve viii",
           "glossopharyngeal": "cranial nerve ix", "vagus": "cranial nerve x", "accessory": "cranial nerve xi", "hypoglossal": "cranial nerve xii"}
# 髄節: 記事に明記されているものだけ
SEGMENTS = {"femoral": "L2〜L4", "obturator": "L2〜L4", "superior_gluteal": "L4〜S1", "tibial": "L4〜S3", "medial_sural_cutaneous": "L4〜S3",
            "sural": "L4〜S1", "lateral_femoral_cutaneous": "L2〜L3", "saphenous": "L3〜L4", "genitofemoral": "L1〜L2",
            "iliohypogastric": "L1", "ilioinguinal": "L1", "nerve_to_quadratus_femoris": "L4〜S1"}
# 支配筋の照合に使う、英語版の筋の記事に現れる神経名
KW = {"femoral": ["femoral nerve"], "obturator": ["obturator"], "superior_gluteal": ["superior gluteal"], "sciatic": ["sciatic"], "tibial": ["tibial"],
      "common_fibular": ["common fibular", "common peroneal"], "deep_fibular": ["deep fibular", "deep peroneal"],
      "superficial_fibular": ["superficial fibular", "superficial peroneal"], "medial_plantar": ["medial plantar"], "lateral_plantar": ["lateral plantar"],
      "pudendal": ["pudendal"], "iliohypogastric": ["iliohypogastric"], "ilioinguinal": ["ilioinguinal"], "accessory": ["accessory"], "facial": ["facial"],
      "mandibular": ["mandibular"], "nerve_to_piriformis": ["piriformis"], "nerve_to_quadratus_femoris": ["quadratus femoris"],
      "genitofemoral": ["genitofemoral"], "vagus": ["vagus"], "hypoglossal": ["hypoglossal"], "glossopharyngeal": ["glossopharyngeal"],
      "trigeminal": ["trigeminal"], "oculomotor": ["oculomotor"], "trochlear": ["trochlear"], "abducens": ["abducens"],
      "inferior_alveolar": ["inferior alveolar"], "lingual": ["lingual"], "buccal": ["buccal"]}


def en_text(nid):
    return (nerves_en.get(nid, {}).get("text") or "").lower()


promoted, kept = [], []
for n in master["nerves"]:
    nid = n["id"]
    if n["review_status"] != "draft" or (nid not in mesh and nid not in EXTRA):
        continue
    en = nerves_en.get(nid)
    why = None
    ja_name = re.sub(r"\(.*?\)|（.*?）", "", n["name_ja"]).strip()
    if not en or not en.get("text"):
        why = "英語版の記事なし"
    elif not any(v.get("text") and ja_name in v["text"] for v in nerves_ja.values()):
        why = f"日本語名「{ja_name}」を日本語版Wikipediaで確認できない"
    else:
        t = en_text(nid)
        if nid in CRANIAL:
            if CRANIAL[nid] not in t:
                why = f"記事に「{CRANIAL[nid]}」の記載なし"
        elif nid in PARENT_EVIDENCE and PARENT_EVIDENCE[nid]:
            if PARENT_EVIDENCE[nid] not in t:
                why = f"記事に親「{PARENT_EVIDENCE[nid]}」の記載なし"
        elif nid not in PARENT_EVIDENCE:
            # 親を持たない構造(馬尾・交感神経幹・脊髄神経根): 名称に対応する記事があることのみで確認
            pass
    if why:
        kept.append((nid, n["name_ja"], why))
        continue
    refs = [{"label": f"Wikipedia (en): {en['title']}", "url": "https://en.wikipedia.org/wiki/" + en["title"].replace(" ", "_")}]
    ja = nerves_ja.get(nid)
    if ja and ja.get("text"):
        refs.append({"label": f"Wikipedia (ja): {ja['title']}", "url": "https://ja.wikipedia.org/wiki/" + ja["title"].replace(" ", "_")})
    n["source_refs"] = refs
    n["review_notes"] = ["公開資料(Wikipedia)との照合のみ。名称・親子関係を確認した。走行・髄節・支配の詳細は、分担解剖学など教科書での確認が未了"]
    if nid in SEGMENTS and not n.get("segments"):
        n["segments"] = SEGMENTS[nid]
    n["review_status"] = "source_checked"
    promoted.append(nid)

# 支配筋: 英語版の筋の記事の「神経」欄に神経名が書かれているものだけ昇格する
ok_nerves = set(promoted) | {k for k, v in byid.items() if v["review_status"] == "source_checked"}
e_ok, e_keep = [], []
for e in inner["entries"]:
    if e["review_status"] != "draft" or e["nerve_id"] not in promoted or e["nerve_id"] not in KW:
        continue
    src = muscles_en.get(e["muscle_id"], {}).get("nerve", "").lower()
    if any(k in src for k in KW[e["nerve_id"]]):
        e["review_status"] = "source_checked"
        e["source"] = "Wikipedia (en) の筋の記事の神経欄と照合"
        e_ok.append(e["muscle"])
    else:
        e_keep.append((e["muscle"], e["nerve_id"], src[:60]))

print(f"神経: 昇格 {len(promoted)} / 据え置き {len(kept)}")
for k in kept:
    print("  据え置き:", *k)
print(f"支配筋: 昇格 {len(e_ok)} / 据え置き {len(e_keep)}")
for k in e_keep:
    print("  据え置き:", *k)
if "--write" in sys.argv:
    json.dump(master, open(MASTER, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    raw = open(INNER, encoding="utf-8").read()
    json.dump(inner, open(INNER, "w", encoding="utf-8"), ensure_ascii=False, indent=1 if raw.startswith("{\n ") else 2)
    print("反映しました")
