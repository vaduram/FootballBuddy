// One frame of an exercise (joints in body heights, as AppCore keyframes) -> bones as dual quaternions + the equipment to draw.
// Model: x = left of the body, y up, z = front, unit 10 cm. Side view: pose x is z here.
const sides=['l','r'];
export const BONES=['trunk','head',...sides.flatMap(s=>['Clav','Upper','Fore','Fore2','Hand','Thigh','Shank','Foot','Toe'].map(b=>s+b))];
export const boneOf=n=>{const s=/\.R$/.test(n)?'r':'l';if(/^(clavicle|shoulder01)/.test(n))return s+'Clav';if(/^upperarm/.test(n))return s+'Upper';if(/^lowerarm01/.test(n))return s+'Fore';if(/^lowerarm02/.test(n))return s+'Fore2';if(/^(wrist|finger|metacarp)/.test(n))return s+'Hand';if(/^upperleg/.test(n))return s+'Thigh';if(/^lowerleg/.test(n))return s+'Shank';if(/^toe/.test(n))return s+'Toe';if(/^foot/.test(n))return s+'Foot';if(/^(root|pelvis|spine|breast|neck01)/.test(n))return'trunk';return'head'};
export const S=17.48,FLOOR=-8.18;
const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],mul=(a,k)=>[a[0]*k,a[1]*k,a[2]*k],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],len=a=>Math.hypot(...a),nz=a=>{const l=len(a)||1;return mul(a,1/l)},lerp=(a,b,t)=>add(a,mul(sub(b,a),t)),perp=(v,u)=>sub(v,mul(u,dot(v,u)));
const step=(a,b,x)=>{x=Math.max(0,Math.min(1,(x-a)/(b-a)));return x*x*(3-2*x)},smax=(a,b,k=.25)=>{const h=Math.max(0,k-Math.abs(a-b))/k;return Math.max(a,b)+h*h*k*.25};
const basis=(d,n)=>{d=nz(d);n=nz(perp(n,d));return[d,n,cross(d,n)]};
const rot=(A,B)=>[0,1,2].map(i=>[0,1,2].map(j=>B[0][i]*A[0][j]+B[1][i]*A[1][j]+B[2][i]*A[2][j]));
const app=(R,p)=>[dot(R[0],p),dot(R[1],p),dot(R[2],p)],mm=(A,B)=>A.map(r=>[0,1,2].map(j=>r[0]*B[0][j]+r[1]*B[1][j]+r[2]*B[2][j]));
export const axis=(a,t)=>{const [x,y,z]=nz(a),c=Math.cos(t),s=Math.sin(t),k=1-c;return[[c+x*x*k,x*y*k-z*s,x*z*k+y*s],[y*x*k+z*s,c+y*y*k,y*z*k-x*s],[z*x*k-y*s,z*y*k+x*s,c+z*z*k]]};
const quat=R=>{const t=R[0][0]+R[1][1]+R[2][2];let q;if(t>0){const s=Math.sqrt(t+1)*2;q=[(R[2][1]-R[1][2])/s,(R[0][2]-R[2][0])/s,(R[1][0]-R[0][1])/s,s/4]}else{const i=R[0][0]>R[1][1]&&R[0][0]>R[2][2]?0:R[1][1]>R[2][2]?1:2,j=(i+1)%3,k=(i+2)%3,s=Math.sqrt(1+R[i][i]-R[j][j]-R[k][k])*2;q=[0,0,0,(R[k][j]-R[j][k])/s];q[i]=s/4;q[j]=(R[j][i]+R[i][j])/s;q[k]=(R[k][i]+R[i][k])/s}return q};
// two-bone chain; p = where the middle joint bends to
function ik(a,c,l1,l2,p){let v=sub(c,a),d=len(v);const short=d>(l1+l2)*.998;d=Math.max(Math.min(d,(l1+l2)*.998),Math.abs(l1-l2)*1.05);const u=nz(v);const x=(l1*l1-l2*l2+d*d)/(2*d),h=Math.sqrt(Math.max(0,l1*l1-x*x));p=nz(perp(p,u));return{m:add(add(a,mul(u,x)),mul(p,h)),c:add(a,mul(u,d)),p,u,miss:short?len(sub(c,add(a,mul(u,d)))):0}}
// how far the front of the trunk and head reaches from the line of the joints, by height
const FRONT=[[-1.5,1.2],[0,1.35],[1,1.4],[2.25,1.42],[3,1.36],[3.75,1.65],[4.5,1.86],[5.25,1.62],[6,1.32],[6.8,1.2],[7.3,1.6],[8.25,1.72],[9,1.4],[9.7,.3],[10.6,-1.5]];
const front=y=>{if(y<=-1.5)return 1.2;if(y>=10.6)return -9;let i=1;while(FRONT[i][0]<y)i++;const [a,b]=[FRONT[i-1],FRONT[i]];return a[1]+(b[1]-a[1])*(y-a[0])/(b[0]-a[0])};

/** How the hands hold things. grip: over / under / neutral / flat / ball; w = half distance of the hands; flare = elbows to the side; place = where a bar rests. */
export const HOLD={
 backSquat:{grip:'over',w:3.3,place:'back',flare:.35},isoSquatPins:{grip:'over',w:3.3,place:'back',flare:.35},hipThrust:{grip:'over',w:2.7,place:'hips',flare:.5},
 romanianDeadlift:{grip:'over',w:2.35},isoMidThighPull:{grip:'over',w:2.35},barbellRow:{grip:'over',w:2.7,flare:.35},trapBarDeadlift:{grip:'neutral',w:2.7,place:'trap'},trapBarJump:{grip:'neutral',w:2.7,place:'trap'},
 barbellBenchPress:{grip:'over',w:3.2,flare:1.1,chest:1},overheadPress:{grip:'over',w:2.7,flare:.35},pushPress:{grip:'over',w:2.7,flare:.35},
 dumbbellBenchPress:{grip:'over',w:3.2,flare:1.1,chest:1},chestFly:{grip:'neutral',w:3.0,flare:1.5},inclineDumbbellPress:{grip:'over',w:2.9,flare:.8},dumbbellShoulderPress:{grip:'over',w:2.8,flare:.8},
 lyingLegCurl:{grip:'flat',w:2.6,flare:2.5},bicepsCurl:{grip:'under',w:2.45},hammerCurl:{grip:'neutral'},lateralRaise:{grip:'neutral'},overheadTricepsExtension:{grip:'neutral',w:1.6},
 pullUp:{grip:'over',w:3.3,flare:1.2,place:'hang'},underhandChinUp:{grip:'under',w:2.0,flare:.15,place:'hang'},invertedRow:{grip:'over',w:2.9,flare:.8,place:'hang'},
 latPulldown:{grip:'over',w:3.2,flare:1.1,bar:3.7},tricepsPushdown:{grip:'over',w:1.05,flare:.1,bar:1.5},seatedCableRow:{grip:'neutral',w:.75,bar:.9},facePull:{grip:'neutral',w:1.3,flare:1.6,bar:0},cableWoodchop:{grip:'neutral',both:1},pallofPress:{grip:'neutral',w:.45,cable:1},bandPullApart:{grip:'over'},
 dips:{grip:'neutral',w:2.7,place:'parallel',flare:.25},rollout:{grip:'over',w:1.0,place:'wheel'},
 pushUp:{grip:'flat',w:2.9,flare:.9},plyoPushUp:{grip:'flat',w:2.9,flare:.9},closeGripPushUp:{grip:'flat',w:1.7,flare:.3},frontPlank:{grip:'flat',w:2.0},birdDog:{grip:'flat',w:2.0},gluteBridge:{grip:'flat',w:2.9},sidePlank:{grip:'flat',only:'l'},copenhagenPlank:{grip:'flat',only:'l'},
 gobletSquat:{grip:'ball',flare:.35},medBallChestPass:{grip:'ball',flare:.6},medBallSlam:{grip:'ball',flare:.3},rotationalThrow:{grip:'ball'},kettlebellSwing:{grip:'over',w:.42,bell:1,stance:2.1},suitcaseCarry:{grip:'neutral',w:2.7,bell:1},
};
const HANG={grip:'neutral',w:2.75}; // dumbbells beside the body
export const palm=J=>{const a=J['l-hand'],b=J['l-finger-2-1'],c=J['l-finger-5-1'];return nz(cross(sub(c,a),sub(b,a)))};
export const handFrame=J=>{const w=J['l-hand'],kn=mul(add(add(J['l-finger-2-1'],J['l-finger-3-1']),J['l-finger-5-1']),1/3),h=nz(sub(kn,w)),a=nz(perp(sub(J['l-finger-2-1'],J['l-finger-5-1']),h)),p0=palm(J),p=nz(perp(perp(p0,h),a));return{h,a,p,grip:sub(add(add(w,mul(h,len(sub(kn,w))*.96)),mul(p,.36)),w)}};
export function makeRig(J){const m=(s,p)=>s=='l'?p:[-p[0],p[1],p[2]],g=n=>J['l-'+n],pel=[0,1.085,-.02],HF=handFrame(J),L=[1,0,0],UP=[0,1,0];
 return function pose(id,P,list=[],view='side',o={}){let r=solve(id,P,list,view,o);for(let i=0;i<9&&len(r.gap)>.02;i++)r=solve(id,P,list,view,{...o,give:add(o.give??[0,0,0],r.gap),...(o={...o,give:add(o.give??[0,0,0],r.gap)})});return r};
 function solve(id,P,list,view,o){const give=o.give??[0,0,0];let gap=[0,0,0];
  const side=view=='side',out={},items=[],spec=o.hold??HOLD[id]??(list.some(e=>e.kind=='dumbbell')?HANG:{}),report={miss:0,twist:0};
  const W=([x,y],lat=0)=>side?[lat,y*S+FLOOR,x*S]:[x*S,y*S+FLOOR,lat],pt=(n,lat)=>W(P[n],lat);
  const kinds=k=>list.filter(e=>e.kind==k),blocks=list.filter(e=>['mat','box','bench'].includes(e.kind)),bar=list.find(e=>e.kind=='barbell'),high=blocks.find(e=>e.c[1]>.6&&e.s[1]<.05);
  const top=e=>(e.c[1]+e.s[1]/2)*S+FLOOR,spanOf=e=>[(e.c[0]-e.s[0]/2)*S,(e.c[0]+e.s[0]/2)*S];
  const lift=id=='sidePlank'?1:0,moves=spec.place=='hang'||spec.grip=='flat'&&!spec.only&&id!='gluteBridge'&&id!='lyingLegCurl',pv=add(pt('pelvis'),moves?give:[0,lift*.45,0]),nk=add(pt('neck'),moves?give:[0,lift*1.25,0]),up0=nz(sub(nk,pv));let R0=side?rot(basis(UP,L),basis(up0,L)):rot(basis(UP,[0,0,1]),basis(up0,[0,0,1]));
  // a throw or a chop turns the trunk with the hands
  if(!side&&(spec.both||spec.grip=='ball')){const x=(P.leftWrist[0]+(spec.both?P.leftWrist[0]:P.rightWrist[0]))/2;R0=mm(axis(up0,Math.max(-1,Math.min(1,x/.3))*.6),R0)}
  // what the back lies on
  if(side&&app(R0,[0,0,1])[1]>.6){let need=0;for(const e of[...blocks.filter(e=>e!=high),{c:[0,0],s:[99,0]}]){const [a,b]=spanOf(e),lo=Math.max(a,Math.min(pv[2],nk[2])),hi=Math.min(b,Math.max(pv[2],nk[2]));if(hi-lo<.8)continue;for(const z of[lo+.3,hi-.3]){const t=(z-pv[2])/(nk[2]-pv[2]||1),y=pv[1]+(nk[1]-pv[1])*t;if(y+1.6>top(e))need=Math.max(need,top(e)+1.0-y)}}pv[1]+=need;nk[1]+=need;}
  const frame=()=>({T:p=>add(app(R0,sub(p,pel)),pv),inv:q=>{const d=sub(q,pv);return add([0,1,2].map(i=>R0[0][i]*d[0]+R0[1][i]*d[1]+R0[2][i]*d[2]),pel)}});let F=frame();
  // a fixed bar stays, the body keeps clear of it
  let shift=[0,0,0];if(spec.place=='hang'&&high){const l=F.inv(W(high.c)),need=smax(0,front(l[1])+.24-l[2],.5);shift=mul(app(R0,[0,0,1]),-need);pv.splice(0,3,...add(pv,shift));nk.splice(0,3,...add(nk,shift));F=frame()}
  const T=F.T,fw=app(R0,[0,0,1]),lat=app(R0,L),up=app(R0,UP);out.trunk=[R0,pel,pv];
  const hu=nz(sub(pt('head'),pt('neck'))),Rh=side?rot(basis(UP,L),basis(hu,L)):rot(basis(UP,[0,0,1]),basis(hu,[0,0,1])),nb=[0,6.55,-.05];out.head=[Rh,nb,T(nb)];
  const support=(x,y)=>{let f=FLOOR;for(const e of blocks){const [a,b]=spanOf(e);if(e!=high&&x>a-.4&&x<b+.4&&top(e)<y+.9)f=Math.max(f,top(e))}return f};
  // ---- legs
  const legs={};for(const s of sides){const k=s=='l'?1:-1,N=s=='l'?'left':'right',h0=m(s,g('upper-leg')),n0=m(s,g('knee')),a0=m(s,g('ankle')),b0=m(s,g('foot-1')),h=T(h0),sp=o.spread??spec.stance??1.25;
   const hangs=spec.place=='hang'&&pt('leftAnkle')[1]>FLOOR+2,off=hangs?add(shift,give):[0,0,0];const an=add(pt(N+'Ankle',k*sp),off),kn=add(pt(N+'Knee',side?k*(sp+.1):0),off);
   const u=nz(sub(an,h)),bend=side?add(perp(sub(kn,h),u),add(mul(fw,.12),[k*.04,0,0])):lerp(fw,add(perp(sub(kn,h),u),mul(fw,1.6)),step(.3,.7,up[1]));
   const q=ik(h,an,len(sub(n0,h0)),len(sub(a0,n0)),bend);const n=cross(q.p,q.u),ln=nz(add(n,mul(L,.6)));
   const nn=side?ln:n;out[s+'Thigh']=[rot(basis(sub(n0,h0),L),basis(sub(q.m,h),nn)),h0,h];out[s+'Shank']=[rot(basis(sub(a0,n0),L),basis(sub(q.c,q.m),nn)),n0,q.m];
   const A=q.c;let Rf=[[1,0,0],[0,1,0],[0,0,1]],Rt=Rf;
   if(side){const to=add(pt(N+'Toe',k*sp),off),he=add(pt(N+'Heel',k*sp),off),f=sub(to,add(pt(N+'Ankle',k*sp),off)),pitch=(y,z,c=0)=>{let t=Math.atan2(-y,z);if(t<-2.2)t+=2*Math.PI;return t},rest=pitch(-.039,.112);
    // angles about the side axis; the heel is up and the toes are on something: the toes stay down and the foot bends at the ball
    let foot=pitch(f[1],f[2])-rest,bend=0;const base=support(to[2],to[1]),w=step(.2,1.3,he[1]-to[1])*(1-step(.2,2,to[1]-base));
    if(w>0){const ball=[A[0],base+.2,to[2]-.95],fd=sub(ball,A),r0=sub(b0,a0),f2=pitch(fd[1],fd[2])-pitch(r0[1],r0[2]);foot+=(f2-foot)*w*(1-step(1.6,2.1,foot));bend=Math.min(Math.max(0,foot),1.35)*(1-step(1.7,2.3,foot))*w}
    Rf=axis(L,foot);Rt=axis(L,foot-bend)}
   else{const sh=rot(basis(sub(a0,n0),L),basis(sub(q.c,q.m),nn));Rf=Rt=mixR(Rf,sh,Math.max(step(.05,.1,Math.abs(P[N+'Toe'][0]-P[N+'Ankle'][0])),step(1.2,3,A[1]-FLOOR),1-step(.3,.7,up[1])))}
   out[s+'Foot']=[Rf,a0,A];out[s+'Toe']=[Rt,b0,add(app(Rf,sub(b0,a0)),A)];legs[s]={h,k:q.m,a:A}}
  // on the way down a press ends over the middle of the chest, not over the face
  const chest=c=>{if(!spec.chest)return c;const l=F.inv(c);return T([l[0],l[1]-1.75*(1-step(1.6,5.2,l[2])),l[2]])};
  // ---- a bar in the hands
  let hold=null;const clear=c=>{let l=F.inv(c);l=[l[0],l[1],smax(l[2],front(l[1])+.26,.3)];c=T(l);for(const s of sides)for(const [a,b,r]of[[legs[s].h,legs[s].k,1.12],[legs[s].k,legs[s].a,.75]]){const e=[0,b[1]-a[1],b[2]-a[2]],v=[0,c[1]-a[1],c[2]-a[2]],t=Math.max(0,Math.min(1,dot(v,e)/dot(e,e))),d=sub(v,mul(e,t)),q=len(d),want=smax(q,r+.2,.3);if(want>q+1e-4){const n=dot(d,add(fw,[0,0,.5]))<0?nz(add(mul(d,.2),[0,0,1])):nz(d);c=add(c,mul(n,want-q))}}return[0,c[1],c[2]]};
  if(bar){hold=spec.place=='back'?T([0,6.05,-1.22]):spec.place=='hips'?T([0,.55,1.72]):spec.place=='trap'?add(W(bar.c),give):clear(chest(add(W(bar.c),give)))}
  else if(spec.place=='hang'&&high)hold=W(high.c);
  else if(spec.place=='wheel'){const e=kinds('ball')[0];hold=[0,support(e.c[0]*S,e.c[1]*S+FLOOR)+e.s[0]*S,e.c[0]*S]}
  else if(spec.bar!=null){const e=kinds('cable')[0],w=W(e.c);hold=clear(add(w,give))}
  else if(spec.bell&&spec.w<1){const w=pt('rightWrist');const l=F.inv(add(add(w,give),mul(nz(sub(w,pt('rightElbow'))),.8)));l[2]=smax(l[2],front(l[1])*step(-.4,.9,l[1])+.35,.4);hold=T([0,l[1],l[2]])}
  else if(spec.cable)hold=clear(add(add(pt('rightWrist'),give),[0,0,.8]));
  let ball=null;if(spec.grip=='ball'){const e=kinds('ball')[0]??kinds('weight')[0];if(e){const r=e.s[0]*S;let c=add(W(e.c,side?0:2.6),give);const l=F.inv(c);l[2]=smax(l[2],front(l[1])+r+.05,.4);c=side?T([0,l[1],l[2]]):c;ball={c,r};items.push({t:'ball',c,r})}}
  // ---- arms
  const hands={};for(const s of sides){const k=s=='l'?1:-1,N=s=='l'?'left':'right',s0=m(s,g('shoulder')),e0=m(s,g('elbow')),w0=m(s,g('hand')),c0=m(s,g('clavicle')),l1=len(sub(e0,s0)),l2=len(sub(w0,e0)),h0=m(s,HF.h),a0=m(s,HF.a),p0=m(s,HF.p),G0=m(s,HF.grip);
   const mine=!spec.only||spec.only==s,grip=mine?spec.grip:undefined,near=!side&&{};
   const wl=spec.w??2.35;let wr=pt(N+'Wrist',side?k*wl:0),el=pt(N+'Elbow',side?k*2.2:0),shd=pt(N+'Shoulder',side?k*2.1:0);
   if(!side){const far=(a,b,l)=>{const q=Math.hypot(a[0]-b[0],a[1]-b[1]);return Math.sqrt(Math.max(0,l*l*.97-q*q))*step(0,.12,1-q/l)};el[2]=far(shd,el,.186*S);wr[2]=el[2]+far(el,wr,.146*S)}
   // straight arms swing at shoulder height from the front to the sides
   if(id=='bandPullApart'){const x=Math.min(Math.abs(wr[0]),7.6);wr=[k*x,shd[1]-.3,Math.sqrt(Math.max(0,8.3**2-Math.max(0,x-2.1)**2))];el=[k*(x*.5+1.9),shd[1]-1,wr[2]*.5-.3]}
   // the forearm goes down behind the head
   if(id=='overheadTricepsExtension'){const t=1-Math.max(0,Math.min(1,(P[N+'Wrist'][1]-.87)/.27)),e=add(shd,[0,3.1,.55]),g2=t*2.25;el=e;wr=add(e,[0,2.5*Math.cos(g2),-2.5*Math.sin(g2)])}
   if(!bar)wr=chest(wr);if(id=='lyingLegCurl')wr=[k*2.6,wr[1],shd[2]+2.3];
   wr=add(wr,spec.place=='hang'?[0,0,0]:shift);
   let sh=T(s0);const reach=sub(hold?[k*wl,hold[1],hold[2]]:wr,sh),raise=step(-.1,1,dot(nz(reach),up)),fwd=dot(nz(reach),fw);
   const rc=mm(mm(axis(app(R0,[0,0,1]),k*raise*.42),axis(up,-k*fwd*.16)),R0);out[s+'Clav']=[rc,c0,T(c0)];sh=add(app(rc,sub(s0,c0)),T(c0));
   // where the elbow points: as drawn, a little to the side, otherwise back and down
   const ud=nz(sub(wr,shd)),drawn=perp(sub(el,lerp(shd,wr,.5)),ud),amount=len(drawn),side0=cross(lat,ud);let pole=add(add(drawn,mul(lat,k*(spec.flare??.12)*(amount+.35))),mul(add(side0,mul(app(R0,[0,-.6,-.8]),1-len(side0))),.3));
   if(spec.place=='hang')pole=add(mul(lat,k*(spec.flare??.2)),add(mul(up,-.8),mul(fw,grip=='under'?.35:0)));
   let target=wr,fd=nz(sub(wr,el)),Rw=null,q=null;const centre=ball?ball.c:hold;
   for(let i=0;i<6;i++){if(grip=='flat'){const y=support(side?wr[2]:wr[0],wr[1])+.36+Math.max(0,P[N+'Wrist'][1]-.032)*S;target=[wr[0],y,wr[2]];if(!moves){const dy=y-sh[1],lim=Math.sqrt(Math.max(1,((l1+l2)*.985)**2-dy*dy)),hd=[target[0]-sh[0],0,target[2]-sh[2]],hl=len(hd);if(hl>lim)target=[sh[0]+hd[0]*lim/hl,y,sh[2]+hd[2]*lim/hl]}const flat=[fd[0],0,fd[2]],h=side?(len(flat)>.8?nz(flat):nz(add([0,0,id=='gluteBridge'?-1:1],[k*.12,0,0]))):len(flat)>.6?nz(flat):[0,0,1];Rw=rot([h0,a0,p0],triad(h,nz(cross([0,-1,0],h)),[0,-1,0],h0,a0,p0));if(id=='gluteBridge')Rw=rot([h0,a0,p0],triad([0,0,1],null,[0,-1,0],h0,a0,p0))}
     else if(ball&&mine){const n=mul(L,-k),h=nz(perp(add(mul(fd,1),[0,.25,.1]),n));Rw=rot([h0,a0,p0],triad(h,null,n,h0,a0,p0));target=sub(add(ball.c,mul(n,-(ball.r+.12))),app(Rw,add(mul(h0,.75),mul(p0,.16))))}
     else if(grip){let a=grip=='over'?mul(L,-k):grip=='under'?mul(L,k):spec.place=='parallel'?[0,0,1]:spec.place=='trap'?[0,0,1]:nz(cross(fd,side?L:lat));if(!side&&grip=='over')a=[0,1,0];if(!side&&grip=='neutral'&&!spec.both&&!spec.cable)a=nz(add(cross(fd,L),[0,0,fd[0]**4]));if(spec.place=='hips'||spec.place=='back')a=mul(L,-k);
      const h=nz(perp(fd,a));Rw=rot([h0,a0,p0],triad(h,a,null,h0,a0,p0));let c=null;if(hold){c=[k*wl,hold[1],hold[2]];if(spec.place=='trap')c=[k*wl,hold[1],hold[2]]}else if(spec.place=='parallel')c=[k*wl,high.c[1]*S+FLOOR,high.c[0]*S];else if(spec.both){const w=pt('leftWrist');c=[w[0]+give[0],w[1]+k*.38+give[1],2.4+give[2]]}
      target=c?sub(c,app(Rw,G0)):wr}
     q=ik(sh,target,l1,l2,pole);fd=nz(sub(q.c,q.m))}
   const pulls=(hold&&spec.place!='back'&&spec.place!='hips')||ball&&mine||grip=='flat'||spec.both;if(pulls&&q.miss>0){const d=sub(target,q.c);gap=add(gap,mul(d,moves?.3:-.3))}report.miss=Math.max(report.miss,pulls||hold?q.miss:0);const n=cross(q.p,q.u),nr=nz(cross(sub(e0,s0),sub(w0,e0)));
   out[s+'Upper']=[rot(basis(sub(e0,s0),nr),basis(sub(q.m,sh),n)),s0,sh];const Rf=rot(basis(sub(w0,e0),nr),basis(sub(q.c,q.m),n)),d0=nz(sub(w0,e0)),v0=nz(perp(a0,d0));
   if(!Rw)Rw=mm(axis(fd,k*.0),Rf);const v1=app(Rf,v0),v2=nz(perp(app(Rw,v0),fd)),tw=Math.atan2(dot(cross(v1,v2),fd),dot(v1,v2));report.twist=Math.max(report.twist,Math.abs(tw));
   const at=t=>mm(axis(fd,tw*t),Rf),mid=lerp(e0,w0,.5);out[s+'Fore']=[at(.22),e0,q.m];out[s+'Fore2']=[at(.72),mid,lerp(q.m,q.c,.5)];out[s+'Hand']=[Rw,w0,q.c];
   hands[s]={grip:add(q.c,app(Rw,G0)),a:nz(app(Rw,a0)),fd,closed:ball?.25:grip=='flat'?0:grip?1:.22,elbow:q.m}}
  // ---- equipment
  const cyl=(a,b,r,mat,x)=>items.push({t:'cyl',a,b,r,m:mat,x});const cen=hold;
  const at=x=>[x,cen[1],cen[2]];
  if(bar){if(spec.place=='trap'){const y=cen[1],z=cen[2],p=[[2.7,1.5],[1.3,3.3],[-1.3,3.3],[-2.7,1.5],[-2.7,-1.5],[-1.3,-3.3],[1.3,-3.3],[2.7,-1.5]].map(([a,b])=>[a,y,z+b]);p.forEach((a,i)=>cyl(a,p[(i+1)%8],.15,'steel'));for(const x of[-1,1]){cyl([x*2.7,y,z],[x*7.2,y,z],.15,'steel');plates(x,y,z)}}else{cyl(at(-7.4),at(7.4),.15,'steel');for(const x of[-1,1])plates(x,cen[1],cen[2])}}
  function plates(x,y,z){const r=bar.s[0]*S;cyl([x*5.6,y,z],[x*6.02,y,z],r,'dark',x);cyl([x*6.1,y,z],[x*6.45,y,z],r*.78,'lime',x)}
  if(spec.place=='hang'){cyl(at(-6),at(6),.17,'steel')}
  if(id=='invertedRow')for(const x of[-1,1])cyl(at(x*5.8),[x*5.8,FLOOR,cen[2]],.17,'steel');if(spec.place=='parallel')for(const x of[-1,1])for(const z of[-3.6,2.6])cyl([x*wOf(),high.c[1]*S+FLOOR,high.c[0]*S+z],[x*wOf(),FLOOR,high.c[0]*S+z],.17,'steel');
  if(spec.place=='parallel')for(const x of[-1,1])cyl([x*wOf(),high.c[1]*S+FLOOR,high.c[0]*S-4],[x*wOf(),high.c[1]*S+FLOOR,high.c[0]*S+3],.17,'steel');function wOf(){return spec.w}
  if(spec.place=='wheel'){cyl(at(-1.7),at(1.7),.13,'steel');cyl(at(-.28),at(.28),kinds('ball')[0].s[0]*S,'dark')}
  if(spec.bar!=null){const e=kinds('cable')[0];if(spec.bar){cyl(at(-spec.bar),at(spec.bar),.13,'steel');cyl(W(e.a),cen,.05,'steel')}else for(const s of sides)cyl(add(cen,[0,0,1.6]),hands[s].grip,.09,'dark');if(!spec.bar)cyl(W(e.a),add(cen,[0,0,1.6]),.05,'steel')}
  if(spec.cable)cyl([-11,cen[1],cen[2]],cen,.05,'steel'),cyl(at(-.8),at(.8),.13,'steel');
  if(spec.both){const e=kinds('cable')[0],c=lerp(hands.l.grip,hands.r.grip,.5);cyl([e.a[0]*S,e.a[1]*S+FLOOR,2.4],c,.05,'steel');cyl(add(c,[0,-.9,0]),add(c,[0,.9,0]),.12,'dark')}
  if(spec.bell){const hs=spec.w<1?sides:['r'],c=hs.length>1?lerp(hands.l.grip,hands.r.grip,.5):hands.r.grip,d=hs.length>1?hands.r.fd:[0,-1,0],ax=hands.r.a,w=.75,A=add(c,mul(ax,-w)),B=add(c,mul(ax,w)),q=add(c,mul(d,1.45));cyl(A,B,.14,'dark');cyl(A,add(q,mul(ax,-.6)),.14,'dark');cyl(B,add(q,mul(ax,.6)),.14,'dark');items.push({t:'ball',c:q,r:1.0})}
  if(id=='bandPullApart')cyl(hands.l.grip,hands.r.grip,.1,'band');
  const bells=kinds('dumbbell');if(id=='overheadTricepsExtension')bells.push({...bells[0],side:'left'});for(const e of bells){const h=hands[e.side=='left'?'l':'r'],ax=h.a,p=x=>add(h.grip,mul(ax,x));cyl(p(-.75),p(.75),.13,'steel');for(const x of[-1,1])cyl(p(x*.6),p(x*1.2),.55,'dark')}
  if(id!='bandPullApart')for(const e of kinds('band'))cyl(W(e.a,side?-1.9:0),W(e.c,side?-1.9:0),.12,'band'),side&&cyl(W(e.a,1.9),W(e.c,1.9),.12,'band'),side&&cyl(W(e.c,-1.9),W(e.c,1.9),.2,'band');
  for(const e of kinds('cable'))if(spec.bar==null&&!spec.both&&id!='inclineDumbbellPress')cyl(W(e.a),W(e.c),.06,'steel');
  if(id=='legPress'){items.push({t:'slab',from:T([0,.2,-1.15]),to:T([0,8.6,-1.15]),n:fw});const h=pt('leftHeel'),t=pt('leftToe'),d=nz(sub(t,h)),n=nz(cross(d,L)),o=mul(n,-.12);items.push({t:'slab',from:add(add(h,mul(d,-1)),o),to:add(add(t,mul(d,1)),o),n})}
  for(const e of blocks){if(e==high||id=='broadJump'&&e.s[0]<.02||high&&e.kind=='box')continue;if(e.kind=='box'&&bar&&e.c[1]>.5){for(const x of[-1,1])cyl([x*4.6,FLOOR,cen[2]],[x*4.6,cen[1]-.32,cen[2]],.22,'dark');continue}
   let [a,b]=spanOf(e);if(id=='inclineDumbbellPress')items.push({t:'slab',from:T([0,.6,-1.12]),to:T([0,9.0,-1.12]),n:fw});
   items.push({t:e.kind,a,b,top:top(e),h:e.s[1]*S,side})}
  const dq=new Float32Array(BONES.length*8);BONES.forEach((b,i)=>{const [R,p0,p1]=out[b],q=quat(R),t=sub(p1,app(R,p0)),[x,y,z,w]=q,[a,c,d]=t;dq.set([x,y,z,w,.5*(a*w+c*z-d*y),.5*(-a*z+c*w+d*x),.5*(a*y-c*x+d*w),.5*(-a*x-c*y-d*z)],i*8)});
  return{gap,dq,out,items,hands,hold,report,front:l=>front(l),inv:F.inv,legs}}}
// orthonormal [h,a,p] with the handedness of the resting hand; missing one is worked out
function triad(h,a,p,h0,a0,p0){const s=dot(cross(h0,a0),p0)<0?-1:1;if(!p)p=mul(cross(h,a),s);else a=mul(cross(p,h),s);return[h,a,p]}
const mixR=(A1,B1,t)=>{const q1=quat(A1),q2=quat(B1),s1=q1.reduce((a,x,i)=>a+x*q2[i],0)<0?-1:1;return fromQ(q1.map((x,i)=>x*(1-t)+s1*q2[i]*t))};
const fromQ=q=>{const l=Math.hypot(...q),[x,y,z,w]=q.map(v=>v/l);return[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]};
