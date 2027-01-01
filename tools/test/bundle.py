"""Склеивает чистые модули src/shared в один файл для luau CLI.
python3 tools/test/bundle.py tools/test/pace.luau | путь -> out/test.luau; затем luau out/test.luau
"""
import pathlib, re, sys
root = pathlib.Path(__file__).resolve().parents[2]
mods = {p.stem: p.read_text() for p in (root/'src/shared').glob('*.luau')}
main = pathlib.Path(sys.argv[1]).read_text()
# Чистый модуль клиента: та же физика, что у сервера, экран ему не нужен.
mods['DuelGhost'] = re.sub(r'Shared:WaitForChild\(("\w+")\)', r'\1', re.sub(r'^local (ReplicatedStorage|Shared) = .*\n', '', (root/'src/client/DuelGhost.luau').read_text(), flags=re.M))
mods['PairTape'] = re.sub(r'Shared:WaitForChild\(("\w+")\)', r'\1', re.sub(r'^local (ReplicatedStorage|Shared) = .*\n', '', (root/'src/client/PairTape.luau').read_text(), flags=re.M))
# Походка: чистый счёт позы, Vector3 и CFrame ей подставляет Cf.
mods['Gait'] = (root/'src/client/Gait.luau').read_text()
mods['LuckyEgg'] = (root/'src/client/LuckyEgg.luau').read_text()
mods['Snare'] = (root/'src/client/Snare.luau').read_text()
mods['Skid'] = (root/'src/client/Skid.luau').read_text()
mods['SwapAct'] = (root/'src/client/SwapAct.luau').read_text()
mods['SwapMoves'] = (root/'src/client/SwapMoves.luau').read_text()
mods['Cf'] = (root/'tools/test/cf.luau').read_text()
mods['Pilot'] = (root/'tools/test/pilot.luau').read_text()
mods['Racer'] = (root/'tools/test/racer.luau').read_text()
# Планировщик двора: сервер настоящий, игрока, часы и Instance подставляет tools/test/paths.luau.
paths = (root/'src/server/Game/Paths.luau').read_text()
paths = re.sub(r'^local (Players|ReplicatedStorage|RunService|Workspace|Shared) = .*\n', '', paths, flags=re.M)
mods['Trips'] = (root/'src/server/Game/Trips.luau').read_text().replace('game:GetService("ReplicatedStorage"):WaitForChild("Shared").Decor', '"Decor"')
mods['Paths'] = re.sub(r'require\(Shared\.(\w+)\)', r'require("\1")', paths).replace('require(script.Parent.Profile)', '{ get = function(): any return PROFILE end }').replace('require(script.Parent.Trips)', 'require("Trips")').replace('[Player]', '[any]').replace('player: Player', 'player: any')
out = ['local __m, __c = {}, {}',
 'local Color3 = { fromHex = function(h) return h end, new = function() return 0 end }',
 'if not Vector3 then Vector3 = { new = function(x, y, z) return { X = x, Y = y, Z = z } end } end',
 'local script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) }',
 'local function require(n) if __c[n] == nil then __c[n] = __m[n]() end return __c[n] end']
for name, src in mods.items():
    if name in ('Net', 'L10n') : continue
    src = re.sub(r'^\s*export type', 'type', src, flags=re.M)
    src = re.sub(r'(\w+)\.(\w+)(?=[ ,)}=\n])', lambda m: m.group(0), src)
    # типы из других модулей в CLI не видны
    names = r'(?:Decor|Walk|Reach|Balance|Hills|Track|Sim|Zones|PetData|Eggs|Weather|Journey|Merchant|Egg3)\.\w+'
    src = re.sub(r':\s*\{\s*' + names + r'\s*\}', ': any', src)
    src = re.sub(r'(::?)\s*' + names, r'\1 any', src)
    src = re.sub(r'\{ (Balance|Track)\.\w+ \}', '{ any }', src)
    src = re.sub(r'(Balance|Track)\.(RunStats|Item|Sled|Wild)\??', 'any', src)
    out.append(f'__m[{name!r}] = function()\n{src}\nend')
out.append(main)
(root/'out').mkdir(exist_ok=True)
(root/'out/test.luau').write_text('\n'.join(out))
