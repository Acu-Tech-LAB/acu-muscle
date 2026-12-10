"""「学ぶ」タブの3D学習コンテンツ(付着マップ・ガイド学習・層めくり)のデータを作る。

  bone_map.json      … 付着マップ。骨(メッシュ)ごとに、起始・停止する筋。attachment_lines.json(右側)から作る。
                       点線の無い筋は muscle_book.json の起始・停止の骨を使う
  learn_lessons.json … ガイド学習。部位ごとの筋のまとまりと、短い導入文・要点(人が書いた文。監修前は draft)
  movement_lessons.json … ガイド学習の「動作ごと」。動作 → 主動作筋・協力筋(元データは movement_data.py。監修前は draft)
  layer_peel.json    … 層めくり。部位ごとの筋の層(浅層→深層。人が書いた順。監修前は draft)
  nerve_map.json     … 神経マップ。筋の中心の高さ(右側のメッシュ)。神経の支配筋を上から下へ並べるのに使う。
                       支配の対応そのものは muscle_innervation_map.json(照合状態つき)をアプリが読む

起始・停止・作用などの筋の情報は、アプリが muscle_book.json から表示する(ここでは書かない)。
層めくりは、書いた層の順が3Dモデルと合っているかを確かめる:
  ・浅い層を外した後に、その層の筋がよく見えるか(見える割合)
  ・その層が、外す前は浅い層に隠れていたか(隠れていた割合)
教科書で確認するための一覧を tools/learn_content_review.md に書き出す。確認が済んだレッスン・部位は、
下の LESSONS / LAYERS の "review_status" を "anatomy_reviewed" に書き換えて再実行すると、リリース版にも出る。
使い方: python3 tools/build_learn_content.py   (build_attachment_lines.py の後に実行)
"""
import json, re, sys
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_tap_scenes as ts   # noqa: E402  メッシュの読み込み・光線の当たり判定を使い回す
import rebuild_bones as rb      # noqa: E402  骨の名前 → メッシュ名
from movement_data import MOVEMENTS   # noqa: E402

APP = ts.APP
book = {m["id"]: m for m in ts.book}
names = ts.names
attach = json.loads((APP / "AtlasWeb/attachment_lines.json").read_text(encoding="utf-8"))["muscles"]


def ja_bone(mesh):
    """骨の日本語名から左右を外す(付着マップは右側だけを出す)"""
    n = names[mesh.lower()]["ja"]
    return n[1:] if n[:1] in ("右", "左") else n


def clean(mid):
    """画面と同じ筋名(「長頭」「短頭」のように筋名だけでは区別できないものは、親の筋名を付ける。MuscleItem.quizName と同じ規則)"""
    c = ts.by_id[mid]["cleanName"]
    m = re.search(r"[(（]([^)）]+)[)）]", book[mid]["name"])
    return m.group(1) + c if c.endswith("頭") and "筋" not in c and m else c


# ---------------------------------------------------------------- 付着マップ
REGIONS = [   # 部位・最初の視点
    ("上肢", "front"), ("下肢", "front"), ("体幹", "back"), ("頭頸部", "side")]


# 点線を作れない筋のうち、起始と停止が同じ「肋骨」の筋: 起始は第1〜11肋骨の下縁、停止は第2〜12肋骨の上縁
INTERCOSTALS = {"muscle_0005", "muscle_0006", "muscle_0007"}


def text_attachments(mid):
    """点線(attachment_lines)を作れない筋は、筋データの起始・停止の骨をそのまま使う(筋のメッシュが無い筋も含む)"""
    b = book[mid]
    name = rb.clean_key(b["name"])
    e = rb.ATTACH.get(name) or b
    allowed = set(ts.by_id[mid].get("bones_right") or [])
    out = {}
    for key in ("origin_bones", "insertion_bones"):
        out[key] = [x for x in rb.expand(e.get(key) or [], b["origin"], "right", name, b.get("four_region") == "下肢") if x in allowed]
    if mid in INTERCOSTALS:
        out["origin_bones"] = [x for x in out["origin_bones"] if "Twelfth" not in x]
        out["insertion_bones"] = [x for x in out["insertion_bones"] if "First" not in x]
    return out


def build_bone_map():
    bones, region_bones = {}, {r: set() for r, _ in REGIONS}
    for mid in book:
        if mid not in ts.by_id:
            continue
        r = attach[mid]["right"] if mid in attach else text_attachments(mid)
        for role, key in (("origin", "origin_bones"), ("insertion", "insertion_bones")):
            for b in r[key]:
                e = bones.setdefault(b, {"name": ja_bone(b), "muscles": []})
                if not any(x["id"] == mid and x["role"] == role for x in e["muscles"]):
                    e["muscles"].append({"id": mid, "role": role})
                region = book[mid].get("four_region")
                if region in region_bones:
                    region_bones[region].add(b)
    for e in bones.values():
        e["muscles"].sort(key=lambda x: (x["role"] != "origin", clean(x["id"])))
    # 一覧は上から下へ(肩→手、骨盤→足)。高さが同じなら名前順
    def top_down(b):
        bd = ts.part_of(b)["bounds"]
        return (-round((bd[0][1] + bd[1][1]) / 2, 2), bones[b]["name"])
    regions = [{"id": r, "title": r, "view": v, "bones": sorted(region_bones[r], key=top_down)} for r, v in REGIONS]
    return {"version": 1, "side": "right",
            "note": "付着マップ用。骨(右側のメッシュ名)ごとに起始(origin)・停止(insertion)する筋。tools/build_learn_content.py で attachment_lines.json(無い筋は muscle_book.json の起始・停止の骨)から生成",
            "regions": regions, "bones": bones}


REVIEW = Path(__file__).resolve().parent / "learn_content_review.md"
# 一覧を作るときに気づいた、確認してほしい点(人が書く。確認が済んだら消す)
REVIEW_NOTES = [
    "前腕の屈筋: 長母指屈筋を第3層(深層)にしているが、3Dモデルでは浅指屈筋の下にほとんど隠れていない(自動確認で要確認)。層の割り当てを確認する",
    "アプリの筋データ: 小胸筋の作用が「呼吸補助筋」だけになっている(肩甲骨を前下方に引く作用が無い)。筋データ側の確認が必要",
    "アプリの筋データ: 大腿直筋の作用が「膝関節の進展」になっている(「伸展」の誤字)",
    "アプリの筋データ: 外側広筋・中間広筋・内側広筋の作用が「膝関節の伸展シンテン」になっている(読み仮名の混入)",
]
STATUS_JA = {"draft": "未確認", "source_checked": "公開資料と照合済み", "anatomy_reviewed": "教科書で確認済み"}

# ---------------------------------------------------------------- ガイド学習(人が書いた文。監修前は draft)
# review_status を書かないものは draft。教科書で確認したら "anatomy_reviewed" にする
LESSONS = [
    {"id": "rotator_cuff", "title": "回旋筋腱板", "region": "上肢", "view": "back",
     "muscles": ["muscle_0044", "muscle_0045", "muscle_0046", "muscle_0048"],
     "views": {"muscle_0048": "front"},
     "intro": "肩甲骨から起こり、上腕骨頭を包むように停止する4つの筋です。まず4筋の位置関係を見てから、1つずつ確認します。",
     "points": [
         {"text": "肩甲下筋だけが肩甲骨の前面(肋骨側)にあり、ほかの3筋は肩甲骨の後面にあります。前から見ると、肩甲下筋だけが見えます。",
          "focus": ["muscle_0048"], "view": "front"},
         {"text": "4筋の腱は上腕骨頭を前・上・後ろから包み、肩関節を安定させます。停止を比べると、肩甲下筋だけが小結節、ほかの3筋は大結節です。",
          "focus": ["muscle_0044", "muscle_0045", "muscle_0046", "muscle_0048"], "view": "side"}]},
    {"id": "scapular", "title": "肩甲骨を動かす筋", "region": "上肢", "view": "back",
     "muscles": ["muscle_0026", "muscle_0028", "muscle_0030", "muscle_0029", "muscle_0004", "muscle_0002"],
     "views": {"muscle_0004": "side", "muscle_0002": "front"},
     "intro": "体幹から起こり、肩甲骨(僧帽筋は鎖骨にも)に停止して、肩甲骨を動かす筋です。背中側の筋と胸側の筋に分けて見ます。",
     "points": [
         {"text": "背中側: 僧帽筋がいちばん浅く、その深層に肩甲挙筋・菱形筋があります。",
          "focus": ["muscle_0026", "muscle_0028", "muscle_0030", "muscle_0029"], "view": "back"},
         {"text": "胸側: 前鋸筋は肋骨の外側面から、小胸筋は肋骨の前面から起こり、どちらも肩甲骨に停止します。",
          "focus": ["muscle_0004", "muscle_0002"], "view": "side"}]},
    {"id": "elbow_flexors", "title": "肘を曲げる筋", "region": "上肢", "view": "front",
     "muscles": ["muscle_0051", "muscle_0052", "muscle_0063"],
     "views": {"muscle_0063": "side"},
     "intro": "肘関節を屈曲する主な3つの筋です。停止する骨の違いに注目します。",
     "points": [
         {"text": "3筋とも肘を曲げますが、停止が違います。上腕二頭筋は橈骨、上腕筋は尺骨、腕橈骨筋は橈骨の手首側(遠位端)に停止します。",
          "focus": ["muscle_0051", "muscle_0052", "muscle_0063"], "view": "front"}]},
    {"id": "gluteal", "title": "殿部の筋", "region": "下肢", "view": "back",
     "muscles": ["muscle_0087", "muscle_0088", "muscle_0089", "muscle_0090"],
     "views": {"muscle_0090": "side", "muscle_0089": "side"},
     "intro": "骨盤から起こり、大腿骨(または腸脛靱帯)に停止して股関節を動かす筋です。表層から深層への重なりを見ます。",
     "points": [
         {"text": "大殿筋がいちばん浅く、その深層に中殿筋、さらに深層に小殿筋が重なります。",
          "focus": ["muscle_0087", "muscle_0088", "muscle_0089"], "view": "back"}]},
    {"id": "quadriceps", "title": "大腿四頭筋", "region": "下肢", "view": "front",
     "muscles": ["muscle_0097", "muscle_0098", "muscle_0099", "muscle_0100"],
     "intro": "大腿の前面にある4つの筋です。膝関節を伸ばす主な筋群です。",
     "points": [
         {"text": "4つの筋は合わさって膝蓋骨につき、膝蓋靱帯を経て脛骨粗面に停止します。",
          "focus": ["muscle_0097", "muscle_0098", "muscle_0099", "muscle_0100"], "view": "front"},
         {"text": "大腿直筋だけが骨盤(下前腸骨棘)から起こり、股関節もまたぎます。3つの広筋は大腿骨から起こります。",
          "focus": ["muscle_0097"], "view": "side"}]},
    {"id": "hamstrings", "title": "ハムストリングス", "region": "下肢", "view": "back",
     "muscles": ["muscle_0108", "muscle_0109", "muscle_0110", "muscle_0111"],
     "intro": "大腿の後面にある筋群です。膝関節を曲げ、股関節を伸ばします。",
     "points": [
         {"text": "大腿二頭筋短頭以外の3つは坐骨結節から起こり、股関節と膝関節の両方をまたぎます。短頭だけは大腿骨から起こります。",
          "focus": ["muscle_0109"], "view": "back"}]},
    {"id": "triceps_surae", "title": "下腿三頭筋", "region": "下肢", "view": "back",
     "muscles": ["muscle_0118", "muscle_0119", "muscle_0120"],
     "intro": "ふくらはぎをつくる筋です。腓腹筋(内側頭・外側頭)とヒラメ筋の3つの頭からなります。",
     "points": [
         {"text": "3つの頭は踵骨腱(アキレス腱)となって、踵骨隆起に停止します。",
          "focus": ["muscle_0118", "muscle_0119", "muscle_0120"], "view": "back"},
         {"text": "腓腹筋は大腿骨から起こり膝関節もまたぎますが、ヒラメ筋は下腿の骨から起こります。",
          "focus": ["muscle_0120"], "view": "side"}]},
    {"id": "forearm_flexors_superficial", "title": "手首を曲げる浅層の筋", "region": "上肢", "view": "front",
     "muscles": ["muscle_0055", "muscle_0056", "muscle_0057", "muscle_0059"],
     "intro": "上腕骨の内側上顆から起こる、前腕前面の浅い層の筋です。",
     "points": [
         {"text": "4筋はいずれも内側上顆に起始をもちます。停止の違いで見分けます。",
          "focus": ["muscle_0055", "muscle_0056", "muscle_0057", "muscle_0059"], "view": "front"},
         {"text": "尺側手根屈筋だけが尺骨神経の支配で、ほかの3筋は正中神経の支配です。",
          "focus": ["muscle_0059"], "view": "front"}]},
    {"id": "wrist_extensors", "title": "手首を伸ばす筋", "region": "上肢", "view": "back",
     "muscles": ["muscle_0064", "muscle_0065", "muscle_0068"],
     "intro": "上腕骨の外側上顆の側から起こり、中手骨の底に停止して手首を伸ばす3筋です。",
     "points": [
         {"text": "停止は順に、長橈側手根伸筋が第2中手骨、短橈側手根伸筋が第3中手骨、尺側手根伸筋が第5中手骨の底です。",
          "focus": ["muscle_0064", "muscle_0065", "muscle_0068"], "view": "back"},
         {"text": "橈側の2筋は手首を橈側に、尺側手根伸筋は尺側に曲げる働きにも関わります。",
          "focus": ["muscle_0068"], "view": "back"}]},
    {"id": "thenar", "title": "母指を動かす手の筋", "region": "上肢", "view": "front",
     "muscles": ["muscle_0074", "muscle_0075", "muscle_0076", "muscle_0077"],
     "intro": "手のひらで母指を動かす4つの筋です。母指の付け根のふくらみ(母指球)をつくる筋と、母指内転筋を見ます。",
     "points": [
         {"text": "母指対立筋は第1中手骨に停止し、ほかの3筋は母指の基節骨に停止します。",
          "focus": ["muscle_0075"], "view": "front"},
         {"text": "母指内転筋は尺骨神経深枝の支配です。短母指外転筋と母指対立筋は正中神経の支配です。",
          "focus": ["muscle_0077"], "view": "front"}]},
    {"id": "iliopsoas", "title": "腸腰筋", "region": "下肢", "view": "front",
     "muscles": ["muscle_0085", "muscle_0086"],
     "intro": "大腰筋と腸骨筋は合わさって大腿骨の小転子に停止し、股関節を曲げます。",
     "points": [
         {"text": "大腰筋は腰椎から、腸骨筋は腸骨の内面から起こります。停止はどちらも小転子です。",
          "focus": ["muscle_0085", "muscle_0086"], "view": "front"}]},
    {"id": "adductors", "title": "大腿の内転筋群", "region": "下肢", "view": "front",
     "muscles": ["muscle_0102", "muscle_0103", "muscle_0104", "muscle_0105", "muscle_0106"],
     "intro": "恥骨や坐骨から起こり、大腿を内側に寄せる筋群です。",
     "points": [
         {"text": "薄筋だけが脛骨まで届き、膝関節もまたぎます。ほかの4筋は大腿骨に停止します。",
          "focus": ["muscle_0106"], "view": "front"},
         {"text": "多くは閉鎖神経の支配です。恥骨筋はおもに大腿神経、大内転筋の一部は坐骨神経の支配も受けます。",
          "focus": ["muscle_0102", "muscle_0105"], "view": "front"}]},
    {"id": "leg_anterior_lateral", "title": "下腿の前面と外側の筋", "region": "下肢", "view": "front",
     "muscles": ["muscle_0112", "muscle_0113", "muscle_0114", "muscle_0116", "muscle_0117"],
     "views": {"muscle_0116": "side", "muscle_0117": "side"},
     "intro": "下腿の前面の筋は足首と足趾を反らし、外側の腓骨筋は足を外がえしします。",
     "points": [
         {"text": "前面の3筋(前脛骨筋・長母趾伸筋・長趾伸筋)は深腓骨神経の支配です。",
          "focus": ["muscle_0112", "muscle_0113", "muscle_0114"], "view": "front"},
         {"text": "外側の長腓骨筋・短腓骨筋は浅腓骨神経の支配です。短腓骨筋は第5中足骨粗面に停止します。",
          "focus": ["muscle_0116", "muscle_0117"], "view": "side"}]},
    {"id": "abdominal_wall", "title": "腹壁の筋", "region": "体幹", "view": "front",
     "muscles": ["muscle_0012", "muscle_0014", "muscle_0015", "muscle_0016"],
     "views": {"muscle_0014": "side", "muscle_0015": "side", "muscle_0016": "side"},
     "intro": "腹の壁をつくる4つの筋です。前の腹直筋と、側面で重なる3層の筋に分けて見ます。",
     "points": [
         {"text": "側腹部は浅い方から、外腹斜筋・内腹斜筋・腹横筋の順に重なります。",
          "focus": ["muscle_0014", "muscle_0015", "muscle_0016"], "view": "side"},
         {"text": "腹直筋は恥骨から起こり、第5〜7肋軟骨と剣状突起に停止します。",
          "focus": ["muscle_0012"], "view": "front"}]},
    {"id": "erector_spinae", "title": "脊柱起立筋", "region": "体幹", "view": "back",
     "muscles": ["muscle_0034", "muscle_0035", "muscle_0036"],
     "intro": "背骨の両側を縦に走り、背すじを伸ばす筋群です。",
     "points": [
         {"text": "外側から内側へ、腸肋筋・最長筋・棘筋の順に並びます。",
          "focus": ["muscle_0034", "muscle_0035", "muscle_0036"], "view": "back"},
         {"text": "いずれも脊髄神経の後枝の支配です。",
          "focus": ["muscle_0034", "muscle_0035", "muscle_0036"], "view": "back"}]},
    {"id": "breathing", "title": "呼吸の筋", "region": "体幹", "view": "front",
     "muscles": ["muscle_0011", "muscle_0005", "muscle_0006"],
     "views": {"muscle_0005": "side", "muscle_0006": "side"},
     "intro": "胸の容積を変えて呼吸を行う筋です。",
     "points": [
         {"text": "横隔膜はおもな吸息筋で、収縮するとドームが下がります。支配は横隔神経です。",
          "focus": ["muscle_0011"], "view": "front"},
         {"text": "外肋間筋はおもに吸息、内肋間筋はおもに呼息のときにはたらきます。",
          "focus": ["muscle_0005", "muscle_0006"], "view": "side"}]},
    {"id": "suboccipital", "title": "後頭下の筋", "region": "頭頸部", "view": "back",
     "muscles": ["muscle_0040", "muscle_0041", "muscle_0042", "muscle_0043"],
     "intro": "後頭骨の下で、環椎・軸椎の周りにある4つの小さな筋です。いずれも後頭下神経の支配です。",
     "points": [
         {"text": "下頭斜筋だけは頭の骨に付かず、軸椎の棘突起から環椎の横突起へ走ります。",
          "focus": ["muscle_0043"], "view": "back"},
         {"text": "大後頭直筋・上頭斜筋・下頭斜筋が囲む三角を後頭下三角といいます。",
          "focus": ["muscle_0041", "muscle_0042", "muscle_0043"], "view": "back"}]},
    {"id": "mastication", "title": "咀嚼筋", "region": "頭頸部", "view": "side",
     "muscles": ["muscle_0141", "muscle_0142", "muscle_0143", "muscle_0144"],
     "intro": "下顎骨を動かしてかむ4つの筋です。いずれも下顎神経の支配です。",
     "points": [
         {"text": "咬筋と側頭筋は外から触れることができます。側頭筋は下顎骨の筋突起に停止します。",
          "focus": ["muscle_0141", "muscle_0142"], "view": "side"},
         {"text": "内側翼突筋と外側翼突筋は下顎の内側にあります。外側翼突筋は口を開くときにはたらきます。",
          "focus": ["muscle_0143", "muscle_0144"], "view": "side"}]},
    {"id": "infrahyoid", "title": "舌骨下筋群", "region": "頭頸部", "view": "front",
     "muscles": ["muscle_0150", "muscle_0151", "muscle_0152", "muscle_0153"],
     "intro": "舌骨の下にある4つの筋です。舌骨や喉頭を引き下げます。",
     "points": [
         {"text": "胸骨舌骨筋と肩甲舌骨筋が浅く、胸骨甲状筋と甲状舌骨筋はその深層にあります。",
          "focus": ["muscle_0152", "muscle_0153"], "view": "front"}]},
    {"id": "scalenes", "title": "斜角筋", "region": "頭頸部", "view": "side",
     "muscles": ["muscle_0154", "muscle_0155", "muscle_0156"],
     "intro": "頚椎の横突起から起こり、肋骨に停止する3つの筋です。",
     "points": [
         {"text": "前斜角筋と中斜角筋は第1肋骨に、後斜角筋は第2肋骨に停止します。",
          "focus": ["muscle_0154", "muscle_0155", "muscle_0156"], "view": "side"},
         {"text": "前斜角筋と中斜角筋のすき間を、腕神経叢と鎖骨下動脈が通ります。",
          "focus": ["muscle_0154", "muscle_0155"], "view": "side"}]},
]

# ---------------------------------------------------------------- 層めくり(浅層→深層。人が書いた順。監修前は draft)
# review_status を書かないものは draft。教科書で確認したら "anatomy_reviewed" にする
LAYERS = [
    {"id": "shoulder_back", "title": "肩・肩甲骨(後面)", "region": "上肢", "view": "back",
     "layers": [["muscle_0026", "muscle_0047"],
                ["muscle_0028", "muscle_0030", "muscle_0029", "muscle_0044", "muscle_0045", "muscle_0046", "muscle_0049"],
                ["muscle_0031"]]},
    {"id": "forearm_flexors", "title": "前腕の屈筋(前面)", "region": "上肢", "view": "front",
     "layers": [["muscle_0055", "muscle_0056", "muscle_0057", "muscle_0059"],
                ["muscle_0058"],
                ["muscle_0060", "muscle_0061", "muscle_0062"]]},
    {"id": "gluteal", "title": "殿部(後面)", "region": "下肢", "view": "back",
     "layers": [["muscle_0087"],
                ["muscle_0088", "muscle_0091", "muscle_0093", "muscle_0092", "muscle_0094", "muscle_0095"],
                ["muscle_0089"]]},
    {"id": "calf", "title": "下腿(後面)", "region": "下肢", "view": "back",
     "layers": [["muscle_0118", "muscle_0119"],
                ["muscle_0120", "muscle_0121"],
                ["muscle_0122", "muscle_0123", "muscle_0124"]]},
    {"id": "abdomen", "title": "腹壁(側面)", "region": "体幹", "view": "side",
     "layers": [["muscle_0014"],
                ["muscle_0015"],
                ["muscle_0016"]]},
    {"id": "back", "title": "背部(後面)", "region": "体幹", "view": "back",
     "layers": [["muscle_0026", "muscle_0027"],
                ["muscle_0028", "muscle_0029", "muscle_0030", "muscle_0031", "muscle_0032"],
                ["muscle_0034", "muscle_0035", "muscle_0036"],
                ["muscle_0038"]]},
    {"id": "adductors", "title": "大腿の内側(前面)", "region": "下肢", "view": "front",
     "layers": [["muscle_0102", "muscle_0103", "muscle_0106"],
                ["muscle_0104"],
                ["muscle_0105"]]},
    {"id": "neck_front", "title": "頸部(前面)", "region": "頭頸部", "view": "front",
     "layers": [["muscle_0145"],
                ["muscle_0146", "muscle_0150", "muscle_0151"],
                ["muscle_0152", "muscle_0153"]]},
]


def muscle_tris(mid):
    return np.vstack([(lambda g: g[0][g[1]])(ts.geometry(ts.part_of(n))) for n in ts.by_id[mid]["parts_right"] if ts.part_of(n)])


def muscle_pts(mid, k=40):
    v = np.vstack([ts.geometry(ts.part_of(n))[0] for n in ts.by_id[mid]["parts_right"] if ts.part_of(n)])
    return v[::max(1, len(v) // k)]


def covered(mid, others, d):
    """筋 mid の点のうち、視点の方向に others(筋の三角形)があって隠れている割合"""
    if not others:
        return 0.0
    pts = muscle_pts(mid)
    tri = np.vstack(others)
    return float(ts.hits(pts + d * 0.002, d, tri).mean())


def check_layers(region):
    d = np.array(ts.VIEWS[region["view"]], float)
    d /= np.linalg.norm(d)
    tris = {m: muscle_tris(m) for layer in region["layers"] for m in layer}
    rows = []
    for k, layer in enumerate(region["layers"]):
        shallower = [tris[m] for L in region["layers"][:k] for m in L]
        same_or_deeper = [m for L in region["layers"][k:] for m in L]
        for m in layer:
            after = 1 - covered(m, [tris[o] for o in same_or_deeper if o != m], d)   # 浅い層を外した後に見える割合
            before = covered(m, shallower, d)                                        # 外す前に浅い層に隠れていた割合
            rows.append((k + 1, clean(m), after, before))
    return rows


def status(item):
    return item.get("review_status", "draft")


def mstatus(mid):
    return book[mid].get("review_status", "draft")


def muscle_line(mid):
    """筋の名前と照合状態(未確認の筋はリリース版のレッスン・層から自動で外れる)"""
    note = "" if mstatus(mid) != "draft" else " ※筋データが未確認(リリース版ではこの筋を外して表示)"
    return f"{clean(mid)}{note}"


def write_review(layer_rows):
    L = []
    w = L.append
    w("# 3Dで学ぶ: 教科書確認リスト")
    w("")
    w("`tools/build_learn_content.py` が自動で作る一覧です。手で書き換えず、元の文はスクリプトの `LESSONS` / `LAYERS` を直してください。")
    w("")
    w("## 使い方")
    w("")
    w("- 正本は『分担解剖学 2 運動器系』と『解剖学用語』(日本解剖学会)。確認した項目の □ に ✓ を付け、違っていれば「修正案」に書く。")
    w("- 「アプリの筋データ」は `muscle_book.json` の値です(画面の起始・停止・作用はここから表示)。文と食い違う場合は、どちらが正しいかも確認してください。")
    w("- レッスン・部位の確認がすべて済んだら、スクリプトの該当項目に `\"review_status\": \"anatomy_reviewed\"` を書き、`python3 tools/build_learn_content.py` を再実行する。リリース版に表示されるようになります。")
    w("- 筋データ自体が未確認(draft)の筋は、リリース版ではレッスン・層から自動で外れます。筋データの確認は別の作業(新構想_タスクリスト F-1)です。")
    w("")
    w("## 先に確認してほしい点")
    w("")
    for n in REVIEW_NOTES:
        w(f"- [ ] {n}")
    w("")
    w("## 状況")
    w("")
    w("| 種類 | 項目 | 状態 |")
    w("|---|---|---|")
    for l in LESSONS:
        w(f"| ガイド学習 | {l['title']} | {STATUS_JA[status(l)]} |")
    for r in LAYERS:
        w(f"| 層めくり | {r['title']} | {STATUS_JA[status(r)]} |")
    w("")
    w("---")
    w("")
    w("## ガイド学習")
    w("")
    w("各レッスンで確認すること: 導入文・要点の文が正しいか。画面に出る起始・停止・作用・支配神経はアプリの筋データ(下の表)です。")
    for l in LESSONS:
        w("")
        w(f"### {l['title']}(`{l['id']}`・{l['region']}・状態: {STATUS_JA[status(l)]})")
        w("")
        w("対象の筋: " + "、".join(muscle_line(m) for m in l["muscles"]))
        w("")
        w("**導入文**")
        w("")
        w(f"- [ ] {l['intro']}")
        w("  - 修正案: ")
        w("")
        w("**要点**")
        w("")
        for i, p in enumerate(l["points"], 1):
            w(f"- [ ] 要点{i}: {p['text']}")
            w(f"  - 3Dで強調する筋: " + "、".join(clean(m) for m in p["focus"]))
            w("  - 修正案: ")
        w("")
        w("**アプリの筋データ(照合用)**")
        w("")
        w("| 筋 | 筋データの状態 | 起始 | 停止 | 作用 | 支配神経 |")
        w("|---|---|---|---|---|---|")
        for m in l["muscles"]:
            b = book[m]
            cell = lambda t: (t or "—").replace("\n", " ").replace("|", "／")
            w(f"| {clean(m)} | {STATUS_JA[mstatus(m)]} | {cell(b.get('origin'))} | {cell(b.get('insertion'))} | {cell(b.get('action'))} | {cell(b.get('innervation'))} |")
    w("")
    w("---")
    w("")
    w("## 層めくり")
    w("")
    w("各部位で確認すること: 層の分け方と順(浅層→深層)が教科書どおりか。")
    w("")
    w("右の2列は3Dモデルでの自動確認です(参考)。")
    w("- **外した後に見える**: 浅い層を外したとき、その筋が視点から見える割合。低いと、3Dでは同じ層や深い層の筋に隠れている")
    w("- **外す前に隠れていた**: 浅い層があるとき、その筋が隠れている割合。第2層以降で低いと、3Dモデルではその筋が浅い層の下に無い(層の割り当てを要確認)")
    w("- 3Dモデル(Acu361)自体の形・位置も医学的監修の前です。教科書と3Dが食い違うときは、教科書を正とします")
    for r, rows in zip(LAYERS, layer_rows):
        w("")
        w(f"### {r['title']}(`{r['id']}`・{r['region']}・視点: {r['view']}・状態: {STATUS_JA[status(r)]})")
        w("")
        w("| 確認 | 層 | 筋 | 筋データの状態 | 外した後に見える | 外す前に隠れていた | 自動確認 |")
        w("|---|---|---|---|---|---|---|")
        ids = [m for layer in r["layers"] for m in layer]
        for (k, name, after, before), mid in zip(rows, ids):
            flag = "OK" if after >= 0.5 and (k == 1 or before >= 0.2) else "**要確認**"
            w(f"| □ | {k} | {name} | {STATUS_JA[mstatus(mid)]} | {after:.0%} | {before if k > 1 else 0:.0%}{'' if k > 1 else '(最浅層)'} | {flag} |")
        w("")
        w("- [ ] 層の分け方と順が教科書どおり")
        w("- 修正案(層の追加・入れ替え・削除): ")
    REVIEW.write_text("\n".join(L) + "\n", encoding="utf-8")
    print(f"確認リスト: {REVIEW.relative_to(ts.ROOT)}")


def build_movements():
    """動作ごとの筋。筋の名前を ID に直し、作用の文からの逆引きで一覧に無い筋を確認用に集める"""
    ids = {m["name"].split("\n")[0].strip(): m["id"] for m in ts.book}
    out, missing = [], []
    for mv in MOVEMENTS:
        entries = {}
        for role in ("primary", "support"):
            entries[role] = []
            for text in mv[role]:
                name, _, part = text.partition(":")
                assert name in ids, f"{mv['id']}: 筋データに無い名前 {name}"
                mid = ids[name]
                assert ts.by_id[mid]["parts_right"], f"{mv['id']}: {name} に3Dのメッシュが無い"
                entries[role].append({"id": mid, "part": part} if part else {"id": mid})
        used = [e["id"] for role in entries for e in entries[role]]
        assert len(used) == len(set(used)), f"{mv['id']}: 同じ筋が2回ある"
        found = [m for m in book if any(w in book[m].get("action", "") for w in mv["words"])]
        extra = [clean(m) for m in found if m not in used]
        if extra:
            missing.append((mv["title"], extra))
        out.append({"id": mv["id"], "joint": mv["joint"], "title": mv["title"], "view": mv["view"],
                    "definition": mv["definition"], **entries, "review_status": status(mv)})
    return out, missing


def write_movement_review(movements, missing):
    L = ["", "---", "", "## ガイド学習(動作ごと)", "",
         "元の一覧は `tools/movement_data.py`。主動作筋・協力筋の分け方と、抜け・余分がないかを確認してください。",
         "「*」は筋データが未確認の筋(リリース版ではこの筋を外して表示)。", "",
         "| 確認 | 部位 | 動作 | 主動作筋 | 協力筋 |", "|---|---|---|---|---|"]
    def names_of(entries):
        return "、".join(clean(e["id"]) + (f"({e['part']})" if e.get("part") else "") + ("*" if mstatus(e["id"]) == "draft" else "")
                        for e in entries) or "—"
    for m in movements:
        L.append(f"| □ | {m['joint']} | {m['title']} | {names_of(m['primary'])} | {names_of(m['support'])} |")
    L += ["", "### 作用の文には当てはまるが、一覧に入れていない筋(要判断)", ""]
    L += [f"- [ ] {title}: " + "、".join(x) for title, x in missing] or ["- なし"]
    with REVIEW.open("a", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")


def build_nerve_map():
    """筋ごとの中心の高さ(m)。3Dのメッシュがある筋だけ"""
    heights = {}
    for m in ts.index:
        parts = [ts.part_of(n) for n in (m.get("parts_right") or []) if ts.part_of(n)]
        if parts:
            v = np.vstack([ts.geometry(p)[0] for p in parts])
            heights[m["id"]] = round(float((v[:, 1].min() + v[:, 1].max()) / 2), 4)
    return {"version": 1, "side": "right",
            "note": "神経マップ用。筋の中心の高さ(m、右側のメッシュの上端と下端の中点)。支配筋を上から下へ並べるのに使う。tools/build_learn_content.py で生成",
            "muscle_y": heights}


def main():
    nerve_map = build_nerve_map()
    (APP / "nerve_map.json").write_text(json.dumps(nerve_map, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"神経マップ: 筋の高さ {len(nerve_map['muscle_y'])}筋")
    for l in LESSONS:
        for m in l["muscles"]:
            assert ts.by_id[m]["parts_right"], f"{l['id']}: {m} に3Dのメッシュが無い"
    bone_map = build_bone_map()
    (APP / "bone_map.json").write_text(json.dumps(bone_map, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"付着マップ: 骨 {len(bone_map['bones'])}  部位 " + "、".join(f"{r['title']} {len(r['bones'])}骨" for r in bone_map["regions"]))

    lessons = [{**l, "review_status": status(l)} for l in LESSONS]
    (APP / "learn_lessons.json").write_text(json.dumps({"version": 1,
        "note": "ガイド学習。導入文・要点は人が書いた文で、監修前は draft(リリース版には出さない)。筋の起始・停止・作用は muscle_book.json から表示する。tools/build_learn_content.py で生成",
        "lessons": lessons}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"ガイド学習: {len(lessons)} レッスン")

    out, all_rows = [], []
    for region in LAYERS:
        rows = check_layers(region)
        all_rows.append(rows)
        out.append({**region, "review_status": status(region)})
        print(f"層めくり {region['title']}(視点 {region['view']})  層 / 筋 / 外した後に見える / 外す前に隠れていた")
        for k, name, after, before in rows:
            flag = "" if after >= 0.5 and (k == 1 or before >= 0.2) else "  ← 要確認"
            print(f"   {k}  {name:10s} {after:4.0%}  {before:4.0%}{flag}")
    (APP / "layer_peel.json").write_text(json.dumps({"version": 1,
        "note": "層めくり。部位ごとの筋の層(浅層→深層)。層の順は人が書いた順で、監修前は draft(リリース版には出さない)。tools/build_learn_content.py で生成",
        "regions": out}, ensure_ascii=False, indent=1), encoding="utf-8")
    write_review(all_rows)

    movements, missing = build_movements()
    (APP / "movement_lessons.json").write_text(json.dumps({"version": 1,
        "note": "ガイド学習の「動作ごと」。監修前は draft(リリース版には出さない)。筋の起始・停止・作用は muscle_book.json から表示する。tools/build_learn_content.py で生成",
        "movements": movements}, ensure_ascii=False, indent=1), encoding="utf-8")
    write_movement_review(movements, missing)
    print(f"動作ごと: {len(movements)} 動作、使う筋 {len({e['id'] for m in movements for e in m['primary'] + m['support']})}")
    for title, extra in missing:
        print(f"   一覧外 {title}: {extra}")


if __name__ == "__main__":
    main()
