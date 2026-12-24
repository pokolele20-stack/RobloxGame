// Времена звуков первой копии по дублям: node tools/promo/trailer/events.mjs > out/trailer/promo2.events.json
import { readFileSync } from 'fs';
import { SHOTS, when } from './shots.mjs';
const out = [], last = {};
for (const s of SHOTS) {
  const L = readFileSync('out/trailer/' + s.clip + '.jsonl', 'utf8').split('\n').map(x => JSON.parse(x)).filter(f => !f.cut), t0 = L[0].t || 0;
  L.forEach((f, i) => { const t = f.t === undefined ? i / 30 : f.t - t0; if (t >= s.t[0] && t <= s.t[1]) for (const q of f.a || []) { const at = when(s, t); if (at - (last[q[0]] ?? -9) > .12) { last[q[0]] = at; out.push({ t: +at.toFixed(3), what: q[0] }); } } });
}
console.log(JSON.stringify(out));
