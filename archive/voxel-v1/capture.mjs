// Снимает кадры анимации по времени и сохраняет модель питомца в GLB.
// Запуск: node capture.mjs [stills|frames]
import { createRequire } from 'node:module';
import http from 'node:http';
const { chromium } = createRequire(import.meta.url)('playwright');
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const mode = process.argv[2] || 'stills';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.woff2': 'font/woff2', '.css': 'text/css' };

const server = http.createServer((req, res) => {
  const p = path.normalize(path.join(root, decodeURIComponent(req.url.split('?')[0])));
  if (!p.startsWith(root) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'content-type': types[path.extname(p)] || 'application/octet-stream' });
  fs.createReadStream(p).pipe(res);
});
await new Promise((r) => server.listen(0, '127.0.0.1', r));
const url = `http://127.0.0.1:${server.address().port}/index.html?capture`;

const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const out = path.join(root, 'out'); fs.mkdirSync(out, { recursive: true });

async function open(width, height, scale) {
  const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: scale });
  page.on('pageerror', (e) => console.error('PAGE ERROR', e.message));
  page.on('console', (m) => { if (m.type() === 'error') console.error('CONSOLE', m.text()); });
  await page.goto(url);
  await page.waitForFunction('window.READY === true', null, { timeout: 60000 });
  return page;
}

if (mode === 'stills') {
  const page = await open(960, 540, 2);
  for (const t of [0.65, 1.62, 1.9, 2.3, 3.4]) {
    await page.evaluate((x) => window.renderAt(x), t);
    await page.screenshot({ path: path.join(out, `still_${t.toFixed(2)}.png`) });
  }
  const b64 = await page.evaluate(() => window.exportGLB());
  fs.writeFileSync(path.join(out, 'pet_fox_ember.glb'), Buffer.from(b64, 'base64'));
} else {
  const fps = 25;
  const page = await open(960, 540, 1);
  const dur = await page.evaluate(() => window.DURATION);
  const dir = path.join(out, 'frames'); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
  const n = Math.round(dur * fps);
  for (let i = 0; i < n; i++) {
    await page.evaluate((x) => window.renderAt(x), i / fps);
    await page.screenshot({ path: path.join(dir, `f_${String(i).padStart(4, '0')}.png`) });
  }
  console.log('frames', n);
}
await browser.close();
server.close();
