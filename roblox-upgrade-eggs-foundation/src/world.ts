import * as T from 'three'
// @ts-expect-error Shared pure JS scene builder also runs in Node.
import {island} from '../roblox/island.mjs'
export type Mode='Обзор'|'Сверху'|'Прогулка'
type Part={type:string;name:string;color:string;x:number;y:number;z:number;w:number;h:number;d:number;rx:number;ry:number;rz:number}
export function world(canvas:HTMLCanvasElement){
 const renderer=new T.WebGLRenderer({canvas,antialias:true,alpha:true});renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(46,1,.25,800)
 scene.fog=new T.Fog(0x9ee4ff,48,341)
 const sun=new T.DirectionalLight(0xfff1cf,2.15);sun.position.set(-61,96,42);sun.castShadow=true;Object.assign(sun.shadow.camera,{left:-113,right:113,top:113,bottom:-113,near:1,far:295});sun.shadow.mapSize.set(2048,2048);sun.shadow.normalBias=.055;sun.shadow.bias=-.00025
 scene.add(sun,new T.HemisphereLight(0xfffaff,0xffeddf,1.82))
 const cube=new T.BoxGeometry(),ball=new T.DodecahedronGeometry(.5,0),disk=new T.CylinderGeometry(.5,.5,1,48),smooth=new T.SphereGeometry(.5,32,24),egg=new T.SphereGeometry(.5,64,48)
 const pos=egg.attributes.position;for(let i=0;i<pos.count;i++){let s=1-.34*pos.getY(i);pos.setX(i,pos.getX(i)*s);pos.setZ(i,pos.getZ(i)*s)}egg.computeVertexNormals()
 const batches=new Map<T.BufferGeometry,Part[]>(),labels:Part[]=[],contacts:Part[]=[]
 function put(g:T.BufferGeometry,p:Part){if(!batches.has(g))batches.set(g,[]);batches.get(g)!.push(p)}
 function paint(size:number,draw:(ctx:CanvasRenderingContext2D)=>void){let c=document.createElement('canvas');c.width=c.height=size;draw(c.getContext('2d')!);let t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=2;return t}
 const shade=paint(64,c=>{let g=c.createRadialGradient(32,32,0,32,32,32);g.addColorStop(0,'#47371399');g.addColorStop(1,'#47371300');c.fillStyle=g;c.fillRect(0,0,64,64)})
 island((p:Part)=>{
 if(p.type==='label'){labels.push(p);return}if(p.type==='spawn'||p.type==='anchor')return
 if(p.type==='cylinder'){let len=p.w;p={...p,w:p.h,h:len,rz:Math.PI/2+p.rz}}
 if(p.name==='Cloud'){p.y=p.y*.5+6;p.h*=.99;p.w*=1.3}
 if(p.name==='Crown'||p.name==='Bush'||p.name==='Trunk'||p.name==='Pedestal'||p.name==='Post')contacts.push(p)
 put(p.type==='egg'?egg:p.type==='disk'||p.type==='cylinder'?disk:p.type==='spot'||p.name==='Goods'||p.name==='Trim'?smooth:p.type==='ball'?ball:cube,p)
 })
 const dummy=new T.Object3D()
 for(let [geo,parts] of batches){let material=geo===egg?new T.MeshPhongMaterial({specular:0xfff5ae,shininess:24,emissive:0x994400}):new T.MeshLambertMaterial({flatShading:geo===ball});let mesh=new T.InstancedMesh(geo,material,parts.length);mesh.castShadow=mesh.receiveShadow=true
 parts.forEach((p,i)=>{dummy.position.set(p.x,p.y,p.z);dummy.scale.set(p.w,p.h,p.d);dummy.rotation.set(p.rx,p.ry,p.rz,'YXZ');dummy.updateMatrix();mesh.setMatrixAt(i,dummy.matrix);mesh.setColorAt(i,new T.Color(p.color))});scene.add(mesh)}
 const plane=new T.PlaneGeometry();const shadows=new T.InstancedMesh(plane,new T.MeshBasicMaterial({map:shade,transparent:true,depthWrite:false,opacity:.52}),contacts.length)
 contacts.forEach((p,i)=>{let w=p.w*(p.name==='Post'?4:1.7);dummy.position.set(p.x,p.name==='Pedestal'?.72:p.name==='Post'?.25:.03,p.z);dummy.rotation.set(-Math.PI/2,0,0);dummy.scale.set(w,w,1);dummy.updateMatrix();shadows.setMatrixAt(i,dummy.matrix)});scene.add(shadows)
 for(let p of labels){const t=paint(512,c=>{c.font='900 380px Rubik,Arial,sans-serif';c.textAlign='center';c.textBaseline='middle';c.setTransform(1,0,0,1,0,0);c.fillStyle='#562b23';c.fillText(p.name,256,288,470);c.fillStyle='white';c.fillText(p.name,256,265,470)});let label=new T.Mesh(plane,new T.MeshBasicMaterial({map:t,transparent:true}));label.position.set(p.x,p.y,p.z);label.rotation.y=p.ry;label.scale.set(p.w,p.h*1.36,1);scene.add(label)}
 const gleam=paint(128,c=>{c.fillStyle='#ffffed';c.beginPath();c.moveTo(64,0);for(let i=0;i<4;i++){c.quadraticCurveTo(70,58,128,64);c.translate(64,64);c.rotate(Math.PI/2);c.translate(-64,-64)}c.fill()})
 const sparks=Array.from({length:22},(_,i)=>{let s=new T.Sprite(new T.SpriteMaterial({map:gleam,transparent:true,depthWrite:false}));scene.add(s);s.position.set(Math.sin(i*7.8)*(9+i%4),6+i*7%21,Math.cos(i*7.8)*9);return s})
 const reflection=new T.Mesh(new T.SphereGeometry(1,24,18),new T.MeshBasicMaterial({color:0xfffee4}));reflection.position.set(-3.7,20,5.65);reflection.scale.set(.85,1.9,.28);reflection.rotation.set(-.6,-.46,-.45);scene.add(reflection)
 let mode:Mode='Обзор',yaw=0,pitch=.17,dist=83,x=0,z=36,drag=false,last=[0,0],frame=0,prev=performance.now();const keys=new Set<string>()
 function resize(){let a=canvas.clientWidth,b=canvas.clientHeight;camera.aspect=a/b;renderer.setPixelRatio(Math.min(devicePixelRatio,1.65));renderer.setSize(a,b,false);camera.updateProjectionMatrix()}
 function select(m:Mode){mode=m;yaw=0;pitch=m==='Сверху'?1.569:m==='Прогулка'?.02:.17;dist=m==='Сверху'?355:83;x=0;z=m==='Прогулка'?36:0}
 function move(f:number,r:number){let a=x+Math.cos(yaw)*r-Math.sin(yaw)*f,b=z-Math.sin(yaw)*r-Math.cos(yaw)*f;if(Math.hypot(a,b)>12&&Math.abs(a)<91&&Math.abs(b)<144&&!(Math.abs(a)>25&&Math.abs(a)<55&&b<1&&b>-17)){x=a;z=b}}
 canvas.onpointerdown=e=>{canvas.setPointerCapture(e.pointerId);last=[e.clientX,e.clientY];drag=true};canvas.onpointerup=canvas.onpointercancel=()=>drag=false
 canvas.onpointermove=e=>{if(!drag)return;let dx=e.clientX-last[0],dy=e.clientY-last[1];last=[e.clientX,e.clientY];if(mode==='Сверху'){x-=dx*dist*.85/canvas.clientHeight;z-=dy*dist*.85/canvas.clientHeight;x=T.MathUtils.clamp(x,-90,90);z=T.MathUtils.clamp(z,-140,140)}else{yaw-=dx*.006;pitch=T.MathUtils.clamp(pitch+dy*.004*(mode==='Обзор'?-1:1),mode==='Обзор'?-.04:-1.2,1.45)}}
 canvas.onwheel=e=>{e.preventDefault();if(mode==='Прогулка')move(-e.deltaY*.035,0);else dist=T.MathUtils.clamp(dist*Math.exp(e.deltaY*.001),mode==='Обзор'?32:60,mode==='Обзор'?190:490)}
 const down=(e:KeyboardEvent)=>keys.add(e.code),up=(e:KeyboardEvent)=>keys.delete(e.code),blur=()=>keys.clear();window.addEventListener('keydown',down);window.addEventListener('keyup',up);window.addEventListener('blur',blur);window.addEventListener('resize',resize);resize();select(mode)
 const wanted=new T.Vector3(),q=new T.Quaternion(),pressed=(a:string,b:string)=>Number(keys.has(a)||keys.has(b));let first=true
 function tick(now:number){const dt=Math.min(.05,(now-prev)/1000);prev=now;const aspect=camera.aspect
 if(mode==='Прогулка')move((pressed('KeyW','ArrowUp')-pressed('KeyS','ArrowDown'))*dt*19,(pressed('KeyD','ArrowRight')-pressed('KeyA','ArrowLeft'))*dt*19)
 let d=dist*(mode==='Сверху'?Math.max(1,.68/aspect):mode==='Обзор'?Math.max(1,Math.min(1.55,1.45/aspect)):1)
 q.setFromEuler(new T.Euler(-pitch,yaw,0,'YXZ'));if(mode==='Прогулка')wanted.set(x,5.8,z);else wanted.set(0,0,d).applyQuaternion(q).add(new T.Vector3(x,mode==='Сверху'?0:11,z))
 const blend=first?1:1-Math.exp(-dt*10);first=false;camera.position.lerp(wanted,blend);camera.quaternion.slerp(q,blend);let fov=mode==='Прогулка'?68:46;camera.fov+=(fov-camera.fov)*blend;camera.updateProjectionMatrix()
 sparks.forEach((s,i)=>s.scale.setScalar((1.05+Math.sin(now*.003+i*4))*(i%3===0?1.35:.62)))
 const fog=scene.fog as T.Fog;fog.near=Math.max(48,camera.position.y+18);fog.far=Math.max(341,fog.near+290);renderer.render(scene,camera);renderer.shadowMap.autoUpdate=false;frame=requestAnimationFrame(tick)}tick(prev)
 return {select,move,dispose:()=>{cancelAnimationFrame(frame);window.removeEventListener('keydown',down);window.removeEventListener('keyup',up);window.removeEventListener('blur',blur);window.removeEventListener('resize',resize);scene.traverse(o=>{if(o instanceof T.Mesh||o instanceof T.Sprite){o.geometry.dispose();o.material.map?.dispose();o.material.dispose();if(o instanceof T.InstancedMesh)o.dispose()}});sun.shadow.dispose();renderer.resetState();renderer.dispose()}}
}
