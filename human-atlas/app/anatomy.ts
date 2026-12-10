import { toJa, getMuscleDetail, type MuscleDetail } from './anatomy-ja';

export type SystemId = 'skeletal'|'muscular'|'arterial'|'venous'|'nervous'|'digestive'|'respiratory'|'urinary'|'reproductive'|'lymphatic'|'endocrine'|'integumentary'|'connective'|'sensory'|'cardiac';

export const SYSTEMS: {id:SystemId;name:string;color:string;description:string}[] = [
 {id:'skeletal',name:'骨格系',color:'#e2d9ba',description:'骨は身体の支持骨格を形成し、内臓を保護し、筋肉の付着部（起始・停止）となります。ミネラルを貯蔵し造血も行います。'},
 {id:'muscular',name:'筋系',color:'#a85b50',description:'骨格筋は骨の付着部を引っ張ることで関節運動を生み出します。姿勢を安定させ、体熱を産生します。'},
 {id:'cardiac',name:'心臓・循環器',color:'#b96760',description:'心臓は4つの部屋からなる筋肉のポンプです。血液の流れを一方向に制御し、肺循環と体循環を駆動します。'},
 {id:'sensory',name:'感覚器系',color:'#b0c8ce',description:'視覚、聴覚、平衡覚などの特殊感覚を受容する器官です。刺激を感知し、神経系へ伝えます。'},
 {id:'arterial',name:'動脈系',color:'#c05245',description:'心臓から送り出された酸素や栄養素を多く含む血液を全身の組織へ運びます。'},
 {id:'venous',name:'静脈系',color:'#527c9f',description:'組織から二酸化炭素や老廃物を回収し、心臓へと送り返します。'},
 {id:'nervous',name:'神経系',color:'#d8b565',description:'脳、脊髄、末梢神経が情報を処理・伝達し、知覚、運動、自律神経反射を制御します。'},
 {id:'respiratory',name:'呼吸器系',color:'#b98991',description:'気道を通じて肺胞へ空気を導き、血液との間で酸素と二酸化炭素のガス交換を行います。'},
 {id:'digestive',name:'消化器系',color:'#b8916b',description:'食物を消化・吸収し、栄養素や水分を取り入れて老廃物を排出します。'},
 {id:'urinary',name:'泌尿器系',color:'#b47961',description:'腎臓で血液をろ過し、水分・電解質バランスを保ち、老廃物を尿として排出します。'},
 {id:'lymphatic',name:'リンパ系',color:'#879f7c',description:'組織液を循環系に戻し、リンパ節で免疫応答を担います。'},
 {id:'endocrine',name:'内分泌系',color:'#c5a09a',description:'ホルモンを血中に分泌し、代謝や生体恒常性を調整します。'},
 {id:'reproductive',name:'生殖器系',color:'#bda098',description:'生殖細胞の産生や性ホルモンの分泌を行います。'},
 {id:'integumentary',name:'外皮系（皮膚）',color:'#ba9b7d',description:'体表を保護し、体温調節や触覚などの感覚受容を担います。'},
 {id:'connective',name:'結合組織',color:'#aec3bb',description:'軟骨、靭帯など構造を支持・連結し、関節を安定させます。'},
];

export interface Part {id:string;name:string;conceptId:string;system:SystemId;chunk:number;positions:number;normals:number;indices:number;vertexCount:number;indexCount:number;bounds:[number[],number[]]}
export interface Concept {id:string;name:string;elements:string[]}
export interface Atlas {version:string;sex?:'male';source?:string;scope?:string;parts:Part[];concepts:Concept[];chunks:{url:string;bytes:number;gzip?:string;gzipBytes?:number}[];triangles:number}
export type View = 'three-quarter'|'front'|'back'|'side';
export interface SceneState {inspectorOpen?:boolean;explode:number;visible:SystemId[];selected:string[];isolate:boolean;view:View;rotate:boolean;reset:number}
export const DEFAULT_VISIBLE:SystemId[] = ['cardiac','sensory','skeletal','muscular','arterial','venous','nervous','respiratory','digestive','urinary','lymphatic','endocrine','reproductive'];

export const EXPLANATIONS:Record<string,string> = {
 'heart':'胸部にある筋肉のポンプ。肺循環と全身の体循環を駆動します。',
 'liver':'横隔膜直下の右上腹部にある最大の臓器。代謝、解毒、胆汁生成を行います。',
 'brain':'中枢神経系の最高中枢。運動、知覚、記憶、自律神経の統合調節を担います。',
 'stomach':'食道と小腸の間にある消化管。胃酸と消化酵素で食物を混和・分解します。',
 'spleen':'左上腹部にあるリンパ性器官。老朽化した赤血球を破壊し、免疫応答を行います。',
 'pancreas':'十二指腸に消化酵素（膵液）を分泌し、インスリンなどのホルモンを血中に放出します。',
 'urinary bladder':'骨盤腔内に位置し、腎臓から送られた尿を一時的に貯留します。',
 'trachea':'喉頭から気管支へと空気を送る気道。軟骨輪により常に開通しています。',
 'diaphragm':'胸腔と腹腔を隔てるドーム状の呼吸筋。収縮時に胸腔容積を広げて吸気を促します。',
};

export function explanation(name:string,system:SystemId){
  return EXPLANATIONS[name.toLowerCase()] ?? SYSTEMS.find(s=>s.id===system)?.description ?? '';
}

export { toJa, getMuscleDetail, type MuscleDetail };
