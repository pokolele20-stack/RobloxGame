// Дополняет tools/preview/page.html: проигрывает запись кадр за кадром. Сцена живёт между кадрами, частицы считаются здесь.
import * as T from 'three';
const W = 1920, H = 1080, FPS = 30;
let rand = (() => { let a = 7; return () => (a = (a * 16807) % 2147483647) / 2147483647; })();
const S = new T.Scene(), objs = {}, defs = {}, kinds = {}; window.film = { S, objs, defs, kinds };
const hemi = new T.HemisphereLight(0xd6e4ff, 0xffffff, 1.5), sun = new T.DirectionalLight(0xffeccc, 3), rim = new T.DirectionalLight(0xbfdcff, .9);
sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.0006; sun.shadow.normalBias = .6;
{ const q = sun.shadow.camera; q.left = q.bottom = -130; q.right = q.top = 130; q.far = 500; }
S.add(hemi, sun, sun.target, rim, rim.target);
const lamp = new T.PointLight(0xffb45a, 0, 60, 0), lamp2 = lamp.clone(); S.add(lamp, lamp2); // спад Roblox здесь приблизительный: сила как на трети дальности
const M4 = c => new T.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
const ball = new T.IcosahedronGeometry(.5, 3);
// Голова игрока: цилиндр со скруглёнными краями и лицо на нём. Развёртка по высоте: своя у three делит профиль по точкам, и лицо уезжает на макушку.
const head = (() => { const a = [...Array(7).keys()].map(i => i * Math.PI / 12), k = .14; const g = new T.LatheGeometry([[0, -.5], ...a.map(t => [.5 - k + k * Math.sin(t), -.5 + k - k * Math.cos(t)]), ...a.map(t => [.5 - k + k * Math.cos(t), .5 - k + k * Math.sin(t)]), [0, .5]].map(p => new T.Vector2(...p)), 36), q = g.attributes;
  for (let i = 0; i < q.uv.count; i++) q.uv.setY(i, .5 + q.position.getY(i) * 200 / 256); return g; })();
const face = (() => { const c = document.createElement('canvas'); c.width = 1024; c.height = 256; const x = c.getContext('2d'), e = (u, v, a, b, f) => { x.fillStyle = f; x.beginPath(); x.ellipse(512 + u * 163, 128 - v * 200, a * 163, b * 200, 0, 0, 7); x.fill(); };
  for (const s of [-1, 1]) { e(s * .47, .19, .35, .2, '#141414'); e(s * .47, .19, .29, .165, '#fff'); e(s * .43, .17, .125, .07, '#141414'); } if (window.plain) { x.lineWidth = 13; x.lineCap = 'round'; x.strokeStyle = '#141414'; x.beginPath(); x.moveTo(460, 156); x.quadraticCurveTo(512, 196, 564, 156); x.stroke(); } else { e(0, -.23, .4, .2, '#141414'); e(0, -.24, .32, .165, '#8f1d2c'); e(0, -.32, .22, .07, '#ff7d8a'); } const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.wrapS = T.RepeatWrapping; return t; })();
// Светящееся ярче единицы: по этому его находит ореол.
const lit = m => { const c = m.color; if (m.isMeshBasicMaterial && c.r * .3 + c.g * .6 + c.b * .1 > .12) c.setRGB(1.7 * c.r ** 1.5, 1.7 * c.g ** 1.5, 1.7 * c.b ** 1.5); };
function make(d) {
  const [id, k, c, z, h, tr, neon, gl] = d, old = objs[id];
  if (old) S.remove(old);
  kinds[id] = k;
  if (k[0] == 's') { defs[id] = { model: k.slice(2), scale: z, look: h, glow: gl, tr }; objs[id] = new T.Group(); S.add(objs[id]); return; }
  const o = window.piece(k == 'o' ? 'b' : k, c, z, h, tr, neon);
  if (k == 'o') { o.geometry = ball; o.material.flatShading = false; }
  if (k == 'h') { o.geometry = head; o.material = new T.MeshStandardMaterial({ color: '#' + h, roughness: .7 }); const f = new T.Mesh(head, new T.MeshStandardMaterial({ map: face, transparent: true, roughness: .5, polygonOffset: true, polygonOffsetFactor: -2 })); f.receiveShadow = true; o.add(f); o.visible = !(tr > .98); }
  if (neon) lit(o.material);
  o.userData.z = o.userData.u; objs[id] = o; S.add(o);
}
function move(id, c) {
  const o = objs[id]; if (!o) return;
  if (defs[id]) { S.remove(o); const g = new T.Group(), d = defs[id]; window.skinned(g, d.model, c, d.scale, d.look, d.glow, true, d.tr); for (const m of g.children) lit(m.material); for (const m of o.children) m.geometry.dispose(); objs[id] = g; S.add(g); return; }
  o.matrix.copy(M4(c)).scale(new T.Vector3(...o.userData.u));
}
// Частицы: мягкое пятно для дыма и снега, звёздочка для искр.
const tex = smoke => { const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d');
  if (smoke) { const g = x.createRadialGradient(32, 32, 2, 32, 32, 31); g.addColorStop(0, 'rgba(255,255,255,.95)'); g.addColorStop(.55, 'rgba(255,255,255,.55)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); }
  else { x.translate(32, 32); x.fillStyle = '#fff'; x.beginPath(); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, r = i % 2 ? 7 : 31; x.lineTo(Math.cos(a) * r, Math.sin(a) * r); } x.fill(); }
  return new T.CanvasTexture(c); };
// Дым тает у поверхности, как мягкие частицы в игре: иначе модель режет его прямой линией. Глубина снята отдельным проходом.
const soft = { z: { value: null }, r: { value: new T.Vector2(1, 1) }, n: { value: new T.Vector2(1, 2) } };
const melt = m => { m.onBeforeCompile = q => { q.uniforms.softZ = soft.z; q.uniforms.softR = soft.r; q.uniforms.softN = soft.n;
  q.fragmentShader = 'uniform sampler2D softZ; uniform vec2 softR, softN; float far(float z){return softN.x*softN.y/(softN.y-(softN.y-softN.x)*z);}\n' + q.fragmentShader.replace('#include <alphatest_fragment>', '#include <alphatest_fragment>\n diffuseColor.a *= smoothstep(0.,1.,clamp((far(texture2D(softZ,gl_FragCoord.xy/softR).r)-far(gl_FragCoord.z))/3.5,0.,1.));'); }; return m; };
const smokeTex = tex(1), starTex = tex(0), dotTex = (() => { const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d'), g = x.createRadialGradient(32, 32, 2, 32, 32, 30); g.addColorStop(0, '#fff'); g.addColorStop(.7, 'rgba(255,255,255,.95)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); return new T.CanvasTexture(c); })(), parts = [], ems = {}, due = {};
const UP = new T.Vector3(0, 1, 0);
function spawn(box, d, up) { // d: цвет1 цвет2 размер1 размер2 прозрачность жизньОт жизньДо скоростьОт скоростьДо разброс ax ay az сопротивление свечение дым
  const [c0, c1, s0, s1, t0, l0, l1, v0, v1, sp, ax, ay, az, drag, glow, smoke] = d;
  const m = new T.SpriteMaterial({ map: smoke ? smokeTex : up?.[3] ? dotTex : starTex, color: '#' + c0, transparent: true, depthWrite: false, blending: glow > .5 ? T.AdditiveBlending : T.NormalBlending, rotation: rand() * 6.28 });
  const o = new T.Sprite(smoke ? melt(m) : m); if (smoke) o.layers.set(1); o.position.set(box[0] + (rand() - .5) * box[3], box[1] + (rand() - .5) * box[4], box[2] + (rand() - .5) * box[5]);
  const th = Math.min(sp, 180) * Math.PI / 180, a = rand() * 6.28, u = th >= 3.1 ? Math.acos(1 - 2 * rand()) : th * Math.sqrt(rand()), v = v0 + (v1 - v0) * rand();
  parts.push({ o, v: new T.Vector3(Math.sin(u) * Math.cos(a), Math.cos(u), Math.sin(u) * Math.sin(a)).applyQuaternion(new T.Quaternion().setFromUnitVectors(UP, up?.[0] != null ? new T.Vector3(up[0], up[1], up[2]).normalize() : UP)).multiplyScalar(v), life: l0 + (l1 - l0) * rand(), age: 0, s0, s1, t0, acc: new T.Vector3(ax, ay, az), drag, c0: new T.Color('#' + c0), c1: new T.Color('#' + c1), spin: (rand() - .5) * 4 });
  S.add(o);
}
function particles(f, dt) {
  for (const e of f.ed) ems[e[0]] = e.slice(1);
  for (const [id, x, y, z, sx, sy, sz, rate, ...up] of f.em) { const n = (due[id] || 0) + rate * dt; for (let i = 0; i < Math.floor(n); i++) spawn([x, y, z, sx, sy, sz], ems[id], up); due[id] = n % 1; }
  for (const b of f.b) for (let i = 0; i < b[3]; i++) { const [x, y, z, , c0, c1, s, l, v, sp, g, drag, glow, smoke, ...up] = b; spawn([x, y, z, 1, 1, 1], [c0, c1, s, smoke ? s * 2 : 0, smoke ? .35 : 0, l * .6, l, v * .5, v, sp, 0, -g, 0, drag, glow, smoke], up); }
  for (let i = parts.length - 1; i >= 0; i--) { const p = parts[i]; p.age += dt; const u = p.age / p.life; if (u >= 1) { S.remove(p.o); p.o.material.dispose(); parts.splice(i, 1); continue; }
    p.v.addScaledVector(p.acc, dt); if (p.drag) p.v.multiplyScalar(Math.pow(2, -p.drag * dt)); p.o.position.addScaledVector(p.v, dt); p.o.scale.setScalar(Math.max(.01, p.s0 + (p.s1 - p.s0) * u)); p.o.material.opacity = (1 - p.t0) * (1 - u); p.o.material.color.copy(p.c0).lerp(p.c1, u); p.o.material.rotation += p.spin * dt; }
}
// Нарисованный мир вылупления строится каждый кадр заново: картинок немного. was: где источник был в миг рождения частицы.
const art = new T.Group(), trail = {}; let clock = 0; S.add(art);
const places = f => { for (const q of f.x || []) if (q[0] == 'dust') (trail[q[3].id] ||= { from: clock, m: [] }).m.push(M4(q[1])); };
async function scenery(f) { for (const o of art.children) { o.geometry?.dispose(); o.material?.dispose(); } art.clear(); art.userData.n = 0; if (!f.x) return;
  for (const q of f.x) if (q[0] == 'dust') { const d = trail[q[3].id]; q[3].t = clock - d.from + 3; q[3].was = t => d.m[Math.max(0, Math.min(d.m.length - 1, Math.round((t - 3) * FPS)))]; }
  await window.softs(f.x, art); }
let sky = '', key = null;
const light = c => { const a = Math.atan2(-c[5], -c[11]), at = (b, h) => new T.Vector3(Math.sin(a + b), h, Math.cos(a + b)).normalize().multiplyScalar(210); return { sun: at(Math.PI + .75, 1.25), rim: at(-.5, .7) }; };
window.filmStep = async (lines, w, h, still) => { // проигрывает строки, рисует последнюю
  let f;
  for (const line of lines) { f = JSON.parse(line); if (f.cut) { for (const p of parts.splice(0)) S.remove(p.o); window.filmCut = f.cut; key = null; continue; }
    key ||= light(f.c);
    for (const d of f.ad) if (d[1][0] == 's') await window.need({ k: d[1] });
    f.ad.forEach(make); f.rm.forEach(i => { if (objs[i]) S.remove(objs[i]); delete objs[i]; delete defs[i]; }); f.last = f.mv; for (const [i, c, g, k] of f.mv) if (!defs[i]) move(i, c); else { window.pend[i] = c; if (g) defs[i].glow = g; if (k) defs[i].scale = k; }
    const dt = (f.r ?? 1) / (f.d || FPS); // d: кадров в секунду у записи, r: замедление сцены
    particles(f, dt); clock += dt; places(f); }
  if (!f || f.cut) return null;
  for (const i in window.pend) move(i, window.pend[i]); window.pend = {};
  if (still) return Object.assign(window.measure(f), { part: window.filmCut });
  const dark = f.k > 18.5 || f.k < 5, cam = window.lens([f.c, f.v], w / h);
  if (sky != f.s + f.f) { sky = f.s + f.f; const c = document.createElement('canvas'); c.width = 4; c.height = 256; const x = c.getContext('2d'), g = x.createLinearGradient(0, 0, 0, 256); g.addColorStop(0, '#' + f.s); g.addColorStop(.62, '#' + f.f); x.fillStyle = g; x.fillRect(0, 0, 4, 256); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; S.background = t; S.fog = new T.Fog('#' + f.f, 240, 1150); }
  lamp.intensity = f.l ? f.l[3] * .44 : 0; if (f.l) { lamp.position.set(...f.l.slice(0, 3)); lamp.distance = f.l[4]; lamp.color.set('#' + (f.l[5] || 'ffb45a')); }
  lamp2.intensity = f.l2 ? f.l2[3] * .44 : 0; if (f.l2) { lamp2.position.set(...f.l2.slice(0, 3)); lamp2.distance = f.l2[4]; lamp2.color.set('#' + f.l2[5]); }
  hemi.groundColor.set('#' + f.f); hemi.intensity = dark ? 1.9 : 1.55; sun.intensity = dark ? 1.9 : 2.9; rim.intensity = dark ? 1.4 : .8;
  // Свет ставится на каждый план заново: ключевой из-за левого плеча камеры, контровой навстречу.
  const at = new T.Vector3(0, 0, -55).applyQuaternion(cam.quaternion).add(cam.position); sun.position.copy(at).add(key.sun); sun.target.position.copy(at); rim.position.copy(at).add(key.rim); rim.target.position.copy(at);
  for (const i in objs) if (objs[i].geometry == ball || kinds[i] == 'w') { const o = objs[i]; o.visible = cam.position.distanceTo(new T.Vector3().setFromMatrixPosition(o.matrix)) > (kinds[i] == 'w' ? 4 : f.p ? 2 : 17); } // ком снега или осколок у самого объектива закрывает пол-экрана
  const dim = 1 - (f.dim || 0); hemi.intensity *= .2 + .8 * dim; sun.intensity *= .08 + .92 * dim; rim.intensity *= .08 + .92 * dim;
  await scenery(f); art.traverse(o => { if (o.isPointLight) o.intensity *= .35; }); // здесь свет не срезается на единице, лампа сцены выжгла бы пол
  window.paint(S, cam, w, h, grade); return true;
};
// Кадр через те же поправки, что в игре (World.init): насыщенность, контраст и ореол вокруг светящегося.
const quad = f => new T.ShaderMaterial({ uniforms: { t: { value: null }, g1: { value: null }, g2: { value: null }, d: { value: new T.Vector2() } }, vertexShader: 'varying vec2 u; void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: 'varying vec2 u; uniform sampler2D t,g1,g2; uniform vec2 d; ' + f, depthTest: false, depthWrite: false });
const cutM = quad('void main(){vec3 c=texture2D(t,u).rgb; float m=max(c.r,max(c.g,c.b)); gl_FragColor=vec4(min(c,vec3(3.))*smoothstep(1.15,1.6,m),1.);}'), blurM = quad('void main(){vec3 s=vec3(0.); float w=0.; for(int i=-6;i<=6;i++){float k=exp(-float(i*i)/14.); s+=k*texture2D(t,u+d*float(i)).rgb; w+=k;} gl_FragColor=vec4(s/w,1.);}'),
  lastM = quad('void main(){vec3 c=min(texture2D(t,u).rgb,vec3(1.))+.35*texture2D(g1,u).rgb+.3*texture2D(g2,u).rgb; c=mix(12.92*c,1.055*pow(max(c,vec3(1e-5)),vec3(1./2.4))-.055,step(.0031308,c)); float l=dot(c,vec3(.3,.59,.11)); c=mix(vec3(l),c,1.14); c=(c-.5)*1.06+.505; vec2 q=u-.5; c*=1.-.28*dot(q,q); gl_FragColor=vec4(c,1.);}');
const Q = new T.Mesh(new T.PlaneGeometry(2, 2), lastM), QS = new T.Scene(), QC = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1); QS.add(Q); Q.frustumCulled = false;
let rt = null, deep = null; const LAYER = new T.Layers(); LAYER.set(1);
function grade(R, s, c, w, h) {
  const o = (a, b, n = 0) => new T.WebGLRenderTarget(a, b, { type: T.HalfFloatType, samples: n }); rt ||= [o(w, h, 4), o(w >> 2, h >> 2), o(w >> 2, h >> 2), o(w >> 4, h >> 4), o(w >> 4, h >> 4)];
  const go = (m, from, to, x = 0, y = 0) => { Q.material = m; m.uniforms.t.value = from && from.texture; m.uniforms.d.value.set(x, y); R.setRenderTarget(to); R.render(QS, QC); };
  c.layers.enable(1);
  if (parts.some(p => p.o.layers.test(LAYER))) { if (!deep) { deep = new T.WebGLRenderTarget(w >> 1, h >> 1); deep.depthTexture = new T.DepthTexture(w >> 1, h >> 1); }
    c.layers.set(0); R.setRenderTarget(deep); R.render(s, c); c.layers.enable(1); soft.z.value = deep.depthTexture; soft.r.value.set(w, h); soft.n.value.set(c.near, c.far); }
  R.setRenderTarget(rt[0]); R.render(s, c); R.setRenderTarget(null);
  const [a, b1, b2, c1, c2] = rt; go(cutM, a, b1); go(blurM, b1, b2, 1 / b1.width); go(blurM, b2, b1, 0, 1 / b1.height); go(blurM, b1, c2, 1 / c1.width); go(blurM, c2, c1, 0, 1 / c1.height);
  lastM.uniforms.g1.value = b1.texture; lastM.uniforms.g2.value = c1.texture; go(lastM, a, null);
}
window.pend = {}; window.filmReady = 1;
