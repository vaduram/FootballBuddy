// body.json + muscles -> sculpted mesh with muscle id, fibre coordinates, groove depth and skin weights
import fs from 'node:fs';import {Worker,isMainThread,workerData} from 'node:worker_threads';import zlib from 'node:zlib';import {subdivide,normals} from './lib.mjs';import {M} from './muscles.mjs';
const b=JSON.parse(fs.readFileSync('body.json')),J=b.joints;
// part of every base vertex from its main skin weight
const W=JSON.parse(fs.readFileSync('mh/default_weights.mhw')).weights;const best=b.v.map(()=>['',0]);
for(const [bone,l] of Object.entries(W))for(const [i,w] of l)if(w>best[i][1])best[i]=[bone,w];
const partOf=n=>/^(clavicle|shoulder01)/.test(n)?'T':/^upperarm/.test(n)?'U':/^lowerarm/.test(n)?'L':/^upperleg/.test(n)?'H':/^lowerleg/.test(n)?'S':/^(foot|toe)/.test(n)?'F':/^(wrist|finger|metacarp)/.test(n)?'W':/^neck/.test(n)?'N':/^(root|pelvis|spine|breast)/.test(n)?'T':'D';
const LV=+(process.argv[2]??1);let m={v:b.v,quads:b.quads},part=best.map(x=>partOf(x[0]));
let skin=b.v.map(()=>new Map());for(const [bone,l] of Object.entries(W))for(const [i,w] of l)skin[i].set(bone,w);
for(let i=0;i<LV;i++){m=subdivide(m.v,m.quads);part=m.par.map(p=>part[p[0]]);skin=m.par.map(p=>{const o=new Map();for(const q of p)for(const [k,w] of skin[q])o.set(k,(o.get(k)??0)+w/p.length);return o})}
const V=m.v,N=normals(V,m.quads),used=new Uint8Array(V.length);m.quads.forEach(q=>q.forEach(i=>used[i]=1));
const sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],nz=a=>{const l=Math.hypot(...a);return a.map(x=>x/l)},cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const axes={U:['l-shoulder','l-elbow'],L:['l-elbow','l-hand'],H:['l-upper-leg','l-knee'],S:['l-knee','l-ankle']};
const frame=k=>{const a=J[axes[k][0]],e=sub(J[axes[k][1]],a),len=Math.hypot(...e),d=nz(e);let o=k=='U'||k=='L'?[1,1,0]:[1,0,0];o=nz(o.map((x,i)=>x-dot(o,d)*d[i]));let f=cross(d,o);if(f[2]<0)f=f.map(x=>-x);return{a,d,len,o,f}};
const FR=Object.fromEntries(Object.keys(axes).map(k=>[k,frame(k)])),left=[];for(let i=0;i<V.length;i++)if(used[i]&&V[i][0]>=-.02)left.push(i);
const near={U:'UT',L:'LUW',H:'HT',S:'SHF'};
function spot([k,a,c]){let bi=-1,bd=1e9;for(const i of left){const p=V[i],n=N[i];let d;
 if(k=='f'||k=='b'){if('TNHD'.indexOf(part[i])<0||(k=='f'?n[2]<.05:n[2]>-.05))continue;d=Math.hypot(p[0]-a,p[1]-c)}
 else if(k=='T'){if('TN'.indexOf(part[i])<0)continue;const g=Math.atan2(p[0],p[2]+.1)*57.3;d=Math.hypot(p[1]-a,(g-c)/57.3*1.3)}
 else{if(near[k].indexOf(part[i])<0)continue;const F=FR[k],q=sub(p,F.a),t=dot(q,F.d)/F.len,x=dot(q,F.f),y=dot(q,F.o);let g=Math.atan2(y,x)*57.3-c;g=((g+540)%360+360)%360-180;d=Math.hypot((t-a)*F.len,g/57.3*.75)}
 if(d<bd){bd=d;bi=i}}return V[bi]}
const spline=(P,n)=>{const o=[],g=i=>P[Math.max(0,Math.min(P.length-1,i))];for(let s=0;s<P.length-1;s++)for(let j=0;j<n;j++){const t=j/n,[a,b,c,d]=[g(s-1),g(s),g(s+1),g(s+2)];o.push([0,1,2].map(k=>.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(3*b[k]-a[k]-3*c[k]+d[k])*t*t*t)))}o.push(P.at(-1));return o};
// strands as short segments with their normal so that the far side of a limb is not caught
const names=Object.keys(M),strands=[];names.forEach((n,mi)=>M[n].s.forEach((s,si)=>{const line=spline(s.map(spot),10);strands.push({mi,si,split:M[n].split,line,r:M[n].r[si],h:M[n].h,box:line.reduce((a,p)=>[0,1,2].map(k=>[Math.min(a[k][0],p[k]),Math.max(a[k][1],p[k])]),[[9e9,-9e9],[9e9,-9e9],[9e9,-9e9]])})}));
const out=V.map(p=>p.slice()),info=V.map(()=>[-1,0,0,0,0,0,0]);const rad=(r,t)=>t<.5?r[0]+(r[1]-r[0])*Math.sin(t*Math.PI):r[2]+(r[1]-r[2])*Math.sin(t*Math.PI);
function at(P0,N0){const sgn=P0[0]<0?-1:1,p=[P0[0]*sgn,P0[1],P0[2]],nn=[N0[0]*sgn,N0[1],N0[2]];const hit=[];
 for(let s=0;s<strands.length;s++){const S=strands[s];if(S.box.some((b,k)=>p[k]<b[0]-.9||p[k]>b[1]+.9))continue;const L=S.line;let bd=1e9,bt=0,bv=0;
  for(let j=0;j<L.length-1;j++){const e=sub(L[j+1],L[j]),q=sub(p,L[j]),l2=dot(e,e)||1e-9,u=Math.max(0,Math.min(1,dot(q,e)/l2)),c=[q[0]-e[0]*u,q[1]-e[1]*u,q[2]-e[2]*u],d=Math.hypot(...c);if(d<bd){bd=d;bt=(j+u)/(L.length-1);bv=dot(c,cross(nn,nz(e)))}}
  const r=rad(S.r,bt)*1.16;hit.push([bd/r,s,bt,bv/r,r])}
 if(!hit.length)return null;
 // strands of one muscle melt together unless they are separate heads
 const G=new Map();for(const x of hit){const S=strands[x[1]],k=S.split?S.mi*10+S.si:S.mi*10;(G.get(k)??G.set(k,[]).get(k)).push(x)}
 const c=[...G.values()].map(l=>{l.sort((a,b)=>a[0]-b[0]);const K=.3;const d=l.length<2?l[0][0]:-K*Math.log(l.reduce((a,x)=>a+Math.exp(-x[0]/K),0));
  let ws=0,t=0,v=0;for(const x of l){const w=Math.exp(-(x[0]-l[0][0])/.25);ws+=w;t+=w*x[2];v+=w*(x[3]+strands[x[1]].si*2*(strands[x[1]].split?0:1))}return{d,s:l[0][1],t:t/ws,v:v/ws}}).sort((a,b)=>a.d-b.d);
 const {d,s,t,v}=c[0],S=strands[s],o=c[1],LIM=1.12,sm=x=>{x=Math.max(0,Math.min(1,x));return x*x*(3-2*x)};if(d>LIM+.35)return null;
 const other=o?Math.min(o.d,LIM+.12):LIM+.12,gap=Math.max(0,other-d),groove=Math.exp(-((gap/.17)**2))*sm((LIM+.3-d)*3.5),cover=1-sm((d-LIM+.16)/.24);
 const q0=Math.min(1,Math.max(0,d)),belly=Math.sqrt(Math.max(0,1-q0*q0*.9)),k=S.h*belly*Math.min(1,.35+t*3,.35+(1-t)*3)*cover*(1-groove*.8)-.045*groove;
 const mix=o&&o.d<LIM&&strands[o.s].mi!=S.mi?.5*Math.exp(-((gap/.1)**2)):0;return[S.mi,t,v,groove,cover,mix,mix?strands[o.s].mi:S.mi,k]}
if(isMainThread){for(let i=0;i<V.length;i++){if(!used[i]||'FWD'.indexOf(part[i])>=0&&part[i]!='D')continue;const e=at(V[i],N[i]);if(!e)continue;const k=e[7];
 for(let q=0;q<3;q++)out[i][q]+=N[i][q]*k;info[i]=e}
// smooth the sculpted relief a little
{const nb=V.map(()=>[]);m.quads.forEach(q=>q.forEach((a,j)=>nb[a].push(q[(j+1)%4])));for(let it=0;it<2;it++){const c=out.map(p=>p.slice());for(let i=0;i<V.length;i++)if(info[i][0]>=0&&nb[i].length)for(let k=0;k<3;k++)out[i][k]=c[i][k]*.5+.5*nb[i].reduce((a,j)=>a+c[j][k],0)/nb[i].length}}
const N2=normals(out,m.quads);
// round the feet and hands stay; report coverage
const cnt=names.map(()=>0);info.forEach(x=>x[0]>=0&&cnt[x[0]]++);console.log(names.map((n,i)=>n+':'+cnt[i]).join(' '));
const r3=x=>Math.round(x*1000)/1000;
fs.writeFileSync('fig.json',JSON.stringify({names,tendon:names.map(n=>!!M[n].tendon),v:out.map(p=>p.map(r3)),n:N2.map(p=>p.map(r3)),quads:m.quads,info:info.map(x=>x.map(r3)),part:part.join(''),joints:J,skin:skin.map(s=>[...s].sort((a,b)=>b[1]-a[1]).slice(0,4).map(([k,w])=>[k,r3(w)]))}));}

// ---- texture: every texel asks the muscle map itself, so borders are sharp at any size
const TX=+(process.argv[3]??2048),vt=[],fuv=[];{let g='';for(const l of fs.readFileSync('mh/base.obj','utf8').split('\n')){const p=l.trim().split(/\s+/);if(p[0]=='vt')vt.push([+p[1],1-p[2]]);else if(p[0]=='g')g=p[1];else if(p[0]=='f'&&g=='body')fuv.push(p.slice(1).map(x=>vt[x.split('/')[1]-1]))}}
const CORES=6,sab=isMainThread?new SharedArrayBuffer(TX*TX*5):workerData.sab,img=new Uint8Array(sab,0,TX*TX*4),seen=new Uint8Array(sab,TX*TX*4);if(isMainThread)for(let i=0;i<TX*TX;i++)img[i*4]=255,img[i*4+3]=128;
// level-1 surface for smooth interpolation: rebuild it with its uv
const s1=subdivide(b.v,b.quads),n1=normals(s1.v,s1.quads);let p1=best.map(x=>partOf(x[0]));p1=s1.par.map(p=>p1[p[0]]);
const quv=[];b.quads.forEach((q,f)=>{const u=fuv[f],c=[0,1].map(k=>(u[0][k]+u[1][k]+u[2][k]+u[3][k])/4),h=(a,b)=>[(a[0]+b[0])/2,(a[1]+b[1])/2];for(let i=0;i<4;i++)quv.push([u[i],h(u[i],u[(i+1)%4]),c,h(u[(i+3)%4],u[i])])});
const t0=Date.now();const bake=k=>s1.quads.forEach((q,f)=>{if(f%CORES!=k||q.every(i=>'FWD'.indexOf(p1[i])>=0))return;for(const T of[[0,1,2],[0,2,3]]){const U=T.map(i=>[quv[f][i][0]*TX-.5,quv[f][i][1]*TX-.5]),I=T.map(i=>q[i]),D=(U[1][0]-U[0][0])*(U[2][1]-U[0][1])-(U[2][0]-U[0][0])*(U[1][1]-U[0][1]);if(Math.abs(D)<1e-9)continue;
 const x0=Math.max(0,Math.floor(Math.min(...U.map(u=>u[0]))-1)),x1=Math.min(TX-1,Math.ceil(Math.max(...U.map(u=>u[0]))+1)),y0=Math.max(0,Math.floor(Math.min(...U.map(u=>u[1]))-1)),y1=Math.min(TX-1,Math.ceil(Math.max(...U.map(u=>u[1]))+1));
 for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){let w1=((x-U[0][0])*(U[2][1]-U[0][1])-(U[2][0]-U[0][0])*(y-U[0][1]))/D,w2=((U[1][0]-U[0][0])*(y-U[0][1])-(x-U[0][0])*(U[1][1]-U[0][1]))/D,w0=1-w1-w2;const o=y*TX+x,inside=Math.min(w0,w1,w2)>=-1e-4;if(!inside&&(seen[o]||Math.min(w0,w1,w2)<-1.2))continue;if(inside&&seen[o]==2)continue;seen[o]=inside?2:1;
  const mixp=A=>[0,1,2].map(k=>A[I[0]][k]*w0+A[I[1]][k]*w1+A[I[2]][k]*w2),e=at(mixp(s1.v),nz(mixp(n1)));if(!e){img[o*4]=255;img[o*4+1]=img[o*4+2]=0;img[o*4+3]=128;continue}
  const st=Math.sin(e[2]*24+Math.sin(e[1]*7+e[0])*.9)*.55+Math.sin(e[2]*43+Math.sin(e[1]*11)*1.3)*.3;img[o*4]=M[names[e[0]]].tendon?255:e[0];img[o*4+1]=Math.round(e[3]*255);img[o*4+2]=Math.round(e[4]*255);img[o*4+3]=Math.max(0,Math.min(255,Math.round(128+st*70*(1-e[3])*e[4]-e[3]*90)))}}});
if(isMainThread){await Promise.all(Array.from({length:CORES},(_,k)=>new Promise((ok,no)=>new Worker(new URL(import.meta.url),{argv:process.argv.slice(2),workerData:{sab,k}}).on('exit',ok).on('error',no))));
console.log('texture ms',Date.now()-t0);fs.writeFileSync('figure.tex',zlib.deflateRawSync(img,{level:9}));fs.writeFileSync('quv.json',JSON.stringify(quv));console.log('tex bytes',fs.statSync('figure.tex').size);}else bake(workerData.k);
