// Сетка ролика: кадры в секунду и темп музыки, одна на обе копии.
const cut = globalThis.CUT ?? globalThis.process?.env?.CUT ?? '';
export const FPS = /^(reel|probe)/.test(cut) ? 60 : 30, BPM = 152;
