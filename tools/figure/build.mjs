// MakeHuman CC0 base mesh + shape targets -> body.json (positions, triangles, skin weights, joint positions)
import fs from 'node:fs';
const T={ 'universal-male-young-maxmuscle-averageweight':.55,'universal-male-young-maxmuscle-minweight':.45,'caucasian-male-young':1,'male-young-maxmuscle-averageweight-idealproportions':.7,
 'torso-muscle-dorsi-incr':.45,'torso-muscle-pectoral-incr':.35,'torso-vshape-incr':.25,'l-lowerarm-muscle-incr':.4,'r-lowerarm-muscle-incr':.4,'l-lowerleg-muscle-incr':.6,'r-lowerleg-muscle-incr':.6,'l-upperarm-muscle-incr':.4,'r-upperarm-muscle-incr':.4,'l-upperarm-shoulder-muscle-incr':.4,'r-upperarm-shoulder-muscle-incr':.4,'l-upperleg-muscle-incr':.7,'r-upperleg-muscle-incr':.7};
const v=[],quads=[],groups={};let g='';
for(const l of fs.readFileSync('mh/base.obj','utf8').split('\n')){const p=l.trim().split(/\s+/);if(p[0]=='v')v.push(p.slice(1,4).map(Number));else if(p[0]=='g')g=p[1];else if(p[0]=='f'){const f=p.slice(1).map(x=>parseInt(x)-1);if(g=='body')quads.push(f);(groups[g]??=new Set());f.forEach(i=>groups[g].add(i))}}
for(const [n,w] of Object.entries(T))for(const l of fs.readFileSync(`mh/${n}.target`,'utf8').split('\n')){if(!l||l[0]=='#')continue;const p=l.trim().split(/\s+/).map(Number);for(let k=0;k<3;k++)v[p[0]][k]+=w*p[k+1]}
const joint=n=>{const s=[...groups['joint-'+n]];return [0,1,2].map(k=>s.reduce((a,i)=>a+v[i][k],0)/s.length)};
const joints=Object.fromEntries(Object.keys(groups).filter(x=>x.startsWith('joint-')).map(x=>[x.slice(6),joint(x.slice(6))]));
fs.writeFileSync('body.json',JSON.stringify({v,quads,joints}));
const used=new Set(quads.flat());const ys=[...used].map(i=>v[i][1]);console.log('verts',used.size,'quads',quads.length,'y',Math.min(...ys),Math.max(...ys));console.log(Object.keys(joints).filter(k=>!/finger|toe-/.test(k)).map(k=>k+' '+joints[k].map(x=>x.toFixed(2))).join('\n'));
const sk=JSON.parse(fs.readFileSync('mh/default.mhskel'));console.log(Object.keys(sk),Object.keys(sk.bones).filter(b=>!/finger|toe|metacarp|orb|oculi|levator|tongue|jaw|temporalis|eye|risorius|special/.test(b)).map(b=>b+'<'+sk.bones[b].parent).join(' '));
const w=JSON.parse(fs.readFileSync('mh/default_weights.mhw'));console.log(Object.keys(w),Object.keys(w.weights).length);
