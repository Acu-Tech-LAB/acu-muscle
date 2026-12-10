"""全筋について、公開資料(日本語版・英語版Wikipediaの筋肉情報ボックス)の起始・停止・神経・作用を取得して保存する。
結果は tools/source_cache/*.json に保存(再取得しない限りネットワーク不要)。
使い方: python3 tools/fetch_sources.py
"""
import json, re, time, urllib.parse, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOOK = json.load(open(ROOT / "Kishi-Teishi/Kishi-Teishi/muscle_book.json", encoding="utf-8"))
OUT = ROOT / "tools/source_cache"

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

def clean(v):
    v = re.sub(r"<ref[^>]*>.*?</ref>|<ref[^>]*/>", "", v, flags=re.S)
    v = re.sub(r"\{\{[^{}]*\}\}", "", v)
    v = re.sub(r"\[\[(?:[^\]|]*\|)?([^\]]*)\]\]", r"\1", v)
    v = re.sub(r"<br\s*/?>", "、", v)
    v = re.sub(r"<[^>]+>|'''?", "", v)
    return re.sub(r"\s+", " ", v).strip(" 、")

def infobox(text, keys):
    out = {}
    for k in keys:
        m = re.search(r"^\s*\|\s*" + k + r"\s*=\s*(.*?)(?=\n\s*\|[\w ]+=|\n\}\})", text, flags=re.S | re.M | re.I)
        if m:
            out[k.lower()] = clean(m.group(1))
    return out

def clean_name(n):
    c = n.split("\n")[0].strip()
    return re.sub(r"[\(（].*?[\)）]", "", c).strip() or n.strip()

ja, missing = {}, []
names = {m["id"]: clean_name(m["name"]) for m in BOOK}
uniq = list(dict.fromkeys(names.values()))
fetched = {}
for k in range(0, len(uniq), 40):
    fetched.update(api_batch("ja.wikipedia.org", uniq[k:k + 40]))
    time.sleep(1)
for mid, name in names.items():
    text, title = fetched.get(name, (None, None))
    if not text:
        missing.append(name); continue
    info = infobox(text, ["Origin", "Insertion", "Nerve", "Action", "English", "Latin"])
    ja[mid] = {"name": name, "title": title, "url": "https://ja.wikipedia.org/wiki/" + urllib.parse.quote(title.replace(" ", "_")), **info,
               "is_disambig": "曖昧さ回避" in text[:400] or "{{Aimai" in text[:400] or "{{aimai" in text[:400]}
json.dump(ja, open(OUT / "ja_wikipedia.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(f"日本語版: 取得 {len(ja)} / 未取得 {len(missing)}: {missing}")
have = sum(1 for v in ja.values() if v.get("origin") and v.get("insertion"))
print("起始・停止の両方あり:", have)

# ---- 英語版 ----
def langlinks(titles):
    """日本語版タイトル → 英語版タイトル(言語間リンク)"""
    out = {}
    for k in range(0, len(titles), 40):
        q = urllib.parse.urlencode({"action": "query", "prop": "langlinks", "lllang": "en", "lllimit": "max", "format": "json",
                                    "titles": "|".join(titles[k:k + 40]), "redirects": 1})
        req = urllib.request.Request("https://ja.wikipedia.org/w/api.php", data=q.encode(), headers={"User-Agent": "KishiTeishi-research/1.0"})
        for attempt in range(5):
            try:
                with urllib.request.urlopen(req, timeout=60) as r:
                    d = json.load(r)
                break
            except Exception as e:
                print("再試行", attempt, e); time.sleep(3 * (attempt + 1))
        else:
            continue
        for p in d["query"]["pages"].values():
            if p.get("langlinks"):
                out[p["title"]] = p["langlinks"][0]["*"]
        time.sleep(2)
    return out

ll = langlinks(list(dict.fromkeys(v["title"] for v in ja.values())))
en_titles = {mid: ll[v["title"]] for mid, v in ja.items() if v["title"] in ll}
uniq_en = list(dict.fromkeys(en_titles.values()))
fetched_en = {}
for k in range(0, len(uniq_en), 40):
    fetched_en.update(api_batch("en.wikipedia.org", uniq_en[k:k + 40]))
    time.sleep(2)
en = {}
for mid, t in en_titles.items():
    text, title = fetched_en.get(t, (None, None))
    if not text:
        continue
    info = infobox(text, ["origin", "insertion", "nerve", "action"])
    if info:
        en[mid] = {"title": title, "url": "https://en.wikipedia.org/wiki/" + urllib.parse.quote(title.replace(" ", "_")), **info}
json.dump(en, open(OUT / "en_wikipedia.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(f"英語版: {len(en)} 筋 / 起始・停止の両方あり:", sum(1 for v in en.values() if v.get("origin") and v.get("insertion")))
