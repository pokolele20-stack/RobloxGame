"""Лепит tools/sculpt/kit_guest.py и кладёт сетки рядом с наборами игры: out/preview/kits_own.json (его берёт render.mjs при OWN=1). В Roblox ничего не грузит."""
import sys, json, pathlib, re, numpy as np
root = pathlib.Path(__file__).resolve().parents[3]; sys.path.insert(0, str(root / 'tools/sculpt')); import lib, bpy
src = (root / 'tools/sculpt/export.py').read_text(); ns = {'np': np}; exec(src[src.index('def corners'):src.index('def inside')], ns); view, box = {}, {}
def grab(K):
    for name, f, nodes in K.list:
        m = K.make(name, f, nodes); old = set(bpy.data.objects); rig, obs = m.objects(); view[name] = {'kit': look, 'm': {}}; box[name] = {}
        for o in obs:
            slot = 'Body__' + (o.name.split('.')[0][len(name) + 1:] or 'Skin'); V = ns['corners'](o.data, 32); a = np.array(V['p']); l, h = a.min(0), a.max(0)
            V['p'] = ((a - (l + h) / 2) / np.maximum(h - l, 1e-6)).round(4).ravel().tolist(); view[name]['m'][slot] = V; box[name][slot] = [((l + h) / 2).round(3).tolist(), (h - l).round(3).tolist()]
        for o in [o for o in bpy.data.objects if o not in old]: bpy.data.objects.remove(o)
lib.kit_export = grab
for file, look in (('kit_heap_snow', 'kit_snow'), ('kit_guest', 'kit_yard')): # кучи снега в игре уже есть, здесь только их вид для кадров
    p = root / f'tools/sculpt/{file}.py'; exec(compile(p.read_text(), str(p), 'exec'), {'__file__': str(p), '__name__': '__main__'})
box = {k: v for k, v in box.items() if k.startswith('treat_')}
kits = json.loads((root / 'out/preview/kits.json').read_text()); kits.update(view); (root / 'out/preview/kits_own.json').write_text(json.dumps(kits, separators=(',', ':')))
(root / 'tools/preview/guest/box.json').write_text(json.dumps(box)); print(box)
