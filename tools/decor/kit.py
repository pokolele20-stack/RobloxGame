"""kit_decor -> out/decor/models/kit_decor.{skin,box}.json, ничего в общие папки не пишет. python3 -I tools/decor/kit.py [имя,имя]"""
import sys, pathlib
root = pathlib.Path(__file__).resolve().parents[2]; here = root / 'tools/sculpt'; only = sys.argv[1].split(',') if len(sys.argv) > 1 else None
t = (here / 'export.py').read_text().replace("out = root / 'out/models'", "out = root / 'out/decor/models'").replace("jf = root / f'assets/models/{K.id}.json'", "jf = out / f'{K.id}.json'")
t = t[:t.index('for name in sys.argv[1:]:')].replace("bpy.ops.export_scene.fbx(filepath=str(f), object_types={'MESH'}", "(lambda **k: f.write_text(''))(filepath=str(f), object_types={'MESH'}")
g = {'__file__': str(here / 'export.py'), '__name__': 'x'}; exec(compile(t, 'export', 'exec'), g)
g['bpy'].ops.wm.read_factory_settings(use_empty=True); p = here / 'kit_decor.py'; s = p.read_text()
if only: s = s.replace('\nK.done()\n', f'\nK.list = [q for q in K.list if q[0] in {only!r}]\nK.id = "kit_part"\nK.done()\n')
exec(compile(s, str(p), 'exec'), {'__file__': str(p), '__name__': '__main__'})
