// Plays every exercise through the rig and writes figure-motions.bin, which the app only plays back:
// "FBM1", UInt32 header length, JSON header, then Int16 data. Every exercise has `frames` steps over its loop.
// A step is, per bone: quaternion x y z w (/32767) and the joint's place x y z (/1000), then the moving equipment (/1000).
import fs from 'node:fs';import {makeRig,BONES,S,FLOOR} from './rig.mjs';
const A=JSON.parse(fs.readFileSync('poses.json')),J=JSON.parse(fs.readFileSync('figure.meta.json')).joints,U=JSON.parse(fs.readFileSync('muscle-use.json')),rig=makeRig(J),out=process.argv[2]??'figure-motions.bin';
const quat=R=>{const t=R[0][0]+R[1][1]+R[2][2];if(t>0){const s=Math.sqrt(t+1)*2;return[(R[2][1]-R[1][2])/s,(R[0][2]-R[2][0])/s,(R[1][0]-R[0][1])/s,s/4]}const i=R[0][0]>R[1][1]&&R[0][0]>R[2][2]?0:R[1][1]>R[2][2]?1:2,j=(i+1)%3,k=(i+2)%3,s=Math.sqrt(1+R[i][i]-R[j][j]-R[k][k])*2,q=[0,0,0,(R[k][j]-R[j][k])/s];q[i]=s/4;q[j]=(R[j][i]+R[i][j])/s;q[k]=(R[k][i]+R[i][k])/s;return q};
const nz=a=>{const l=Math.hypot(...a)||1;return a.map(x=>x/l)},sub=(a,b)=>a.map((x,i)=>x-b[i]),dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
const BACK=/^(lats|rhomboids|hamstrings|glutes|calves|lowerBack|triceps|traps)$/,camera=(view,main)=>view=='side'?-(Math.PI/2+(BACK.test(main[0])?.5:-.55)):BACK.test(main[0])?Math.PI-.4:.35;
// the body on its own, for muscle groups and summaries
const stand={pelvis:[0,.53],neck:[0,.818],head:[0,.935]};for(const [n,k]of[['left',1],['right',-1]])Object.assign(stand,{[n+'Shoulder']:[k*.13,.8],[n+'Elbow']:[k*.2,.63],[n+'Wrist']:[k*.235,.485],[n+'Hip']:[k*.062,.53],[n+'Knee']:[k*.075,.285],[n+'Ankle']:[k*.085,.039],[n+'Heel']:[k*.085,0],[n+'Toe']:[k*.09,0]});A.standing={view:'front',duration:1,frames:[stand],equipment:[[]]};U.standing=['quads',''];
const r3=x=>Math.round(x*1000)/1000,rest={},exercises={},data=[];
for(const id of Object.keys(A).sort()){const a=A[id],n=a.frames.length,res=a.frames.map((f,i)=>rig(id,f,a.equipment[i],a.view));
 const qs=BONES.map(b=>res.map(r=>quat(r.out[b][0])));
 for(const q of qs)for(let i=1;i<n;i++)if(dot(q[i],q[i-1])<0)q[i]=q[i].map(x=>-x);
 // the ball of the foot meets a box from one step to the next: spread the toes' bend
 for(const b of['lToe','rToe']){const q=qs[BONES.indexOf(b)],c=q.map(x=>x.slice());for(let i=0;i<n;i++){const o=[0,0,0,0];for(const [d,w] of[[-2,1],[-1,3],[0,4],[1,3],[2,1]]){const p=c[(i+d+n)%n],s=dot(p,c[i])<0?-1:1;p.forEach((x,k)=>o[k]+=x*w*s)}q[i]=nz(o)}}
 const xs=a.frames.flatMap(f=>Object.values(f).map(p=>p[0])),ys=a.frames.flatMap(f=>Object.values(f).map(p=>p[1])),x0=Math.min(...xs),x1=Math.max(...xs),y0=Math.min(0,...ys),y1=Math.max(...ys)+.06,side=a.view=='side',cy=(y0+y1)/2*S+FLOOR,half=(y1-y0)/2*S+.6;
 const cx=(x0+x1)/2*S,box=side?[0,cy,cx,half,(x1-x0)/2*S+2.5]:[cx,cy,0,half,(x1-x0)/2*S+1.8],mat=[x0*S-1.5,x1*S+1.9];
 // equipment as three shapes: cylinder [a,b], ball [c], box [centre, up axis, front axis]
 const shapes=res.map(r=>r.items.flatMap(e=>{if(e.t=='cyl')return[{k:'cylinder',m:e.m,s:[e.r],x:e.x??0,v:[...e.a,...e.b]}];if(e.t=='ball')return[{k:'ball',m:'dark',s:[e.r],x:0,v:e.c}];
  if(e.t=='slab'){const d=nz(sub(e.to,e.from)),c=e.from.map((x,i)=>(x+e.to[i])/2-e.n[i]*.25);return[{k:'box',m:'pad',s:[3,Math.hypot(...sub(e.to,e.from)),.5],x:0,v:[...c,...d,...e.n]}]}
  let {a:p,b:q}=e;if(e.t=='mat'){p=Math.min(p,mat[0]);q=Math.max(q,mat[1])}const w=e.t=='mat'?(e.side?7.5:9):e.t=='bench'?3.2:5.6,h=e.t=='bench'?.6:Math.max(.12,e.h),y=e.top-h/2,c=(p+q)/2;
  const o=[{k:'box',m:e.t=='mat'?'mat':e.t=='bench'?'pad':'wood',s:e.side?[w,h,q-p]:[q-p,h,w],x:0,v:[e.side?0:c,y,e.side?c:0,0,1,0,0,0,1]}];
  if(e.t=='bench')for(const s of[-1,1])for(const u of[-1,1]){const g=c+s*(q-p)*.36,P=y=>e.side?[u*1.1,y,g]:[g,y,u*1.1];o.push({k:'cylinder',m:'steel',s:[.14],x:0,v:[...P(FLOOR),...P(y)]})}return o}));
 if(shapes.some(s=>s.length!=shapes[0].length||s.some((e,i)=>e.k!=shapes[0][i].k)))throw Error('equipment changes in '+id);
 const items=shapes[0].map((e,i)=>{const fixed=shapes.every(s=>s[i].v.every((x,k)=>Math.abs(x-e.v[k])<.004)&&s[i].s.every((x,k)=>Math.abs(x-e.s[k])<.02));return{shape:e.k,material:e.m,size:e.s.map(r3),side:e.x,...(fixed?{at:e.v.map(r3)}:{})}});
 for(const [i,b] of BONES.entries()){const p=res[0].out[b][1].map(r3);if(rest[b]&&rest[b].some((x,k)=>Math.abs(x-p[k])>.002))throw Error('rest '+b);rest[b]=p}
 const offset=data.length;for(let i=0;i<n;i++){BONES.forEach((b,k)=>{data.push(...nz(qs[k][i]).map(x=>Math.round(x*32767)),...res[i].out[b][2].map(x=>Math.round(x*1000)))});items.forEach((e,k)=>{if(!e.at)data.push(...shapes[i][k].v.map(x=>Math.round(x*1000)))})}
 const [main,second]=(U[id]??(()=>{throw Error('muscles '+id)})()).map(x=>x?x.split(','):[]);
 exercises[id]={view:a.view,duration:a.duration,frames:n,offset,grip:[res[0].hands.l.closed,res[0].hands.r.closed],box:box.map(r3),azimuth:r3(camera(a.view,main)),main,second,items}}
if(data.some(x=>x<-32768||x>32767||!Number.isFinite(x)))throw Error('out of range');
const head=Buffer.from(JSON.stringify({bones:BONES.map(b=>({name:b,at:rest[b]})),exercises}));const pad=(4-(8+head.length)%4)%4,h=Buffer.concat([head,Buffer.alloc(pad,32)]),l=Buffer.alloc(4);l.writeUInt32LE(h.length);
fs.writeFileSync(out,Buffer.concat([Buffer.from('FBM1'),l,h,Buffer.from(new Int16Array(data).buffer)]));console.log(Object.keys(exercises).length,'exercises',fs.statSync(out).size,'bytes, header',h.length);
