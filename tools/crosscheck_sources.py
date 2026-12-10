"""アプリのデータ(muscle_book.json)を、公開資料(日本語版・英語版Wikipedia)と骨・神経の概念単位で照合する。

出力: tools/crosscheck_result.json(筋ごとの判定)と tools/crosscheck_report.md(差分一覧)
判定:
  agree    … 起始・停止の骨と支配神経が、取得できた資料と一致
  diff     … 差分あり(下の report を見て、誤りか表記ゆれかを判断する)
  nosource … 資料から取得できなかった(教科書で確認が必要)
使い方: python3 tools/crosscheck_sources.py   (先に tools/fetch_sources.py を実行)
"""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOOK = json.load(open(ROOT / "Kishi-Teishi/Kishi-Teishi/muscle_book.json", encoding="utf-8"))
JA = json.load(open(ROOT / "tools/source_cache/ja_wikipedia.json", encoding="utf-8"))
EN = json.load(open(ROOT / "tools/source_cache/en_wikipedia.json", encoding="utf-8"))

# 概念 → (日本語パターン, 英語パターン)
BONES = {
    "肩甲骨": (r"肩甲|棘上窩|棘下窩|肩峰|烏口突起|関節上結節|関節下結節", r"scapula|acromion|coracoid|supraspinous|infraspinous|glenoid|subscapular fossa"),
    "上腕骨": (r"上腕骨|大結節|小結節|結節間溝|三角筋粗面", r"humer|greater tubercle|lesser tubercle|bicipital|deltoid tuberosity"),
    "橈骨": (r"橈骨", r"\bradius\b|radial (tuberosity|styloid)|of the radius"),
    "尺骨": (r"尺骨|肘頭|鈎状突起", r"\bulna\b|olecranon|ulnar (tuberosity)|of the ulna|coronoid process of the ulna"),
    "鎖骨": (r"鎖骨", r"clavic"),
    "大腿骨": (r"大腿骨|大転子|小転子|殿筋粗面|粗線|内転筋結節", r"femur|femoral|trochanter|linea aspera|gluteal tuberosity|adductor tubercle"),
    "膝蓋骨": (r"膝蓋", r"patell"),
    "脛骨": (r"脛骨|ヒラメ筋線", r"\btibia\b|\btibial\b(?! nerve)"),
    "腓骨": (r"腓骨", r"\bfibula\b|\bfibular\b(?! nerve)"),
    "踵骨": (r"踵骨|アキレス", r"calcane|achilles"),
    "腸骨": (r"腸骨|上前腸骨棘|下前腸骨棘", r"ilium|iliac|ilia"),
    "恥骨": (r"恥骨", r"pubi|pectineal"),
    "坐骨": (r"坐骨", r"ischi"),
    "仙骨": (r"仙骨", r"sacr"),
    "尾骨": (r"尾骨", r"coccy"),
    "胸骨": (r"胸骨|剣状突起", r"sternum|sternal|manubrium|xiphoid"),
    "肋骨": (r"肋骨|肋軟骨", r"\brib|costal cartilage"),
    "下顎骨": (r"下顎|オトガイ", r"mandib|mental"),
    "上顎骨": (r"上顎", r"maxill"),
    "頬骨": (r"頬骨", r"zygomatic"),
    "側頭骨": (r"側頭骨|乳様突起|側頭窩", r"temporal (bone|fossa)|mastoid|styloid"),
    "後頭骨": (r"後頭", r"occipital|nuchal"),
    "前頭骨": (r"前頭骨", r"frontal bone"),
    "蝶形骨": (r"蝶形骨|翼状突起|翼突", r"sphenoid|pterygoid"),
    "舌骨": (r"舌骨", r"hyoid"),
    "頚椎": (r"頚椎|頸椎|環椎|軸椎", r"cervical|\batlas\b|\baxis\b"),
    "胸椎": (r"胸椎", r"thoracic"),
    "腰椎": (r"腰椎", r"lumbar"),
    "手根骨": (r"豆状骨|有鈎骨|舟状骨|大菱形骨|小菱形骨|有頭骨|手根", r"pisiform|hamate|scaphoid|trapezi|capitate|carpal"),
    "中手骨": (r"中手骨", r"metacarpal"),
    "中足骨": (r"中足骨", r"metatarsal"),
    "指趾骨": (r"基節骨|中節骨|末節骨|指骨|趾骨", r"phalan"),
    "楔状骨": (r"楔状骨", r"cuneiform"),
    "足根骨": (r"立方骨|距骨", r"cuboid|talus|navicular"),
    "甲状軟骨": (r"甲状軟骨", r"thyroid cartilage"),
}
NERVES = {
    "腋窩神経": (r"腋窩神経", r"axillary"), "筋皮神経": (r"筋皮神経", r"musculocutaneous"),
    "橈骨神経": (r"橈骨神経", r"radial nerve|\bradial\b"), "正中神経": (r"正中神経", r"median"),
    "尺骨神経": (r"尺骨神経", r"ulnar"), "肩甲上神経": (r"肩甲上神経", r"suprascapular"),
    "肩甲下神経": (r"肩甲下神経", r"subscapular"), "肩甲背神経": (r"肩甲背神経", r"dorsal scapular"),
    "長胸神経": (r"長胸神経", r"long thoracic"), "胸背神経": (r"胸背神経", r"thoracodorsal"),
    "胸筋神経": (r"胸筋神経", r"pectoral"), "大腿神経": (r"大腿神経", r"femoral nerve"),
    "閉鎖神経": (r"閉鎖神経", r"obturator nerve"), "上殿神経": (r"上殿神経", r"superior gluteal"),
    "下殿神経": (r"下殿神経", r"inferior gluteal"), "坐骨神経": (r"坐骨神経", r"sciatic"),
    "脛骨神経": (r"脛骨神経", r"tibial nerve"), "総腓骨神経": (r"総腓骨神経|腓骨神経", r"fibular nerve|peroneal"),
    "副神経": (r"副神経", r"accessory"), "顔面神経": (r"顔面神経", r"facial nerve"),
    "三叉神経": (r"三叉神経|下顎神経", r"trigeminal|mandibular"), "肋間神経": (r"肋間神経", r"intercostal"),
    "頚神経": (r"頚神経|頸神経|頚神経叢|頚神経ワナ", r"cervical (spinal )?nerve|cervical plexus|ansa cervicalis"),
    "腰神経": (r"腰神経|腰神経叢", r"lumbar (spinal )?nerve|lumbar plexus"),
    "仙骨神経叢": (r"仙骨神経叢|仙骨神経", r"sacral|nerve to"),
    "横隔神経": (r"横隔神経", r"phrenic"),
    "後頭下神経": (r"後頭下神経", r"suboccipital"), "脊髄神経後枝": (r"脊髄神経|後枝", r"posterior (rami|ramus|branches)|dorsal rami"),
}

def concepts(text, table, lang):
    idx = 0 if lang == "ja" else 1
    return {k for k, v in table.items() if text and re.search(v[idx], text, flags=re.I)}

result, lines = {}, []
for m in BOOK:
    mid = m["id"]
    name = m["name"].split("\n")[0]
    ja, en = JA.get(mid, {}), EN.get(mid, {})
    srcs = []
    if ja.get("origin") and ja.get("insertion"): srcs.append(("ja", ja))
    if en.get("origin") and en.get("insertion"): srcs.append(("en", en))
    if not srcs:
        result[mid] = {"status": "nosource", "name": name}
        continue
    problems = []
    for lang, src in srcs:
        for side, key in (("起始", "origin"), ("停止", "insertion")):
            app_b = concepts(m[key], BONES, "ja")
            src_b = concepts(src[key], BONES, lang)
            if app_b != src_b:
                problems.append((lang, side, sorted(app_b - src_b), sorted(src_b - app_b), src[key]))
        if src.get("nerve"):
            a, s = concepts(m["innervation"], NERVES, "ja"), concepts(src["nerve"], NERVES, lang)
            if a and s and a != s:
                problems.append((lang, "神経", sorted(a - s), sorted(s - a), src["nerve"]))
    refs = [{"label": "日本語版Wikipedia" if l == "ja" else "English Wikipedia", "url": s["url"]} for l, s in srcs]
    if not problems:
        result[mid] = {"status": "agree", "name": name, "sources": refs}
        continue
    result[mid] = {"status": "diff", "name": name, "sources": refs,
                   "problems": [{"source": p[0], "item": p[1], "app_only": p[2], "source_only": p[3], "source_text": p[4]} for p in problems]}
    lines.append(f"### {name}　(id: {mid})")
    lines.append(f"- アプリ 起始: {m['origin']}")
    lines.append(f"- アプリ 停止: {m['insertion']}")
    lines.append(f"- アプリ 神経: {m['innervation']}")
    for lang, side, only_app, only_src, text in problems:
        lines.append(f"- [{'日' if lang == 'ja' else '英'}・{side}] アプリのみ={only_app} 資料のみ={only_src} ／ 資料: {text[:160]}")
    lines.append("")

c = {k: sum(1 for r in result.values() if r["status"] == k) for k in ("agree", "diff", "nosource")}
json.dump(result, open(ROOT / "tools/crosscheck_result.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
(ROOT / "tools/crosscheck_report.md").write_text(f"# 資料との照合結果\n\n一致 {c['agree']} / 差分あり {c['diff']} / 資料なし {c['nosource']}\n\n" + "\n".join(lines), encoding="utf-8")
print(c)
