"""Создаёт товары и пропуска из src/shared/Products.luau, у которых id = 0, и вписывает полученные id. Повтор безопасен.
Ключу нужны права developer-product:write и game-pass:write. Запуск: bash -c '. tools/roblox/common.sh; export RBX_KEY RBX_UNIVERSE; python3 tools/roblox/products.py'
С именами (products.py StarterPack PhoenixPack) меняет готовые товары: название, описание, цену и картинку, и показывает, что теперь на сайте."""
import json, os, pathlib, re, subprocess, sys, time
p = pathlib.Path(__file__).resolve().parents[2] / 'src/shared/Products.luau'
U = os.environ['RBX_UNIVERSE']
icons = p.parents[2] / 'out/promo/items'      # картинки рисует tools/promo/items.py
URL = {'passes': (f'https://apis.roblox.com/game-passes/v1/universes/{U}/game-passes', 'gamePassId'),
       'products': (f'https://apis.roblox.com/developer-products/v2/universes/{U}/developer-products', 'productId')}
group = None
lines = p.read_text().split('\n')
for n, line in enumerate(lines):
    if re.match(r'\s*(\w*\.)?passes\s*=|.*Products\.passes = ', line): group = 'passes'
    elif re.match(r'\s*(\w*\.)?products\s*=|.*Products\.products = ', line): group = 'products'
    m = re.match(r'\s*(\w+) = \{ id = (\d+), price = (\d+),.* en = "([^"]+)".* den = "([^"]*)"', line)
    if m and m[1] in sys.argv[1:]:
        key, id, price, name, about = m.groups(); url = f'{URL[group][0]}/{id}'
        def ask(*a): return subprocess.run(['curl', '-s', '-H', '@-', *a], input=f"x-api-key: {os.environ['RBX_KEY']}\n", capture_output=True, text=True).stdout
        r = ask('-X', 'PATCH', '-w', '%{http_code}', '--form-string', f'name={name}', '--form-string', f'description={about or name}', '--form-string', f'price={price}',
                '--form-string', 'isForSale=true', '-F', f'imageFile=@{icons / key}.png;type=image/png', url)
        print(group, key, id, 'ответ', r[:300]); time.sleep(1); print(ask(url + '/creator')[:600])
        if not r.endswith('204') and not r.endswith('200'): sys.exit(1)
    if sys.argv[1:]: continue
    m = re.match(r'\s*(\w+) = \{ id = 0, price = (\d+),.* en = "([^"]+)".* den = "([^"]*)"', line)
    if not m or not group: continue
    url, field = URL[group]
    key, price, name, about = m.groups()
    r = subprocess.run(['curl', '-s', '-X', 'POST', '-H', '@-', '--form-string', f'name={name}', '--form-string', f'description={about or name}',
                        '--form-string', f'price={price}', '--form-string', 'isForSale=true', '-F', f'imageFile=@{icons / key}.png;type=image/png', url],
                       input=f"x-api-key: {os.environ['RBX_KEY']}\n", capture_output=True, text=True).stdout
    try: new = json.loads(r).get(field) or json.loads(r).get('id')
    except ValueError: new = None
    if not new: print(group, key, 'не создан:', r[:300]); sys.exit(1)
    lines[n] = line.replace('id = 0', f'id = {new}', 1); p.write_text('\n'.join(lines)); print(group, key, new); time.sleep(1)
print('готово')
