"""Верх каждой вещи двора: на какой высоте над снегом встанет лапа в точке x, z вещи -> src/client/Tops.luau (YardLife, Play).
Шаг 0,35 stud, выше 9 не меряем: туда не залезают. python3 -I tools/decor/kit.py && python3 -I tools/decor/tops.py"""
import json, re, pathlib, numpy as np
root = pathlib.Path(__file__).resolve().parents[2]; at = root / 'out/decor/models'; C, ABC = .35, '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_'
skin, box = (json.loads((at / f'kit_decor.{k}.json').read_text()) for k in ('skin', 'box')); rows = []; text = (root / 'src/shared/Decor.luau').read_text()
for id, w, d, h in re.findall(r'\t(\w+) = \{ n = \d+.*? w = (\d+), d = (\d+), h = ([\d.]+)', text):
    name = 'decor_' + id; T = np.concatenate([(np.array(v['p']).reshape(-1, 3) * box[name][k][1] + box[name][k][0]).reshape(-1, 3, 3) for k, v in skin[name].items()])
    n, m = round(int(w) * 3.5 / C) + 1, round(int(d) * 3.5 / C) + 1; X, Z = np.meshgrid((np.arange(n) - (n - 1) / 2) * C, (np.arange(m) - (m - 1) / 2) * C, indexing='ij'); H = np.zeros((n, m))
    for a, b, c in T:
        D = (b[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b[2] - a[2])
        if abs(D) < 1e-9: continue
        u = ((X - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (Z - a[2])) / D; v = ((b[0] - a[0]) * (Z - a[2]) - (X - a[0]) * (b[2] - a[2])) / D; ok = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
        H = np.where(ok, np.maximum(H, a[1] + u * (b[1] - a[1]) + v * (c[1] - a[1])), H)
    top = T[..., 1].max(); print(f'{id:9} h {h:>5} модель {top:5.2f}  середина {H[n // 2, m // 2]:5.2f}')
    q = np.round(np.minimum(H, 9) / 9 * 4095).astype(int).T.ravel(); s, i = '', 0     # одинаковые подряд сворачиваются: .число повторов
    while i < len(q):
        j = i
        while j < len(q) and q[j] == q[i] and j - i < 63: j += 1
        s += ABC[q[i] // 64] + ABC[q[i] % 64] if j - i < 2 else '.' + ABC[j - i] + ABC[q[i] // 64] + ABC[q[i] % 64]; i = j
    rows.append(f'\t{id} = "{s}",')
(root / 'src/client/Tops.luau').write_text(f'''--!strict
-- Верх вещей двора: высота над снегом в точке вещи. Сетки пишет tools/decor/tops.py по самим моделям, руками не править.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Decor = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Decor"))
local C, TOP = {C}, 9 -- шаг сетки и самая большая высота
local list: {{ [string]: string }} = {{
''' + '\n'.join(rows) + '''
}
local ABC = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"
local code: { [string]: number } = {}
for i = 1, 64 do
	code[string.sub(ABC, i, i)] = i - 1
end
local grids: { [string]: { number } } = {}
local function grid(id: string): { number }
	local g = grids[id]
	if not g then
		g = {}
		local s, i = list[id] or "", 1
		while i <= #s do
			local many = 1
			if string.sub(s, i, i) == "." then
				many = code[string.sub(s, i + 1, i + 1)]
				i += 2
			end
			local h = (code[string.sub(s, i, i)] * 64 + code[string.sub(s, i + 1, i + 1)]) / 4095 * TOP
			for _ = 1, many do
				table.insert(g, h)
			end
			i += 2
		end
		grids[id] = g
	end
	return g
end

local Tops = {}
-- x, z в осях вещи (перед к -Z), 0 её середина. Мимо вещи 0: снег.
function Tops.at(id: string, x: number, z: number): number
	local it = Decor.items[id]
	local n, m = math.round(it.w * 3.5 / C) + 1, math.round(it.d * 3.5 / C) + 1
	local u, v = x / C + (n - 1) / 2, z / C + (m - 1) / 2
	if u < 0 or v < 0 or u >= n - 1 or v >= m - 1 then
		return 0
	end
	local g, i, j = grid(id), math.floor(u), math.floor(v)
	local a, b, k = u - i, v - j, j * n + i + 1
	return ((g[k] or 0) * (1 - a) + (g[k + 1] or 0) * a) * (1 - b) + ((g[k + n] or 0) * (1 - a) + (g[k + n + 1] or 0) * a) * b
end
-- То же в осях двора.
function Tops.yard(t: Decor.Thing, x: number, z: number): number
	local p = Decor.at(t):PointToObjectSpace(Vector3.new(x, 0, z))
	return Tops.at(t.id, p.X, p.Z)
end

return Tops
''')
