export function island(add){
let seed=127;const r=()=> (seed=seed*16807%2147483647)/2147483647, pick=a=>a[Math.floor(r()*a.length)]
let group='Island';const obj=(type,name,color,x,y,z,w,h,d,ry=0,rz=0,rx=0)=>add({group,type,name,color,x,y,z,w,h,d,ry,rz,rx})
const box=(...a)=>obj('box',...a),ball=(n,c,x,y,z,w,h=w,d=w)=>obj('ball',n,c,x,y,z,w,h,d),disk=(n,c,x,y,z,w,h)=>obj('disk',n,c,x,y,z,w,h,w)
// Cylinder whose length runs along the local X axis (Roblox cylinder axis);
// `len` is the axis length, `diam` the cross-section. ry rotates it in plan.
const cyl=(n,c,x,y,z,len,diam,ry=0)=>obj('cylinder',n,c,x,y,z,len,diam,diam,ry,0,0)
// One identity colour per farm slot; keep in sync with IslandConfig.FarmColors.
const FARM_COLORS=['#ff4757','#ff9f43','#fbc531','#2ed573','#1e90ff','#7d5fff','#ff6b9d','#00d2d3']
const grass='#89dc39',wood='#995026',oak='#da843a',cream='#fff4d3',stone='#f6ca86',white='#fffbee',gold='#ffae0b',leaf=['#51bd26','#8bda21','#37b72d','#64cf1e']
box('Sea','#22c6ef',0,-10,0,1500,2,1500)
for(let [w,d,y,h,c] of [[182,288,-7,10,'#ae703d'],[186,292,-2,3,'#77ba23'],[188,294,-.5,1,grass]])box('Mainland',c,0,y,0,w,h,d)
group='Roads';box('Avenue',cream,0,.04,0,21,.14,286);box('Path',stone,0,.13,0,18,.12,286)
for(let z=-139;z<142;z+=5){for(let s of [-1,1])box('Curb',cream,s*10,.25,z,1.6,.5,4.88);for(let i=0;i<4;i++)box('Paving',pick(['#ffe1a0','#ffda97','#ffdf9f','#ffdf9c']),-6.9+i*4.6,.2,z,4.55,.09,4.94)}
for(let z of [-108,-59,45,94])box('Lane',stone,0,.28,z,55,.15,10)
group='Plaza';for(let [w,y,c] of [[58,.35,cream],[55,.43,stone],[52,.5,'#ffdf9e'],[33,.54,cream],[31,.59,'#f6c57c']])disk('Plaza',c,0,y,0,w,.12)
for(let j=0;j<32;j++){let a=j*Math.PI/16;box('Pavers',j%2?cream:'#ffe7b5',Math.sin(a)*22,.6,Math.cos(a)*22,4.2,.16,6,a)}
for(let [w,y,h,c] of [[23,1,1.1,'#dca053'],[23,1.6,.6,cream],[20,2.2,.8,'#ffb214'],[19,3,1.1,white],[17,4,1,'#e59719'],[18,4.7,.7,'#ffda28'],[16,5.1,.25,'#fff66c']])disk('Pedestal',c,0,y,0,w,h)
obj('egg','GoldenEgg','#ffcc09',0,15.5,0,16,20,16)
for(let i=0;i<20;i++){let a=i*2.4,t=(i%5-2)*.29,rad=Math.sqrt(1-t*t)*8*(1-.17*t),size=1.5+r()*1.35;obj('spot','GoldSpot','#ff9600',Math.sin(a)*(rad-.13),15.5+t*10,Math.cos(a)*(rad-.13),size,size,.48,a,0,-Math.atan(.8*(t/Math.sqrt(1-t*t)+.17)))}
group='SpawnArea';disk('SpawnPad',cream,0,.42,35,14,.34);disk('Inset','#ffd15a',0,.63,35,12,.16);obj('spawn','SpawnLocation',white,0,.78,35,9,.2,9)
for(let i=0;i<5;i++){let a=i*Math.PI*.4;box('Star',white,Math.sin(a)*1.34,.74,35-Math.cos(a)*1.34,2.8,.08,3.7,-a);box('Point',white,Math.sin(a)*3,.745,35-Math.cos(a)*3,1.9,.08,1.9,-a+Math.PI/4)}
function tree(x,z,s=1){let c=pick(leaf);box('Trunk',wood,x,5*s,z,2.7*s,10*s,2.7*s,.4);for(let k of [-1,1])box('Branch',wood,x+k*1.8*s,8*s,z,1.5*s,6*s,1.5*s,0,-k*.72);for(let [dx,y,dz,w] of [[0,13,0,14],[-4,11,1,9],[4,12,1,10],[0,17,-1,10]])ball('Crown',c,x+dx*s,y*s,z+dz*s,w*s)}
function bush(x,z,s){for(let i=-1;i<=1;i++)ball('Bush',pick(leaf),x+i*s*.55,s*.32,z+r(),s*(i?1:1.4))}
function flowers(x,z){for(let j=0;j<6;j++){let X=x+r()*5,Z=z+r()*4,c=pick(['#ff5773','#fff9e7','#ffbc0a','#ffffff']);box('Stem','#379121',X,.5,Z,.16,1,.16);for(let i=0;i<5;i++)ball('Petal',c,X+.4*Math.cos(i*1.257),1.05+.36*Math.sin(i*1.257),Z,.58);ball('Pollen','#ffae00',X,1.06,Z+.23,.48)}}
for(let s of [-1,1]){
for(let [j,z] of [45,94,-59,-108].entries()){
let id=j*2+(s===1?2:1),x=s*46;group='Farms/Farm0'+id;box('Plot','#6ec535',x,.08,z,48,.16,40);box('BuildArea','#aae754',x,.17,z,44,.1,36)
function fence(X,Z,turn=false){for(let y of [1.35,3.05])box('Rail','#e89242',X,y,Z,turn?.65:8,1,turn?8:.65)}
function post(X,Z){box('Post',oak,X,2,Z,1.35,4,1.35);box('Cap','#ffbe62',X,4,Z,1.55,.45,1.55)}
for(let k of [-1,1]){for(let i=-3;i<=3;i++){post(x+i*8,z+k*20);if(i<3)fence(x+i*8+4,z+k*20)}for(let i=-2;i<=2;i++){if(i!==0)fence(x+24*k,z+8*i,true);if(i<2)post(x+24*k,z+8*i+4)}}
box('Signpost',wood,s*22,3,z-6,1,6,1);box('Board',wood,s*22,6,z-6,6,5,1,-s*.55);obj('label',String(id),white,s*21.6,6,z-5.38,4,3.6,.1,-s*.55)
// Personal farm dressing. Everything below is deterministic (no r() calls) so
// the seeded nature scatter that follows keeps its original layout.
const farmColor=FARM_COLORS[id-1]
group=`Farms/Farm0${id}/Owner`
box('OwnerStripe1',farmColor,x,.3,z-18,44,.16,.8);box('OwnerStripe2',farmColor,x,.3,z+18,44,.16,.8)
box('OwnerStripe3',farmColor,x-22,.3,z,.8,.16,36);box('OwnerStripe4',farmColor,x+22,.3,z,.8,.16,36)
for(let bx of [-22,22])for(let bz of [-18,18]){box('BeaconPost',wood,x+bx,2.2,z+bz,1,4.4,1);ball('BeaconLight',farmColor,x+bx,5,z+bz,1.6)}
obj('anchor','OwnerSignAnchor',white,s*21.6,8.6,z-6,1,1,1)
group=`Farms/Farm0${id}`;obj('spawn','FarmSpawn',white,x-s*20,.3,z,8,.2,8)
// Six functional zones on a 3 x 2 grid inside BuildArea (44 x 36):
// back row Animal | Egg | Storage, front row Defense | Cannon | Upgrade.
const zonePad=(zoneId,color,lx,lz,modelName=zoneId+'Zone')=>{group=`Farms/Farm0${id}/Zones/${modelName}`;box(zoneId+'Pad',color,x+lx,.26,z+lz,13.5,.14,15.5);return[x+lx,z+lz]}
let[ax,az]=zonePad('Animal','#5fb53a',-14.5,-9.5)
box('Trough',wood,ax-3,.75,az+4,5,.9,1.6);box('TroughHay','#ffd94d',ax-3,1.3,az+4,4.4,.3,1.2)
cyl('HayBale','#ffd94d',ax+3.8,1.6,az-3.5,3,2.2,Math.PI/2)
box('PenRail','#e89242',ax,1.25,az-7.4,13.5,.9,.55);box('PenRail','#e89242',ax-6.6,1.25,az,.55,.9,15);box('PenRail','#e89242',ax+6.6,1.25,az,.55,.9,15)
ball('SheepBody','#fff6e8',ax-3,1.35,az-1,3,2,2.2);ball('SheepHead','#5b4a3f',ax-3,1.6,az+1.35,1.25)
ball('SheepBody','#f3e5cf',ax+3,1.35,az+2.6,3,2,2.2);ball('SheepHead','#5b4a3f',ax+3,1.6,az+4.85,1.25)
let[ex,ez]=zonePad('Egg','#ffe29a',0,-9.5)
for(let n=0;n<3;n++){let nx=ex-4+n*4;disk('Nest','#e8b64c',nx,.48,ez-1,3.4,.7);ball('NestEgg'+(n+1),n===1?'#ffd9ec':white,nx,1.25,ez-1,1.15,1.45,1.15)}
box('EggCrate','#c98a4b',ex,.8,ez+5,5,1,2.4)
let[stx,stz]=zonePad('Storage','#d9a066',14.5,-9.5)
box('Crate','#b57a3e',stx-3.5,1.35,stz-3,2.4,2,2.4,.3);box('Crate','#caa05a',stx-3.2,3.3,stz-3,2,1.8,2,-.2)
box('Crate','#b57a3e',stx+3.4,1.35,stz+3.5,2.4,2,2.4,-.15);box('Crate','#8a5a33',stx+1,1.15,stz-4.5,3,1.6,2,.45)
box('ShelfPost',wood,stx+3.2,1.4,stz-5.2,.8,2.8,.8);box('ShelfPost',wood,stx+5.6,1.4,stz-5.2,.8,2.8,.8)
box('Shelf',wood,stx+4.4,2.2,stz-5.2,3.4,.5,1.6);ball('ShelfBall','#ff6858',stx+4.4,3.1,stz-5.2,1.2)
let[dx,dz]=zonePad('Defense','#9db4c8',-14.5,9.5)
for(let p=0;p<3;p++){let px=dx-4.4+p*4.4;box('DefensePost','#7d8ea3',px,2,dz-3,1.3,4,1.3);ball('DefenseLamp','#ffd94d',px,4.45,dz-3,1.5)}
for(let p=0;p<3;p++)box('ShieldPanel'+(p+1),'#9fd8ff',dx-4.4+p*4.4,2.1,dz+7.2,4.1,3.6,.45)
box('DefenseCrate',wood,dx+4.2,1,dz+4,2.2,2,2.2,.4)
let[cx,cz]=zonePad('Cannon','#8a8f98',0,9.5,'PersonalCannonZone')
box('CannonBase','#6f7680',cx,.95,cz,6.5,1.25,5);box('CannonMount','#59616c',cx,1.95,cz,3.2,1.1,3.2)
cyl('CannonBarrel','#3c424c',cx-s*.6,2.75,cz,7,1.7)
ball('CannonBreech','#22262e',cx+s*3.2,2.75,cz,2)
cyl('CannonWheel','#6b4a2f',cx-s*1.2,1.7,cz-2.7,.8,2.6,Math.PI/2);cyl('CannonWheel','#6b4a2f',cx-s*1.2,1.7,cz+2.7,.8,2.6,Math.PI/2)
ball('Cannonball','#22262e',cx+s*3.4,.85,cz-3.4,1.3);ball('Cannonball','#22262e',cx+s*3.4,.85,cz-1.6,1.3);ball('Cannonball','#22262e',cx+s*3.4,2,cz-2.5,1.3)
obj('anchor','MuzzleAnchor',white,cx-s*4.4,2.75,cz,1,1,1,s*Math.PI/2)
let[ux,uz]=zonePad('Upgrade','#ffb84d',14.5,9.5)
box('WorkbenchTop',wood,ux-2,1.7,uz-3,6,.7,3);box('WorkbenchLeg',wood,ux-4.4,.85,uz-3,.8,1.7,2.6);box('WorkbenchLeg',wood,ux+.4,.85,uz-3,.8,1.7,2.6)
box('Anvil','#59616c',ux-2,2.45,uz-3,2,.8,1.2)
for(let step=0;step<3;step++){let sh=step+1;box('UpgradeStep','#e89242',ux-4+step*1.6,.33+sh/2,uz+4.5,1.4,sh,3)}
box('UpgradeFlagPost',wood,ux+5.4,2.2,uz+4,.7,4.4,.7);box('UpgradeFlag','#ff8a3d',ux+5.4,4.6,uz+4,2.2,1.4,.3)
// Expansion annexes on the outer side only: three 6-stud strips beyond the
// plot fence (outer edge 24 -> 30 -> 36 -> 42). The middle outer fence
// segment above is replaced by ExpansionBarrier1, removed on tier 1.
group=`Farms/Farm0${id}/Expansion`
for(let t=1;t<=3;t++){box('ExpansionPad'+t,'#a8b07a',x+s*(27+(t-1)*6),.12,z,6,.14,40)
box('ExpansionPost',oak,x+s*(24+t*6),1.4,z-19,.9,2.8,.9);box('ExpansionPost',oak,x+s*(24+t*6),1.4,z+19,.9,2.8,.9)}
box('ExpansionBarrier1','#e5484d',x+s*24,1.35,z,.65,1,8);box('ExpansionBarrier1','#f6f0e6',x+s*24,2.2,z,.7,.7,8);box('ExpansionBarrier1','#e5484d',x+s*24,3.05,z,.65,1,8)
box('ExpansionBarrier2','#e5484d',x+s*30,2,z,.7,4,40)
box('ExpansionBarrier3','#e5484d',x+s*36,2,z,.7,4,40)
for(let sz of [-1,1]){box('ExpansionRail','#e89242',x+s*33,1.35,z+sz*20,18,1,.6);box('ExpansionRail','#e89242',x+s*33,3.05,z+sz*20,18,1,.6)}
box('ExpansionFence','#e89242',x+s*42,1.35,z,.65,1,40);box('ExpansionFence','#e89242',x+s*42,3.05,z,.65,1,40)
group=`Farms/Farm0${id}`;flowers(22*s-2,z+5);bush(24*s,z+16,4)
}
group='Marketplace/'+(s<0?'Market':'Shop');let x=s*40,z=-8,c=s<0?'#ff4039':'#139bff',dark=s<0?'#c72b24':'#1261c7';box('Apron',stone,x,.15,z+5,33,.3,30);box('Floor',oak,x,.55,z,29,1,17);box('Wall',wood,x,7,z-7,27,14,1)
for(let i of [-1,1]){box('Panel',oak,x+i*13,7,z,1,13,15);for(let k of [-1,1])box('Beam',wood,x+i*13,7,z+k*7,1.5,15,1.5)}
box('Counter',oak,x,2.6,z+6,26,4,2);box('Top',wood,x,4.8,z+6,28,.6,3)
for(let i=-5;i<=5;i++){let X=x+i*2.8,col=i%2===0?white:c;box('Canopy',col,X,13,z,2.81,1,21,0,0,.21);box('Valance',col,X,10.5,z+10,2.81,1.5,1);ball('Trim',col,X,9.85,z+10,2.8,2.1,1);if(i%2===0)ball('Goods',pick(['#89ec3c','#ffcb09','#ff6858','#5dbbff']),X,6.3,z+6,2,2.6,2)}
box('Frame',wood,x,17,z,25,6.6,1.5);box('Sign',dark,x,17,z+.81,24,5.7,.4);obj('label',s<0?'MARKET':'SHOP',white,x,17,z+1.1,22,4.5,.1)
group='Nature';for(let i=-6;i<=6;i++)tree(s*(79+r()*10),i*21,.85+r()*.9)
for(let [X,Z,S] of [[21,-32,1.15],[58,-24,1.48],[64,8,1.5],[53,18,1],[44,19,.85],[16,73,.85],[16,-83,.8],[31,129,1.2],[58,127,1.6],[24,-138,1.4],[50,-135,.9]])tree(s*X,Z,S)
for(let [X,Z,S] of [[20,-26,5],[27,15,5],[35,21,6],[44,19,5],[18,26,4],[15,54,4],[18,65,6],[57,7,7],[16,-49,4],[60,-35,6]])bush(X*s,Z,S)
for(let [X,Z] of [[15,29],[15,49],[25,19],[37,22],[53,14],[18,-21],[14,60],[16,74],[19,10]])flowers(s*X-2,Z)
for(let i=0;i<180;i++){let X=12+r()*9,Z=r()*260-130;if(Math.abs(Z)<24)continue;box('Grass',pick(['#aeee39','#63be20']),s*X,.25,Z,.38,.85,.35,0,r()-.5)}
}
group='Horizon';for(let i=0;i<54;i++){let a=i*2.4,rad=205+r()*80,x=Math.sin(a)*rad,z=Math.cos(a)*rad,h=12+r()*48;box('Cliff','#70b8b4',x,h/2-12,z,42,h,42,a);box('Hill','#75ce68',x,h-11,z,43,5,43,a);if(i%2===0)for(let k=-2;k<3;k++)ball('Cloud','#ffffff',x+k*12,72+h/2,z,29,29-6*Math.abs(k),26)}
}
