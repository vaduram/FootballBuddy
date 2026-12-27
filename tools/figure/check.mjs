// Every exercise, every frame: does the hand hold the thing, is the bar outside the body, does anything jump?
import fs from 'node:fs';import {makeRig,BONES,HOLD,FLOOR,S} from './rig.mjs';
const A=JSON.parse(fs.readFileSync('poses.json')),J=JSON.parse(fs.readFileSync('figure.meta.json')).joints,rig=makeRig(J);let bad=0;
for(const [id,a] of Object.entries(A)){let miss=0,twist=0,jump=0,jb='',body=0,floor=0,prev=null;const step=a.frames.map((f,i)=>Math.max(...Object.keys(f).map(k=>Math.hypot(f[k][0]-a.frames[(i+47)%48][k][0],f[k][1]-a.frames[(i+47)%48][k][1]))));
 a.frames.forEach((f,i)=>{const r=rig(id,f,a.equipment[i],a.view);miss=Math.max(miss,r.report.miss);twist=Math.max(twist,r.report.twist);
  if(r.hold&&!HOLD[id].bell&&!['back','trap'].includes(HOLD[id].place)){const l=r.inv(r.hold);if(l[1]>0&&l[1]<9.3)body=Math.max(body,r.front(l[1])+.15-l[2]);for(const s of['l','r'])for(const [p,q,w]of[[r.legs[s].h,r.legs[s].k,1.0]]){const e=[q[1]-p[1],q[2]-p[2]],v=[r.hold[1]-p[1],r.hold[2]-p[2]],t=Math.max(0,Math.min(1,(v[0]*e[0]+v[1]*e[1])/(e[0]**2+e[1]**2)));body=Math.max(body,w+.1-Math.hypot(v[0]-e[0]*t,v[1]-e[1]*t))}}
  for(const s of['l','r'])floor=Math.max(floor,FLOOR+.2-r.out[s+'Hand'][2][1]);
  if(prev)BONES.forEach((b,k)=>{let d=0;for(let j=0;j<4;j++)d+=r.dq[k*8+j]*prev[k*8+j];const ang=2*Math.acos(Math.min(1,Math.abs(d)))*57.3,lim=ang-step[i]*17.48*16;if(lim>jump){jump=lim;jb=b+'@'+i+' '+ang.toFixed(0)+'°'}});prev=r.dq});
 const e=[miss>.25&&`ruka nedosáhne ${miss.toFixed(2)}`,twist>1.95&&`zkrut ${(twist*57.3).toFixed(0)}°`,body>.05&&`osa v těle ${body.toFixed(2)}`,floor>0&&`ruka v zemi ${floor.toFixed(2)}`,jump>14&&`skok ${jb}`].filter(Boolean);if(e.length){bad++;console.log(id.padEnd(26),e.join(' | '))}}
console.log(Object.keys(A).length-bad,'z',Object.keys(A).length,'bez výhrad');
