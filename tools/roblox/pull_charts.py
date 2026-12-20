# Тянет официальные чарты Roblox (explore-api) и сведения об играх (games API). Ключ не нужен.
import json, uuid, urllib.request, urllib.parse, time, sys
def get(url):
    for i in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'chart-reader'}), timeout=30) as r: return json.load(r)
        except Exception as e:
            err = e; time.sleep(2 + 2 * i)
    print('FAIL', url[:120], err, file=sys.stderr); return {}
sid = str(uuid.uuid4()); base = 'https://apis.roblox.com/explore-api/v1/'
sorts = {}; tok = ''
for _ in range(8):
    d = get(base + f'get-sorts?sessionId={sid}&device=computer&country=all' + (f'&sortsPageToken={urllib.parse.quote(tok)}' if tok else ''))
    for s in d.get('sorts', []):
        if s.get('contentType') == 'Games': sorts[s['sortId']] = {'name': s.get('sortDisplayName'), 'games': s.get('games') or []}
    tok = d.get('nextSortsPageToken') or ''
    if not tok: break
# дотянуть полные списки ключевых чартов
for sid_ in list(sorts):
    d = get(base + f'get-sort-content?sessionId={sid}&sortId={sid_}&device=computer&country=all')
    if d.get('games'): sorts[sid_]['games'] = d['games']
ids = sorted({g['universeId'] for s in sorts.values() for g in s['games']})
info = {}
for i in range(0, len(ids), 50):
    d = get('https://games.roblox.com/v1/games?universeIds=' + ','.join(map(str, ids[i:i + 50])))
    for g in d.get('data', []): info[g['id']] = {k: g.get(k) for k in ('name', 'playing', 'visits', 'favoritedCount', 'created', 'updated', 'genre', 'genre_l1', 'genre_l2', 'maxPlayers', 'rootPlaceId')} | {'creator': (g.get('creator') or {}).get('name'), 'creatorType': (g.get('creator') or {}).get('type')}
votes = {}
for i in range(0, len(ids), 50):
    d = get('https://games.roblox.com/v1/games/votes?universeIds=' + ','.join(map(str, ids[i:i + 50])))
    for v in d.get('data', []): votes[v['id']] = (v.get('upVotes'), v.get('downVotes'))
json.dump({'pulled': time.strftime('%Y-%m-%d %H:%M UTC', time.gmtime()), 'sorts': sorts, 'info': info, 'votes': votes}, open(sys.argv[1] if len(sys.argv) > 1 else 'out/charts.json', 'w'))
print('sorts:', {k: (v['name'], len(v['games'])) for k, v in sorts.items()}); print('unique games', len(ids), 'details', len(info))
