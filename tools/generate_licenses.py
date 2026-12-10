"""アプリに同梱しているサードパーティ製ソフトウェアのライセンス一覧を作る。

出力: Kishi-Teishi/Kishi-Teishi/third_party_licenses.json(アプリの「オープンソースライセンス」画面で表示)
対象:
  - AtlasWeb の全身3Dビューア(ashemag/human-atlas, MIT)と、そのビルドに含まれうる実行時の依存パッケージ
  - three.js と OrbitControls(AtlasWeb/three.module.js, OrbitControls.js)
型定義やCLIなど、アプリに同梱されないものは除く。判別できないものは安全側で含める。
使い方: python3 tools/generate_licenses.py
"""
import json, os, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HA = ROOT / "human-atlas"
OUT = ROOT / "Kishi-Teishi/Kishi-Teishi/third_party_licenses.json"
EXCLUDE = {"@types/three", "shadcn"}          # 型定義・CLI(同梱されない)
EXTRA = ["scheduler"]                         # react-dom が内部で使う


def license_text(pkg_dir):
    for f in sorted(os.listdir(pkg_dir)):
        if re.match(r"(?i)^(license|licence|copying)", f):
            return (pkg_dir / f).read_text(encoding="utf-8", errors="replace").strip()
    return None


def entry(name, version, lic, text, url, note=""):
    return {"name": name, "version": version, "license": lic, "url": url, "note": note, "text": text}


items = []
# 全身3Dビューア本体
items.append(entry("Human Atlas (ashemag/human-atlas)", json.load(open(HA / "package.json"))["version"], "MIT",
                   (HA / "LICENSE").read_text(encoding="utf-8").strip(), "https://github.com/ashemag/human-atlas",
                   "全身3Dアトラス画面のビューアに使用(改変あり)"))
deps = json.load(open(HA / "package.json"))["dependencies"]
for name in sorted(set(deps) - EXCLUDE) + EXTRA:
    d = HA / "node_modules" / name
    if not (d / "package.json").exists():
        continue
    pj = json.load(open(d / "package.json"))
    text = license_text(d)
    if text is None:   # ライセンス文が同梱されていないパッケージは、package.json の著作者と標準文で補う
        author = pj.get("author")
        author = author.get("name") if isinstance(author, dict) else author
        text = f"{pj.get('license')} License\nCopyright (c) {author or name} contributors\n(ライセンス全文: https://opensource.org/license/{str(pj.get('license')).lower()})"
    repo = pj.get("repository")
    url = repo.get("url") if isinstance(repo, dict) else (repo or pj.get("homepage") or "")
    url = re.sub(r"^git\+|\.git$", "", str(url)).replace("git://", "https://")
    note = "3Dの描画に使用" if name == "three" else "全身3Dアトラス画面のビューアに含まれる"
    items.append(entry(name, pj.get("version"), pj.get("license"), text, url, note))

items.sort(key=lambda x: (x["name"] != "Human Atlas (ashemag/human-atlas)", x["name"].lower()))
OUT.write_text(json.dumps(items, ensure_ascii=False, indent=1), encoding="utf-8")
print(f"{len(items)} 件 → {OUT.relative_to(ROOT)}")
for i in items:
    print(f"  {i['name']} {i['version']} ({i['license']})")
