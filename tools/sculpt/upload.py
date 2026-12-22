"""Загружает out/models/<id>.fbx зверей и наборов в Roblox (новый ассет или новая версия) и пишет assetId в assets/models/<id>.json.
Без имён берёт всех, у кого FBX новее отметки. Запуск: RBX_KEY_FILE=... python3 tools/sculpt/upload.py [id ...]"""
import sys, json, pathlib, subprocess, hashlib, concurrent.futures as cf
root = pathlib.Path(__file__).resolve().parents[2]; ids = sys.argv[1:] or [p.stem for p in (root / 'assets/models').glob('*.json') if {'skin', 'kit'} & set(json.loads(p.read_text()))]
def up(i):
    jf, f = root / f'assets/models/{i}.json', root / f'out/models/{i}.fbx'; d = json.loads(jf.read_text())
    if not f.exists(): return i, 'нет FBX'
    mark = hashlib.sha1((root / f'out/models/{i}.skin.json').read_bytes()).hexdigest()[:12]
    if d.get('assetId') and d.get('mark') == mark: return i, 'без изменений'
    r = subprocess.run(['bash', str(root / 'tools/roblox/upload_model.sh'), str(f), '' if d.get('assetId') else i, *([str(d['assetId'])] if d.get('assetId') else [])], capture_output=True, text=True); w = r.stdout.split()
    if len(w) > 1 and w[0] == 'assetId' and w[1].isdigit(): d['assetId'], d['mark'] = int(w[1]), mark; jf.write_text(json.dumps(d, ensure_ascii=False, indent=1))
    return i, r.stdout.strip()[:200] or r.stderr[:200]
with cf.ThreadPoolExecutor(4) as ex:
    for x in ex.map(up, ids): print(*x)
