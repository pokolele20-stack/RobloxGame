import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { buildFox, buildEgg, meshVox, GLOW } from './voxel.js';

const VOX = 0.14; // размер вокселя в единицах сцены
const DURATION = 4.2;

const canvas = document.getElementById('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.15;

const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(38, 16 / 9, 0.1, 200);

// ---------- небо ----------
{
  const c = document.createElement('canvas'); c.width = 8; c.height = 256;
  const g = c.getContext('2d');
  const gr = g.createLinearGradient(0, 0, 0, 256);
  gr.addColorStop(0, '#140b33'); gr.addColorStop(0.45, '#3a1c6e'); gr.addColorStop(0.72, '#b0468f'); gr.addColorStop(1, '#ff9a6b');
  g.fillStyle = gr; g.fillRect(0, 0, 8, 256);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  scene.background = t;
  scene.fog = new THREE.Fog(0x6a3a8c, 22, 60);
}

// ---------- свет ----------
scene.add(new THREE.HemisphereLight(0xcdbcff, 0x56609a, 1.7));
const sun = new THREE.DirectionalLight(0xffd2a8, 2.2);
sun.position.set(-6, 9, 7);
sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048);
Object.assign(sun.shadow.camera, { left: -7, right: 7, top: 7, bottom: -7, near: 1, far: 30 });
sun.shadow.bias = -0.0005; sun.shadow.radius = 4;
scene.add(sun);
const rim = new THREE.DirectionalLight(0x7aa8ff, 1.2);
rim.position.set(5, 4, -6);
scene.add(rim);

// ---------- земля: клетка с пупырками ----------
{
  const S = 256, c = document.createElement('canvas'); c.width = c.height = S;
  const g = c.getContext('2d');
  for (let i = 0; i < 2; i++) for (let j = 0; j < 2; j++) {
    g.fillStyle = (i + j) % 2 ? '#dfeaf8' : '#c7d8ee';
    g.fillRect(i * S / 2, j * S / 2, S / 2, S / 2);
    for (let a = 0; a < 2; a++) for (let b = 0; b < 2; b++) {
      const x = i * S / 2 + (a + 0.5) * S / 4, y = j * S / 2 + (b + 0.5) * S / 4;
      g.beginPath(); g.arc(x, y + 2, 21, 0, 7); g.fillStyle = 'rgba(60,80,130,0.28)'; g.fill();
      g.beginPath(); g.arc(x, y, 20, 0, 7); g.fillStyle = (i + j) % 2 ? '#ecf3fc' : '#d6e3f4'; g.fill();
    }
  }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(30, 30); t.anisotropy = 8;
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(120, 120), new THREE.MeshStandardMaterial({ map: t, roughness: 0.9 }));
  ground.rotation.x = -Math.PI / 2; ground.receiveShadow = true;
  scene.add(ground);
}

// ---------- постамент из кирпичей ----------
const pedestal = new THREE.Group();
{
  const mA = new THREE.MeshStandardMaterial({ color: 0x5b3fa8, roughness: 0.7 });
  const mB = new THREE.MeshStandardMaterial({ color: 0x7a5ad0, roughness: 0.7 });
  const add = (w, h, y, m) => {
    const b = new THREE.Mesh(new THREE.BoxGeometry(w, h, w), m);
    b.position.y = y; b.castShadow = b.receiveShadow = true; pedestal.add(b);
  };
  add(3.6, 0.3, 0.15, mA); add(3.0, 0.3, 0.45, mB);
  const studG = new THREE.CylinderGeometry(0.13, 0.13, 0.08, 16);
  for (let i = -3; i <= 3; i++) for (let j = -3; j <= 3; j++) {
    if (Math.max(Math.abs(i), Math.abs(j)) < 3) continue;
    const s = new THREE.Mesh(studG, mB); s.position.set(i * 0.42, 0.64, j * 0.42); s.castShadow = true; pedestal.add(s);
  }
  scene.add(pedestal);
}
const TOP = 0.6;

// ---------- ёлки на фоне ----------
{
  const trunk = new THREE.MeshStandardMaterial({ color: 0x3a2440, roughness: 1 });
  const leaf = new THREE.MeshStandardMaterial({ color: 0x1f6a72, roughness: 1 });
  const snow = new THREE.MeshStandardMaterial({ color: 0xeaf2ff, roughness: 1 });
  const tree = (x, z, s) => {
    const g = new THREE.Group();
    const t = new THREE.Mesh(new THREE.BoxGeometry(0.5, 1.2, 0.5), trunk); t.position.y = 0.6; g.add(t);
    for (let k = 0; k < 4; k++) {
      const w = 2.6 - k * 0.6;
      const l = new THREE.Mesh(new THREE.BoxGeometry(w, 0.7, w), leaf); l.position.y = 1.5 + k * 0.75; g.add(l);
      const c = new THREE.Mesh(new THREE.BoxGeometry(w * 0.82, 0.16, w * 0.82), snow); c.position.y = 1.5 + k * 0.75 + 0.43; g.add(c);
    }
    g.traverse((o) => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
    g.position.set(x, 0, z); g.scale.setScalar(s); g.rotation.y = x * 0.7; scene.add(g);
  };
  [[-9, -9, 1.5], [-7, -17, 1.7], [9.5, -10, 1.6], [7.5, -19, 1.8], [-14, -15, 2.0], [14.5, -16, 2.1], [-11.5, -3, 1.2], [12, -2.5, 1.25], [-19, -22, 2.2], [20, -23, 2.2]].forEach((a) => tree(...a));
}

// ---------- воксельные меши ----------
function toMesh(data, glow) {
  const g = new THREE.BufferGeometry();
  const col = new Float32Array(data.color.length);
  const tmp = new THREE.Color();
  for (let i = 0; i < data.color.length; i += 3) {
    tmp.setRGB(data.color[i], data.color[i + 1], data.color[i + 2], THREE.SRGBColorSpace);
    col[i] = tmp.r; col[i + 1] = tmp.g; col[i + 2] = tmp.b;
  }
  g.setAttribute('position', new THREE.Float32BufferAttribute(data.position, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(data.normal, 3));
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.setIndex(data.index);
  const m = glow
    ? new THREE.MeshStandardMaterial({ vertexColors: true, emissive: 0xffb040, emissiveIntensity: 2.2, roughness: 0.5 })
    : new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.82 });
  m.name = glow ? 'mat_glow' : 'mat_body';
  const mesh = new THREE.Mesh(g, m);
  mesh.castShadow = true; mesh.receiveShadow = !glow;
  return mesh;
}
function voxGroup(vox, name) {
  const g = new THREE.Group(); g.name = name;
  const solid = toMesh(meshVox(vox, (c) => !GLOW.has(c)), false); solid.name = name + '_body'; g.add(solid);
  const glowData = meshVox(vox, (c) => GLOW.has(c));
  if (glowData.index.length) { const gl = toMesh(glowData, true); gl.name = name + '_glow'; g.add(gl); }
  g.scale.setScalar(VOX);
  return g;
}

const fox = voxGroup(buildFox(), 'pet_fox_ember');
const foxPivot = new THREE.Group(); foxPivot.add(fox); foxPivot.position.y = TOP; scene.add(foxPivot);
const emberLight = new THREE.PointLight(0xffa040, 0, 6); emberLight.position.set(0, 3.0, -1.6); foxPivot.add(emberLight);

const egg = voxGroup(buildEgg(), 'prop_egg');
const eggPivot = new THREE.Group(); eggPivot.add(egg); eggPivot.position.y = TOP; scene.add(eggPivot);

// ---------- лучи за питомцем ----------
const rays = (() => {
  const c = document.createElement('canvas'); c.width = c.height = 512;
  const g = c.getContext('2d'); g.translate(256, 256);
  for (let i = 0; i < 14; i++) {
    g.rotate(Math.PI * 2 / 14);
    const gr = g.createLinearGradient(0, 0, 0, -256);
    gr.addColorStop(0, 'rgba(255,225,150,0.95)'); gr.addColorStop(1, 'rgba(255,225,150,0)');
    g.fillStyle = gr; g.beginPath(); g.moveTo(0, 0); g.lineTo(-26, -256); g.lineTo(26, -256); g.closePath(); g.fill();
  }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  const m = new THREE.Mesh(new THREE.PlaneGeometry(15, 15),
    new THREE.MeshBasicMaterial({ map: t, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0, fog: false }));
  m.position.set(0, 2.5, -3.2); scene.add(m); return m;
})();

// ---------- частицы: осколки скорлупы и конфетти ----------
function rnd(i, k) { const s = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return s - Math.floor(s); }
const N = 110;
const shardGeo = new THREE.BoxGeometry(0.11, 0.11, 0.11);
const shards = new THREE.InstancedMesh(shardGeo, new THREE.MeshStandardMaterial({ roughness: 0.6 }), N);
shards.castShadow = true; scene.add(shards);
const shardColors = [0xf5f0e6, 0x42bcc7, 0x298c9e, 0xffd75a, 0xc58bff];
for (let i = 0; i < N; i++) shards.setColorAt(i, new THREE.Color(shardColors[i < 70 ? i % 3 : 3 + (i % 2)]));
const dummy = new THREE.Object3D();

// снежинки
const snowN = 260;
const snowGeo = new THREE.BufferGeometry();
snowGeo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(snowN * 3), 3));
const snow = new THREE.Points(snowGeo, new THREE.PointsMaterial({ color: 0xffffff, size: 0.07, transparent: true, opacity: 0.85, fog: false }));
scene.add(snow);

// ---------- постобработка ----------
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const bloom = new UnrealBloomPass(new THREE.Vector2(960, 540), 0.55, 0.7, 0.82);
composer.addPass(bloom);
composer.addPass(new OutputPass());

function resize() {
  const w = window.innerWidth, h = window.innerHeight, dpr = window.devicePixelRatio || 1;
  renderer.setPixelRatio(dpr); renderer.setSize(w, h, false);
  composer.setPixelRatio(dpr); composer.setSize(w, h);
  camera.aspect = w / h; camera.updateProjectionMatrix();
}
window.addEventListener('resize', resize); resize();

// ---------- кривые ----------
const clamp01 = (x) => Math.min(1, Math.max(0, x));
const seg = (t, a, b) => clamp01((t - a) / (b - a));
const outCubic = (x) => 1 - Math.pow(1 - x, 3);
const outBack = (x, s = 1.9) => 1 + (s + 1) * Math.pow(x - 1, 3) + s * Math.pow(x - 1, 2);
const outElastic = (x) => x === 0 ? 0 : x === 1 ? 1 : Math.pow(2, -10 * x) * Math.sin((x * 10 - 0.75) * (2 * Math.PI / 3)) + 1;
const pulse = (t, at, w) => { const x = (t - at) / w; return x < 0 || x > 1 ? 0 : Math.sin(x * Math.PI); };

const el = (id) => document.getElementById(id);
const ui = { rarity: el('rarity'), odds: el('odds'), name: el('name'), tap: el('tap'), flash: el('flash') };
function setLabel(node, scale, opacity, dy = 0, rot = 0) {
  node.style.opacity = opacity;
  node.style.transform = `translate(-50%, ${dy}px) scale(${scale}) rotate(${rot}deg)`;
}

const T_BURST = 1.5;

// ---------- один кадр по времени t ----------
function renderAt(t) {
  const tb = t - T_BURST;

  // яйцо: три удара с растяжением, потом дрожь
  const hits = [0.25, 0.65, 1.0, 1.25];
  let squash = 0; for (const h of hits) squash += pulse(t, h, 0.2);
  const wob = Math.sin(t * 34) * 0.05 * seg(t, 0.2, T_BURST) * (1 + seg(t, 1.0, T_BURST) * 3);
  const eggGrow = 1 + seg(t, 1.3, T_BURST) * 0.25;
  eggPivot.visible = t < T_BURST;
  eggPivot.rotation.z = wob;
  eggPivot.rotation.y = 0.4 + t * 0.6;
  eggPivot.scale.set((1 + squash * 0.14) * eggGrow, (1 - squash * 0.16) * eggGrow, (1 + squash * 0.14) * eggGrow);
  eggPivot.position.y = TOP + squash * 0.02;

  // питомец: вылет с перелётом, приземление со сжатием, дальше дыхание
  const pop = seg(t, T_BURST, T_BURST + 0.55);
  const land = pulse(t, T_BURST + 0.55, 0.28);
  const idle = seg(t, T_BURST + 0.8, T_BURST + 1.1);
  const breathe = Math.sin((t - T_BURST) * 4.2) * 0.025 * idle;
  foxPivot.visible = t >= T_BURST;
  const s = outBack(pop);
  foxPivot.scale.set(s * (1 + land * 0.12 - breathe), s * (1 - land * 0.14 + breathe), s * (1 + land * 0.12 - breathe));
  const hop = Math.sin(pop * Math.PI) * 0.9 * (1 - pop * 0.2);
  foxPivot.position.y = TOP + hop;
  foxPivot.rotation.y = 0.55 + (1 - outCubic(seg(t, T_BURST, T_BURST + 0.9))) * Math.PI * 2 + Math.sin(tb * 1.3) * 0.12 * idle;
  foxPivot.rotation.z = Math.sin(tb * 2.1) * 0.03 * idle;
  const flicker = 1 + Math.sin(t * 19) * 0.15 + Math.sin(t * 31) * 0.1;
  emberLight.intensity = t >= T_BURST ? 6 * flicker : 0;
  fox.children[1].material.emissiveIntensity = 2.2 * flicker;

  // лучи
  rays.material.opacity = 0.55 * outCubic(seg(t, T_BURST, T_BURST + 0.5));
  rays.rotation.z = t * 0.5;
  rays.scale.setScalar(0.6 + 0.4 * outBack(seg(t, T_BURST, T_BURST + 0.6)) + Math.sin(t * 3) * 0.02);
  rays.lookAt(camera.position);
  rays.rotateZ(t * 0.5);

  // осколки и конфетти
  for (let i = 0; i < N; i++) {
    if (tb < 0) { dummy.scale.setScalar(0); dummy.updateMatrix(); shards.setMatrixAt(i, dummy.matrix); continue; }
    const a = rnd(i, 1) * Math.PI * 2, up = 2.5 + rnd(i, 2) * 4.5, sp = 1.2 + rnd(i, 3) * 3.4;
    const x = Math.cos(a) * sp * tb, z = Math.sin(a) * sp * tb;
    let y = TOP + 1.2 + up * tb - 6.5 * tb * tb;
    const life = clamp01(1 - (tb - 1.3 - rnd(i, 5)) / 0.5);
    if (y < 0.06) y = 0.06;
    dummy.position.set(x, y, z);
    dummy.rotation.set(rnd(i, 6) * 9 * tb * (y > 0.07 ? 1 : 0.02), rnd(i, 7) * 9 * tb * (y > 0.07 ? 1 : 0.02), 0);
    dummy.scale.setScalar((0.7 + rnd(i, 4) * 1.1) * life);
    dummy.updateMatrix(); shards.setMatrixAt(i, dummy.matrix);
  }
  shards.instanceMatrix.needsUpdate = true;

  // снег
  const sp = snow.geometry.attributes.position;
  for (let i = 0; i < snowN; i++) {
    const fall = 0.35 + rnd(i, 13) * 0.5;
    const y = ((rnd(i, 11) * 9 - t * fall) % 9 + 9) % 9;
    sp.setXYZ(i, (rnd(i, 10) - 0.5) * 22 + Math.sin(t * 0.8 + i) * 0.15, y, (rnd(i, 12) - 0.5) * 16 - 2);
  }
  sp.needsUpdate = true;

  // камера: наезд, толчок на вспышке, медленный облёт
  const push = outCubic(seg(t, 0, T_BURST));
  const kick = pulse(t, T_BURST, 0.35);
  const shake = Math.exp(-Math.max(0, tb) * 7) * (tb >= 0 ? 1 : 0);
  const orbit = Math.sin(t * 0.5) * 0.5;
  camera.position.set(orbit + Math.sin(t * 61) * 0.06 * shake, 2.7 + Math.sin(t * 47) * 0.06 * shake, 11.2 - push * 1.6 + kick * 0.8);
  camera.fov = 38 + kick * 5; camera.updateProjectionMatrix();
  camera.lookAt(0, 1.9 + seg(t, T_BURST, T_BURST + 0.6) * 0.55, 0);

  // интерфейс
  const vh = window.innerHeight / 100;
  ui.flash.style.opacity = t < T_BURST ? Math.pow(seg(t, T_BURST - 0.12, T_BURST), 2) : Math.max(0, 1 - tb / 0.3);
  const tapOn = t < 1.3 ? 1 : 0;
  setLabel(ui.tap, 1 + squash * 0.22, tapOn * seg(t, 0.05, 0.2), 0, Math.sin(t * 9) * 2);
  const r = seg(t, T_BURST + 0.25, T_BURST + 0.75);
  setLabel(ui.rarity, r > 0 ? outElastic(r) * (1 + Math.sin(tb * 4) * 0.02 * idle) : 0, r > 0 ? 1 : 0, 0, -3);
  const o = seg(t, T_BURST + 0.45, T_BURST + 0.8);
  setLabel(ui.odds, outBack(o), o > 0 ? 1 : 0);
  const n = seg(t, T_BURST + 0.6, T_BURST + 1.0);
  setLabel(ui.name, 1, n, (1 - outBack(n)) * 8 * vh);

  bloom.strength = 0.55 + kick * 0.8;
  composer.render();
}

// ---------- экспорт модели питомца в GLB ----------
async function exportGLB() {
  const clone = fox.clone(true);
  clone.updateMatrixWorld(true);
  const buf = await new GLTFExporter().parseAsync(clone, { binary: true });
  let bin = ''; const u8 = new Uint8Array(buf);
  for (let i = 0; i < u8.length; i += 0x8000) bin += String.fromCharCode.apply(null, u8.subarray(i, i + 0x8000));
  return btoa(bin);
}

window.DURATION = DURATION;
window.renderAt = renderAt;
window.exportGLB = exportGLB;

await document.fonts.ready;
if (new URLSearchParams(location.search).has('capture')) {
  renderAt(0); window.READY = true;
} else {
  const t0 = performance.now();
  const loop = () => { renderAt(((performance.now() - t0) / 1000) % (DURATION + 0.8)); requestAnimationFrame(loop); };
  window.READY = true; loop();
}
