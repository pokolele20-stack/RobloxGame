import http from 'http'; import fs from 'fs'; import path from 'path'; import { spawn } from 'child_process'; import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright'); const [id, scene] = process.argv.slice(2), web = process.env.WEB, W = +(process.env.W || 640), H = +(process.env.H || 480), out = 'out/anim';
const map = p => p === '/' ? 'tools/anim/film.html' : p === '/thin.json' ? 'assets/thin.json' : p.startsWith('/skin/') ? 'out/models/' + path.basename(p, '.json') + '.skin.json' : p.startsWith('/anim/') ? out + '/' + path.basename(p) : p.startsWith('/three/') ? web + '/node_modules' + p : '';
const srv = http.createServer((q, r) => { const f = map(q.url); if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/json'); fs.createReadStream(f).pipe(r); }).listen(0);
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: W, height: H } });
p.setDefaultTimeout(110000); p.on('pageerror', e => console.log(id, 'ошибка', e.message)); await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.load'); await p.evaluate(a => load(...a), [id, scene, W, H]);
if (process.env.STRIP) { // раскадровка одного круга бега: по кадру на каждую STRIP-ю долю, с боков из YAWS
  const ph = await p.evaluate('phases'), N = +process.env.STRIP, start = ph.findIndex((v, i) => i && v < ph[i - 1]), list = [], [from, to] = (process.env.SPAN || '0,0').split(',').map(v => v * 30); // SPAN=с,по секунды для сцен без круга
  if (to) for (let k = 0; k < N; k++) list.push(Math.min(ph.length - 1, Math.round(from + (to - from) * k / (N - 1))));
  else for (let k = 0; k < N; k++) { let best = start, far = 9; for (let i = start; i < ph.length && !(i > start + 2 && ph[i] < ph[i - 1]); i++) { const e = Math.abs(ph[i] - k / N); if (e < far) [far, best] = [e, i]; } list.push(best); }
  fs.mkdirSync(`${out}/strip`, { recursive: true });
  for (const [y, yaw] of process.env.YAWS.split(',').entries()) for (const [k, i] of list.entries()) { const u = await p.evaluate(a => { draw(...a); return document.querySelector('canvas').toDataURL('image/jpeg', .93); }, [i, +yaw]); fs.writeFileSync(`${out}/strip/${id}_${y}_${k}.jpg`, Buffer.from(u.split(',')[1], 'base64')); }
  await b.close(); srv.close(); process.exit(); }
const n = await p.evaluate('count'), ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', '30', '-c:v', 'mjpeg', '-i', '-', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '20', `${out}/${id}_${scene}.mp4`]);
for (let i = 0; i < n; i++) { const u = await p.evaluate(i => { draw(i[0], i[1]); return document.querySelector('canvas').toDataURL('image/jpeg', .93); }, [i, process.env.YAW ? +process.env.YAW : undefined]); ff.stdin.write(Buffer.from(u.split(',')[1], 'base64')); }
ff.stdin.end(); await new Promise(r => ff.on('close', r)); await b.close(); srv.close(); console.log(id, scene, n, 'кадров');
