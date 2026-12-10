import {flushSync} from 'react-dom';
import {registerAtlasTools} from './agent-tools';
import {useEffect,useMemo,useRef,useState} from 'react';
import {Activity,ArrowUpRight,ChevronRight,Focus,Info,Layers3,Pause,RotateCcw,RotateCw,Search,X} from 'lucide-react';
import {Button} from '@/components/ui/button';
import {Badge} from '@/components/ui/badge';
import {Slider} from '@/components/ui/slider';
import {Switch} from '@/components/ui/switch';
import {Sheet,SheetContent,SheetTitle,SheetDescription} from '@/components/ui/sheet';
import {Combobox,ComboboxInput,ComboboxContent,ComboboxList,ComboboxItem,ComboboxEmpty} from '@/components/ui/combobox';
import AnatomyScene from './scene';
import {DEFAULT_VISIBLE,SYSTEMS,EXPLANATIONS,explanation,toJa,getMuscleDetail,type Atlas,type Concept,type Part,type SceneState,type SystemId,type View} from './anatomy';

const initial:SceneState={explode:0,visible:DEFAULT_VISIBLE,selected:[],isolate:false,view:'three-quarter',rotate:false,reset:0};

function getMuscleGroupParts(atlas: Atlas | null, p: Part): string[] {
  if (!atlas || p.system !== 'muscular') return [p.id];
  const clean = (name: string) =>
    name
      .replace(/^(Abdominal|Sternocostal|Clavicular|Acromial|Spinal|Ascending|Descending|Transverse)\s+part\s+of\s+/i, '')
      .replace(/^(Long|Short|Lateral|Medial)\s+head\s+of\s+/i, '')
      .trim()
      .toLowerCase();

  const grp = clean(p.name);
  if (!grp) return [p.id];

  const matched = atlas.parts.filter(x => x.system === 'muscular' && clean(x.name) === grp).map(x => x.id);
  return matched.length > 0 ? matched : [p.id];
}

export default function Home(){
 const detailTitle=useRef<HTMLHeadingElement>(null);
 const [atlas,setAtlas]=useState<Atlas|null>(null),[state,setState]=useState(initial),[progress,setProgress]=useState(0),[error,setError]=useState(''),[panel,setPanel]=useState<'layers'|'search'|null>(null),[details,setDetails]=useState(false),[about,setAbout]=useState(false),[query,setQuery]=useState(''),[chosen,setChosen]=useState<Concept|null>(null);

 useEffect(()=>{
  const abort=new AbortController();setProgress(0);setError('');setAtlas(null);setChosen(null);setDetails(false);setState({...initial,visible:DEFAULT_VISIBLE});
  fetch('/models/atlas.json',{signal:abort.signal}).then(r=>{if(!r.ok)throw new Error('解剖カタログの読み込みに失敗しました。');return r.json();}).then(data=>setAtlas(data as Atlas)).catch(e=>{if(e.name!=='AbortError')setError(e.message);});
  return()=>abort.abort();
 },[]);

 useEffect(()=>{
  const key=(e:KeyboardEvent)=>{if(e.key==='/'&&!(e.target instanceof HTMLInputElement)&&!(e.target instanceof HTMLTextAreaElement)){e.preventDefault();setPanel('search');setDetails(false);}};
  window.addEventListener('keydown',key);
  return()=>window.removeEventListener('keydown',key);
 },[]);

 const parts=useMemo(()=>new Map(atlas?.parts.map(p=>[p.id,p])),[atlas]);
 const counts=useMemo(()=>Object.fromEntries(SYSTEMS.map(s=>[s.id,atlas?.parts.filter(p=>p.system===s.id).length??0])),[atlas]);
 const activeSystems=SYSTEMS.filter(s=>counts[s.id]>0);
 const selectedParts=state.selected.map(id=>parts.get(id)).filter(p=>!!p),selected=selectedParts[0],system=SYSTEMS.find(s=>s.id===selected?.system);
 const visibleCount=atlas?.parts.filter(p=>state.isolate?state.selected.includes(p.id):state.visible.includes(p.system)||state.selected.includes(p.id)).length??0;

 const results=useMemo(()=>{
  if(!atlas)return[];
  const term=query.toLowerCase().trim();
  if(!term){
    const popular=['trapezius','deltoid','supraspinatus','infraspinatus','latissimus dorsi','biceps brachii','pectoralis major','scapula','humerus','femur','heart'];
    return popular.map(name=>atlas.concepts.find(c=>c.name.toLowerCase()===name||c.name.toLowerCase().includes(name))).filter((x):x is Concept=>!!x);
  }
  return atlas.concepts.filter(c=>{
    const ja=toJa(c.name).toLowerCase();
    const en=c.name.toLowerCase();
    return ja.includes(term)||en.includes(term)||c.id.toLowerCase().includes(term);
  }).sort((a,b)=>a.name.length-b.name.length).slice(0,80);
 },[atlas,query]);

 const choose=(c:Concept)=>{
  let elements = c.elements;
  if (atlas) {
    const firstPart = atlas.parts.find(p => elements.includes(p.id));
    if (firstPart && firstPart.system === 'muscular') {
      elements = getMuscleGroupParts(atlas, firstPart);
    }
  }
  setChosen(c);
  setState(s=>({...s,selected:elements,isolate:true,rotate:false,explode:0}));
  setDetails(true);
  setPanel(null);
 };
 useEffect(()=>{if(!atlas)return;return registerAtlasTools(atlas,c=>flushSync(()=>choose(c)));},[atlas]);

 const choosePart=(id:string)=>{
  const p=parts.get(id);if(!p)return;
  const elements = getMuscleGroupParts(atlas, p);
  setChosen({id:p.conceptId,name:p.name,elements});
  setState(s=>({...s,selected:elements,isolate:true,rotate:false,explode:0}));
  setDetails(true);
  setPanel(null);
 };

 const selectMuscleByName = (muscleName: string) => {
  if (!atlas) return;
  const term = muscleName.toLowerCase().trim();
  const part = atlas.parts.find(p => {
    const ja = toJa(p.name).toLowerCase();
    const en = p.name.toLowerCase();
    return ja.includes(term) || term.includes(ja) || en.includes(term);
  });
  if (part) {
    choosePart(part.id);
    return;
  }
  const concept = atlas.concepts.find(c => {
    const ja = toJa(c.name).toLowerCase();
    const en = c.name.toLowerCase();
    return ja.includes(term) || term.includes(ja) || en.includes(term);
  });
  if (concept) {
    choose(concept);
  }
 };

 useEffect(() => {
  (window as any).selectMuscleByName = selectMuscleByName;
  if (atlas) {
    const params = new URLSearchParams(window.location.search);
    const target = params.get('select');
    if (target) {
      setTimeout(() => selectMuscleByName(target), 300);
    }
  }
 }, [atlas]);

 const toggle=(id:SystemId)=>{
  setDetails(false);
  setState(s=>({...s,selected:[],isolate:false,visible:s.visible.includes(id)?s.visible.filter(x=>x!==id):[...s.visible,id]}));
 };

 const reset=()=>{
  setState(s=>({...initial,visible:DEFAULT_VISIBLE,reset:s.reset+1}));
  setChosen(null);setDetails(false);setPanel(null);
 };

 const openPanel=(next:'layers'|'search')=>{setDetails(false);setPanel(p=>p===next?null:next);};

 const muscleDetail = chosen ? getMuscleDetail(chosen.name) : null;
 const jaTitle = chosen ? toJa(chosen.name) : '';

 return <main className="studio">
  {atlas&&<AnatomyScene atlas={atlas} state={{...state,inspectorOpen:details&&selectedParts.length>0}} onSelect={choosePart} onProgress={n=>{setProgress(n);if(n===100)setError('');}} onError={setError}/>}
  <div className="vignette"/>
  <header className="identity">
   <div className="eyebrow"><span className="status-dot"/> 3D 人体解剖アトラス</div>
   <h1>3D解剖ビューア<Badge variant="outline" className="edition">3D</Badge></h1>
   <div className="identity-meta">{atlas?atlas.parts.length.toLocaleString():'2,513'} 解剖パーツ <span>·</span> Acu361</div>
  </header>
  <nav className="top-actions" aria-label="Explorer panels">
   <Button variant="ghost" className={panel==='search'?'active':''} onClick={()=>openPanel('search')} aria-label="部位・筋肉を検索">
    <Search size={18}/><span>部位・筋肉を検索</span><kbd>/</kbd>
   </Button>
   <Button variant="ghost" className="icon-button" aria-label="アトラスについて" onClick={()=>{setDetails(false);setPanel(null);setAbout(true);}}>
    <Info size={18}/>
   </Button>
  </nav>

  <section className={`layers-panel glass ${panel==='layers'?'mobile-open':''}`} aria-label="解剖系統">
   <div className="panel-heading"><span>解剖系統</span><Button variant="ghost" className="mobile-only icon-button" onClick={()=>setPanel(null)} aria-label="閉じる"><X size={18}/></Button><Badge variant="secondary" className="desktop-only small-number">{activeSystems.length}</Badge></div>
   <div className="layer-presets">
    <Button variant="ghost" aria-pressed={activeSystems.every(x=>state.visible.includes(x.id))} onClick={()=>setState(s=>({...s,selected:[],isolate:false,visible:activeSystems.map(x=>x.id)}))}>すべて</Button>
    <Button variant="ghost" aria-pressed={state.visible.length===1&&state.visible[0]==='skeletal'} onClick={()=>setState(s=>({...s,selected:[],isolate:false,visible:['skeletal']}))}>骨格</Button>
    <Button variant="ghost" aria-pressed={state.visible.length===1&&state.visible[0]==='muscular'} onClick={()=>setState(s=>({...s,selected:[],isolate:false,visible:['muscular']}))}>筋肉</Button>
    <Button variant="ghost" aria-pressed={state.visible.length===6&&['cardiac','respiratory','digestive','urinary','endocrine','reproductive'].every(id=>state.visible.includes(id as SystemId))} onClick={()=>setState(s=>({...s,selected:[],isolate:false,visible:['cardiac','respiratory','digestive','urinary','endocrine','reproductive']}))}>内臓</Button>
   </div>
   <div className="system-list">{activeSystems.map(s=><div className={`system-row ${state.visible.includes(s.id)?'enabled':''}`} key={s.id}><Button variant="ghost" className="system-name" title={`${s.name}のみ表示`} onClick={()=>setState(v=>({...v,visible:[s.id],isolate:false,selected:[]}))}><span className="system-dot" style={{background:s.color}}/>{s.name}<span className="system-count">{counts[s.id]}</span></Button><Switch checked={state.visible.includes(s.id)} onCheckedChange={()=>toggle(s.id)} aria-label={`${s.name}の表示切替`} /></div>)}</div>
   <div className="panel-foot"><span>{visibleCount.toLocaleString()} パーツ表示中</span><Button variant="ghost" onClick={()=>setState(s=>({...s,visible:[],selected:[],isolate:false}))}>すべて非表示</Button></div>
  </section>

  {panel==='search'&&<section className="search-panel glass" aria-label="部位・筋肉の検索">
   <div className="panel-heading"><span>部位・筋肉の検索</span><Button variant="ghost" className="icon-button" onClick={()=>setPanel(null)} aria-label="検索を閉じる"><X size={18}/></Button></div>
   <Combobox<Concept> items={results} value={null} onValueChange={value=>{if(value)choose(value);}} inputValue={query} onInputValueChange={setQuery} itemToStringLabel={c=>toJa(c.name)} filter={null} open onOpenChange={open=>{if(!open)setPanel(null);}}>
    <ComboboxInput autoFocus placeholder="僧帽筋、棘上筋、上腕骨、心臓…" aria-label="部位や筋肉名を検索" showTrigger={false}/>
    <ComboboxContent className="anatomy-search-results">
     <ComboboxEmpty>該当する部位が見つかりません。</ComboboxEmpty>
     <ComboboxList>{(c:Concept)=><ComboboxItem key={c.id} value={c}>
      <div style={{display:'flex',flexDirection:'column',flex:1}}>
       <span className="search-result-name" style={{fontWeight:600}}>{toJa(c.name)}</span>
       {toJa(c.name)!==c.name&&<span style={{fontSize:'10px',color:'#88929b'}}>{c.name}</span>}
      </div>
      <span className="small-number">{c.elements.length}パーツ</span>
     </ComboboxItem>}</ComboboxList>
    </ComboboxContent>
   </Combobox>
   <p className="search-note">{query?'検索結果（最大80件を表示）':'主要な筋肉や骨、臓器名を日本語または英語で検索できます。'}</p>
  </section>}

  <nav className="view-controls glass" aria-label="カメラ視点">
   {(['three-quarter','front','side','back'] as View[]).map((v,i)=><Button variant="ghost" key={v} className={state.view===v?'active':''} aria-pressed={state.view===v} disabled={state.explode>.8&&v!=='front'} onClick={()=>setState(s=>({...s,view:v,reset:s.reset+1,rotate:false}))} title={`${['斜め','正面','側面','背面'][i]}視点`} aria-label={`${v} view`}><span>{['¾','前','横','後'][i]}</span></Button>)}
   <i/>
   <Button variant="ghost" disabled={state.explode>=.4} aria-label={state.rotate?'回転停止':'自動回転'} title="自動回転" className={state.rotate?'active':''} onClick={()=>setState(s=>({...s,rotate:!s.rotate}))}>
    {state.rotate?<Pause size={17}/>:<RotateCw size={18}/>}
   </Button>
   <Button variant="ghost" aria-label="視点をリセット" title="リセット" onClick={reset}><RotateCcw size={17}/></Button>
  </nav>

  <div className="scene-caption"><span className="caption-line"/><span>{state.isolate?(jaTitle||chosen?.name||'選択中の部位'):state.explode>.95?'全パーツ分解一覧':state.explode>.05?'分解ビュー':'標準人体モデル'}</span><span className="caption-line"/></div>

  <div className="bottom-dock glass">
   <Button variant="ghost" className="mobile-only dock-layers" onClick={()=>openPanel('layers')} aria-label="系統パネルを開く"><Layers3 size={20}/><span>系統</span></Button>
   <div className="explode-control">
    <div className="explode-label"><label id="explode-label">人体モデルを分解</label><output>{Math.round(state.explode*100)}<span>%</span></output></div>
    <Slider aria-labelledby="explode-label" min={0} max={100} step={1} value={[state.explode*100]} onValueChange={v=>setState(s=>({...s,explode:(Array.isArray(v)?v[0]:v)/100,view:(Array.isArray(v)?v[0]:v)>80?'front':s.view,rotate:false}))}/>
    <div className="slider-endpoints"><span>通常</span><span>最大分解</span></div>
   </div>
   <Button variant="ghost" className="dock-reset" onClick={reset} aria-label="組み立て直してリセット"><RotateCcw size={18}/><span>リセット</span></Button>
  </div>

  <footer className="studio-footer"><span>{state.explode>.8?'ドラッグで移動':'ドラッグで回転'} <b>·</b> ピンチでズーム <b>·</b> タップで部位選択</span><Button variant="ghost" onClick={()=>{setDetails(false);setPanel(null);setAbout(true);}}>データ出典 <ArrowUpRight size={12}/></Button></footer>

  {progress<100&&!error&&<div className="loading glass" role="status"><Activity size={18}/><div><strong>解剖モデルを読込中</strong><span>{progress}% · {atlas?.parts.length.toLocaleString()??'2,513'} パーツを準備中</span><div className="loading-track"><i style={{width:`${progress}%`}}/></div></div></div>}
  {error&&<div className="loading glass error" role="alert"><p>{error}</p><Button variant="ghost" onClick={()=>location.reload()}>ビューアを再読込</Button></div>}

  <Sheet open={details&&selectedParts.length>0} modal={false} disablePointerDismissal onOpenChange={setDetails}>
   <SheetContent initialFocus={detailTitle} className={`detail-sheet glass ${state.isolate?'is-isolated':''}`} showCloseButton={true}>
    <div className="detail-header">
     <div className="detail-accent" style={{background:system?.color}}/>
     <div className="eyebrow">{system?.name??'解剖部位'}</div>
     <SheetTitle ref={detailTitle} tabIndex={-1} className="structure-title">{jaTitle||chosen?.name}</SheetTitle>
     {chosen?.name&&jaTitle!==chosen.name&&<div style={{fontSize:'12px',color:'#7c8793',marginTop:'-4px'}}>{chosen.name}</div>}
    </div>

    <div className="detail-scroll" key={`${chosen?.id}-${state.isolate}`}>
     {/* Muscle details if this part is a muscle */}
     {muscleDetail&&(
      <div style={{background:'#f6f8fb',border:'1px solid #dce3eb',borderRadius:'10px',padding:'12px 14px',display:'flex',flexDirection:'column',gap:'9px',fontSize:'13px',boxShadow:'0 2px 6px #1b2e4b08'}}>
       <div style={{display:'flex',alignItems:'center',justifyContent:'space-between',borderBottom:'1px solid #e2e8f0',paddingBottom:'6px'}}>
        <span style={{fontWeight:700,color:'#9a3412',fontSize:'12px'}}>【筋肉・起始停止データ】</span>
        <Badge variant="outline" style={{fontSize:'10px',background:'#ffedd5',color:'#9a3412',borderColor:'#fed7aa'}}>筋詳細</Badge>
       </div>
       <div>
        <div style={{fontSize:'11px',fontWeight:700,color:'#475569',marginBottom:'1px'}}>■ 起始（Origin）</div>
        <div style={{color:'#0f172a',fontWeight:500,lineHeight:1.4}}>{muscleDetail.origin}</div>
       </div>
       <div>
        <div style={{fontSize:'11px',fontWeight:700,color:'#475569',marginBottom:'1px'}}>■ 停止（Insertion）</div>
        <div style={{color:'#0f172a',fontWeight:500,lineHeight:1.4}}>{muscleDetail.insertion}</div>
       </div>
       <div>
        <div style={{fontSize:'11px',fontWeight:700,color:'#475569',marginBottom:'3px'}}>■ 起始停止になる骨（Related Bones）</div>
        <div style={{display:'flex',flexWrap:'wrap',gap:'4px'}}>
         {muscleDetail.bones.map(b=><span key={b} style={{background:'#e0e7ff',color:'#3730a3',padding:'2px 8px',borderRadius:'6px',fontSize:'11px',fontWeight:600}}>{b}</span>)}
        </div>
       </div>
       {muscleDetail.innervation&&(
        <div>
         <div style={{fontSize:'11px',fontWeight:700,color:'#475569',marginBottom:'1px'}}>■ 支配神経</div>
         <div style={{color:'#334155'}}>{muscleDetail.innervation}</div>
        </div>
       )}
       {muscleDetail.action&&(
        <div>
         <div style={{fontSize:'11px',fontWeight:700,color:'#475569',marginBottom:'1px'}}>■ 主な作用</div>
         <div style={{color:'#334155'}}>{muscleDetail.action}</div>
        </div>
       )}
      </div>
     )}

     <SheetDescription className="structure-description">{chosen&&selected?explanation(chosen.name,selected.system):''}</SheetDescription>
     {chosen&&!EXPLANATIONS[chosen.name.toLowerCase()]&&!muscleDetail&&<span className="context-note">系統概要 · Acu361解剖データより同定</span>}

     <div className="structure-meta">
      <span>パーツID<strong>{chosen?.id}</strong></span>
      <span>構成要素<strong>{state.selected.length.toLocaleString()} 点</strong></span>
     </div>

     {selectedParts.length>1&&<div className="member-list">
      <h3>構成パーツ一覧</h3>
      {selectedParts.slice(0,50).map(p=><Button variant="ghost" key={p.id} onClick={()=>choosePart(p.id)}>
       <span>{toJa(p.name)}</span><ChevronRight size={14}/>
      </Button>)}
      {selectedParts.length>50&&<p>他 {selectedParts.length-50} 点のパーツ</p>}
     </div>}

     <a className="source-link" href="https://github.com/Elwyn921/Acu361/tree/v1.0.1" target="_blank" rel="noreferrer">Acu361 配布元 <ArrowUpRight size={14}/></a>
    </div>

    <div className="detail-actions">
     <Button className={`primary-action ${state.isolate?'active':''}`} onClick={()=>setState(s=>({...s,isolate:!s.isolate,explode:0}))}>
      <Focus size={18}/>{state.isolate?'周囲の解剖を表示':'この部位のみ単独表示'}<ChevronRight size={16}/>
     </Button>
     <Button variant="ghost" className="secondary-action" onClick={()=>{setState(s=>({...s,selected:[],isolate:false}));setDetails(false);}}>選択を解除</Button>
    </div>
   </SheetContent>
  </Sheet>

  <Sheet open={about} onOpenChange={setAbout}>
   <SheetContent className="about-sheet glass">
    <div className="eyebrow">データ出典と概要</div>
    <SheetTitle className="structure-title">3D人体解剖アトラス</SheetTitle>
    <SheetDescription>Acu361 v1.0.1(Z-Anatomy由来)の成人男性解剖モデルを使った3Dビュアーです。</SheetDescription>
    <div className="about-copy">
     <p><strong>成人男性 · Acu361 v1.0.1</strong><br/>腎臓・蝸牛と前庭・肺葉・脳・男性外性器は収録していません。</p>
     <p>鍼灸・解剖学習向けに筋肉の起始・停止・付着する骨の情報を収録しています。部位を選択すると起始停止データが表示されます。</p>
     <h3>データ出典</h3>
     <p>Acu361 v1.0.1 - CC BY-SA 4.0 / Z-Anatomy - CC-BY-SA 4.0 / BodyParts3D - The Database Center for Life Science - CC-BY-SA 2.1 Japan / Cranial Nerves and Foramina - University of Dundee, CAHID - CC-BY 4.0。改変内容は設定画面の出典をご覧ください。</p>
     <a href="https://creativecommons.org/licenses/by-sa/4.0/" target="_blank" rel="noreferrer">利用規約・ライセンス <ArrowUpRight size={14}/></a>
     <a href="https://github.com/Z-Anatomy/Models-of-human-anatomy" target="_blank" rel="noreferrer">Z-Anatomy 配布元 <ArrowUpRight size={14}/></a>
    </div>
   </SheetContent>
  </Sheet>
 </main>;
}

