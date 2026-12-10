// Japanese anatomy dictionary and muscle attachment mapping
export interface MuscleDetail {
  name: string;
  origin: string;
  insertion: string;
  innervation: string;
  action: string;
  bones: string[];
}

export const MUSCLE_DETAILS: Record<string, MuscleDetail> = {
  "大胸筋": {
    "name": "大胸筋",
    "origin": "鎖骨(内側1/2)、胸骨、肋軟骨、腹直筋鞘",
    "insertion": "上腕骨大結節稜",
    "innervation": "内側胸筋神経、外側胸筋神経",
    "action": "肩関節の屈曲・内転・内旋",
    "bones": [
      "上腕骨",
      "鎖骨",
      "胸骨",
      "肋軟骨"
    ]
  },
  "小胸筋": {
    "name": "小胸筋",
    "origin": "第2〜5肋骨",
    "insertion": "肩甲骨烏口突起",
    "innervation": "内側胸筋神経、外側胸筋神経",
    "action": "呼吸補助筋",
    "bones": [
      "肩甲骨",
      "肋骨"
    ]
  },
  "鎖骨下筋": {
    "name": "鎖骨下筋",
    "origin": "第1肋骨",
    "insertion": "鎖骨下面",
    "innervation": "鎖骨下筋神経",
    "action": "鎖骨を下内方に引き、胸鎖関節を保護する",
    "bones": [
      "鎖骨",
      "肋骨"
    ]
  },
  "前鋸筋": {
    "name": "前鋸筋",
    "origin": "第1〜8肋骨",
    "insertion": "肩甲骨内側縁",
    "innervation": "長胸神経",
    "action": "肩甲骨を前に引く。下角を前に引いて肩甲骨を回す",
    "bones": [
      "肩甲骨",
      "肋骨"
    ]
  },
  "外肋間筋": {
    "name": "外肋間筋",
    "origin": "上位肋骨下縁",
    "insertion": "下位肋骨上縁",
    "innervation": "肋間神経",
    "action": "肋骨を引き上げて胸郭を広げ、息を吸いこむ（吸気筋）",
    "bones": [
      "肋骨"
    ]
  },
  "内肋間筋": {
    "name": "内肋間筋",
    "origin": "上位肋骨下縁",
    "insertion": "下位肋骨上縁",
    "innervation": "精査中",
    "action": "肋骨を引きさげて胸郭を狭め、息を吐き出す（呼気筋）",
    "bones": [
      "肋骨"
    ]
  },
  "最内肋間筋": {
    "name": "最内肋間筋",
    "origin": "上位肋骨下縁",
    "insertion": "下位肋骨上縁",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "肋骨"
    ]
  },
  "肋下筋": {
    "name": "肋下筋",
    "origin": "下位肋骨の肋骨上縁",
    "insertion": "1つあるいは2つ上位の肋骨の下縁",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "肋骨"
    ]
  },
  "胸横筋": {
    "name": "胸横筋",
    "origin": "胸骨体の下1/3部と剣状突起の内面",
    "insertion": "第2〜6肋軟骨",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "胸骨",
      "肋軟骨"
    ]
  },
  "肋骨挙筋": {
    "name": "肋骨挙筋",
    "origin": "第7頚椎、第1〜11胸椎の棘突起",
    "insertion": "下位肋骨の上縁あるいは外面で肋骨結節と肋骨角の間",
    "innervation": "脊髄神経後枝",
    "action": "肋骨を引き上げて息を吸う（吸気筋）",
    "bones": [
      "肋骨",
      "胸椎"
    ]
  },
  "横隔膜": {
    "name": "横隔膜",
    "origin": "腰椎部：第1〜4腰椎の椎体前面、第12肋骨尖端、肋骨部：第7〜12肋軟骨の内面、胸骨部：胸骨の剣状突起後面",
    "insertion": "腱中心",
    "innervation": "横隔神経",
    "action": "吸気筋（収縮すると胸腔が広がり、息を吸いこむ）",
    "bones": [
      "胸骨",
      "肋骨",
      "肋軟骨",
      "腰椎"
    ]
  },
  "腹直筋": {
    "name": "腹直筋",
    "origin": "恥骨結合、恥骨",
    "insertion": "第5〜7肋軟骨前面、剣状突起前面",
    "innervation": "肋間神経",
    "action": "体幹を前屈",
    "bones": [
      "肋軟骨",
      "恥骨"
    ]
  },
  "錐体筋": {
    "name": "錐体筋",
    "origin": "恥骨",
    "insertion": "白線",
    "innervation": "肋下神経、腸骨下腹神経",
    "action": "腹直筋の働きを助ける",
    "bones": [
      "恥骨"
    ]
  },
  "外腹斜筋": {
    "name": "外腹斜筋",
    "origin": "第5〜12肋骨の外面",
    "insertion": "腹直筋鞘、鼠径靭帯、腸骨稜",
    "innervation": "肋間神経、腸骨下腹神経",
    "action": "肋骨を引き下げ、脊柱を前屈",
    "bones": [
      "肋骨",
      "腸骨"
    ]
  },
  "内腹斜筋": {
    "name": "内腹斜筋",
    "origin": "胸腰筋膜、腸骨稜、鼠径靭帯",
    "insertion": "第10〜12肋骨下縁、腹直筋鞘",
    "innervation": "精査中",
    "action": "体幹をまわし、側屈",
    "bones": [
      "肋骨",
      "腸骨"
    ]
  },
  "腹横筋": {
    "name": "腹横筋",
    "origin": "第7〜12肋軟骨内面、胸腰筋膜、腸骨稜、鼠径靭帯",
    "insertion": "腹直筋鞘",
    "innervation": "精査中",
    "action": "腹圧を高める",
    "bones": [
      "肋軟骨",
      "腸骨"
    ]
  },
  "腰方形筋": {
    "name": "腰方形筋",
    "origin": "腸骨稜",
    "insertion": "第12肋骨",
    "innervation": "腰神経叢",
    "action": "腰椎の側屈、両側が同時に働けば腰椎の後屈",
    "bones": [
      "肋骨",
      "腸骨"
    ]
  },
  "恥骨尾骨筋\n(肛門挙筋)": {
    "name": "恥骨尾骨筋\n(肛門挙筋)",
    "origin": "恥骨の内面",
    "insertion": "尾骨",
    "innervation": "仙骨神経叢",
    "action": "尾骨筋と共に骨盤隔膜を作り、骨盤底を形成し骨盤内臓を支持する",
    "bones": [
      "恥骨",
      "尾骨"
    ]
  },
  "腸骨尾骨筋\n(肛門挙筋)": {
    "name": "腸骨尾骨筋\n(肛門挙筋)",
    "origin": "腸骨内面",
    "insertion": "肛門尾骨靭帯",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "腸骨",
      "尾骨"
    ]
  },
  "尾骨筋": {
    "name": "尾骨筋",
    "origin": "坐骨棘",
    "insertion": "尾骨",
    "innervation": "精査中",
    "action": "肛門挙筋の後方を補足する筋",
    "bones": [
      "坐骨",
      "尾骨"
    ]
  },
  "外肛門括約筋": {
    "name": "外肛門括約筋",
    "origin": "恥骨下枝",
    "insertion": "尿道隔膜部（男性）",
    "innervation": "陰部神経",
    "action": "肛門を締める",
    "bones": [
      "恥骨"
    ]
  },
  "浅会陰横筋": {
    "name": "浅会陰横筋",
    "origin": "坐骨結節",
    "insertion": "会陰体",
    "innervation": "精査中",
    "action": "会陰腱中心を安定させる",
    "bones": [
      "坐骨"
    ]
  },
  "深会陰横筋": {
    "name": "深会陰横筋",
    "origin": "坐骨枝",
    "insertion": "会陰腱中心",
    "innervation": "精査中",
    "action": "会陰腱中心を安定させる",
    "bones": [
      "坐骨"
    ]
  },
  "坐骨海綿体筋": {
    "name": "坐骨海綿体筋",
    "origin": "坐骨枝",
    "insertion": "陰茎海綿体（男性）",
    "innervation": "精査中",
    "action": "勃起した陰茎体と陰核体へ血液を送る",
    "bones": [
      "坐骨"
    ]
  },
  "球海綿体筋": {
    "name": "球海綿体筋",
    "origin": "会陰体、尿道球、尿道海綿体の後部（男性）",
    "insertion": "陰茎海綿体（男性）",
    "innervation": "精査中",
    "action": "陰茎と陰核の亀頭へ血液を送る",
    "bones": []
  },
  "僧帽筋": {
    "name": "僧帽筋",
    "origin": "外後頭隆起、項靭帯、棘突起（第7頚椎＋全胸椎）",
    "insertion": "肩甲棘、肩峰、鎖骨外側1/3",
    "innervation": "副神経、第2〜4頚神経",
    "action": "上部は肩甲骨と鎖骨の挙上、中部は肩甲骨を内方に引き固定、下部は肩甲骨を回転し、上腕の挙上を助ける",
    "bones": [
      "肩甲骨",
      "鎖骨",
      "胸椎"
    ]
  },
  "広背筋": {
    "name": "広背筋",
    "origin": "棘突起（第7胸椎以下の胸椎、腰椎、仙骨）、腸骨稜、下位（第9〜12）肋骨、肩甲骨下角",
    "insertion": "小結節稜",
    "innervation": "胸背神経",
    "action": "肩関節の内転・内旋さらに背部へ回るように働く",
    "bones": [
      "肩甲骨",
      "肋骨",
      "腸骨",
      "胸椎",
      "腰椎",
      "仙骨",
      "上腕骨"
    ]
  },
  "肩甲挙筋": {
    "name": "肩甲挙筋",
    "origin": "第1〜4頚椎横突起",
    "insertion": "肩甲骨上角",
    "innervation": "肩甲背神経",
    "action": "肩甲骨を上内方に引く",
    "bones": [
      "肩甲骨"
    ]
  },
  "小菱形筋": {
    "name": "小菱形筋",
    "origin": "第6、7胸椎棘突起",
    "insertion": "肩甲骨内側縁上部",
    "innervation": "精査中",
    "action": "肩甲骨を上内方に引く",
    "bones": [
      "肩甲骨",
      "胸椎"
    ]
  },
  "大菱形筋": {
    "name": "大菱形筋",
    "origin": "第1〜4胸椎棘突起",
    "insertion": "肩甲骨内側縁",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "肩甲骨",
      "胸椎"
    ]
  },
  "上後鋸筋": {
    "name": "上後鋸筋",
    "origin": "第5頚椎〜第2胸椎の棘突起、項靭帯",
    "insertion": "第2〜5肋骨",
    "innervation": "肋間神経",
    "action": "肋骨を引き上げる（吸息の補助筋）",
    "bones": [
      "肋骨",
      "胸椎"
    ]
  },
  "下後鋸筋": {
    "name": "下後鋸筋",
    "origin": "第10胸椎〜第2腰椎の棘突起",
    "insertion": "第9〜12肋骨",
    "innervation": "精査中",
    "action": "肋骨を引き下げる（呼息の補助筋）",
    "bones": [
      "肋骨",
      "胸椎",
      "腰椎"
    ]
  },
  "板状筋": {
    "name": "板状筋",
    "origin": "下位（第4〜7）頚椎および上位（第1〜5）胸椎の棘突起",
    "insertion": "乳様突起（側頭骨）、第1〜2頚椎横突起",
    "innervation": "脊髄神経後枝",
    "action": "頭および脊柱の背屈と側屈",
    "bones": [
      "側頭骨",
      "胸椎"
    ]
  },
  "腸肋筋(脊柱起立筋)": {
    "name": "腸肋筋(脊柱起立筋)",
    "origin": "第3〜6肋骨上縁（頚腸肋筋）、下位6本の肋骨の上縁（腰腸肋筋の胸部）、腰背筋膜（腰腸肋筋の腰部）",
    "insertion": "第4〜6頚椎の横突起（頚腸肋筋）、上位6本の肋骨の肋骨角（胸腸肋筋）、下位6本の肋骨の肋骨角（腰腸肋筋）",
    "innervation": "脊髄神経後枝",
    "action": "頭および脊柱の背屈と側屈",
    "bones": [
      "肋骨"
    ]
  },
  "最長筋(脊柱起立筋)": {
    "name": "最長筋(脊柱起立筋)",
    "origin": "上位3胸椎と下位5頚椎の横突起（頭最長筋）、上位4〜5胸椎の横突起（頚最長筋）、第11、12胸椎の棘突起、ほとんどの腰椎、仙骨の後面（胸最長筋）",
    "insertion": "側頭骨の乳様突起後縁（頭最長筋）、第2〜6頚椎の横突起（頚最長筋）、第3〜12胸椎の横突起と隣接する肋骨（胸最長筋）",
    "innervation": "脊髄神経後枝",
    "action": "頭および脊柱の背屈と側屈",
    "bones": [
      "肋骨",
      "側頭骨",
      "胸椎",
      "腰椎",
      "仙骨"
    ]
  },
  "棘筋(脊柱起立筋)": {
    "name": "棘筋(脊柱起立筋)",
    "origin": "頭半棘筋の一部（頭棘筋）、下位2頚椎と上位2胸椎の棘突起（頚棘筋）、下位2胸椎と上位2腰椎の棘突起（胸棘筋）",
    "insertion": "頚半棘筋の内側縁に合するもの（頭棘筋）、第2〜4頚椎の棘突起（頚棘筋）、第2〜9胸椎の棘突起（胸半棘筋）",
    "innervation": "脊髄神経後枝",
    "action": "頭および脊柱の背屈と側屈",
    "bones": [
      "肩甲骨",
      "胸椎",
      "腰椎"
    ]
  },
  "半棘筋(横突棘筋)": {
    "name": "半棘筋(横突棘筋)",
    "origin": "下位3〜4頚椎棘突起、上位6胸椎の横突起（頭半棘筋）、上位6胸椎の横突起（頚半棘筋）、下位6胸椎の横突起（胸半棘筋）",
    "insertion": "後頭骨の上項線と下項線の後頭鱗（頭半棘筋）、第2〜6頚椎の棘突起（頚半棘筋）、上位胸椎および下位2頚椎の棘突起（胸半棘筋）",
    "innervation": "脊髄神経後枝",
    "action": "精査中",
    "bones": [
      "後頭骨",
      "胸椎"
    ]
  },
  "多裂筋(横突棘筋)": {
    "name": "多裂筋(横突棘筋)",
    "origin": "第4頚椎から仙骨背面に至る間の横突起",
    "insertion": "2〜4個上位の棘突起",
    "innervation": "脊髄神経後枝",
    "action": "精査中",
    "bones": [
      "仙骨"
    ]
  },
  "回旋筋(横突棘筋)": {
    "name": "回旋筋(横突棘筋)",
    "origin": "椎骨（環椎を除く）の横突起",
    "insertion": "1〜2個上位の椎骨の椎弓",
    "innervation": "脊髄神経後枝",
    "action": "精査中",
    "bones": [
      "椎骨"
    ]
  },
  "小後頭直筋": {
    "name": "小後頭直筋",
    "origin": "第1頚椎（環椎）の後結節",
    "insertion": "後頭骨の下項線の内側1/3部",
    "innervation": "後頭下神経",
    "action": "頭を後ろに引いて直立位に保持する。一側が働けば同側に曲がる",
    "bones": [
      "後頭骨"
    ]
  },
  "大後頭直筋": {
    "name": "大後頭直筋",
    "origin": "第2頚椎（軸椎）の棘突起",
    "insertion": "後頭骨の下項線の中央部",
    "innervation": "脊髄神経後枝",
    "action": "精査中",
    "bones": [
      "後頭骨"
    ]
  },
  "上頭斜筋": {
    "name": "上頭斜筋",
    "origin": "第1頚椎（環椎）の横突起",
    "insertion": "上項線と下項線との間で頭半棘筋の外側の後頭骨",
    "innervation": "脊髄神経後枝",
    "action": "精査中",
    "bones": [
      "後頭骨"
    ]
  },
  "下頭斜筋": {
    "name": "下頭斜筋",
    "origin": "第2頚椎（軸椎）の棘突起",
    "insertion": "第1頚椎（環椎）の横突起",
    "innervation": "脊髄神経後枝",
    "action": "精査中",
    "bones": []
  },
  "棘上筋": {
    "name": "棘上筋",
    "origin": "棘上窩",
    "insertion": "大結節",
    "innervation": "肩甲上神経",
    "action": "肩関節の外転",
    "bones": [
      "肩甲骨",
      "上腕骨"
    ]
  },
  "棘下筋": {
    "name": "棘下筋",
    "origin": "棘下窩",
    "insertion": "大結節",
    "innervation": "肩甲上神経",
    "action": "肩関節の外旋",
    "bones": [
      "肩甲骨",
      "上腕骨"
    ]
  },
  "小円筋": {
    "name": "小円筋",
    "origin": "肩甲骨外側縁",
    "insertion": "大結節",
    "innervation": "腋窩神経",
    "action": "肩関節の外旋",
    "bones": [
      "肩甲骨",
      "上腕骨"
    ]
  },
  "三角筋": {
    "name": "三角筋",
    "origin": "肩甲骨の肩峰、肩甲棘、鎖骨の外側1/3",
    "insertion": "三角筋粗面",
    "innervation": "精査中",
    "action": "肩関節の外転（側方挙上）、屈曲（前方挙上）、伸展（後方挙上）",
    "bones": [
      "肩甲骨",
      "鎖骨",
      "上腕骨"
    ]
  },
  "肩甲下筋": {
    "name": "肩甲下筋",
    "origin": "肩甲下窩",
    "insertion": "小結節",
    "innervation": "上肩甲下神経・下肩甲下神経 (C5〜C6)",
    "action": "肩関節の内旋",
    "bones": [
      "肩甲骨",
      "上腕骨"
    ]
  },
  "大円筋": {
    "name": "大円筋",
    "origin": "肩甲骨下角",
    "insertion": "小結節稜",
    "innervation": "下肩甲下神経 (C5〜C6)",
    "action": "肩関節の内旋・内転",
    "bones": [
      "肩甲骨",
      "上腕骨"
    ]
  },
  "烏口腕筋": {
    "name": "烏口腕筋",
    "origin": "烏口突起",
    "insertion": "上腕骨体",
    "innervation": "筋皮神経",
    "action": "肩関節の屈曲・内転",
    "bones": [
      "肩甲骨",
      "上腕骨"
    ]
  },
  "上腕二頭筋": {
    "name": "上腕二頭筋",
    "origin": "長頭：関節上結節、短頭：烏口突起",
    "insertion": "橈骨粗面",
    "innervation": "筋皮神経",
    "action": "肘関節の屈曲・前腕の回外",
    "bones": [
      "肩甲骨",
      "橈骨"
    ]
  },
  "上腕筋": {
    "name": "上腕筋",
    "origin": "上腕骨前面の下半部",
    "insertion": "尺骨粗面",
    "innervation": "筋皮神経",
    "action": "肘関節の屈曲",
    "bones": [
      "上腕骨",
      "尺骨"
    ]
  },
  "上腕三頭筋": {
    "name": "上腕三頭筋",
    "origin": "長頭：関節下結節、外側頭：上腕骨外側面、内側頭：上腕骨後面",
    "insertion": "肘頭",
    "innervation": "橈骨神経",
    "action": "肘関節の伸展",
    "bones": [
      "上腕骨"
    ]
  },
  "肘筋": {
    "name": "肘筋",
    "origin": "外側上顆",
    "insertion": "尺骨上部後面",
    "innervation": "橈骨神経",
    "action": "肘関節の伸展",
    "bones": [
      "尺骨",
      "上腕骨"
    ]
  },
  "円回内筋": {
    "name": "円回内筋",
    "origin": "上腕頭：内側上顆、尺骨頭：鈎状突起",
    "insertion": "橈骨中部の外側面（円回内筋粗面）",
    "innervation": "正中神経",
    "action": "前腕の回内と肘関節の屈曲",
    "bones": [
      "橈骨",
      "尺骨",
      "上腕骨"
    ]
  },
  "橈側手根屈筋": {
    "name": "橈側手根屈筋",
    "origin": "内側上顆",
    "insertion": "第2、3中手骨底",
    "innervation": "正中神経",
    "action": "手関節の屈曲・外転（橈屈）",
    "bones": [
      "中手骨",
      "上腕骨"
    ]
  },
  "長掌筋": {
    "name": "長掌筋",
    "origin": "内側上顆",
    "insertion": "手掌腱膜",
    "innervation": "正中神経",
    "action": "手関節の屈曲",
    "bones": [
      "上腕骨"
    ]
  },
  "浅指屈筋": {
    "name": "浅指屈筋",
    "origin": "上腕尺骨頭：内側上顆、尺骨粗面",
    "insertion": "第2〜5中節骨底",
    "innervation": "正中神経",
    "action": "第2〜5指のMP関節およびPIP関節を屈曲",
    "bones": [
      "尺骨",
      "上腕骨"
    ]
  },
  "尺側手根屈筋": {
    "name": "尺側手根屈筋",
    "origin": "上腕頭：内側上顆、尺骨頭：尺骨上半部の後縁",
    "insertion": "豆状骨（豆鈎靱帯を介して有鈎骨まで腱が伸びる）、第5中手骨底",
    "innervation": "尺骨神経",
    "action": "関節の屈曲と内転（尺屈）",
    "bones": [
      "尺骨",
      "中手骨",
      "上腕骨"
    ]
  },
  "深指屈筋": {
    "name": "深指屈筋",
    "origin": "尺骨前面、前腕骨間膜",
    "insertion": "第2〜5末節骨底",
    "innervation": "橈側半は正中神経（前骨間神経）、尺側半は尺骨神経",
    "action": "第2〜5指のDIP関節を屈曲",
    "bones": [
      "尺骨"
    ]
  },
  "長母指屈筋": {
    "name": "長母指屈筋",
    "origin": "橈骨前面、前腕骨間膜、腓骨下部後面",
    "insertion": "母指末節骨底",
    "innervation": "正中神経、脛骨神経",
    "action": "母指のMP・IP関節を屈曲",
    "bones": [
      "橈骨",
      "腓骨"
    ]
  },
  "方形回内筋": {
    "name": "方形回内筋",
    "origin": "尺骨下部前面",
    "insertion": "橈骨下部前面",
    "innervation": "精査中",
    "action": "前腕の回内",
    "bones": [
      "橈骨",
      "尺骨"
    ]
  },
  "腕橈骨筋": {
    "name": "腕橈骨筋",
    "origin": "上腕骨下部外側縁",
    "insertion": "橈骨茎状突起",
    "innervation": "橈骨神経",
    "action": "肘関節の屈曲",
    "bones": [
      "肩甲骨",
      "上腕骨",
      "橈骨"
    ]
  },
  "長頭側手根伸筋": {
    "name": "長頭側手根伸筋",
    "origin": "外側上顆",
    "insertion": "第2中手骨底",
    "innervation": "橈骨神経",
    "action": "手関節の伸展（背屈）と外転（橈屈）",
    "bones": [
      "中手骨",
      "上腕骨"
    ]
  },
  "短橈側手根伸筋": {
    "name": "短橈側手根伸筋",
    "origin": "外側上顆",
    "insertion": "第3中手骨底",
    "innervation": "橈骨神経",
    "action": "精査中",
    "bones": [
      "中手骨",
      "上腕骨"
    ]
  },
  "総指伸筋": {
    "name": "総指伸筋",
    "origin": "外側上顆",
    "insertion": "第2〜5指の中節骨と末節骨",
    "innervation": "橈骨神経",
    "action": "手関節の伸展（背屈）と第2〜5指の伸展",
    "bones": [
      "上腕骨"
    ]
  },
  "小指伸筋": {
    "name": "小指伸筋",
    "origin": "外側上顆",
    "insertion": "第5指の指伸筋腱",
    "innervation": "橈骨神経",
    "action": "第5指の伸展",
    "bones": [
      "上腕骨"
    ]
  },
  "尺側手根伸筋": {
    "name": "尺側手根伸筋",
    "origin": "外側上顆、尺骨後面",
    "insertion": "第5中手骨底",
    "innervation": "橈骨神経",
    "action": "手関節の伸展と内転（尺屈）",
    "bones": [
      "尺骨",
      "中手骨",
      "上腕骨"
    ]
  },
  "回外筋": {
    "name": "回外筋",
    "origin": "外側上顆、尺骨回外筋稜",
    "insertion": "橈骨上部外側面",
    "innervation": "橈骨神経",
    "action": "前腕の回外",
    "bones": [
      "橈骨",
      "尺骨",
      "上腕骨"
    ]
  },
  "長母指外転筋": {
    "name": "長母指外転筋",
    "origin": "橈骨および尺骨の中央部後面、前腕骨間膜",
    "insertion": "第1中手骨底",
    "innervation": "精査中",
    "action": "母指の外転",
    "bones": [
      "橈骨",
      "尺骨",
      "中手骨"
    ]
  },
  "短母指伸筋": {
    "name": "短母指伸筋",
    "origin": "橈骨下部後面、前腕骨間膜、踵骨上面",
    "insertion": "母指基節骨底",
    "innervation": "深腓骨神経",
    "action": "母指のMP関節の伸展、母指の伸展",
    "bones": [
      "橈骨"
    ]
  },
  "長母指伸筋": {
    "name": "長母指伸筋",
    "origin": "尺骨後面、前腕骨間膜、脛骨内側面、下腿骨間膜",
    "insertion": "母指末節骨底、足背の母指末節骨底",
    "innervation": "精査中",
    "action": "母指のIP関節の伸展、母指の伸展",
    "bones": [
      "尺骨",
      "脛骨"
    ]
  },
  "示指伸筋": {
    "name": "示指伸筋",
    "origin": "尺骨下部孔面、前腕骨間膜",
    "insertion": "第2指の背側腱膜",
    "innervation": "精査中",
    "action": "示指の伸展",
    "bones": [
      "尺骨"
    ]
  },
  "短母指外転筋": {
    "name": "短母指外転筋",
    "origin": "舟状骨、屈筋支帯",
    "insertion": "母指基節骨底",
    "innervation": "正中神経",
    "action": "母指の外転",
    "bones": []
  },
  "母指対立筋": {
    "name": "母指対立筋",
    "origin": "大菱形骨、屈筋支帯",
    "insertion": "第1中手骨体の橈側縁",
    "innervation": "精査中",
    "action": "母指の対立運動",
    "bones": [
      "中手骨"
    ]
  },
  "短母指屈筋": {
    "name": "短母指屈筋",
    "origin": "浅頭：屈筋支帯、外側楔状骨、立方骨",
    "insertion": "母指基節骨底、母指の基節骨底",
    "innervation": "浅頭は正中神経、深頭は尺骨神経深枝",
    "action": "母指のMP関節の屈曲",
    "bones": []
  },
  "母指内転筋": {
    "name": "母指内転筋",
    "origin": "横頭：第3中手骨手掌面、斜頭：第2〜4中足骨底、横頭：第3〜5中足骨頭の底側にある靱帯",
    "insertion": "母指基節骨底、母指の基節骨底",
    "innervation": "尺骨神経、外側足底神経",
    "action": "母指の内転（第2指に近づける）",
    "bones": [
      "中手骨",
      "中足骨"
    ]
  },
  "短掌筋": {
    "name": "短掌筋",
    "origin": "手掌腱膜の尺側縁",
    "insertion": "小指球の皮膚",
    "innervation": "尺骨神経",
    "action": "小指球の尺側縁の皮膚の緊張",
    "bones": []
  },
  "小指外転筋": {
    "name": "小指外転筋",
    "origin": "豆状骨、屈筋支帯、踵骨隆起",
    "insertion": "小指基節骨底、小指の基節骨底",
    "innervation": "外側足底神経",
    "action": "小指の外転、小指の外転・屈曲",
    "bones": []
  },
  "短小指屈筋": {
    "name": "短小指屈筋",
    "origin": "有鈎骨、屈筋支帯、第5中足骨底、長腓骨筋の腱鞘",
    "insertion": "小指基節骨底、小指の基節骨底",
    "innervation": "浅頭は正中神経、深頭は尺骨神経",
    "action": "小指のMP関節の屈曲",
    "bones": [
      "腓骨",
      "中足骨"
    ]
  },
  "小指対立筋": {
    "name": "小指対立筋",
    "origin": "有鈎骨、屈筋支帯",
    "insertion": "第5中手骨の尺側縁",
    "innervation": "尺骨神経",
    "action": "小指が母指と向かい合うのを助ける",
    "bones": [
      "中手骨"
    ]
  },
  "虫様筋": {
    "name": "虫様筋",
    "origin": "4個の円柱状の小筋で、深指屈筋の腱から起こる。第1, 第2は第2, 第3指に至る腱の橈側から、第3, 第4はそれぞれ2頭をもって第3〜第5指に至る腱の相対する側から起こる、第2〜5指に向かう長指屈筋の個々の腱の内側縁",
    "insertion": "扁平な腱となり、それぞれ第2〜5指基節骨底の橈側から指背腱膜に加わって終わる、第2〜5指の基節骨の内側と指背腱膜 (趾背腱膜)",
    "innervation": "第1,2は正中神経、第1虫様筋は内側足底神経、第2〜4虫様筋は外側足底神経",
    "action": "第2〜5指のMP関節を屈曲させ、IP関節の伸展を助ける",
    "bones": [
      "肩甲骨"
    ]
  },
  "掌側骨間筋": {
    "name": "掌側骨間筋",
    "origin": "3個あり、第2中手骨の尺側と第4、5中手骨の橈側",
    "insertion": "指背腱膜に加わり、それぞれ第2指の基節骨底尺側と第4、5指の基節骨底橈側に終わる",
    "innervation": "尺骨神経",
    "action": "第3指に全ての指を近づける（指の内転）",
    "bones": [
      "中手骨"
    ]
  },
  "背側骨間筋": {
    "name": "背側骨間筋",
    "origin": "4個あり、2頭をもって第1〜5中手骨の対向面より起こる、4個あり、2頭をもって第1〜5中足骨の対向面より起こる",
    "insertion": "第1、2背側骨間筋はそれぞれ第2、3指基節骨底の橈側に、第3、4背側骨間筋はそれぞれ第3、4指季節骨の尺側に終わる、第1背側骨間筋は第2指基節骨の内側、第2〜4背側骨間筋は第2〜4指基節骨の外側",
    "innervation": "精査中",
    "action": "第3指を中心に指を開く（指の外転）",
    "bones": [
      "中手骨",
      "中足骨"
    ]
  },
  "腸骨筋(腸腰筋)": {
    "name": "腸骨筋(腸腰筋)",
    "origin": "腸骨窩",
    "insertion": "小転子",
    "innervation": "大腿神経",
    "action": "股関節の屈曲、下肢を固定すると上半身は前に曲がる",
    "bones": [
      "腸骨"
    ]
  },
  "大腰筋(腸腰筋)": {
    "name": "大腰筋(腸腰筋)",
    "origin": "全腰椎の肋骨突起、第12胸椎〜第4腰椎の椎体と椎間円板",
    "insertion": "精査中",
    "innervation": "腰神経叢",
    "action": "精査中",
    "bones": [
      "肋骨",
      "胸椎",
      "腰椎"
    ]
  },
  "大殿筋": {
    "name": "大殿筋",
    "origin": "腸骨外面（後殿筋線より後ろ）、仙骨後面、仙結節靭帯",
    "insertion": "殿筋粗面、腸脛靭帯",
    "innervation": "下殿神経",
    "action": "股関節の伸展、腸脛靭帯を緊張させ膝関節を伸展させ直立姿勢を保つ、股関節の外転と外旋",
    "bones": [
      "腸骨",
      "仙骨"
    ]
  },
  "中殿筋": {
    "name": "中殿筋",
    "origin": "腸骨外面（前殿筋線と後殿筋線の間）",
    "insertion": "大転子",
    "innervation": "上殿神経",
    "action": "股関節の外転、前部の筋は内旋",
    "bones": [
      "腸骨"
    ]
  },
  "小殿筋": {
    "name": "小殿筋",
    "origin": "腸骨外面（前殿筋線と下殿筋線の間）",
    "insertion": "精査中",
    "innervation": "精査中",
    "action": "股関節の外転、内旋",
    "bones": [
      "腸骨"
    ]
  },
  "大腿筋膜張筋": {
    "name": "大腿筋膜張筋",
    "origin": "上前腸骨棘",
    "insertion": "腸脛靭帯",
    "innervation": "精査中",
    "action": "股関節の屈曲・外転・内旋、膝関節の伸展・外旋",
    "bones": [
      "腸骨"
    ]
  },
  "梨状筋": {
    "name": "梨状筋",
    "origin": "仙骨前面外側",
    "insertion": "大転子",
    "innervation": "仙骨神経叢",
    "action": "股関節の外旋、股関節が屈曲している時は股関節の外転",
    "bones": [
      "仙骨"
    ]
  },
  "内閉鎖筋": {
    "name": "内閉鎖筋",
    "origin": "閉鎖膜の内面",
    "insertion": "転子窩",
    "innervation": "精査中",
    "action": "精査中",
    "bones": []
  },
  "上双子筋": {
    "name": "上双子筋",
    "origin": "坐骨棘",
    "insertion": "精査中",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "坐骨"
    ]
  },
  "下双子筋": {
    "name": "下双子筋",
    "origin": "坐骨結節",
    "insertion": "精査中",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "坐骨"
    ]
  },
  "大腿方形筋": {
    "name": "大腿方形筋",
    "origin": "坐骨結節",
    "insertion": "転子間稜",
    "innervation": "精査中",
    "action": "股関節の外旋",
    "bones": [
      "坐骨"
    ]
  },
  "縫工筋": {
    "name": "縫工筋",
    "origin": "上前腸骨棘",
    "insertion": "脛骨粗面の内側（鶩足）",
    "innervation": "大腿神経",
    "action": "股関節の屈曲・外転・外旋、膝関節の屈曲・内旋",
    "bones": [
      "腸骨",
      "脛骨"
    ]
  },
  "大腿直筋\n(大腿四頭筋)": {
    "name": "大腿直筋\n(大腿四頭筋)",
    "origin": "下前腸骨棘",
    "insertion": "４つの筋は合して膝蓋骨につき、膝蓋靱帯を経て脛骨粗面に終わる",
    "innervation": "大腿神経",
    "action": "膝関節の伸展、股関節の屈曲",
    "bones": [
      "腸骨",
      "膝蓋骨",
      "脛骨"
    ]
  },
  "外側広筋\n(大腿四頭筋)": {
    "name": "外側広筋\n(大腿四頭筋)",
    "origin": "粗線外側唇",
    "insertion": "４つの筋は合して膝蓋骨につき、膝蓋靱帯を経て脛骨粗面に終わる",
    "innervation": "大腿神経",
    "action": "膝関節の伸展",
    "bones": [
      "膝蓋骨",
      "脛骨"
    ]
  },
  "中間広筋\n(大腿四頭筋)": {
    "name": "中間広筋\n(大腿四頭筋)",
    "origin": "大腿骨前面",
    "insertion": "４つの筋は合して膝蓋骨につき、膝蓋靱帯を経て脛骨粗面に終わる",
    "innervation": "大腿神経",
    "action": "膝関節の伸展",
    "bones": [
      "大腿骨",
      "膝蓋骨",
      "脛骨"
    ]
  },
  "内側広筋\n(大腿四頭筋)": {
    "name": "内側広筋\n(大腿四頭筋)",
    "origin": "粗線内側唇",
    "insertion": "４つの筋は合して膝蓋骨につき、膝蓋靱帯を経て脛骨粗面に終わる",
    "innervation": "大腿神経",
    "action": "膝関節の伸展",
    "bones": [
      "膝蓋骨",
      "脛骨"
    ]
  },
  "膝関節筋": {
    "name": "膝関節筋",
    "origin": "大腿骨下部前面",
    "insertion": "膝関節包",
    "innervation": "大腿神経",
    "action": "膝関節の関節包を上方に引く",
    "bones": [
      "大腿骨"
    ]
  },
  "恥骨筋": {
    "name": "恥骨筋",
    "origin": "恥骨櫛",
    "insertion": "恥骨筋線",
    "innervation": "大腿神経",
    "action": "股関節の内転・屈曲",
    "bones": [
      "恥骨"
    ]
  },
  "長内転筋": {
    "name": "長内転筋",
    "origin": "恥骨体",
    "insertion": "粗線内側唇",
    "innervation": "閉鎖神経",
    "action": "股関節の内転・屈曲",
    "bones": [
      "恥骨"
    ]
  },
  "短内転筋": {
    "name": "短内転筋",
    "origin": "恥骨下枝",
    "insertion": "粗線内側唇",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "恥骨"
    ]
  },
  "大内転筋": {
    "name": "大内転筋",
    "origin": "恥骨下枝、坐骨枝、坐骨結節",
    "insertion": "粗線内側唇、内転筋結節",
    "innervation": "精査中",
    "action": "股関節の内転、筋の上方は股関節の屈曲、下方は伸展",
    "bones": [
      "坐骨",
      "恥骨"
    ]
  },
  "薄筋": {
    "name": "薄筋",
    "origin": "恥骨下枝",
    "insertion": "脛骨粗面の内側（鶩足）",
    "innervation": "精査中",
    "action": "股関節の内転、膝関節の屈曲・内旋",
    "bones": [
      "恥骨",
      "脛骨"
    ]
  },
  "外閉鎖筋": {
    "name": "外閉鎖筋",
    "origin": "閉鎖膜の外面",
    "insertion": "転子窩",
    "innervation": "精査中",
    "action": "股関節の外旋、内転",
    "bones": []
  },
  "長頭(大腿二頭筋)": {
    "name": "長頭(大腿二頭筋)",
    "origin": "坐骨結節",
    "insertion": "腓骨頭",
    "innervation": "坐骨神経（脛骨神経）",
    "action": "股関節の伸展、膝関節の屈曲・外旋",
    "bones": [
      "坐骨",
      "腓骨"
    ]
  },
  "短頭(大腿二頭筋)": {
    "name": "短頭(大腿二頭筋)",
    "origin": "粗線外側唇",
    "insertion": "腓骨頭",
    "innervation": "坐骨神経（総腓骨神経）",
    "action": "膝関節の屈曲・外旋",
    "bones": [
      "腓骨"
    ]
  },
  "半腱様筋": {
    "name": "半腱様筋",
    "origin": "坐骨結節",
    "insertion": "脛骨粗面の内側（鶩足）",
    "innervation": "坐骨神経（脛骨神経）",
    "action": "股関節の伸展、膝関節の屈曲・内旋",
    "bones": [
      "坐骨",
      "脛骨"
    ]
  },
  "半膜様筋": {
    "name": "半膜様筋",
    "origin": "坐骨結節",
    "insertion": "脛骨内側顆の後部",
    "innervation": "坐骨神経（脛骨神経）",
    "action": "股関節の伸展、膝関節の屈曲・内旋",
    "bones": [
      "坐骨",
      "脛骨"
    ]
  },
  "前脛骨筋": {
    "name": "前脛骨筋",
    "origin": "脛骨外側面、下腿骨間膜",
    "insertion": "内側楔状骨、第1中足骨底",
    "innervation": "深腓骨神経",
    "action": "足の背屈・内反",
    "bones": [
      "脛骨",
      "中足骨"
    ]
  },
  "（長母趾伸筋）": {
    "name": "（長母趾伸筋）",
    "origin": "精査中",
    "insertion": "精査中",
    "innervation": "精査中",
    "action": "精査中",
    "bones": []
  },
  "長指伸筋": {
    "name": "長指伸筋",
    "origin": "腓骨内側面、脛骨外側顆、下腿骨間膜",
    "insertion": "第2〜5指の指背腱膜（趾背腱膜）に移行し、中節骨と末節骨に終わる",
    "innervation": "精査中",
    "action": "第2〜5指の伸展、足の背屈・外反",
    "bones": [
      "脛骨",
      "腓骨"
    ]
  },
  "第三腓骨筋": {
    "name": "第三腓骨筋",
    "origin": "腓骨内側面、下腿骨間膜",
    "insertion": "第5中足骨底（背面）",
    "innervation": "精査中",
    "action": "足の背屈・外反",
    "bones": [
      "腓骨",
      "中足骨"
    ]
  },
  "長腓骨筋": {
    "name": "長腓骨筋",
    "origin": "腓骨頭、腓骨上部外側面",
    "insertion": "内側楔状骨、第1中足骨底",
    "innervation": "浅腓骨神経",
    "action": "足の底屈・外反",
    "bones": [
      "腓骨",
      "中足骨"
    ]
  },
  "短腓骨筋": {
    "name": "短腓骨筋",
    "origin": "腓骨下部外側面",
    "insertion": "第5中足骨粗面",
    "innervation": "精査中",
    "action": "精査中",
    "bones": [
      "腓骨",
      "中足骨"
    ]
  },
  "腓腹筋内側頭\n(下腿三頭筋)": {
    "name": "腓腹筋内側頭\n(下腿三頭筋)",
    "origin": "内側上顆",
    "insertion": "両頭は合して踵骨腱をつくり踵骨隆起に終わる",
    "innervation": "脛骨神経",
    "action": "膝関節の屈曲、足関節の底屈",
    "bones": [
      "上腕骨"
    ]
  },
  "腓腹筋外側頭\n(下腿三頭筋)": {
    "name": "腓腹筋外側頭\n(下腿三頭筋)",
    "origin": "外側上顆",
    "insertion": "両頭は合して踵骨腱をつくり踵骨隆起に終わる",
    "innervation": "脛骨神経",
    "action": "膝関節の屈曲、足関節の底屈",
    "bones": [
      "上腕骨"
    ]
  },
  "ヒラメ筋\n(下腿三頭筋)": {
    "name": "ヒラメ筋\n(下腿三頭筋)",
    "origin": "腓骨頭、ヒラメ筋線",
    "insertion": "両頭は合して踵骨腱をつくり踵骨隆起に終わる",
    "innervation": "脛骨神経",
    "action": "足関節の底屈",
    "bones": [
      "腓骨"
    ]
  },
  "足底筋": {
    "name": "足底筋",
    "origin": "外側上顆",
    "insertion": "踵骨腱の内側縁に癒合",
    "innervation": "脛骨神経",
    "action": "下腿三頭筋の働きを助ける",
    "bones": [
      "肩甲骨",
      "上腕骨"
    ]
  },
  "膝窩筋": {
    "name": "膝窩筋",
    "origin": "外側上顆",
    "insertion": "脛骨上部後面（ヒラメ筋線の上）",
    "innervation": "脛骨神経",
    "action": "膝関節の屈曲・内旋",
    "bones": [
      "脛骨",
      "上腕骨"
    ]
  },
  "後脛骨筋": {
    "name": "後脛骨筋",
    "origin": "下腿骨間膜の後面",
    "insertion": "舟状骨、全楔状骨、立方骨、第2〜4中足骨底",
    "innervation": "脛骨神経",
    "action": "足関節の底屈・内反",
    "bones": [
      "中足骨"
    ]
  },
  "長指屈筋": {
    "name": "長指屈筋",
    "origin": "脛骨後面",
    "insertion": "第2〜5指の末節骨底",
    "innervation": "脛骨神経",
    "action": "母指の屈曲、足関節の底屈・内反",
    "bones": [
      "脛骨"
    ]
  },
  "短指伸筋": {
    "name": "短指伸筋",
    "origin": "踵骨上面",
    "insertion": "第2〜4指の長指伸筋腱（趾背腱膜）に合して、中節骨、末節骨へ",
    "innervation": "精査中",
    "action": "第2〜4指の伸展",
    "bones": []
  },
  "母指外転筋": {
    "name": "母指外転筋",
    "origin": "踵骨隆起",
    "insertion": "母指の基節骨底",
    "innervation": "内側足底神経",
    "action": "母指の外転・屈曲",
    "bones": []
  },
  "短指屈筋": {
    "name": "短指屈筋",
    "origin": "踵骨隆起",
    "insertion": "第2〜5指の中節骨底",
    "innervation": "内側足底神経",
    "action": "第2〜5指の中足指節関節、PIP関節を屈曲",
    "bones": []
  },
  "足底方形筋": {
    "name": "足底方形筋",
    "origin": "踵骨隆起",
    "insertion": "長指屈筋腱",
    "innervation": "外側足底神経",
    "action": "長指屈筋の斜め方向に向かう力を矯正して、指の屈曲を助ける",
    "bones": []
  },
  "底側骨間筋": {
    "name": "底側骨間筋",
    "origin": "3個あり、第3〜5中足骨の内側",
    "insertion": "第3〜5指の基節骨底（内側）",
    "innervation": "外側足底神経",
    "action": "足指の内転、第3〜5指の中足指節関節の屈曲",
    "bones": [
      "中足骨"
    ]
  },
  "前頭筋\n(後頭前頭筋)": {
    "name": "前頭筋\n(後頭前頭筋)",
    "origin": "眉と眉間の皮膚",
    "insertion": "帽状腱膜",
    "innervation": "顔面神経（側頭枝）",
    "action": "眉を上げて額の皮膚に横のシワを作る、帽状腱膜を皮膚とともに前方に引く",
    "bones": []
  },
  "後頭筋\n(後頭前頭筋)": {
    "name": "後頭筋\n(後頭前頭筋)",
    "origin": "後頭骨の外後頭隆起の上項線",
    "insertion": "帽状腱膜",
    "innervation": "顔面神経（後頭枝）",
    "action": "帽状腱膜を皮膚とともに後方に引く",
    "bones": [
      "後頭骨"
    ]
  },
  "眼輪筋": {
    "name": "眼輪筋",
    "origin": "内側眼瞼靭帯（眼瞼部）",
    "insertion": "外側眼瞼靱帯（眼瞼部）",
    "innervation": "顔面神経（側頭枝と頬骨枝）",
    "action": "眼裂を閉じる",
    "bones": []
  },
  "鼻筋": {
    "name": "鼻筋",
    "origin": "鼻の両側",
    "insertion": "鼻背（横部）、鼻翼の外縁と下縁（翼部）",
    "innervation": "顔面神経（頬骨枝）",
    "action": "横部は鼻孔を圧迫し狭くする。翼部は鼻翼を外下方に引き鼻孔を広げる",
    "bones": []
  },
  "口輪筋": {
    "name": "口輪筋",
    "origin": "上顎骨と下顎骨の正中面",
    "insertion": "口唇の粘膜",
    "innervation": "顔面神経（頬筋枝と下顎縁枝）",
    "action": "口を閉じる。強く収縮すると口を丸める",
    "bones": [
      "下顎骨"
    ]
  },
  "上唇挙筋": {
    "name": "上唇挙筋",
    "origin": "眼窩下縁の下方",
    "insertion": "上唇の皮膚",
    "innervation": "顔面神経（頬骨枝）",
    "action": "上唇、鼻翼を引き上げる。鼻唇構を作る。",
    "bones": []
  },
  "大頬骨筋": {
    "name": "大頬骨筋",
    "origin": "頬骨",
    "insertion": "口角",
    "innervation": "精査中",
    "action": "口角を外上方に引き上げる。",
    "bones": []
  },
  "小頬骨筋": {
    "name": "小頬骨筋",
    "origin": "頬骨",
    "insertion": "上唇",
    "innervation": "精査中",
    "action": "上唇、鼻翼を引き上げる。鼻唇構を作る",
    "bones": []
  },
  "笑筋": {
    "name": "笑筋",
    "origin": "頬の皮膚",
    "insertion": "口角",
    "innervation": "精査中",
    "action": "口角を外方に引く。頬に小さいくぼみ（えくぼ）を作る",
    "bones": []
  },
  "口角下制筋": {
    "name": "口角下制筋",
    "origin": "下顎体の下縁、広頚筋",
    "insertion": "口角",
    "innervation": "精査中",
    "action": "口角を引き下げる",
    "bones": []
  },
  "頬筋": {
    "name": "頬筋",
    "origin": "上顎骨と下顎骨の後部側面および翼突下顎縫線",
    "insertion": "口角で口輪筋の深層に加わる",
    "innervation": "精査中",
    "action": "頬壁を支え、これを歯列に押し付ける",
    "bones": [
      "下顎骨"
    ]
  },
  "咬筋": {
    "name": "咬筋",
    "origin": "頬骨弓",
    "insertion": "下顎枝の外面",
    "innervation": "下顎神経",
    "action": "下顎骨の挙上",
    "bones": []
  },
  "側頭筋": {
    "name": "側頭筋",
    "origin": "側頭窩",
    "insertion": "筋突起",
    "innervation": "精査中",
    "action": "下顎骨の挙上・後方移動",
    "bones": []
  },
  "外側翼突筋": {
    "name": "外側翼突筋",
    "origin": "蝶形骨翼状突起",
    "insertion": "下顎頚、関節円板",
    "innervation": "精査中",
    "action": "下顎骨の前方移動",
    "bones": []
  },
  "内側翼突筋": {
    "name": "内側翼突筋",
    "origin": "翼突窩",
    "insertion": "下顎枝の内面",
    "innervation": "精査中",
    "action": "下顎骨の挙上・左右移動",
    "bones": []
  },
  "広頚筋": {
    "name": "広頚筋",
    "origin": "下顎骨の下縁",
    "insertion": "胸部上部の皮下組織",
    "innervation": "顔面神経（頚枝）",
    "action": "頚部および鎖骨下方の皮膚を上に引き、筋膜を緊張させる",
    "bones": [
      "下顎骨"
    ]
  },
  "胸鎖乳突筋": {
    "name": "胸鎖乳突筋",
    "origin": "鎖骨頭：鎖骨内側1/3部",
    "insertion": "乳様突起、後頭骨上項線外側部",
    "innervation": "副神経",
    "action": "両側が同時に働くとオトガイをあげ後頭部を前下方に引く。",
    "bones": [
      "鎖骨",
      "後頭骨"
    ]
  },
  "顎二腹筋": {
    "name": "顎二腹筋",
    "origin": "前腹：下顎体中央近くの内面",
    "insertion": "舌骨の外側面",
    "innervation": "前腹：下顎神経",
    "action": "下顎骨を固定すれば舌骨を引き上げる。舌骨を固定すれば下顎骨を引き下げる（開口筋）",
    "bones": [
      "舌骨"
    ]
  },
  "顎舌骨筋": {
    "name": "顎舌骨筋",
    "origin": "下顎体の内面",
    "insertion": "舌骨",
    "innervation": "下顎神経（顎舌骨筋神経）",
    "action": "下顎骨を固定すれば舌骨を引き上げる。舌骨を固定すれば下顎骨を引き下げる（開口筋）",
    "bones": [
      "舌骨"
    ]
  },
  "茎突舌骨筋": {
    "name": "茎突舌骨筋",
    "origin": "茎状突起",
    "insertion": "舌骨小角",
    "innervation": "顔面神経（後耳介神経茎突舌骨筋枝）",
    "action": "舌骨を後上方に引く",
    "bones": [
      "舌骨"
    ]
  },
  "胸骨舌骨筋": {
    "name": "胸骨舌骨筋",
    "origin": "胸骨柄",
    "insertion": "舌骨体",
    "innervation": "頚神経ワナ（C1〜C4）",
    "action": "舌骨を引き下げる",
    "bones": [
      "胸骨",
      "舌骨"
    ]
  },
  "肩甲舌骨筋": {
    "name": "肩甲舌骨筋",
    "origin": "下腹は肩甲骨上縁から起こり上内方に向かい中間腱に移行する。上腹はこれに続き斜め上方に走り舌骨体の下縁外側部につく。全体として弓上で胸鎖乳突筋の下でこれと交叉する。中間腱は頚筋膜の気管前葉に付き、鎖骨に保持される",
    "insertion": "精査中",
    "innervation": "頚神経ワナ（C1〜C5）",
    "action": "舌骨を後下方に引く。中間腱が付着している気管前葉を介して頚筋膜を張り、頚動脈鞘を広げる（内頚静脈が広げられ、静脈還流が増える）",
    "bones": [
      "肩甲骨",
      "鎖骨",
      "舌骨"
    ]
  },
  "胸骨甲状筋": {
    "name": "胸骨甲状筋",
    "origin": "胸骨柄後面",
    "insertion": "甲状軟骨",
    "innervation": "頚神経ワナ（C1〜C4）",
    "action": "甲状軟骨を引き下げる",
    "bones": [
      "胸骨"
    ]
  },
  "甲状舌骨筋": {
    "name": "甲状舌骨筋",
    "origin": "甲状軟骨",
    "insertion": "舌骨体",
    "innervation": "第1頚神経前枝",
    "action": "甲状軟骨を固定すれば舌骨を下げる。舌骨を固定すれば甲状軟骨を上げる。",
    "bones": [
      "舌骨"
    ]
  },
  "前斜角筋": {
    "name": "前斜角筋",
    "origin": "第3〜6頚椎の横突起（前結節）",
    "insertion": "第1肋骨の前斜角筋結節",
    "innervation": "頚神経前枝 (C4〜C6)",
    "action": "第1肋骨の挙上",
    "bones": [
      "肋骨"
    ]
  },
  "中斜角筋": {
    "name": "中斜角筋",
    "origin": "第2〜7頚椎の横突起（後結節）",
    "insertion": "第1肋骨",
    "innervation": "頚神経前枝 (C3〜C8)",
    "action": "精査中",
    "bones": [
      "肋骨"
    ]
  },
  "後斜角筋": {
    "name": "後斜角筋",
    "origin": "第4〜6頚椎の横突起（後結節）",
    "insertion": "第2肋骨",
    "innervation": "頚神経前枝 (C6〜C8)",
    "action": "第2肋骨の挙上",
    "bones": [
      "肋骨"
    ]
  },
  "頚長筋": {
    "name": "頚長筋",
    "origin": "下位5頚椎と上位3胸椎間の椎体あるいは横突起",
    "insertion": "第1〜6頚椎の椎体あるいは横突起",
    "innervation": "頚神経前枝 (C2〜6)",
    "action": "片側が働けば同側に頚椎を傾け、回転させる。両側が働けば頚椎を屈曲させる。",
    "bones": [
      "胸椎"
    ]
  },
  "頭長筋": {
    "name": "頭長筋",
    "origin": "第2〜7頚椎の横突起",
    "insertion": "後頭骨底部の下面（大後頭孔の前）",
    "innervation": "頚神経前枝 (C1〜3)",
    "action": "片側が働けば同側に頭部を傾け、わずかに回転させる。両側が働けば頭部を固定する。",
    "bones": [
      "後頭骨"
    ]
  },
  "前頭直筋": {
    "name": "前頭直筋",
    "origin": "第1頚椎（環椎）の横突起",
    "insertion": "後頭骨の底部下面",
    "innervation": "頚神経前枝 (C1〜C2)",
    "action": "片側が働けば環椎後頭関節を外屈させる。両側が働けば環椎後頭関節を屈曲させる。",
    "bones": [
      "後頭骨"
    ]
  },
  "外側頭直筋": {
    "name": "外側頭直筋",
    "origin": "第1頚椎（環椎）の横突起",
    "insertion": "後頭骨下面",
    "innervation": "精査中",
    "action": "片側が働けば環椎後頭関節を外屈させる。両側が働けば環椎後頭関節を屈曲させる。",
    "bones": [
      "後頭骨"
    ]
  }
};

const EXACT_MAP: Record<string, string> = {
  'heart': '心臓',
  'brain': '脳',
  'liver': '肝臓',
  'stomach': '胃',
  'spleen': '脾臓',
  'pancreas': '膵臓',
  'urinary bladder': '膀胱',
  'trachea': '気管',
  'diaphragm': '横隔膜',
  'right lung': '右肺',
  'left lung': '左肺',
  'right kidney': '右腎臓',
  'left kidney': '左腎臓',
  'thyroid gland': '甲状腺',
  'thymus': '胸腺',
  'gallbladder': '胆嚢',
  'duodenum': '十二指腸',
  'ileum': '回腸',
  'jejunum': '空腸',
  'cecum': '盲腸',
  'appendix': '虫垂',
  'ascending colon': '上行結腸',
  'transverse colon': '横行結腸',
  'descending colon': '下行結腸',
  'sigmoid colon': 'S状結腸',
  'rectum': '直腸',
  'esophagus': '食道',
  'larynx': '喉頭',
  'pharynx': '咽頭',
  'prostate': '前立腺',
  'scrotum': '陰嚢',
  'penis': '陰茎',
  'testis': '精巣',
  'aorta': '大動脈',
  'inferior vena cava': '下大静脈',
  'superior vena cava': '上大静脈'
};

const TERM_REPLACEMENTS: [RegExp, string][] = [
  // Muscles
  [/supraspinatus/i, '棘上筋'],
  [/infraspinatus/i, '棘下筋'],
  [/subscapularis/i, '肩甲下筋'],
  [/teres minor/i, '小円筋'],
  [/teres major/i, '大円筋'],
  [/deltoid/i, '三角筋'],
  [/biceps brachii/i, '上腕二頭筋'],
  [/brachialis/i, '上腕筋'],
  [/triceps brachii/i, '上腕三頭筋'],
  [/coracobrachialis/i, '烏口腕筋'],
  [/latissimus dorsi/i, '広背筋'],
  [/trapezius/i, '僧帽筋'],
  [/pectoralis major/i, '大胸筋'],
  [/pectoralis minor/i, '小胸筋'],
  [/serratus anterior/i, '前鋸筋'],
  [/levator scapulae/i, '肩甲挙筋'],
  [/rhomboid major/i, '大菱形筋'],
  [/rhomboid minor/i, '小菱形筋'],
  [/brachioradialis/i, '腕橈骨筋'],
  [/pronator teres/i, '円回内筋'],
  [/supinator/i, '回外筋'],
  [/flexor carpi radialis/i, '橈側手根屈筋'],
  [/flexor carpi ulnaris/i, '尺側手根屈筋'],
  [/extensor carpi radialis longus/i, '長橈側手根伸筋'],
  [/extensor carpi radialis brevis/i, '短橈側手根伸筋'],
  [/extensor carpi ulnaris/i, '尺側手根伸筋'],
  [/extensor digitorum/i, '総指伸筋'],
  [/flexor digitorum superficialis/i, '浅指屈筋'],
  [/flexor digitorum profundus/i, '深指屈筋'],
  [/rectus abdominis/i, '腹直筋'],
  [/external oblique/i, '外腹斜筋'],
  [/internal oblique/i, '内腹斜筋'],
  [/transversus abdominis/i, '腹横筋'],
  [/gluteus maximus/i, '大殿筋'],
  [/gluteus medius/i, '中殿筋'],
  [/gluteus minimus/i, '小殿筋'],
  [/piriformis/i, '梨状筋'],
  [/quadriceps femoris/i, '大腿四頭筋'],
  [/rectus femoris/i, '大腿直筋'],
  [/vastus lateralis/i, '外側広筋'],
  [/vastus medialis/i, '内側広筋'],
  [/vastus intermedius/i, '中間広筋'],
  [/sartorius/i, '縫工筋'],
  [/gracilis/i, '薄筋'],
  [/biceps femoris/i, '大腿二頭筋'],
  [/semitendinosus/i, '半腱様筋'],
  [/semimembranosus/i, '半膜様筋'],
  [/tibialis anterior/i, '前脛骨筋'],
  [/tibialis posterior/i, '後脛骨筋'],
  [/gastrocnemius/i, '腓腹筋'],
  [/soleus/i, 'ヒラメ筋'],
  [/peroneus longus|fibularis longus/i, '長腓骨筋'],
  [/peroneus brevis|fibularis brevis/i, '短腓骨筋'],

  // Bones
  [/scapula/i, '肩甲骨'],
  [/humerus/i, '上腕骨'],
  [/clavicle/i, '鎖骨'],
  [/sternum/i, '胸骨'],
  [/manubrium/i, '胸骨柄'],
  [/xiphoid process/i, '剣状突起'],
  [/radius/i, '橈骨'],
  [/ulna/i, '尺骨'],
  [/femur/i, '大腿骨'],
  [/patella/i, '膝蓋骨'],
  [/tibia/i, '脛骨'],
  [/fibula/i, '腓骨'],
  [/hip bone|coxal bone/i, '寛骨'],
  [/ilium/i, '腸骨'],
  [/ischium/i, '坐骨'],
  [/pubis/i, '恥骨'],
  [/sacrum/i, '仙骨'],
  [/coccyx/i, '尾骨'],
  [/vertebra/i, '椎骨'],
  [/cervical/i, '頸椎'],
  [/thoracic/i, '胸椎'],
  [/lumbar/i, '腰椎'],
  [/rib/i, '肋骨'],
  [/costal cartilage/i, '肋軟骨'],
  [/skull|cranium/i, '頭蓋骨'],
  [/mandible/i, '下顎骨'],
  [/maxilla/i, '上顎骨'],
  [/hyoid/i, '舌骨'],
  [/talus/i, '距骨'],
  [/calcaneus/i, '踵骨']
];

export function toJa(rawName: string): string {
  if (!rawName) return '';
  const lower = rawName.toLowerCase().trim();
  if (EXACT_MAP[lower]) return EXACT_MAP[lower];

  let isRight = false;
  let isLeft = false;
  let name = rawName;

  if (name.startsWith('Right ') || name.includes(' of right ') || name.endsWith(' of right')) {
    isRight = true;
    name = name.replace(/^Right\s+/i, '').replace(/\s+of\s+right/i, '');
  } else if (name.startsWith('Left ') || name.includes(' of left ') || name.endsWith(' of left')) {
    isLeft = true;
    name = name.replace(/^Left\s+/i, '').replace(/\s+of\s+left/i, '');
  }

  let jaName = '';
  for (const [regex, replacement] of TERM_REPLACEMENTS) {
    if (regex.test(name)) {
      jaName = replacement;
      break;
    }
  }

  if (name.includes('deltoid')) {
    if (name.includes('Acromial')) jaName = '三角筋 肩峰部';
    else if (name.includes('Clavicular')) jaName = '三角筋 鎖骨部';
    else if (name.includes('Spinal')) jaName = '三角筋 肩甲棘部';
  }

  if (!jaName) {
    return rawName;
  }

  if (isRight) return jaName + '（右）';
  if (isLeft) return jaName + '（左）';
  return jaName;
}

export function getMuscleDetail(jaOrEnName: string): MuscleDetail | null {
  const ja = toJa(jaOrEnName).replace(/[（(][右左前後][）)]/g, '').trim();
  if (MUSCLE_DETAILS[ja]) return MUSCLE_DETAILS[ja];
  for (const key of Object.keys(MUSCLE_DETAILS)) {
    if (ja.includes(key) || key.includes(ja)) {
      return MUSCLE_DETAILS[key];
    }
  }
  return null;
}
