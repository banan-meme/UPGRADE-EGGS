import { island } from './island.mjs'
import {readFileSync,writeFileSync} from 'node:fs'
import {Matrix4,Euler} from 'three'
let seq=0
const tag=(t,n,v)=>`<${t} name="${n}">${v}</${t}>`,item=(c,n,p='',children='')=>`<Item class="${c}" referent="RBX${++seq}"><Properties>${tag('string','Name',n)}${p}</Properties>${children}</Item>\n`,vec=(n,x,y,z)=>tag('Vector3',n,`<X>${x}</X><Y>${y}</Y><Z>${z}</Z>`),tok=(n,v)=>tag('token',n,v),bool=(n,v)=>tag('bool',n,v),color=(n,r,g,b)=>tag('Color3',n,`<R>${r}</R><G>${g}</G><B>${b}</B>`),script=(c,n,f)=>item(c,n,tag('ProtectedString','Source','<![CDATA['+readFileSync('roblox/'+f,'utf8')+']]>'))
function frame(x,y,z,ry,rz,rx){let m=new Matrix4().makeRotationFromEuler(new Euler(rx,ry,rz,'YXZ')).elements;return tag('CoordinateFrame','CFrame',`<X>${x}</X><Y>${y}</Y><Z>${z}</Z>`+Array.from({length:9},(_,i)=>{let a=Math.floor(i/3),b=i%3;return `<R${a}${b}>${m[b*4+a]}</R${a}${b}>`}).join(''))}
const root={};island(({type,name,color:c,x,y,z,w,h,d,ry,rz,rx,group})=>{
let node=root;for(let k of group.split('/'))node=node[k]??={};let children='',extra='',collide=!['spot','label','spawn','anchor'].includes(type)&&!['Petal','Stem','Grass','Pollen','Cloud','Sea','Bush','Goods'].includes(name)
if(type==='spot'){let t=(y-15.5)/10,rad=8*Math.sqrt(1-t*t)-.11;x=Math.sin(ry)*rad;z=Math.cos(ry)*rad;rx=-Math.atan(.8*t/Math.sqrt(1-t*t))}
if(type==='disk'){rz=Math.PI/2;[w,h]=[h,w]}
if(['egg','spot','ball'].includes(type)&&!(w===h&&h===d)){children=item('SpecialMesh','Round',tok('MeshType',3)+vec('Scale',1,1,1))}
if(type==='label'){
children=item('SurfaceGui','Caption',tok('Face',5)+tag('Vector2','CanvasSize',`<X>${w*55}</X><Y>${h*55}</Y>`)+tag('float','LightInfluence',0),item('TextLabel','Text',tag('string','Text',name)+tag('UDim2','Size','<XS>1</XS><XO>0</XO><YS>1</YS><YO>0</YO>')+bool('TextScaled',true)+tag('float','BackgroundTransparency',1)+color('TextColor3',1,1,1)+tok('Font',11)));extra=tag('float','Transparency',1);ry+=Math.PI}
if(type==='spawn')extra=bool('Neutral',true)+tag('int','Duration',0)+tag('float','Transparency',1)
if(type==='anchor')extra=tag('float','Transparency',1)
node.parts=(node.parts||'')+item(type==='spawn'?'SpawnLocation':'Part',name,bool('Anchored',true)+bool('CanCollide',collide)+tok('Material',272)+tok('TopSurface',0)+tok('BottomSurface',0)+tok('shape',(type==='disk'||type==='cylinder')?2:type==='ball'&&!children?0:1)+tag('Color3uint8','Color3uint8',4278190080+parseInt(c.slice(1),16))+vec('size',w,h,d)+frame(x,y,z,ry,rz,rx)+extra,children)
})
function tree(o){return (o.parts||'')+Object.entries(o).filter(([k])=>k!=='parts').map(([k,v])=>item(v.parts?'Model':'Folder',k,'',tree(v))).join('')}
const service=(n,children='',props='')=>item(n,n,props,children)
const cam=item('Camera','Camera',frame(0,25,82,0,0,-.17)+frame(0,11,0,0,0,0).replace('CFrame','Focus')+tag('float','FieldOfView',46))
const current=tag('Ref','CurrentCamera','RBX'+seq)
const xml=`<roblox version="4" xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><External>null</External><External>nil</External>`+
service('Workspace',cam+tree(root),current)+service('Lighting','',tag('float','Brightness',2.4)+bool('GlobalShadows',true)+color('OutdoorAmbient',.59,.61,.7)+color('Ambient',.5,.51,.6)+tag('string','TimeOfDay','14:00:00'))+service('Players')+service('ReplicatedStorage',item('Folder','Shared','',script('ModuleScript','IslandConfig','IslandConfig.luau'))+item('Folder','Remotes','',item('RemoteEvent','FarmUpdated')+item('RemoteEvent','FarmToast')+item('RemoteFunction','RequestExpansion')))+service('ServerScriptService',script('Script','Bootstrap','Bootstrap.server.luau')+item('Folder','Services','',script('ModuleScript','FarmAllocator','FarmAllocator.luau')+script('ModuleScript','ProtectionService','ProtectionService.luau')+script('ModuleScript','ExpansionService','ExpansionService.luau')+script('ModuleScript','CannonService','CannonService.luau')+script('ModuleScript','FarmService','FarmService.luau')))+service('StarterPlayer',service('StarterPlayerScripts',script('LocalScript','Camera','Camera.client.luau')+script('LocalScript','FarmClient','FarmClient.client.luau'))+service('StarterCharacterScripts'))+service('StarterGui',item('ScreenGui','IslandHUD',bool('ResetOnSpawn',false),item('Folder','Components')))+service('ServerStorage',item('Folder','Assets'))+'</roblox>'
writeFileSync('public/UpgradeEggs.rbxlx',xml)
console.log('Exported',seq,'instances')
