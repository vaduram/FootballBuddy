export function subdivide(v,quads){ // Catmull-Clark, one level; returns {v,quads,src:[[i,w]..]} where src are linear parents for skin data
 const n=v.length,fp=quads.map(q=>[0,1,2].map(k=>(v[q[0]][k]+v[q[1]][k]+v[q[2]][k]+v[q[3]][k])/4));
 const E=new Map(),key=(a,b)=>a<b?a*1e6+b:b*1e6+a;
 quads.forEach((q,f)=>{for(let i=0;i<4;i++){const a=q[i],b=q[(i+1)%4],k=key(a,b);let e=E.get(k);if(!e)E.set(k,e={a:Math.min(a,b),b:Math.max(a,b),f:[]});e.f.push(f)}});
 const out=v.map(p=>p.slice()),par=v.map((_,i)=>[i]);
 const F=Array.from({length:n},()=>[0,0,0,0]),R=Array.from({length:n},()=>[0,0,0,0]),B=Array.from({length:n},()=>[0,0,0,0]);
 quads.forEach((q,f)=>q.forEach(i=>{for(let k=0;k<3;k++)F[i][k]+=fp[f][k];F[i][3]++}));
 let id=n;const nv=[];
 for(const e of E.values()){const m=[0,1,2].map(k=>(v[e.a][k]+v[e.b][k])/2);for(const i of [e.a,e.b]){for(let k=0;k<3;k++)R[i][k]+=m[k];R[i][3]++;if(e.f.length==1){for(let k=0;k<3;k++)B[i][k]+=m[k];B[i][3]++}}
  e.p=e.f.length==2?[0,1,2].map(k=>(m[k]*2+fp[e.f[0]][k]+fp[e.f[1]][k])/4):m;e.id=id++;nv.push(e.p);par.push([e.a,e.b])}
 for(let i=0;i<n;i++){if(!F[i][3])continue;if(B[i][3]){for(let k=0;k<3;k++)out[i][k]=(v[i][k]*2+B[i][k])/(2+B[i][3]);continue}const c=F[i][3];for(let k=0;k<3;k++)out[i][k]=(F[i][k]/c+2*R[i][k]/R[i][3]+(c-3)*v[i][k])/c}
 const f0=id;quads.forEach((q,f)=>{nv.push(fp[f]);par.push(q.slice());id++});
 const nq=[];quads.forEach((q,f)=>{for(let i=0;i<4;i++)nq.push([q[i],E.get(key(q[i],q[(i+1)%4])).id,f0+f,E.get(key(q[(i+3)%4],q[i])).id])});
 return {v:out.concat(nv),quads:nq,par}}
export function normals(v,quads){const N=v.map(()=>[0,0,0]);for(const q of quads){const [a,b,c,d]=q.map(i=>v[i]),x=[c[0]-a[0],c[1]-a[1],c[2]-a[2]],y=[d[0]-b[0],d[1]-b[1],d[2]-b[2]],n=[x[1]*y[2]-x[2]*y[1],x[2]*y[0]-x[0]*y[2],x[0]*y[1]-x[1]*y[0]];q.forEach(i=>{for(let k=0;k<3;k++)N[i][k]+=n[k]})}
 for(const n of N){const l=Math.hypot(...n)||1;n[0]/=l;n[1]/=l;n[2]/=l}return N}
