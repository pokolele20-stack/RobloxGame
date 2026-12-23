#!/usr/bin/env python3
"""Перевод Roblox: включает языки и автоперевод и отдаёт переводчику все строки игры. Русские переводы в таблице наши.
Запуск: python3 tools/roblox/translate.py   (нужен RBX_KEY_FILE). Повторять после новых строк в L10n."""
import json, os, pathlib, re, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[2]; U = subprocess.run(['bash', '-c', '. tools/roblox/common.sh; echo $RBX_UNIVERSE'], cwd=root, capture_output=True, text=True).stdout.strip()
G, T = f'https://apis.roblox.com/legacy-game-internationalization/v1/supported-languages/games/{U}', 'https://apis.roblox.com/legacy-localization-tables/v1'
LANGS = 'ru es pt fr de it pl tr id vi th ja ko zh-hans zh-hant ar'.split()
def call(method, url, body=None):
    r = subprocess.run(['bash', '-c', '. tools/roblox/common.sh; rbx -X "$1" -H "Content-Type: application/json" ${3:+--data-binary @-} "$2"', '_', method, url, '1' if body is not None else ''], input=json.dumps(body) if body is not None else '', capture_output=True, text=True, cwd=root)
    try: d = json.loads(r.stdout or '{}')
    except ValueError: d = {'errors': r.stdout[:200]}
    if isinstance(d, dict) and d.get('errors'): print('НЕТ', method, url.split('/v1/')[1], str(d['errors'])[:200])
    return d
rows = {}
for f in ['src/client/L10n.luau', *map(str, (root / 'src/shared').glob('*.luau'))]:
    s = (root / f).read_text(); S = r'"((?:[^"\\]|\\.)*)"'
    for pat in (r'\{ ' + S + ', ' + S + r',? \}' if 'L10n' in f else None, r'en = ' + S + r',\s*ru = ' + S, r'add\("\w+", \d, \d, ' + S + ', ' + S if 'PetData' in f else None):
        for en, ru in re.findall(pat, s) if pat else []:
            def slot(t, n=[0]):
                n = [0]
                def one(m): n[0] += 1; return '{%d}' % n[0]
                return re.sub(r'%[sd]', one, t.replace('\\n', '\n').replace('\\"', '"').replace('%%', '%'))
            if re.search('[A-Za-z]{2}', re.sub('%[sd]', '', en)): rows[slot(en)] = slot(ru)
print(len(rows), 'строк')
if 'list' in sys.argv: print('\n'.join(f'{a} | {b}' for a, b in rows.items())); sys.exit()
call('PATCH', G, [{'languageCodeType': 'Language', 'languageCode': c, 'delete': False} for c in LANGS])
for c in LANGS[1:]: call('PATCH', f'{G}/languages/{c}/automatic-translation-status', True)
print({x['languageCode']: x['isAutomaticTranslationEnabled'] for x in call('GET', f'{G}/automatic-translation-status').get('data', [])})
print(call('PATCH', f'{T}/autolocalization/games/{U}/settings', {'isAutolocalizationEnabled': True, 'shouldUseLocalizationTable': True, 'isAutomaticEntriesSettingEnabled': False}))
table = call('POST', f'{T}/autolocalization/games/{U}/autolocalizationtable', {})['autoLocalizationTableId']; entries = [{'identifier': {'key': '', 'context': '', 'source': a}, 'translations': [{'locale': 'ru', 'translationText': b}]} for a, b in rows.items()]
for i in range(0, len(entries), 50):
    r = call('PATCH', f'{T}/localization-table/tables/{table}?gameId={U}', {'entries': entries[i:i + 50]}); print(i, str(r.get('failedEntriesAndTranslations', r))[:300])
print(call('GET', f'{T}/localization-table/tables/{table}/entry-count?gameId={U}'))
