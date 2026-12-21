export function island(add){
let seed=127;const r=()=> (seed=seed*16807%2147483647)/2147483647, pick=a=>a[Math.floor(r()*a.length)]
let group='Island';const obj=(type,name,color,x,y,z,w,h,d,ry=0,rz=0,rx=0)=>add({group,type,name,color,x,y,z,w,h,d,ry,rz,rx})
const box=(...a)=>obj('box',...a),ball=(n,c,x,y,z,w,h=w,d=w)=>obj('ball',n,c,x,y,z,w,h,d),disk=(n,c,x,y,z,w,h)=>obj('disk',n,c,x,y,z,w,h,w)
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
for(let k of [-1,1]){for(let i=-3;i<=3;i++){post(x+i*8,z+k*20);if(i<3)fence(x+i*8+4,z+k*20)}for(let i=-2;i<=2;i++){if(i!==0||k===s)fence(x+24*k,z+8*i,true);if(i<2)post(x+24*k,z+8*i+4)}}
box('Signpost',wood,s*22,3,z-6,1,6,1);box('Board',wood,s*22,6,z-6,6,5,1,-s*.55);obj('label',String(id),white,s*21.6,6,z-5.38,4,3.6,.1,-s*.55)
flowers(22*s-2,z+5);bush(24*s,z+16,4)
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
