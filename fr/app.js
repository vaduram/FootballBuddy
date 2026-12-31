import * as T from '../vendor/three.module.min.js';
const $ = s => document.querySelector(s), calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
const bytes = s => Uint8Array.from(atob(s), c => c.charCodeAt(0)), json = f => fetch(f).then(r => r.json());
const KINDS = [ // name, what you get, [part, motion, speed, muscles to light, turn]
  ['Salle','Tu choisis la partie du corps et le nombre de minutes. L’app compose les exercices et propose la charge suivante.',[['Jambes','backSquat'],['Dos','pullUp'],['Pectoraux','barbellBenchPress'],['Épaules','overheadPress'],['Gainage','rollout']]],
  ['Course','Tu choisis ce que tu veux améliorer. La montre te tape sur le poignet quand il faut accélérer ou ralentir.',[['Endurance','run',.85],['Vitesse maximale','run',1.2],['Sprints répétés','run',1.1],['Récupération','run',.65]]],
  ['À la maison','15 à 20 minutes, même sans aucun matériel.',[['Chevilles','singleLegCalfRaise'],['Genoux','splitSquat'],['Aine','sideLyingAdduction'],['Hanches','gluteBridge']]],
  ['Mobilité','Une courte routine pour la zone que tu veux détendre. Après un match ou le soir, par exemple.',[['Hanches','standing',1,['glutes','abductors'],2.6],['Aine','standing',1,['adductors'],.35],['Arrière des cuisses','standing',1,['hamstrings'],2.75],['Mollets','standing',1,['calves'],2.75]]]];
const SCREENS = [['today','Aujourd’hui','Entraînement, repos ou récupération, et pourquoi.'],['sleepstages','Sommeil','Comment tu as dormi par rapport à ta nuit habituelle.'],['recovery','Récupération','Ta fréquence cardiaque au repos et si elle est dans ta plage habituelle.']];
const WEEK = [['Sam','Match','Lance-le sur la montre et joue. À la mi-temps et lors d’un remplacement, un toucher suffit.',7.8,0x2360c8],['Dim','Récupération','Vélo tranquille, natation ou mobilité. Ou rien du tout.',1.6,0xf3f5f0],['Lun','Journée légère','Deux jours après le match, seulement de la technique et du ballon.',2.8,0xf3f5f0],['Mar','Séance la plus dure','Avec l’équipe, puis les jambes à la salle. Le match est dans quatre jours.',6,0x17382a],['Mer','Mobilité','Une courte routine pour la zone de ton choix.',2.2,0xf3f5f0],['Jeu','Entraînement d’équipe','Commence par l’échauffement FIFA 11+. Note ensuite à quel point c’était dur.',4.6,0x17382a],['Ven','Veille de match','15 minutes de mobilité au maximum et au lit tôt.',1.2,0xf3f5f0],['Sam','Prochain match','Repas, boisson et échauffement selon l’heure du coup d’envoi.',7.8,0x2360c8]];
let kind = 0, part = 0, screen = 0, day = 0, since = -9, from = 0, auto = !calm;

const gl = $('#gl'), R = new T.WebGLRenderer({canvas: gl, antialias: true, alpha: true});
R.setScissorTest(true); R.toneMapping = T.NoToneMapping;
const env = (() => { // a small photo studio: three soft boxes
  const s = new T.Scene(); s.background = new T.Color(0x59615c);
  for (const [x,y,z,w,h,i] of [[-6,5,4,5,7,7],[7,2,3,2,8,5],[0,8,-2,8,4,4]]) { const m = new T.Mesh(new T.PlaneGeometry(w,h), new T.MeshBasicMaterial({color: new T.Color(i,i,i), side: 2})); m.position.set(x,y,z); m.lookAt(0,0,0); s.add(m); }
  return new T.PMREMGenerator(R).fromScene(s, .03).texture;
})();

/* The app's own body: dual quaternion skinning and the muscle map */
const VS = n => `attribute vec4 bones,weights;attribute vec3 fist,fistn;attribute vec2 tuv;uniform vec4 dq[${n*2}];uniform vec2 grip;varying vec3 vn,vp;varying vec2 vt;
void main(){vec4 a=vec4(0.),b=vec4(0.),r=dq[int(bones.x)*2];for(int i=0;i<4;i++){int k=int(bones[i]);float w=weights[i];vec4 q=dq[k*2];if(dot(q,r)<0.)w=-w;a+=w*q;b+=w*dq[k*2+1];}
float l=length(a);a/=l;b/=l;float g=position.x>0.?grip.x:grip.y;vec3 p=mix(position,fist,g),m=mix(normal,fistn,g);p+=2.*cross(a.xyz,cross(a.xyz,p)+a.w*p);p+=2.*(a.w*b.xyz-b.w*a.xyz+cross(a.xyz,b.xyz));m+=2.*cross(a.xyz,cross(a.xyz,m)+a.w*m);
vp=p;vn=m;vt=tuv;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`;
const FS = `varying vec3 vn,vp;varying vec2 vt;uniform sampler2D ids,relief;uniform vec3 pal[33];uniform vec3 key,rimc;
vec3 pick(vec2 p){int i=int(texture2D(ids,(floor(p)+.5)/1024.).r*255.+.5);return pal[i>32?32:i];}
void main(){vec2 q=vt*1024.-.5,f=fract(q),o=floor(q);vec3 c=mix(mix(pick(o),pick(o+vec2(1,0)),f.x),mix(pick(o+vec2(0,1)),pick(o+vec2(1,1)),f.x),f.y);
vec4 t=texture2D(relief,vt);float cov=smoothstep(.15,.85,t.b),h=t.a-.5;c=mix(pal[32],c,cov)*(1.-.58*t.g)*(1.+.75*h*cov);
vec3 n=normalize(vn),v=normalize(cameraPosition-vp),sx=dFdx(vp),sy=dFdy(vp),r1=cross(sy,n),r2=cross(n,sx);float det=dot(sx,r1);n=normalize(abs(det)*n-.022*sign(det)*(dFdx(h)*r1+dFdy(h)*r2));
vec3 l=normalize(key);float d=max(0.,dot(n,l)),u=n.y*.5+.5,rim=pow(1.-max(0.,dot(n,v)),3.),sp=pow(max(0.,dot(n,normalize(l+v))),22.);
vec3 z=c*(.30+.30*u)+c*d*1.02+.16*sp*(.35+cov)+rimc*rim*.42;gl_FragColor=vec4(pow(z,vec3(1./2.2)),1.);}`;

async function figure() {
  const [B, M] = await Promise.all([json('../body.json'), json('../motions.json')]);
  const raw = await new Response(new Blob([bytes(B.data)]).stream().pipeThrough(new DecompressionStream('deflate'))).arrayBuffer();
  const n = B.vertices, g = new T.BufferGeometry(); let at = 0;
  const take = (C, c, w, prev) => { const len = c*C.BYTES_PER_ELEMENT, s = w*C.BYTES_PER_ELEMENT, k = len/s, u = new Uint8Array(raw, at, len), o = new Uint8Array(len); at += len; for (let b=0;b<s;b++) for (let i=0;i<k;i++) o[i*s+b] = u[b*k+i];
    const a = new C(o.buffer); if (prev === 1) for (let i=w;i<c;i++) a[i] += a[i-w]; else if (prev) for (let i=0;i<c;i++) a[i] += prev[i]; return a; }; // web/mkbody.mjs
  const v3 = (a, k) => { const r = new Float32Array(n*3); for (let i=0;i<n;i++) for (let j=0;j<3;j++) r[i*3+j] = a[i*4+j]/k; return new T.BufferAttribute(r, 3); };
  const pos = take(Int16Array,n*4,4,1), fist = take(Int16Array,n*4,4,pos), nor = take(Int8Array,n*4,4,1), fistn = take(Int8Array,n*4,4,nor);
  g.setAttribute('position', v3(pos,3000)); g.setAttribute('fist', v3(fist,3000));
  g.setAttribute('normal', v3(nor,127)); g.setAttribute('fistn', v3(fistn,127));
  g.setAttribute('bones', new T.BufferAttribute(take(Uint8Array,n*4,4),4)); g.setAttribute('weights', new T.BufferAttribute(take(Uint8Array,n*4,4),4,true));
  g.setAttribute('tuv', new T.BufferAttribute(take(Uint16Array,n*2,2,1),2,true)); g.setIndex(new T.BufferAttribute(take(Uint32Array,B.triangles*3,3,1),1));
  const px = take(Uint8Array, B.texture**2*4, 4), tex = soft => { const t = new T.DataTexture(px, B.texture, B.texture); t.minFilter = soft ? T.LinearMipmapLinearFilter : T.NearestFilter; t.magFilter = soft ? T.LinearFilter : T.NearestFilter; t.generateMipmaps = soft; t.anisotropy = soft ? 8 : 1; t.needsUpdate = true; return t; };
  const ids = tex(false), relief = tex(true);
  for (const e of Object.values(M.ex)) e.v = new Int16Array(bytes(e.data).buffer);
  return {B, M, g, ids, relief};
}
const FLOOR = -8.16, KIT = {steel:0x8b918c,dark:0x24332b,lime:0xc6ec45,pad:0x33443b,band:0xe2553d,mat:0xaebfa6,wood:0xc79a62};
const blob = (w, d, a=.34) => { const m = new T.Mesh(new T.PlaneGeometry(2,2), new T.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{a:{value:a}},vertexShader:'varying vec2 q;void main(){q=position.xy;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying vec2 q;uniform float a;void main(){gl_FragColor=vec4(.02,.07,.04,a*smoothstep(0.,1.,1.-length(q)));}'})); m.rotation.x = -Math.PI/2; m.scale.set(w,d,1); return m; };

function athlete(F) {
  const s = new T.Scene(), n = F.M.bones.length, kit = new T.Group(), dq = Array.from({length:n*2}, () => new T.Vector4()); s.environment = env;
  const u = {dq:{value:dq},grip:{value:new T.Vector2()},ids:{value:F.ids},relief:{value:F.relief},pal:{value:[]},key:{value:new T.Vector3()},rimc:{value:new T.Color(.75,.85,.55)}};
  const body = new T.Mesh(F.g, new T.ShaderMaterial({uniforms:u,vertexShader:VS(n),fragmentShader:FS})); body.frustumCulled = false;
  const shade = blob(5,5); shade.position.y = FLOOR+.03; s.add(body, kit, shade);
  const cross = (a,b) => [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const col = h => new T.Color(h); let shown, meshes = [];
  const V = a => new T.Vector3(...a), up = new T.Vector3(0,1,0);
  const turf = new T.Group(), track = new T.Mesh(new T.BoxGeometry(6,.3,17), new T.MeshStandardMaterial({color:0x2a5a3f,roughness:.9})), marks = [0,1,2].map(() => { const m = new T.Mesh(new T.PlaneGeometry(6,.28), new T.MeshBasicMaterial({color:0xeef5ea})); m.rotation.x = -Math.PI/2; turf.add(m); return m; }); track.position.y = FLOOR-.17; turf.add(track); s.add(turf);
  function choose(id, light, key) { shown = key; const e = {...F.M.ex[id], ...(light && {main:light, second:[]})}; turf.visible = id == 'run';
    u.pal.value = Array.from({length:33}, (_,i) => { const m = F.B.muscles[i]; return col(!m || F.B.tendons.includes(m) ? '#E9E4DA' : e.main.includes(m) ? '#F2542D' : e.second.includes(m) ? '#F6A96B' : '#A9786A'); });
    u.grip.value.set(...e.grip); kit.traverse(m => m.geometry?.dispose()); kit.clear();
    meshes = e.items.map(i => { const m = new T.Mesh(i.shape=='box' ? new T.BoxGeometry(...i.size) : i.shape=='ball' ? new T.SphereGeometry(i.size[0],32,24) : new T.CylinderGeometry(i.size[0],i.size[0],1,32), new T.MeshStandardMaterial({color:KIT[i.material],roughness:i.material=='steel'?.3:.7,metalness:i.material=='steel'?.8:0})); kit.add(m); return m; }); }
  function pose(id, time, az, light) { const key = id+(light??''); if (key != shown) choose(id, light, key); marks.forEach((m,i) => m.position.set(0,FLOOR,((8+i*5.6-time/F.M.ex.run.duration*22)%16.8+16.8)%16.8-8.4));
    const e = F.M.ex[id], v = e.v, p = (time/e.duration%1+1)%1*e.frames, i = Math.min(e.frames-1, p|0), t = p-i, bare = KINDS[kind][0]=='À la maison', a = i*e.stride, b = (i+1)%e.frames*e.stride;
    for (let k=0;k<n;k++) { const A = a+k*7, C = b+k*7, o = F.M.bones[k]; let dot = 0; for (let j=0;j<4;j++) dot += v[A+j]*v[C+j]; const r = [0,1,2,3].map(j => v[A+j]+((dot<0?-1:1)*v[C+j]-v[A+j])*t), l = Math.hypot(...r); r.forEach((_,j) => r[j] /= l);
      const c1 = cross(r,o).map((x,j) => x+r[3]*o[j]), c2 = cross(r,c1), m = [0,1,2].map(j => (v[A+4+j]+(v[C+4+j]-v[A+4+j])*t)/1000-o[j]-2*c2[j]);
      if (!k) { shade.position.x = m[0]+o[0]; shade.position.z = m[2]+o[2]; }
      dq[k*2].set(...r); dq[k*2+1].set(.5*(m[0]*r[3]+m[1]*r[2]-m[2]*r[1]),.5*(-m[0]*r[2]+m[1]*r[3]+m[2]*r[0]),.5*(m[0]*r[1]-m[1]*r[0]+m[2]*r[3]),.5*(-m[0]*r[0]-m[1]*r[1]-m[2]*r[2])); }
    let at = n*7; e.items.forEach((it,k) => { let q = it.at; if (!q) { const c = {cylinder:6,ball:3,box:9}[it.shape]; q = Array.from({length:c}, (_,j) => (v[a+at+j]+(v[b+at+j]-v[a+at+j])*t)/1000); at += c; }
      const m = meshes[k]; if (it.shape=='ball') m.position.set(...q); else if (it.shape=='cylinder') { const A = V(q), D = V(q.slice(3)).sub(A), len = D.length(); m.position.copy(A).addScaledVector(D,.5); m.scale.y = len; m.quaternion.setFromUnitVectors(up, D.normalize()); }
      else { const Y = V(q.slice(3)).normalize(), Z = V(q.slice(6)).normalize(); m.position.set(q[0],q[1],q[2]); m.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(new T.Vector3().crossVectors(Y,Z),Y,Z)); }
      m.visible = !bare || it.shape=='box'; const near = it.side*Math.sin(az) > .35; m.material.transparent = near; m.material.opacity = near ? .2 : 1; });
    u.key.value.set(Math.sin(az+.75),1.25,Math.cos(az+.75)); }
  return {s, pose, shade};
}
const lens = () => new T.PerspectiveCamera(17,1,1,600);
function look(cam, box, az, tilt, asp) { const t = Math.tan(17*Math.PI/360), d = Math.max(box[3]/t, box[4]/t/asp)*1.06; cam.position.set(box[0]+Math.sin(az)*Math.cos(tilt)*d, box[1]+Math.sin(tilt)*d, box[2]+Math.cos(az)*Math.cos(tilt)*d); cam.lookAt(box[0],box[1],box[2]); }

/* The heat map as a landscape: one column per cell */
function pitch(H) { const W = 44, L = 68, s = new T.Scene(), cam = lens(), g = new T.Group(); s.environment = env; s.environmentIntensity = .55; s.add(g);
  for (let r=0;r<4;r++) for (let c=0;c<10;c++) H[r*W+c] = Math.min(H[r*W+c], H[4*W+c]);
  for (let r=0;r<L;r++) for (let c=0;c<W;c++) H[r*W+c] = H[Math.min(L-4,Math.max(3,r))*W+Math.min(W-4,Math.max(3,c))]; // the drawn lines of the picture's edge
  const I = new T.InstancedMesh(new T.BoxGeometry(.9,1,.9), new T.MeshStandardMaterial({roughness:.55}), W*L), m = new T.Matrix4(), lo = new T.Color(0x14301f), mid = new T.Color(0x3f7a2c), hi = new T.Color(0xc4ea3c), tall = [];
  for (let r=0;r<L;r++) for (let c=0;c<W;c++) { const k = Math.min(1, Math.max(0,(H[r*W+c]-34)/104)), h = .25+Math.pow(k,2.3)*15, i = r*W+c; tall[i] = h; m.makeScale(1,h,1).setPosition(c-W/2+.5,h/2,r-L/2+.5); I.setMatrixAt(i,m); I.setColorAt(i, k<.6 ? lo.clone().lerp(mid,k/.6) : mid.clone().lerp(hi,(k-.6)/.4)); }
  g.add(I); const sun = new T.DirectionalLight(0xffffff,2); sun.position.set(-30,40,20); s.add(sun);
  const pts = [], over = (x,z) => tall[Math.min(L-1,Math.max(0,Math.floor(z+L/2)))*W+Math.min(W-1,Math.max(0,Math.floor(x+W/2)))]+.25;
  const line = (x,z,X,Z) => { const k = Math.ceil(Math.hypot(X-x,Z-z)*2); for (let i=0;i<k;i++) for (const j of [i,i+1]) { const a = x+(X-x)*j/k, b = z+(Z-z)*j/k; pts.push(a,over(a,b),b); } };
  const w = W/2-.4, l = L/2-.4; line(-w,-l,w,-l); line(-w,l,w,l); line(-w,-l,-w,l); line(w,-l,w,l); line(-w,0,w,0);
  for (const e of [-1,1]) { line(-13,e*l,-13,e*(l-10.7)); line(13,e*l,13,e*(l-10.7)); line(-13,e*(l-10.7),13,e*(l-10.7)); line(-6,e*l,-6,e*(l-3.6)); line(6,e*l,6,e*(l-3.6)); line(-6,e*(l-3.6),6,e*(l-3.6)); }
  for (let i=0;i<48;i++) { const a = i/24*Math.PI, b = (i+1)/24*Math.PI; line(Math.cos(a)*6,Math.sin(a)*6,Math.cos(b)*6,Math.sin(b)*6); }
  const lg = new T.BufferGeometry(); lg.setAttribute('position', new T.Float32BufferAttribute(pts,3)); g.add(new T.LineSegments(lg, new T.LineBasicMaterial({color:0xf4fbf0,transparent:true,opacity:.85})));
  return {s, cam, draw(t,asp,turn) { look(cam,[0,2,0,asp>1.1?25:30,asp>1.1?46:31],(asp>1.1?1.15:.5)+turn+Math.sin(t*.16)*.16,.62,asp); }}; }

const rounded = (w,h,r) => { const s = new T.Shape(), x = w/2-r, y = h/2-r, q = Math.PI/2; s.absarc(x,-y,r,-q,0); s.absarc(x,y,r,0,q); s.absarc(-x,y,r,q,2*q); s.absarc(-x,-y,r,2*q,3*q); return s; };
const slab = (w,h,r,d,mat,b=.12) => { const g = new T.ExtrudeGeometry(rounded(w-2*b,h-2*b,r-b),{depth:d-2*b,bevelSize:b,bevelThickness:b,bevelSegments:6,curveSegments:24}); g.translate(0,0,-d/2+b); return new T.Mesh(g,mat); };
const glass = (w,h,r,map) => { const g = new T.ShapeGeometry(rounded(w,h,r),24), p = g.attributes.position, uv = g.attributes.uv; for (let i=0;i<p.count;i++) uv.setXY(i,p.getX(i)/w+.5,p.getY(i)/h+.5); return new T.Mesh(g,new T.MeshBasicMaterial({map})); };
const photo = async f => { const b = await createImageBitmap(await (await fetch(f)).blob(),{imageOrientation:'flipY'}), t = new T.Texture(b); t.flipY = false; t.colorSpace = T.SRGBColorSpace; t.anisotropy = 8; t.generateMipmaps = true; t.needsUpdate = true; return t; };
function models(w, map) { const phone = new T.Group(), watch = new T.Group();
  const metal = (c,r=.32) => new T.MeshStandardMaterial({color:c,metalness:.9,roughness:r}), black = new T.MeshStandardMaterial({color:0x050706,roughness:.25});
  phone.add(slab(7.2,15,1.15,.82,metal(0x55605a))); const front = slab(6.98,14.78,1.05,.1,black,.04); front.position.z = .39; phone.add(front);
  const face = glass(6.7,14.5,.95,map); face.position.z = .45; phone.add(face);
  for (const [x,y,h] of [[-3.62,3.6,.9],[-3.62,2.2,.9],[3.62,2.8,1.6]]) { const b = slab(.12,h,.05,.26,metal(0x55605a),.02); b.position.set(x,y,0); phone.add(b); }
  watch.add(slab(4.1,4.9,1.25,1.1,metal(0x2a302d,.4),.3)); const wf = slab(3.8,4.6,1.12,.12,black,.04); wf.position.z = .52; watch.add(wf); const wg = glass(3.3,3.94,.8,w); wg.position.z = .59; watch.add(wg);
  const crown = new T.Mesh(new T.CylinderGeometry(.38,.38,.34,28),metal(0xc9d1cc)); crown.rotation.z = Math.PI/2; crown.position.set(2.14,.8,0); watch.add(crown);
  const ring = new T.Shape(); ring.absellipse(0,0,3.05,3.25,0,Math.PI*2); const hole = new T.Path(); hole.absellipse(0,0,2.72,2.92,0,Math.PI*2); ring.holes.push(hole); const bg = new T.ExtrudeGeometry(ring,{depth:2.5,bevelSize:.06,bevelThickness:.06,curveSegments:60}); bg.translate(0,0,-1.25); const band = new T.Mesh(bg,new T.MeshStandardMaterial({color:0xc6ec45,roughness:.65})); band.rotation.y = Math.PI/2; band.position.z = -2.95; watch.add(band);
  return {phone, watch, face}; }
function devices(w, maps) { const s = new T.Scene(), cam = lens(), {phone, face} = models(w, maps[0]), a = blob(5.5,2.6,.4); s.environment = env; a.position.y = -7.5; s.add(phone,a);
  return {s, cam, draw(t,asp,turn) { face.material.map = maps[screen]; phone.rotation.y = .3+turn+Math.sin(t*.5)*.12; look(cam,[0,-.1,0,8.1,5.2],0,.09,asp); }}; }

/* A football: twelve pentagons and twenty hexagons, whichever plane the ray meets first */
const ball = r => { const p = (1+Math.sqrt(5))/2, c = [], q = 1/p; for (const a of [-1,1]) for (const b of [-p,p]) c.push([0,a,b],[a,b,0],[b,0,a]);
  for (const a of [-1,1]) for (const b of [-1,1]) { for (const d of [-1,1]) c.push([a,b,d]); c.push([0,a*p,b*q],[a*p,b*q,0],[a*q,0,b*p]); }
  const f = c.map((v,i) => new T.Vector3(...v).normalize().divideScalar(i<12?.9393:.9149));
  return new T.Mesh(new T.SphereGeometry(r,48,32), new T.ShaderMaterial({uniforms:{f:{value:f}},vertexShader:'varying vec3 o,n;void main(){o=normalize(position);n=normalize(mat3(modelMatrix)*normal);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader:'varying vec3 o,n;uniform vec3 f[32];void main(){float a=0.,b=0.;int k=0;for(int i=0;i<32;i++){float d=dot(normalize(o),f[i]);if(d>a){b=a;a=d;k=i;}else if(d>b)b=d;}float e=fwidth(a-b)+.001,s=smoothstep(.012-e,.012+e,a-b);vec3 c=k<12?vec3(.05,.09,.07):vec3(.97,.98,.95);c=mix(vec3(.30,.35,.32),c,s);float l=.42+.62*max(0.,dot(normalize(n),normalize(vec3(-.45,.85,.6))));gl_FragColor=vec4(c*l,1.);}'})); };

/* The week: a block a day, as tall as the day is hard; the ball hops to the chosen one */
function week() { const s = new T.Scene(), cam = new T.PerspectiveCamera(8,1,1,900), GAP = 4, X = i => (i-3.5)*GAP, B = ball(1.35); s.environment = env; s.environmentIntensity = .8;
  WEEK.forEach(([,,,h,c],i) => { const m = slab(3.3,3.3,.5,h,new T.MeshStandardMaterial({color:c,roughness:.55}),.14); m.rotation.x = -Math.PI/2; m.position.set(X(i),h/2,0); s.add(m); const b = blob(2.9,2.5,.3); b.position.set(X(i),.02,.3); s.add(b); });
  const sun = new T.DirectionalLight(0xffffff,1.8); sun.position.set(-14,24,18); s.add(sun, B);
  return {s, cam, draw(t,asp) { if (auto && t-since > 4.5) go((day+1)%8);
    const p = calm ? 1 : Math.min(1,(t-since)/.75), e = p*p*(3-2*p), a = WEEK[from][3], b = WEEK[day][3], top = Math.max(a,b)+3.2-(a+b)/2, y = a+(b-a)*e+top*4*p*(1-p)*(from==day?0:1), rest = p<1||calm ? 0 : Math.abs(Math.sin((t-since-.75)*5))*Math.exp(-(t-since-.75)*3)*.9;
    B.position.set(X(from)+(X(day)-X(from))*e, y+1.35+rest, 0); B.rotation.set(.35,.4,-B.position.x/1.35);
    const k = Math.tan(8*Math.PI/360), d = 16/k/asp+1.65, up = 16/asp-1; cam.position.set(0,up+d*.13,d); cam.lookAt(0,up,0); }}; }

/* The player's card, cut from the app's own picture */
function card(map) { const s = new T.Scene(), cam = lens(), g = new T.Group(); s.environment = env; s.add(g);
  g.add(slab(9,13.86,.62,.34,new T.MeshStandardMaterial({color:0x9dbb36,metalness:.75,roughness:.3}),.08));
  const f = glass(8.86,13.72,.56,map); f.material = new T.MeshPhysicalMaterial({map,roughness:.5,clearcoat:1,clearcoatRoughness:.12,envMapIntensity:.6,emissive:0xffffff,emissiveMap:map,emissiveIntensity:.55}); f.position.z = .176; g.add(f);
  const b = glass(8.7,13.56,.5,null); b.material = new T.MeshStandardMaterial({color:0x17382a,roughness:.4}); b.rotation.y = Math.PI; b.position.z = -.176; g.add(b);
  return {s, cam, draw(t,asp,turn) { g.rotation.set(.04,-.42+turn+Math.sin(t*.55)*.3,.05); g.position.y = Math.sin(t*.8)*.12; look(cam,[0,0,0,8,6.2],0,.04,asp); }}; }

/* The first screen: a match on the watch, its track on the pitch, the result on the phone */
function game(w, maps) { const s = new T.Scene(), cam = lens(), {phone, watch} = models(w, maps[1]); s.environment = env;
  const K = .6, W = 68*K/2, L = 44*K/2, g = new T.Group(); s.add(g);
  const turf = new T.Mesh(new T.BoxGeometry(W*2+3,1,L*2+3), new T.MeshStandardMaterial({color:0x17382a,roughness:.95,envMapIntensity:.5})); turf.position.y = -.5; g.add(turf);
  for (let i=0;i<10;i+=2) { const m = new T.Mesh(new T.PlaneGeometry(W/5,L*2), new T.MeshStandardMaterial({color:0x1e4834,roughness:.95,envMapIntensity:.5})); m.rotation.x = -Math.PI/2; m.position.set(-W+W/5*(i+.5),.02,0); g.add(m); }
  const white = new T.MeshBasicMaterial({color:0xe9f3e6}), bar = (x,z,a,b) => { const m = new T.Mesh(new T.PlaneGeometry(a,b),white); m.rotation.x = -Math.PI/2; m.position.set(x,.05,z); g.add(m); }, q = .13;
  bar(0,-L,W*2,q); bar(0,L,W*2,q); bar(-W,0,q,L*2); bar(W,0,q,L*2); bar(0,0,q,L*2);
  for (const e of [-1,1]) for (const [d,h] of [[10.7*K,13*K],[3.6*K,6*K]]) { bar(e*(W-d),0,q,h*2); bar(e*(W-d/2),-h,d,q); bar(e*(W-d/2),h,d,q); }
  const o = new T.Mesh(new T.RingGeometry(6*K-.07,6*K+.07,64),white); o.rotation.x = -Math.PI/2; o.position.y = .05; g.add(o);
  const way = [[-6,8],[2,10],[9,7],[15,9],[17,3],[11,1],[13,-6],[7,-9],[0,-7],[-5,-10],[-12,-8],[-15,-2],[-10,3],[-16,8],[-11,11]].map(([x,z]) => new T.Vector3(x,.35,z)), curve = new T.CatmullRomCurve3(way,true,'centripetal'), N = 900;
  const tube = new T.TubeGeometry(curve,N,.2,8,true), n = tube.attributes.position.count, age = new Float32Array(n); for (let i=0;i<n;i++) age[i] = tube.attributes.uv.getX(i); tube.setAttribute('at',new T.BufferAttribute(age,1));
  const head = {value:0}, trail = new T.Mesh(tube, new T.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{head},vertexShader:'attribute float at;varying float v;void main(){v=at;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying float v;uniform float head;void main(){float d=fract(head-v),fast=smoothstep(.02,.05,fract(v*3.))*smoothstep(.34,.30,fract(v*3.));gl_FragColor=vec4(mix(vec3(.83,.96,.35),vec3(.95,.33,.18),fast),pow(1.-d,.8)*.95);}'})); g.add(trail);
  const dot = ball(.85); g.add(dot);
  const sun = new T.DirectionalLight(0xffffff,1.6); sun.position.set(-20,40,25); s.add(sun);
  const a = blob(5.4,3,.75), b = blob(4,3.6,.75), under = blob(W+7,L+7,.35); under.position.y = -1.05; a.position.y = b.position.y = .08; g.add(a,b,under,phone,watch); phone.scale.setScalar(1.12); watch.scale.setScalar(1.45);
  return {s, cam, draw(t,asp,turn) { const slim = asp < .9; head.value = (t*.022+.42)%1; curve.getPointAt(head.value,dot.position); dot.position.y = .95; dot.rotation.set(t*2.1,t*.6,t*1.3);
    g.rotation.y = -.16+turn+Math.sin(t*.25)*.07; phone.position.set(slim?-2:asp*3.3,8.5,-1); phone.rotation.y = .3; watch.position.set(slim?6.2:asp*3.3+8.6,4.75,3.4); watch.rotation.set(-.06,-.3,0); a.position.set(phone.position.x,.08,-1); b.position.set(watch.position.x,.08,.4);
    look(cam,[slim?1:0,slim?13:6.6,0,slim?17:11.6,slim?10.5:16],0,.3,asp); }}; }

const views = [], turnOf = new Map();
for (const el of document.querySelectorAll('.view')) { turnOf.set(el,0); let x = null; el.onpointerdown = e => { x = e.clientX; el.setPointerCapture(e.pointerId); }; el.onpointermove = e => { if (x === null) return; turnOf.set(el, turnOf.get(el)+(e.clientX-x)*.009); x = e.clientX; draw(); }; el.onpointerup = el.onpointercancel = () => x = null; }
const add = (name, v) => { views.push({...v, el: $(`[data-v=${name}]`)}); draw(); };
let W = 0, HH = 0, clock = 0, last = 0;
function draw() { const w = document.documentElement.clientWidth, h = innerHeight; if (w != W || h != HH) { W = w; HH = h; R.setPixelRatio(Math.min(2,devicePixelRatio)); R.setSize(w,h); }
  gl.style.transform = `translateY(${Math.round(scrollY*devicePixelRatio)/devicePixelRatio}px)`; R.setScissor(0,0,w,h); R.setClearColor(0,0); R.clear();
  for (const v of views) { const r = v.el.getBoundingClientRect(); if (r.bottom < 0 || r.top > h || !r.width) continue; v.cam.aspect = r.width/r.height; v.draw(clock, v.cam.aspect, turnOf.get(v.el)); v.cam.updateProjectionMatrix(); R.setViewport(r.left,h-r.bottom,r.width,r.height); R.setScissor(r.left,h-r.bottom,r.width,r.height); R.render(v.s,v.cam); } }
R.autoClear = false;
function frame(t) { clock += Math.min(.05,(t-last)/1000||0); last = t; draw(); requestAnimationFrame(frame); }

function words() { $('#pick').innerHTML = KINDS.map(([n,t,p],i) => i != kind ? `<button class="kind" data-k="${i}" aria-expanded="false">${n}</button>` : `<div class="open"><button class="kind" data-k="${i}" aria-expanded="true">${n}</button><p>${t}</p><div>${p.map((x,j) => `<button data-p="${j}" aria-pressed="${j==part}">${x[0]}</button>`).join('')}</div></div>`).join('');
  $('#tabs').innerHTML = SCREENS.map((s,i) => `<button data-i="${i}" aria-pressed="${i==screen}"><b>${s[1]}</b>${s[2]}</button>`).join(''); }
$('#pick').onclick = e => { const b = e.target.closest('button'); if (!b) return; const k = b.dataset.k; if (k) { kind = +k; part = 0; } else part = +b.dataset.p; turnOf.set($('[data-v=gym]'),0); words(); $(k ? `[data-k="${kind}"]` : `[data-p="${part}"]`).focus({preventScroll:true}); draw(); };
$('#tabs').onclick = e => { const b = e.target.closest('button'); if (!b) return; screen = +b.dataset.i; words(); $('#tabs').children[screen].focus({preventScroll:true}); draw(); };
function go(i) { from = day; day = i; since = clock; week_(); }
function week_() { $('#days').innerHTML = WEEK.map((d,i) => `<button data-d="${i}" aria-pressed="${i==day}">${d[0]}</button>`).join(''); $('#plan').innerHTML = `<b>${WEEK[day][1]}</b><p>${WEEK[day][2]}</p>`; }
const pickDay = i => { auto = false; go(i); draw(); };
$('#days').onclick = e => { const b = e.target.closest('button'); if (b) { pickDay(+b.dataset.d); $('#days').children[day].focus(); } };
$('[data-v=week]').onclick = e => { const r = e.currentTarget.getBoundingClientRect(); pickDay(Math.min(7,Math.max(0,Math.floor((e.clientX-r.left)/r.width*8)))); };
week_();
words();

if (calm) { addEventListener('scroll', draw, {passive:true}); addEventListener('resize', draw); } else requestAnimationFrame(frame);
add('week', week());
json('../heat.json').then(h => add('pitch', pitch(h)));
Promise.all([photo('w-live.jpg'), photo('s-summary.jpg'), photo('card.jpg'), ...SCREENS.map(x => photo(`s-${x[0]}.jpg`))]).then(([w, sum, kard, ...maps]) => { add('hero', game(w,[0,sum])); add('phone', devices(w,maps)); add('card', card(kard)); self.ready = 1; });
// The body is the one large file: fetched when its section comes near.
const near = new IntersectionObserver(e => { if (e.some(x => x.isIntersecting)) { near.disconnect(); $('#load').textContent = 'Chargement de la figure 3D'; body(); } }, {rootMargin:'1200px'}); near.observe($('#train'));
const body = () => figure().then(F => { const B = athlete(F), camB = lens(); let time = 0, was = 0;
  add('gym', {s:B.s, cam:camB, draw(t,asp,turn) { const [,id,speed=1,light,az0] = KINDS[kind][2][part], e = F.M.ex[id], az = (az0??e.azimuth)+turn+(light?Math.sin(t*.4)*.25:0); time += (t-was)*speed; was = t; B.pose(id, calm ? e.duration*.4 : time, az, light); const run = id == 'run', hang = id == 'pullUp'; look(camB,[e.box[0],e.box[1]-(hang?1:run?1.1:0),run?0:e.box[2],e.box[3]*(hang?1.15:run?1.14:1),run?8.5:e.box[4]*.9],az,.14,asp); }});
  $('#load').textContent = ''; }).catch(e => { console.log(e.stack); $('#load').textContent = 'La figure 3D n’a pas pu être chargée'; });
