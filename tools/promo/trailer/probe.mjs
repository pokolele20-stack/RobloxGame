// Просмотр любой записи игровой камерой: CUT=probe CLIP=имя FROM= TO=
const q = globalThis.PROBE || (globalThis.process ? { clip: process.env.CLIP, a: +process.env.FROM || 0, b: +process.env.TO || 5 } : JSON.parse(await (await fetch('/tape/probe.json')).text()));
if (globalThis.process) (await import('fs')).writeFileSync('out/trailer/probe.json', JSON.stringify(q));
export const WIDE = true, GAME = true, SHOTS = [{ id: 'p', clip: q.clip, long: q.b - q.a, t: [q.a, q.b], hand: 0, clean: 0, cam: q => ({ eye: q.tape.eye, at: q.tape.eye.clone().addScaledVector(q.tape.f, 30), fov: q.tape.fov }) }];
