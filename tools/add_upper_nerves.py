#!/usr/bin/env python3
"""上肢の神経と肋間神経を、神経マスターと筋支配の対応に追加する。

情報源はアプリの筋データ(muscle_book.json)の支配神経の記載と、英語版・日本語版 Wikipedia だけ。
利用許諾が確認できず除外した資料(Docs/CommercialHold)は読まない。

照合の基準(promote_nerves.py と同じ考え方):
  神経: 英語版の記事(無い細い枝は親の神経の記事)に英語名があり、日本語版の記事に日本語名がある → source_checked
  支配筋: 英語版の筋の記事の「神経」欄にその神経名がある → source_checked
満たさないものは draft(リリース版には出ない)。教科書での確認は人が行う。

使い方: python3 tools/add_upper_nerves.py   (何度実行しても同じ結果になる)
"""
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "Kishi-Teishi/Kishi-Teishi"
CACHE = ROOT / "tools/source_cache"

# id: (和名, 英名, 髄節, 親, 群, 日本語版の記事名)
N = {
    "brachial_plexus": ("腕神経叢", "brachial plexus", "C5〜Th1", None, "上肢", "腕神経叢"),
    "dorsal_scapular": ("肩甲背神経", "dorsal scapular nerve", "C5", "brachial_plexus", "上肢", "肩甲背神経"),
    "long_thoracic": ("長胸神経", "long thoracic nerve", "C5〜C7", "brachial_plexus", "上肢", "長胸神経"),
    "suprascapular": ("肩甲上神経", "suprascapular nerve", "C5〜C6", "brachial_plexus", "上肢", "肩甲上神経"),
    "lateral_pectoral": ("外側胸筋神経", "lateral pectoral nerve", "C5〜C7", "brachial_plexus", "上肢", "外側胸筋神経"),
    "medial_pectoral": ("内側胸筋神経", "medial pectoral nerve", "C8〜Th1", "brachial_plexus", "上肢", "内側胸筋神経"),
    "upper_subscapular": ("上肩甲下神経", "upper subscapular nerve", "C5〜C6", "brachial_plexus", "上肢", "肩甲下神経"),
    "lower_subscapular": ("下肩甲下神経", "lower subscapular nerve", "C5〜C6", "brachial_plexus", "上肢", "肩甲下神経"),
    "thoracodorsal": ("胸背神経", "thoracodorsal nerve", "C6〜C8", "brachial_plexus", "上肢", "胸背神経"),
    "medial_brachial_cutaneous": ("内側上腕皮神経", "medial brachial cutaneous nerve", "C8〜Th1", "brachial_plexus", "上肢", "内側上腕皮神経"),
    "medial_antebrachial_cutaneous": ("内側前腕皮神経", "medial antebrachial cutaneous nerve", "C8〜Th1", "brachial_plexus", "上肢", "内側前腕皮神経"),
    "musculocutaneous": ("筋皮神経", "musculocutaneous nerve", "C5〜C7", "brachial_plexus", "上肢", "筋皮神経"),
    "lateral_antebrachial_cutaneous": ("外側前腕皮神経", "lateral antebrachial cutaneous nerve", "C5〜C6", "musculocutaneous", "上肢", "外側前腕皮神経"),
    "axillary": ("腋窩神経", "axillary nerve", "C5〜C6", "brachial_plexus", "上肢", "腋窩神経"),
    "superior_lateral_brachial_cutaneous": ("上外側上腕皮神経", "superior lateral cutaneous nerve of arm", "C5〜C6", "axillary", "上肢", "腋窩神経"),
    "radial": ("橈骨神経", "radial nerve", "C5〜Th1", "brachial_plexus", "上肢", "橈骨神経"),
    "inferior_lateral_brachial_cutaneous": ("下外側上腕皮神経", "inferior lateral cutaneous nerve of arm", "C5〜C6", "radial", "上肢", "橈骨神経"),
    "posterior_antebrachial_cutaneous": ("後前腕皮神経", "posterior cutaneous nerve of forearm", "C5〜C8", "radial", "上肢", "橈骨神経"),
    "radial_superficial_branch": ("橈骨神経浅枝", "superficial branch of the radial nerve", "C6〜C8", "radial", "上肢", "橈骨神経"),
    "posterior_interosseous": ("後骨間神経", "posterior interosseous nerve", "C7〜C8", "radial", "上肢", "橈骨神経"),
    "median": ("正中神経", "median nerve", "C5〜Th1", "brachial_plexus", "上肢", "正中神経"),
    "anterior_interosseous": ("前骨間神経", "anterior interosseous nerve", "C7〜Th1", "median", "上肢", "正中神経"),
    "median_palmar_branch": ("正中神経掌枝", "palmar branch of the median nerve", None, "median", "上肢", "正中神経"),
    "common_palmar_digital": ("総掌側指神経", "common palmar digital nerve", None, "median", "上肢", "正中神経"),
    "ulnar": ("尺骨神経", "ulnar nerve", "C8〜Th1", "brachial_plexus", "上肢", "尺骨神経"),
    "ulnar_dorsal_branch": ("尺骨神経手背枝", "dorsal branch of ulnar nerve", None, "ulnar", "上肢", "尺骨神経"),
    "ulnar_palmar_branch": ("尺骨神経掌枝", "palmar branch of ulnar nerve", None, "ulnar", "上肢", "尺骨神経"),
    "ulnar_superficial_branch": ("尺骨神経浅枝", "superficial branch of ulnar nerve", "C8〜Th1", "ulnar", "上肢", "尺骨神経"),
    "ulnar_deep_branch": ("尺骨神経深枝", "deep branch of ulnar nerve", "C8〜Th1", "ulnar", "上肢", "尺骨神経"),
    "intercostal": ("肋間神経", "intercostal nerves", "Th1〜Th11", None, "体幹", "肋間神経"),
}
# 記事名が英名と違うもの
EN_TITLE = {"intercostal": "Intercostal nerves", "medial_brachial_cutaneous": "Medial cutaneous nerve of arm",
            "medial_antebrachial_cutaneous": "Medial cutaneous nerve of forearm",
            "lateral_antebrachial_cutaneous": "Lateral cutaneous nerve of forearm",
            "common_palmar_digital": "Common palmar digital nerves of median nerve"}
# 日本語版の本文で探す語(和名がそのまま書かれない枝)
JA_WORD = {"upper_subscapular": "肩甲下神経", "lower_subscapular": "肩甲下神経", "superior_lateral_brachial_cutaneous": "上外側上腕皮神経",
           "radial_superficial_branch": "浅枝", "median_palmar_branch": "掌枝", "ulnar_dorsal_branch": "手背枝",
           "ulnar_palmar_branch": "掌枝", "ulnar_superficial_branch": "浅枝", "ulnar_deep_branch": "深枝",
           "common_palmar_digital": "総掌側指神経"}

P, S = "primary", "partial"
# 筋ID → [(神経ID, 役割)]。muscle_book.json の支配神経の記載をそのまま対応づける
M = {
    "muscle_0001": [("lateral_pectoral", P), ("medial_pectoral", P)], "muscle_0002": [("lateral_pectoral", P), ("medial_pectoral", P)],
    "muscle_0004": [("long_thoracic", P)], "muscle_0027": [("thoracodorsal", P)], "muscle_0028": [("dorsal_scapular", P)],
    "muscle_0029": [("dorsal_scapular", P)], "muscle_0030": [("dorsal_scapular", P)], "muscle_0044": [("suprascapular", P)],
    "muscle_0045": [("suprascapular", P)], "muscle_0046": [("axillary", P)], "muscle_0047": [("axillary", P)],
    "muscle_0048": [("upper_subscapular", P), ("lower_subscapular", P)], "muscle_0049": [("lower_subscapular", P)],
    "muscle_0050": [("musculocutaneous", P)], "muscle_0051": [("musculocutaneous", P)],
    "muscle_0052": [("musculocutaneous", P), ("radial", S)],
    **{f"muscle_{i:04d}": [("radial", P)] for i in (53, 54, 63, 64, 65, 66, 67, 68, 69)},
    **{f"muscle_{i:04d}": [("median", P)] for i in (55, 56, 57, 58, 74, 75)},
    "muscle_0059": [("ulnar", P)], "muscle_0060": [("anterior_interosseous", S), ("ulnar", S)],
    "muscle_0061": [("anterior_interosseous", P)], "muscle_0062": [("anterior_interosseous", P)],
    **{f"muscle_{i:04d}": [("posterior_interosseous", P)] for i in (70, 71, 72, 73)},
    "muscle_0076": [("median", S), ("ulnar_deep_branch", S)], "muscle_0077": [("ulnar_deep_branch", P)],
    "muscle_0078": [("ulnar_superficial_branch", P)], "muscle_0079": [("ulnar_deep_branch", P)],
    "muscle_0080": [("ulnar_deep_branch", P)], "muscle_0081": [("ulnar", P)],
    "muscle_0082": [("median", S), ("ulnar_deep_branch", S)], "muscle_0083": [("ulnar", P)],
    "muscle_0084": [("ulnar_deep_branch", P)],
}
# 英語版の筋の記事の「神経」欄で探す語
KW = {"anterior_interosseous": ["anterior interosseous"], "posterior_interosseous": ["posterior interosseous", "deep branch of the radial", "deep branch of radial"],
      "ulnar_deep_branch": ["deep branch of the ulnar", "deep branch of ulnar"], "ulnar_superficial_branch": ["superficial branch of the ulnar", "superficial branch of ulnar"],
      "upper_subscapular": ["upper subscapular"], "lower_subscapular": ["lower subscapular"]}


def fetch(host, titles):
    q = urllib.parse.urlencode({"action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main",
                                "format": "json", "titles": "|".join(titles), "redirects": 1})
    req = urllib.request.Request(f"https://{host}/w/api.php", data=q.encode(), headers={"User-Agent": "study-data-check/1.0"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                d = json.load(r)["query"]
            break
        except Exception as e:  # 一時的な失敗は待って再試行
            print("再試行", e)
            time.sleep(3 * (attempt + 1))
    else:
        raise SystemExit(f"{host} を取得できない")
    step = {x["from"]: x["to"] for x in d.get("normalized", [])}
    red = {x["from"]: x["to"] for x in d.get("redirects", [])}
    pages = {p["title"]: p for p in d["pages"].values()}
    out = {}
    for t in titles:
        t1 = step.get(t, t)
        t2 = red.get(t1, t1)
        p = pages.get(t2, {})
        out[t] = {"query": t, "title": t2, "text": p["revisions"][0]["slots"]["main"]["*"] if "revisions" in p else None}
    return out


def ref(lang, title):
    return {"label": f"Wikipedia ({lang}): {title}", "url": f"https://{lang}.wikipedia.org/wiki/" + title.replace(" ", "_")}


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def save(path, obj):
    indent = 1 if path.read_text(encoding="utf-8").startswith("{\n ") else 2
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=indent), encoding="utf-8")


def main():
    en_path, ja_path = CACHE / "nerves_en.json", CACHE / "nerves_ja.json"
    en, ja = load(en_path), load(ja_path)
    need = [i for i in N if i not in en or i not in ja]
    if need:
        e = fetch("en.wikipedia.org", [EN_TITLE.get(i, N[i][1][0].upper() + N[i][1][1:]) for i in need])
        j = fetch("ja.wikipedia.org", sorted({N[i][5] for i in need}))
        for i in need:
            en[i] = e[EN_TITLE.get(i, N[i][1][0].upper() + N[i][1][1:])]
            ja[i] = j[N[i][5]]
        save(en_path, en)
        save(ja_path, ja)

    def en_source(i):
        """その神経の英名が書かれている記事(本人の記事、無ければ親の記事)"""
        words = [N[i][1].removesuffix("s"), N[i][1].replace("the ", ""), EN_TITLE.get(i, N[i][1]).lower().removesuffix("s")]
        k = i
        while k:
            text = (en.get(k, {}).get("text") or "").lower()
            if text and any(w.lower() in text for w in words):
                return en[k]["title"]
            k = N[k][3] if k in N else None
        return None

    master_path, inner_path = APP / "nerve_master.json", APP / "muscle_innervation_map.json"
    master, inner = load(master_path), load(inner_path)
    by_id = {n["id"]: n for n in master["nerves"]}
    # 日本語名は、神経の記事か筋の記事のどこかに書かれていればよい
    ja_texts = " ".join(v.get("text") or "" for v in ja.values()) + json.dumps(load(CACHE / "ja_wikipedia.json"), ensure_ascii=False)
    kept = []
    for i, (name_ja, name_en, seg, parent, group, ja_title) in N.items():
        title = en_source(i)
        ok_ja = JA_WORD.get(i, name_ja) in (ja.get(i, {}).get("text") or "") or name_ja in ja_texts
        refs = ([ref("en", title)] if title else []) + ([ref("ja", ja[i]["title"])] if ja.get(i, {}).get("text") else [])
        checked = bool(title and ok_ja)
        if not checked:
            kept.append(f"{name_ja}(en={bool(title)}, ja={ok_ja})")
        by_id[i] = {
            "id": i, "name_ja": name_ja, "name_en": name_en, "segments": seg, "origin": "", "parent": parent,
            "branches": [k for k, v in N.items() if v[3] == i], "group": group, "note": "",
            "review_status": "source_checked" if checked else "draft",
            "review_notes": ["公開資料(Wikipedia)との照合のみ。名称・親子関係を確認した。走行・髄節・支配の詳細は、分担解剖学など教科書での確認が未了"
                             if checked else "公開資料で名称を確認できていない。教科書で確認"],
            "source_refs": refs, "schema_version": "1.0.0"}
    master["nerves"] = list(by_id.values())

    book = {m["id"]: m["name"].split("\n")[0] for m in load(APP / "muscle_book.json")}
    muscles_en = load(CACHE / "en_wikipedia.json")
    inner["entries"] = [e for e in inner["entries"] if not (e["muscle_id"] in M and e["nerve_id"] in N)]
    draft_rows = []
    for mid, pairs in M.items():
        src = (muscles_en.get(mid, {}).get("nerve") or "").lower()
        for nid, role in pairs:
            # 記事が親の神経名や枝の名で書いている場合も、同じ系統なら一致とみなす
            family, k = [nid], N[nid][3]
            while k and k != "brachial_plexus":
                family.append(k)
                k = N[k][3]
            family += [c for c, v in N.items() if v[3] == nid and nid != "brachial_plexus"]
            words = [w for f in family for w in KW.get(f, [N[f][1].replace(" nerve", "").replace("the ", "")])]
            ok = by_id[nid]["review_status"] == "source_checked" and any(w in src for w in words)
            if not ok:
                draft_rows.append(f"{book[mid]}-{N[nid][0]}: {src[:50]}")
            inner["entries"].append({
                "muscle_id": mid, "muscle": book[mid], "nerve_id": nid, "role": role, "branch": None, "note": "",
                "source": "Wikipedia (en) の筋の記事の神経欄と照合" if ok else "muscle_book.json(筋の記載)",
                "review_status": "source_checked" if ok else "draft"})
    # 肋間神経の既存の対応も、同じ基準で照合する
    for e in inner["entries"]:
        if e["nerve_id"] == "intercostal" and e["review_status"] == "draft" and by_id["intercostal"]["review_status"] == "source_checked":
            if "intercostal" in (muscles_en.get(e["muscle_id"], {}).get("nerve") or "").lower():
                e["review_status"], e["source"] = "source_checked", "Wikipedia (en) の筋の記事の神経欄と照合"
    save(master_path, master)
    save(inner_path, inner)
    print(f"神経 {len(N)} 件(draft {len(kept)}): {kept}")
    print(f"支配の対応 {sum(len(v) for v in M.values())} 件(draft {len(draft_rows)})")
    for r in draft_rows:
        print("  ", r)


if __name__ == "__main__":
    main()
