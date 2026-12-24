--!strict
-- Живая густая жижа: комок в полёте тянется, дрожит и волочит хвост, перед дорогой собирается, шлёпается, выбрасывает языки и расползается кляксой.
-- Модель одна, giant_goo (tools/sculpt/giant_goo.py), форму держат кости: Nose низ, Rim1..8 бока, Tail1 и Tail2 хвост, Tail3 конец тонкой нити, Bit1..3 мелкие капли.
-- Все размеры внутри в радиусах комка. Ничего не копится между кадрами: форма зависит только от времени, поэтому на редких кадрах она та же.
local Rig = require(script.Parent.Rig)

local Goo = {}
local UP = Vector3.yAxis
local HIDE = CFrame.new(0, -300, 0)
local RIMS = 8
local LOBE = { 1.3, 0.8, 1.04, 0.66, 1.36, 0.9, 0.72, 1.12 } -- длина языков кляксы: ни один не равен соседнему
export type Glob = { rig: Rig.Rig, r: number, seed: number, dir: { Vector3 }, shown: boolean }

function Goo.new(r: number, seed: number, parent: Instance): Glob
	local rig = Rig.new("giant_goo", nil, nil, "normal", "giant_goo")
	Rig.resize(rig, r)
	rig.model.Parent = parent
	local dir = {}
	for i = 1, RIMS do
		local home = rig.nodes[rig.index["Rim" .. i]].home :: Vector3
		dir[i] = Vector3.new(home.X, 0, home.Z).Unit
	end
	rig:place(HIDE)
	return { rig = rig, r = r, seed = seed, dir = dir, shown = false }
end

function Goo.hide(g: Glob)
	if g.shown then
		g.shown = false
		g.rig:place(HIDE)
	end
end

local function ramp(t: number, a: number, b: number): number
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

local function shift(g: Glob, name: string, by: Vector3)
	g.rig:shift(name, CFrame.new(by * g.r))
end

-- Летит. path(t): где середина комка в секунду t, from и to: вылет и касание дороги, root: откуда тянется первая нить.
function Goo.fly(g: Glob, path: (number) -> Vector3, t: number, from: number, to: number, root: Vector3)
	g.shown = true
	local age, left = t - from, to - t
	local at = path(t)
	local way = (path(t + 0.01) - path(t - 0.01)).Unit
	-- К земле он летит уже плашмя: низ смотрит в дорогу.
	way = way:Lerp(-UP, ramp(-left, -0.14, -0.02)).Unit
	-- Ось комка вдоль полёта, первый бок смотрит в землю: на нём висит капля.
	local side = -UP - way * -UP:Dot(way)
	side = if side.Magnitude > 0.05 then side.Unit else Vector3.zAxis
	local frame = CFrame.fromMatrix(at, -side, -way)
	local w = 26 + g.seed % 3 * 2
	local wob = 0.15 + 0.28 * math.exp(-age * 3.2) -- сорвался с нити и трясётся
	local press = ramp(-left, -0.1, 0)
	-- Дышит вдоль полёта: то длиннее и тоньше, то короче и толще. Перед самой дорогой сплющивается.
	local long = (1.26 + 0.34 * math.exp(-age * 2.5) + 0.24 * math.sin(age * w * 0.62 + g.seed)) * (1 - press) + 0.72 * press
	local thin = long ^ -0.5
	shift(g, "Nose", Vector3.new(0, -(long * 0.98 - 1), 0))
	-- Хвост тянется туда, где комок был только что: на дуге он загнут. В начале его держит озеро.
	local hold = 1 - ramp(age, 0.05, 0.2)
	local function trail(late: number, most: number): Vector3
		local p = frame:PointToObjectSpace(path(math.max(from - 0.04, t - late)):Lerp(root, hold * 0.85)) / g.r
		return if p.Magnitude > most then p.Unit * most else p
	end
	local loose = 1 - press * 0.75
	local tail = trail(0.09 + 0.025 * math.sin(age * w * 0.5), 2.5 + 1.1 * hold)
	local mid = tail * 0.52
	shift(g, "Tail2", Vector3.new(tail.X, math.max(tail.Y, 1.15) - 1.0, tail.Z) * loose)
	shift(g, "Tail1", Vector3.new(mid.X, math.max(mid.Y, 0.8) - 0.72, mid.Z) * loose)
	-- Нитка ещё держится за озеро, рвётся и втягивается в хвост.
	local hang = 1 - ramp(age, 0.16, 0.4)
	local far = frame:PointToObjectSpace(path(math.max(from - 0.04, t - 0.17)):Lerp(root, hang)) / g.r
	far = if far.Magnitude > 13 then far.Unit * 13 else far
	shift(g, "Tail3", Vector3.new(far.X, math.max(far.Y, 1.3) - 1.05, far.Z) * loose)
	-- Бока ходят волной: где вздулось, там через миг впадина. Нижний отвисает.
	local flat = math.sqrt(math.max(0, 1 - way.Y * way.Y))
	for i, dir in g.dir do
		local a = (i - 1) / RIMS * 2 * math.pi
		local wave = math.sin(age * w + g.seed) * math.cos(2 * a + g.seed) * 0.75 + math.sin(age * w * 1.31 + 1) * math.cos(3 * a - g.seed) * 0.5
		local sag = (0.42 + 0.14 * math.sin(age * w * 0.45 + g.seed)) * flat * math.max(0, math.cos(a)) ^ 3 * (1 - press)
		local out = thin * (1 + wob * wave) - 1 + sag
		shift(g, "Rim" .. i, dir * out + Vector3.new(0, 0.14 * math.sin(age * w * 0.8 + a) - 0.25 * sag + 0.12 * press, 0))
	end
	-- Мелкие капли отрываются от хвоста и летят следом.
	for n = 1, 3 do
		local off = ramp(age, 0.1 + n * 0.05, 0.3 + n * 0.05) * (1 - ramp(-left, -0.12, 0))
		local p = trail(0.1 + n * 0.035, 1.9 + n * 0.75)
		local swing = Vector3.new(math.sin(g.seed + n * 2 + age * 7), 0, math.cos(g.seed + n * 2.6 + age * 6)) * 0.35
		shift(g, "Bit" .. n, (p + swing) * off)
	end
	g.rig:place(frame)
end

-- Упал: x секунд назад, spot: место на дороге, reach: докуда достают языки (studs).
function Goo.land(g: Glob, spot: CFrame, x: number, reach: number)
	local soak = ramp(x, 1.05, 1.75) -- впитался
	if soak >= 1 then
		Goo.hide(g)
		return
	end
	g.shown = true
	local flat = 1 - (1 - math.clamp(x / 0.1, 0, 1)) ^ 2
	-- Языки проскакивают дальше, чем лягут, и жижа стягивает их обратно; потом медленно ползёт.
	local spread = 1 - math.exp(-8 * x) * math.cos(15 * x)
	local crown = math.sin(math.pi * math.clamp(x / 0.22, 0, 1)) -- край встаёт короной и опадает
	local core = 0.85 - 0.76 * flat - 1.1 * soak
	local tilt = 1.4 * flat
	for i, dir in g.dir do
		local far = reach / g.r * LOBE[(i + g.seed) % RIMS + 1] * (1 + 0.08 * ramp(x, 0.4, 1.2)) * (1 - 0.35 * soak)
		local jelly = (0.09 * math.exp(-3 * x) + 0.02) * math.sin(21 * x + i * 2.1)
		local out = (far - 1) * spread + jelly
		local lift = crown * (0.08 + 0.2 * (i % 2) + 0.08 * math.sin(i * 2.3 + g.seed))
		g.rig:shift("Rim" .. i, CFrame.new((dir * out + UP * ((0.05 - core) * flat + lift)) * g.r) * CFrame.fromAxisAngle(UP:Cross(dir), tilt * (1 - 0.45 * crown)))
	end
	shift(g, "Nose", UP * (0.98 - core) * flat)
	-- Хвост догоняет, падает в середину, и оттуда выпрыгивает густой столбик.
	local fall = 1 - math.clamp(x / 0.13, 0, 1) ^ 2
	local jet = math.sin(math.pi * math.clamp((x - 0.13) / 0.34, 0, 1))
	-- Успокоилась, но ещё дышит: пузырь вздувается и оседает.
	local top = 0.16 * math.exp(-3 * x) * math.sin(20 * x) + 0.22 * ramp(x, 0.45, 0.6) * math.sin(x * 11 + g.seed) ^ 2
	shift(g, "Tail1", UP * (-0.7 * (1 - fall) + 0.35 * fall + 0.6 * jet + top))
	shift(g, "Tail2", UP * (-0.9 * (1 - fall) + 0.9 * fall + 1.8 * jet + top * 1.4))
	shift(g, "Tail3", UP * (-1.04 * (1 - fall) + 1.1 * fall + 1.95 * jet + top * 1.45))
	-- Мелочь разлетается и ложится вокруг точками.
	for n = 1, 3 do
		local u = math.clamp(x / (0.26 + 0.07 * n), 0, 1)
		local a = g.seed * 1.7 + n * 2.2
		local far = (reach / g.r + 0.15 * n) * 1.12
		local down = if u < 1 then 0 else 0.16
		shift(g, "Bit" .. n, Vector3.new(math.cos(a) * far * u, 3.4 * u * (1 - u) * (0.8 + 0.2 * n) + 0.1 - core * u - down, math.sin(a) * far * u))
	end
	g.rig:place(spot * CFrame.new(0, core * g.r, 0))
end

return Goo
