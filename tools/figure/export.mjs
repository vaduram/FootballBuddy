// body + sculpture + uv -> figure.bin. Vertices are split at texture seams; `fist` holds the closed hand.
import fs from 'node:fs';import {subdivide,normals} from './lib.mjs';import {BONES,boneOf,axis,palm,handFrame} from './rig.mjs';
const b=JSON.parse(fs.readFileSync('body.json')),f=JSON.parse(fs.readFileSync('fig.json')),l1=subdivide(b.v,b.quads),quv=JSON.parse(fs.readFileSync('quv.json')),J=b.joints;
const sub=(a,b)=>a.map((x,i)=>x-b[i]),dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],nz=a=>{const l=Math.hypot(...a);return a.map(x=>x/l)},app=(R,p)=>R.map(r=>dot(r,p));
// closed hand: every finger joint turns towards the palm
const pn=palm(J),chain={},add=(a,b)=>a.map((x,i)=>x+b[i]),mul=(a,k)=>a.map(x=>x*k),jl=(q,n)=>J[`l-finger-${q}-${n}`],HF=handFrame(J),bar=add(J['l-hand'],HF.grip);
const link=(T,c,A)=>{const loc=p=>add(app(A,sub(p,c)),c),prev=T.at(-1);T.push(prev?p=>prev(loc(p)):loc)};
const bent={};for(let q=2;q<=5;q++){const T=[];for(let n=1;n<=3;n++){const d=nz(sub(jl(q,n+1),jl(q,n)));link(T,jl(q,n),axis(cross(d,pn),[66,88,58][n-1]*Math.PI/180))}bent[q]=T}
// the thumb closes over the first two fingers from the other side of the bar: found by search, inside what a thumb can do
const off=p=>{const d=sub(p,bar),x=dot(d,HF.a);return[sub(d,mul(HF.a,x)),x]},seat=add(add(add(bar,mul(HF.a,.42)),mul(HF.p,.42)),mul(HF.h,-.12)),mid=add(add(add(bar,mul(HF.a,.62)),mul(HF.p,.12)),mul(HF.h,-.42));
const thumb=x=>{const T=[],d0=nz(sub(jl(1,2),jl(1,1))),e1=nz(cross(d0,HF.h)),e2=nz(cross(d0,e1));link(T,jl(1,1),axis(add(add(mul(d0,x[0]),mul(e1,x[1])),mul(e2,x[2])),Math.hypot(x[0],x[1],x[2])||1e-6));const h2=nz(add(mul(e1,Math.cos(x[5])),mul(e2,Math.sin(x[5]))));link(T,jl(1,2),axis(h2,x[3]));link(T,jl(1,3),axis(h2,x[4]));return T};
const cost=x=>{const T=thumb(x),tip=T[2](jl(1,4)),m=T[1](jl(1,3));return Math.hypot(...sub(tip,seat))**2*4+Math.hypot(...sub(m,mid))**2*2+.02*(x[0]**2+x[1]**2+x[2]**2)+.05*(Math.max(0,Math.abs(x[3])-1)**2+Math.max(0,Math.abs(x[4])-1.2)**2)*20};
let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647*2-1;let bx=[0,0,0,0,0,0],bc=cost(bx);for(let i=0;i<60000;i++){const k=1.2*Math.exp(-i/14000)+.01,x=bx.map(v=>v+rnd()*k),c=cost(x);if(c<bc){bc=c;bx=x}}console.log('thumb',bc.toFixed(3),bx.map(v=>v.toFixed(2)).join(' '));bent[1]=thumb(bx);
for(let q=1;q<=5;q++)for(let n=1;n<=3;n++){const T=bent[q][n-1];chain[`finger${q}-${n}.L`]=T;chain[`finger${q}-${n}.R`]=p=>{const o=T([-p[0],p[1],p[2]]);return[-o[0],o[1],o[2]]}}
const fist=f.v.map((p,v)=>{const s=f.skin[v];if(!s.some(([k])=>chain[k]))return p;const o=[0,0,0];let t=0;for(const [k,w] of s){const q=chain[k]?chain[k](p):p;t+=w;for(let i=0;i<3;i++)o[i]+=q[i]*w}return o.map(x=>x/t)}),fn=normals(fist.slice(0,l1.v.length),l1.quads);
const id=new Map(),src=[],uv=[],idx=[];l1.quads.forEach((q,fi)=>{const c=q.map((v,i)=>{const [x,y]=quv[fi][i],k=v+'|'+Math.round(x*65535)+'|'+Math.round(y*65535);let n=id.get(k);if(n==null){id.set(k,n=src.length);src.push(v);uv.push([x,y])}return n});idx.push(c[0],c[1],c[2],c[0],c[2],c[3])});
const n=src.length,pos=new Int16Array(n*4),fis=new Int16Array(n*4),nor=new Int8Array(n*4),fno=new Int8Array(n*4),wei=new Uint8Array(n*4),bon=new Uint8Array(n*4),tx=new Uint16Array(n*2);
src.forEach((v,i)=>{for(let k=0;k<3;k++){pos[i*4+k]=Math.round(f.v[v][k]*3000);fis[i*4+k]=Math.round(fist[v][k]*3000);nor[i*4+k]=Math.round(f.n[v][k]*127);fno[i*4+k]=Math.round(fn[v][k]*127)}
 const m=new Map();for(const [k,w] of f.skin[v]){const q=BONES.indexOf(boneOf(k));m.set(q,(m.get(q)??0)+w)}const s=[...m].sort((a,b)=>b[1]-a[1]).slice(0,4),tot=s.reduce((a,x)=>a+x[1],0)||1;s.forEach(([q,w],k)=>{bon[i*4+k]=q;wei[i*4+k]=Math.round(w/tot*255)});if(!s.length){bon[i*4]=1;wei[i*4]=255}
 tx[i*2]=Math.round(uv[i][0]*65535);tx[i*2+1]=Math.round(uv[i][1]*65535)});
fs.writeFileSync('figure.bin',Buffer.concat([pos,fis,nor,fno,bon,wei,tx,new Uint32Array(idx)].map(a=>Buffer.from(a.buffer))));
fs.writeFileSync('figure.meta.json',JSON.stringify({n,tri:idx.length/3,tex:+(process.argv[2]??1024),names:f.names,tendon:f.tendon,joints:Object.fromEntries(Object.entries(J).filter(([k])=>/^l-(shoulder|elbow|hand|hand-3|upper-leg|knee|ankle|foot-1|clavicle|finger-[235]-[12])$/.test(k)))}));console.log(n,idx.length/3,fs.statSync('figure.bin').size);
