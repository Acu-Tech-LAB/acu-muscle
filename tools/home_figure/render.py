# ホーム画面の筋肉図(日替わり10枚)を書き出して、アセットカタログに入れる: python3 render.py [番号...]
import functools,http.server,json,os,shutil,subprocess,sys,tempfile,threading,urllib.parse
from PIL import Image, ImageChops, ImageFilter
HERE=os.path.dirname(os.path.abspath(__file__)); APP=os.path.join(HERE,'../../Kishi-Teishi/Kishi-Teishi')
CHROME='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'

# 層を外すときに隠す部品(名前の正規表現)
BACK2='trapezius|latissimus|deltoid|gluteus maximus|thoracolumbar'
BACK3=BACK2+'|rhomboid|splenius|serratus posterior|infraspinatus|teres|triceps|gluteus medius|oblique|levator scapulae'
FRONT2='pectoralis major|deltoid|external abdominal oblique|external oblique|sternocleidomastoid|platysma|rectus abdominis'
# (yaw: 0=正面・180=背面, cy: 中央の高さ, span: 収める高さ, hide)
ART=[
  (180,.70,.62,''),       # 1 背面・表層
  (0,.69,.60,''),         # 2 正面・表層
  (180,.70,.56,BACK2),    # 3 背面・第2層
  (140,.71,.56,''),       # 4 斜め後ろ
  (0,.69,.54,FRONT2),     # 5 正面・第2層
  (180,.30,.56,''),       # 6 下肢の後ろ
  (40,.70,.56,''),        # 7 斜め前
  (180,.71,.50,BACK3),    # 8 背面・深層
  (215,.77,.38,''),       # 9 肩まわりの寄り
  (0,.31,.56,''),         # 10 下肢の前
]

R=tempfile.mkdtemp()
os.symlink(os.path.abspath(APP+'/AtlasWeb/models'),R+'/models')
for f in ['AtlasWeb/attachment_lines.json','AtlasWeb/muscle_mesh_index.json','AtlasWeb/three.module.js','structure_names_ja.json']: shutil.copy(os.path.join(APP,f),R)
shutil.copy(HERE+'/render.html',R)
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=R)); threading.Thread(target=srv.serve_forever,daemon=True).start()

def shot(name,query):
    out=f'{R}/{name}.png'
    subprocess.run([CHROME,'--headless=new','--use-angle=metal','--hide-scrollbars','--force-device-scale-factor=1.5','--default-background-color=00000000',
        f'--user-data-dir={R}/chrome','--window-size=894,1360','--virtual-time-budget=60000',f'--screenshot={out}',
        f'http://127.0.0.1:{srv.server_address[1]}/render.html?{query}'],check=True,capture_output=True,timeout=180)
    return Image.open(out)

def ramp(size,n,vertical):
    """端の n 画素で透明になる傾き"""
    line=Image.new('L',(size[1] if vertical else size[0],1),255)
    for i in range(n): line.putpixel((i,0),int(255*i/n))
    if not vertical:
        for i in range(n): line.putpixel((size[0]-1-i,0),int(255*i/n))
        return line.resize(size)
    return line.resize((size[1],size[0])).transpose(Image.Transpose.TRANSPOSE)

for k in [int(a) for a in sys.argv[1:]] or range(1,len(ART)+1):
    yaw,cy,span,hide=ART[k-1]
    q={'yaw':yaw,'cy':cy,'span':span,'hide':hide}
    col=shot(f'c{k}',urllib.parse.urlencode(q)).convert('RGBA')
    ids=shot(f'i{k}',urllib.parse.urlencode({**q,'id':1})).convert('RGB')
    # 部品の色が変わる所に境界線を引く
    edge=None
    for dx,dy in [(3,0),(0,3)]:
        d=ImageChops.difference(ids,ImageChops.offset(ids,dx,dy)).convert('L').point(lambda v:255 if v>6 else 0)
        edge=d if edge is None else ImageChops.lighter(edge,d)
    edge=edge.filter(ImageFilter.GaussianBlur(1)).point(lambda v:int(v*.72))
    a=col.getchannel('A')
    out=Image.composite(Image.new('RGBA',col.size,(52,18,14,255)),col,edge)
    # 切れる端はぼかす(下端はアプリ側でぼかす)
    a=ImageChops.multiply(a,ramp(a.size,110,True)); a=ImageChops.multiply(a,ramp(a.size,70,False))
    out.putalpha(a)
    name=f'HomeArt{k:02d}'; d=f'{APP}/Assets.xcassets/{name}.imageset'; os.makedirs(d,exist_ok=True)
    out.save(f'{R}/{name}.png'); out.save(f'{HERE}/preview_{name}.png')
    subprocess.run(['sips','-s','format','heic','-s','formatOptions','80',f'{R}/{name}.png','--out',f'{d}/{name}.heic'],check=True,capture_output=True)
    json.dump({"images":[{"filename":f"{name}.heic","idiom":"universal"}],"info":{"author":"xcode","version":1}},open(f'{d}/Contents.json','w'),indent=2)
    print(name,out.size,os.path.getsize(f'{d}/{name}.heic'))
srv.shutdown(); shutil.rmtree(R,ignore_errors=True)
