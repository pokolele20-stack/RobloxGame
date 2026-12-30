--!strict
-- Как друг попадает в сани: ждал за ними, сзади спрыгнул хранитель, друг удирает к саням и почти добежал, но хранитель его достал.
-- Удар у каждого свой (PairHit), друг летит по дуге, вертится вокруг своей середины, перед санями собирается, плюхается на задок и подскакивает.
-- Всё здесь зависит только от времени, поэтому каюр и пассажир видят одно и то же, и частота экрана ничего не меняет. Места в осях саней: x вправо, y вверх, z назад.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Double = require(script.Parent.Double)
local Path = require(script.Parent.Path)
local TrackView = require(script.Parent.TrackView)
local Man = require(script.Parent.SnowMan)
local Move = require(script.Parent.SnowMove)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Sim = require(Shared:WaitForChild("Sim"))

local Film = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, exp, pi, clamp = math.sin, math.exp, math.pi, math.clamp

local RUN = 1.2 -- от приземления хранителя до удара
local FLY = 0.95 -- от удара до саней
local STOP = 0.07 -- на ударе всё замирает на два-четыре кадра: так он чувствуется
local PLACE = V3(-2, 0, 21) -- где друг ждёт
local HIT = 13.5 -- где его достаёт удар: до саней три шага. Ближе нельзя: морда хранителя задевала бы задок длинных саней
local OFF = 0.36 -- через столько после посадки хранителя он побежал
Film.SIT = 1.5 -- через столько после падения он уже сидит
Film.OUT = 1.1 -- через столько после удара хранитель снова стоит как обычно

-- back: где стоит хранитель. high: высота дуги над прямой до саней. flip: кувырков вперёд (меньше нуля назад), wheel: колесом. hold: столько друга держат, прежде чем бросить, up: откуда бросят.
-- arch: куда выгнуло ударом: меньше нуля прогнулся назад (толкнули в спину), больше сложился пополам (подбросили снизу).
-- side: на столько его уносит вбок посреди дуги, когда бьют сбоку: бьющий не должен проходить сквозь него.
-- late: через столько после удара начал вертеться. Крутится назад, поэтому сначала отлетает от кулака, иначе голова уходит в него.
export type Kind = { back: number, high: number, flip: number, wheel: number, arch: number, hold: number?, up: Vector3?, late: number?, side: number? }
local KIND: { [string]: Kind } = {
	yeti_king = { back = 32.5, high = 12.5, flip = -2, wheel = 0, arch = -1, late = 0.04 },
	forest_leshy = { back = 30.5, high = 11, flip = 2, wheel = 0, arch = -0.6 },
	crystal_dimetrodon = { back = 38, high = 12, flip = 1, wheel = 0, arch = 1, late = 0.05 },
	dune_ammit = { back = 32.5, high = 5.5, flip = 1, wheel = 0, arch = 0.8, hold = 0.3, up = V3(-1.4, 15, 13) },
	candy_kraken = { back = 35.5, high = 10.5, flip = 0, wheel = -2, arch = -0.4, late = 0.06, side = -4 },
	inferno_dragon = { back = 29.5, high = 12, flip = -1, wheel = 0, arch = -1, late = 0.05 },
	toxic_hydra = { back = 35.5, high = 10, flip = 1, wheel = 0, arch = -0.8, late = 0.06 },
	void_tarasque = { back = 43, high = 10, flip = 0, wheel = 1, arch = -0.5, late = 0.04, side = 3 },
}
Film.KIND = KIND

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Поза числами: так две можно смешать
---------------------------------------------------------------------------
-- hip, knee, arm, folds, wide по два числа (левая, правая), затем lean, neck, turn, twist, fall, hop.
export type Flat = { number }
function Film.flat(p: any): Flat
	local fold, wide = p.folds or { p.fold or 0, p.fold or 0 }, p.wide or { p.splay or 0.1, p.splay or 0.1 }
	return { p.hip[1], p.hip[2], p.knee[1], p.knee[2], p.arm[1], p.arm[2], fold[1], fold[2], wide[1], wide[2], p.lean or 0, p.neck or 0, p.turn or 0, p.twist or 0, p.fall or 0, p.hop or 0 }
end
function Film.mix(a: Flat, b: Flat, u: number): Flat
	local out = {}
	for i = 1, 16 do
		out[i] = a[i] + (b[i] - a[i]) * u
	end
	return out
end
-- root: где середина тела. Без него тело стоит стопами в at.
function Film.put(d: Double.Double, f: Flat, at: CFrame?, root: CFrame?)
	d.soft = 1
	Double.act(d, at or CFrame.identity, { hip = { f[1], f[2] }, knee = { f[3], f[4] }, arm = { f[5], f[6] }, fold = 0.3, folds = { f[7], f[8] }, wide = { f[9], f[10] }, lean = f[11], neck = f[12], turn = f[13], twist = f[14], fall = f[15], hop = f[16] })
	if root then
		d.root.CFrame = root
	end
end

-- Плавно через все ключи, без остановки в каждом: { когда, что }. Что: число, вектор или поза.
local function hermite(a: any, b: any, va: any, vb: any, u: number, h: number): any
	local u2, u3 = u * u, u * u * u
	return a * (2 * u3 - 3 * u2 + 1) + va * ((u3 - 2 * u2 + u) * h) + b * (3 * u2 - 2 * u3) + vb * ((u3 - u2) * h)
end
function Film.track(keys: { { any } }, t: number): any
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while t >= keys[i + 1][1] do
		i += 1
	end
	local function slope(j: number): any -- на краях стоит
		if j == 1 or j == n then
			return keys[1][2] * 0
		end
		return (keys[j + 1][2] - keys[j - 1][2]) / (keys[j + 1][1] - keys[j - 1][1])
	end
	local a, b = keys[i], keys[i + 1]
	local h = b[1] - a[1]
	return hermite(a[2], b[2], slope(i), slope(i + 1), (t - a[1]) / h, h)
end
-- То же для поз: каждая из шестнадцати чисел сама по себе.
local function poses(keys: { { any } }, t: number): Flat
	local out = {}
	for i = 1, 16 do
		local one = {}
		for j, k in keys do
			one[j] = { k[1], k[2][i] }
		end
		out[i] = Film.track(one, t)
	end
	return out
end
Film.poses = poses

---------------------------------------------------------------------------
-- Друг
---------------------------------------------------------------------------
-- body: где его середина в миг удара, в осях саней. squash: насколько его сплющило на стоп-кадре.
export type Film = { t: number, land: number, kick: number, down: number, over: number, home: CFrame, d: number, x: number, seat: Vector3, spray: number, step: number, said: { [string]: boolean }, kind: Kind, body: CFrame, squash: number, pal: CFrame?, sag: number }

function Film.new(s: Sim.State, party: any): Film
	local land = Guard.fly + Guard.pre
	local kick = land + RUN
	local down = kick + FLY
	local kind = KIND[(Guard.rig :: Rig.Rig).id] or KIND.forest_leshy
	-- Хранитель встаёт так, чтобы достать до места удара, не сходя с места.
	Guard.stand = kind.back - 4
	return {
		t = 0, land = land, kick = kick, down = down, over = down + 0.15, home = Path.frame(s.d, s.x, 0), d = s.d, x = s.x, seat = party.hind, spray = 0, step = 0, said = {}, kind = kind,
		body = CFrame.new(PLACE.X, 2.8, HIT) * A(-0.3, 0, 0), squash = 0, pal = nil, sag = 0,
	}
end
-- Место на дороге: далеко за санями она уже идёт иначе, чем под ними.
function Film.at(f: Film, v: Vector3): CFrame
	return Path.frame(f.d - v.Z, f.x + v.X, v.Y)
end

local STEP = 1.95 -- длина шага
local DUTY = 0.36 -- такую долю круга из двух шагов стопа стоит
local FAR = PLACE.Z - HIT
local SPEED = FAR / (RUN - OFF - 0.13) -- разгон четверть секунды, дальше ровно
local function ran(r: number): number
	r = math.max(0, r)
	return if r < 0.26 then SPEED * r * r / 0.52 else SPEED * (r - 0.13)
end
-- Стопа: пока стоит, её место в мире не меняется, потом переносится на два шага вперёд. s: сколько пробежал, side: 0 левая, 1 правая.
local function tread(s: number, side: number): Double.Step
	local c = (s / STEP + side + DUTY) / 2
	local n = math.floor(c)
	local u = c - n
	local spot = (n * 2 - side) * STEP -- над ней тело посередине опоры
	-- Пятка отрывается первой: стопа поворачивается вокруг носка, а он с места не едет.
	local peel = if u < DUTY then 0.75 * ease((u / DUTY - 0.6) / 0.4) else 0.75
	local up, fore = 0.5 * sin(peel), 0.5 * (1 - math.cos(peel))
	if u < DUTY then
		return { rel = s - spot - fore, up = up, roll = -peel }
	end
	local v = (u - DUTY) / (1 - DUTY)
	local left = 1 - ease(v / 0.35)
	return { rel = s - spot - 2 * STEP * ease(v) - fore * left, up = up * left + 1.05 * sin(pi * v ^ 0.85), roll = -0.75 - 0.35 * sin(pi * v) + 0.95 * ease(v) - 0.2 * ease((v - 0.85) / 0.15) }
end

local function wait(t: number): Flat
	local wave = 0.42 * sin(t * 13)
	return Film.flat({ hip = { 0, 0 }, knee = { 0, 0 }, arm = { 0.2 + 0.1 * sin(t * 6.5), 2.75 }, folds = { 0.35, 0.3 + 0.25 * wave }, wide = { 0.2, 0.32 + wave }, lean = 0.03 + 0.03 * sin(t * 6.5), neck = 0.12 + 0.05 * sin(t * 6.5 - 0.8), twist = 0.12 * sin(t * 3.25) })
end
local JOLT = Film.flat({ hip = { 0, 0 }, knee = { 0, 0 }, arm = { 1.9, 2.1 }, folds = { 0.45, 0.45 }, wide = { 1.15, 1.15 }, lean = -0.14, neck = 0.1, turn = 1.25, twist = 0.4 })
local CROUCH = Film.flat({ hip = { 0, 0 }, knee = { 0, 0 }, arm = { -0.7, 0.9 }, folds = { 0.9, 1.3 }, wide = { 0.3, 0.3 }, lean = 0.5, neck = 0.3, turn = 0.2, twist = -0.1, fall = 0.25 })

local HOP = 0.3 -- от толчка дороги подлетел и встал
-- На земле: ждёт, заметил, подскочил, присел и рванул. Возвращает позу, место под ним, середину тела относительно места и стопы.
local function ground(t: number, land: number, stand: number, leg: number): (Flat, CFrame, CFrame, { Double.Step })
	local q = t - land
	local pose = wait(t)
	local bob = 0.13 * (1 - math.abs(sin(t * 6.5)))
	local lift, fold = 0, 0
	-- Тень накрыла: оглянулся ещё до удара.
	local seen = ease((q + 0.28) / 0.2)
	pose = Film.mix(pose, JOLT, seen * 0.6 + 0.4 * ease(q / 0.09))
	bob += (0.3 - bob) * seen
	local feet: { Double.Step } = { { rel = 0.12, up = 0, roll = 0 }, { rel = -0.12, up = 0, roll = 0 } }
	local r = math.max(0, q - OFF)
	local s = ran(r)
	if q > 0 then
		local v = clamp(q / HOP, 0, 1)
		lift = 4 * 1.35 * v * (1 - v)
		fold = 0.55 * sin(pi * v)
		-- Присел на обе ноги, из приседа толкнулся.
		local low = ease((q - HOP + 0.06) / 0.1) * (1 - ease((q - OFF) / 0.16))
		pose = Film.mix(pose, CROUCH, ease((q - HOP + 0.1) / 0.13))
		bob = bob * (1 - ease(q / 0.05)) + 0.62 * low * leg / 2
	end
	local go = ease(s / 1.1)
	if q > HOP - 0.12 then
		local get = ease((q - HOP + 0.12) / 0.14)
		for i = 1, 2 do
			local w = tread(s, i - 1)
			local f = feet[i]
			feet[i] = { rel = f.rel + (w.rel - f.rel) * get, up = w.up * go, roll = w.roll * go }
		end
	end
	if r > 0 then
		local run = Film.flat(Double.run((s / STEP + DUTY) / 2))
		local back = ease((r - 0.16) / 0.12) * (1 - ease((r - 0.5) / 0.14)) -- оглядывается на бегу
		run[13], run[14] = 1.2 * back, run[14] + 0.3 * back
		run[5], run[6] = run[5] * 1.15 + 0.2, run[6] * 1.15 + 0.2
		run[15] = 0.32 - 0.14 * back
		run[16] = 0
		pose = Film.mix(pose, run, go)
		-- Ниже всего тело посреди опоры, между шагами летит.
		local beat = (s / STEP) * 2 * pi
		bob += (0.17 + 0.1 * math.cos(beat)) * go
	end
	for _, f in feet do
		f.up += lift + fold
	end
	local at = CFrame.new(PLACE.X, 0, PLACE.Z - s)
	return pose, at, CFrame.new(0, stand - bob + lift, -0.3 * pose[15]) * A(-pose[15], 0, 0), feet
end

-- Где сейчас середина друга, пока он на земле.
function Film.spot(f: Film): Vector3
	return V3(PLACE.X, f.body.Position.Y, PLACE.Z - ran(math.min(f.t, f.kick) - f.land - OFF))
end

-- Вертится в полёте: u от удара до саней.
local function spin(k: Kind, u: number): CFrame
	local v = u
	if k.late then
		local q = math.max(0, u * FLY - k.late)
		v = (if q < 0.1 then q * q / 0.2 else q - 0.05) / (FLY - k.late - 0.05)
	end
	local w = v + 0.055 * sin(2 * pi * v) -- сначала быстрее, перед санями раскрылся и вертится медленнее
	local lean = 0.3 * (1 - ease(u / 0.5))
	return A(0, pi * ease((u - 0.3) / 0.62), 0) * A(0, 0, -2 * pi * k.wheel * w) * A(-(2 * pi * k.flip * w + lean) - 0.22 * ease((u - 0.8) / 0.2), 0, 0)
end
local OPEN = Film.flat({ hip = { 0.95, 0.15 }, knee = { 0.5, 1.0 }, arm = { 2.5, 1.6 }, folds = { 0.3, 0.3 }, wide = { 1.15, 1.25 }, lean = -0.1, neck = 0.25 })
local TUCK = Film.flat({ hip = { 1.85, 1.7 }, knee = { 1.9, 1.75 }, arm = { 1.35, 1.5 }, folds = { 0.9, 0.8 }, wide = { 0.35, 0.35 }, lean = 0.65, neck = -0.15 })
local REACH = Film.flat({ hip = { 1.5, 1.3 }, knee = { 0.7, 0.55 }, arm = { 2.0, 2.2 }, folds = { 0.25, 0.25 }, wide = { 0.85, 0.85 }, lean = 0.05, neck = -0.1 })
local CRUSH = Film.flat({ hip = { 1.95, 1.8 }, knee = { 0.75, 0.55 }, arm = { 0.55, 0.65 }, folds = { 0.5, 0.5 }, wide = { 0.75, 0.75 }, lean = 0.85, neck = -0.5 })
local UP = Film.flat({ hip = { 1.15, 1.35 }, knee = { 0.55, 0.8 }, arm = { 2.5, 2.3 }, folds = { 0.25, 0.3 }, wide = { 0.8, 0.95 }, lean = -0.12, neck = 0.25 })
local DOWN = Film.flat({ hip = { 1.6, 1.5 }, knee = { 1.2, 1.0 }, arm = { 0.35, 0.45 }, folds = { 0.45, 0.45 }, wide = { 0.65, 0.6 }, lean = 0.4, neck = -0.25 })
local DAZE = Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 0.45, 2.45 }, folds = { 0.35, 1.9 }, wide = { 0.35, 0.25 }, lean = 0.12, neck = -0.15, twist = 0.1 })
-- Куда бросило тело ударом: руки и ноги отстают.
local function struck(k: Kind): (Flat, Flat)
	if k.arch > 0 then -- подбросили снизу: сложился, руки и ноги повисли, потом их догнало
		local a = k.arch
		return Film.flat({ hip = { 1.0 * a, 0.75 * a }, knee = { 0.35, 0.5 }, arm = { 0.5, 0.3 }, folds = { 0.3, 0.3 }, wide = { 0.5, 0.6 }, lean = 0.95 * a, neck = -0.45 }),
			Film.flat({ hip = { 0.35, 0.05 }, knee = { 0.3, 0.55 }, arm = { 0.7, 0.4 }, folds = { 0.2, 0.2 }, wide = { 0.9, 1.0 }, lean = 0.55 * a, neck = -0.35 })
	end
	local a = -k.arch -- толкнули в спину: прогнулся, голова запрокинута, руки и ноги остались позади
	return Film.flat({ hip = { -0.55 * a, -0.85 * a }, knee = { 0.75, 1.1 }, arm = { -0.35, -0.55 }, folds = { 0.35, 0.35 }, wide = { 0.75, 0.85 }, lean = -0.55 * a, neck = 0.65 * a }),
		Film.flat({ hip = { -0.75 * a, -0.35 * a }, knee = { 1.15, 0.7 }, arm = { -0.75, -0.3 }, folds = { 0.25, 0.25 }, wide = { 1.1, 1.2 }, lean = -0.4 * a, neck = 0.5 * a })
end
-- Болтает руками и ногами: голень и предплечье отстают от бедра и плеча. k: насколько.
local function flail(p: Flat, t: number, k: number): Flat
	local w = t * 17
	p[1] += 0.65 * k * sin(w)
	p[2] -= 0.65 * k * sin(w)
	p[3] += 0.5 * k * sin(w - 1.1)
	p[4] -= 0.5 * k * sin(w - 1.1)
	p[5] += 0.75 * k * sin(w * 0.86 + 0.6)
	p[6] -= 0.75 * k * sin(w * 0.86 + 0.6)
	p[7] += 0.3 * k * sin(w * 0.86 - 0.6)
	p[8] -= 0.3 * k * sin(w * 0.86 - 0.6)
	p[12] += 0.15 * k * sin(w * 0.5)
	return p
end
-- В полёте. from: где середина тела была в миг удара, to: где она сидя.
local function air(f: Film, t: number, before: Flat, from: CFrame, to: CFrame): (Flat, CFrame)
	local k = f.kind
	local s = clamp(t - f.kick, 0, FLY)
	local u = s / FLY
	local hit, trail = struck(k)
	local start = Film.mix(before, hit, f.squash) -- на стоп-кадре его плющит
	local hold = k.hold or 0
	local pose
	if hold > 0 then
		local hang = Film.flat({ hip = { 0.25, -0.1 }, knee = { 0.35, 0.6 }, arm = { 0.95, 0.7 }, folds = { 0.2, 0.2 }, wide = { 0.7, 0.8 }, lean = 0.75, neck = -0.4 }) -- висит задом в зубах
		pose = poses({ { 0, start }, { 0.12, hang }, { hold, trail }, { hold + 0.16, OPEN }, { 0.72 * FLY, TUCK }, { FLY, REACH } }, s)
	else
		pose = poses({ { 0, start }, { 0.1, trail }, { 0.27, OPEN }, { 0.66 * FLY, TUCK }, { FLY, REACH } }, s)
	end
	pose = flail(pose, s, ease((s - 0.08) / 0.14) * (1 - ease((u - 0.58) / 0.2)))
	pose = flail(pose, s, 0.35 * ease((u - 0.86) / 0.1))
	local a, b = from.Position, to.Position
	local at
	if hold > 0 then
		-- Сначала его несут зубы, в миг броска скорость та же, что дальше у дуги.
		local r = (f.home * CFrame.new(k.up :: Vector3)).Position
		local rest = FLY - hold
		local v = (b - r) / rest + V3(0, 4 * k.high / rest, 0)
		if s < hold then
			at = hermite(a, r, Vector3.zero, v, s / hold, hold)
		else
			local w = (s - hold) / rest
			at = r:Lerp(b, w) + V3(0, 4 * k.high * w * (1 - w), 0)
		end
	else
		at = a:Lerp(b, u) + V3(0, 4 * k.high * u * (1 - u), 0) + f.home:VectorToWorldSpace(V3((k.side or 0) * sin(pi * u), 0, 0))
	end
	return pose, CFrame.new(at) * f.home.Rotation * spin(k, u)
end

-- Сел: сплющило, подскочил дважды, помотал головой, потёр затылок. q секунд после падения, sit: поза, в которую он сядет.
local TOSS = { { 0.09, 0.34, 1.25 }, { 0.49, 0.17, 0.28 } } -- когда подлетел, на сколько и как высоко
local function plop(q: number, seat: CFrame, sit: Flat): (Flat, CFrame)
	local end_ = Film.SIT
	local pose = poses({ { 0, REACH }, { 0.08, CRUSH }, { 0.25, UP }, { 0.47, DOWN }, { 0.68, DAZE }, { 1.02, DAZE }, { end_, sit } }, q)
	pose[13] += 0.55 * sin((q - 0.6) * 21) * ease((q - 0.6) / 0.08) * (1 - ease((q - 0.95) / 0.2)) -- трясёт головой
	pose[8] += 0.25 * sin(q * 24) * ease((q - 0.62) / 0.1) * (1 - ease((q - 1.05) / 0.2))
	pose = flail(pose, q + FLY, 0.45 * ease((q - 0.1) / 0.06) * (1 - ease((q - 0.3) / 0.15)))
	local y = -0.3 * sin(pi * clamp(q / 0.09, 0, 1)) - 0.16 * sin(pi * clamp((q - 0.43) / 0.06, 0, 1))
	for _, h in TOSS do
		local v = clamp((q - h[1]) / h[2], 0, 1)
		y += 4 * h[3] * v * (1 - v)
	end
	local tip = 0.22 * exp(-5.5 * q) * math.cos(13 * q) -- качнулся назад и вперёд, как неваляшка
	local roll = 0.13 * exp(-4 * q) * sin(15 * q)
	return pose, seat * CFrame.new(0, y, 0) * A(0, pi, 0) * A(0, 0, roll) * A(tip, 0, 0)
end

-- Ставит друга. sit: его поза в санях. Возвращает false, когда он уже сидит сам.
function Film.pal(f: Film, d: Double.Double, party: any, sit: Flat): boolean
	local t = f.t
	if t < f.down then
		local pose, at, root, feet = ground(math.min(t, f.kick), f.land, d.stand, d.leg)
		local floor = Film.at(f, at.Position)
		local now = floor * root
		if t < f.kick then
			Film.put(d, pose, nil, now)
			Double.tread(d, floor, now, feet, pose[15])
			if f.pal == nil then
				local _, spot, body = ground(f.kick, f.land, d.stand, d.leg)
				f.body = spot * body
			end
			f.pal = now
			return true
		end
		-- Ноги бега переводятся в числа позы: от них начинается полёт.
		Film.put(d, pose, nil, now)
		Double.tread(d, floor, now, feet, pose[15])
		for i, side in { "Left", "Right" } do
			local hip, knee = d.joints[side .. "Hip"], d.joints[side .. "Knee"]
			pose[i] = if hip then (hip.motor.C0.Rotation * hip.base.Rotation:Inverse()):ToOrientation() else 0
			pose[2 + i] = if knee then -(knee.motor.C0.Rotation * knee.base.Rotation:Inverse()):ToOrientation() else 0
		end
		pose[15] = 0
		local seat = party:hindFrame()
		local lift, body = air(f, t, pose, now, seat)
		if f.squash < 1 and t == f.kick then
			local shake = 0.14 * sin(f.spray * 190) * f.squash
			body *= CFrame.new(shake, 0.12 * f.squash, -0.3 * f.squash)
		end
		Film.put(d, lift, nil, body)
		f.pal = body
	elseif t < f.down + Film.SIT then
		local pose, root = plop(t - f.down, party:hindFrame(), sit)
		Film.put(d, pose, nil, root)
		f.pal = root
	else
		return false
	end
	return true
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Один непрерывный пролёт: от саней к другу, вслед за ним по дуге и обратно к саням. Возвращает кадр и угол обзора.
function Film.view(f: Film): (CFrame, number)
	local land, kick, down = f.land, f.kick, f.down
	local eye = { { 0, -15, 6.6, -8 }, { land - 0.1, -12.6, 4.2, 2.6 }, { kick - 0.25, -14.6, 3.2, 8.4 }, { kick + 0.12, -15, 3.6, 7.6 }, { kick + 0.55, -14.4, 7.6, 0 }, { down + 0.1, -11.6, 7.4, -4.2 }, { down + 0.6, -10.6, 7.2, -4.8 } }
	local look = { { 0, -1, 5.5, 13 }, { land - 0.35, -1.4, 11, 24 }, { land + 0.25, -1.6, 8.4, 24 }, { kick - 0.1, -0.6, 7.6, 20.5 }, { kick + 0.2, -0.8, 11, 16.5 }, { kick + 0.5, -0.4, 13.5, 11.5 }, { down, 0, 6.4, 4 }, { down + 0.6, 0, 5.6, 3.5 } }
	local lens = { { 0, 60, 0, 0 }, { land, 72, 0, 0 }, { kick, 74, 0, 0 }, { kick + 0.5, 70, 0, 0 }, { down + 0.15, 58, 0, 0 } }
	local function on(keys: { { number } }): Vector3
		return f.home * V3(Move.at(keys, f.t, 2), Move.at(keys, f.t, 3), Move.at(keys, f.t, 4))
	end
	return CFrame.lookAt(on(eye), on(look)), Move.at(lens, f.t, 2)
end

---------------------------------------------------------------------------
-- Время
---------------------------------------------------------------------------
-- Комья под цвет дороги этого мира.
local function dirt(f: Film): (BasePart) -> ()
	local color = TrackView.ground(f.d):Lerp(Color3.new(1, 1, 1), 0.25)
	return function(part: BasePart)
		part.Color = color
	end
end
local function once(f: Film, name: string, at: number): boolean
	if f.said[name] or f.t < at then
		return false
	end
	f.said[name] = true
	return true
end
-- Возвращает, сколько прошло в сцене: на ударе она замирает.
function Film.step(f: Film, dt: number, party: any): number
	local was = f.t
	local raw = was + dt
	if was < f.kick and raw >= f.kick then
		raw = f.kick
	elseif was == f.kick and f.said.kick and not f.said.free then
		f.spray += dt
		f.squash = ease(f.spray / STOP)
		if f.spray < STOP then
			raw = f.kick
		else
			f.said.free = true
			f.squash = 1
		end
	end
	f.t = raw
	-- Снег из-под ног: по разу на шаг.
	local s = ran(raw - f.land - OFF)
	local step = math.floor(s / STEP + DUTY)
	if s > 0 and raw < f.kick and step ~= f.step then
		f.step = step
		local at = Film.at(f, V3(PLACE.X + (if step % 2 == 0 then -0.5 else 0.5), 0.2, PLACE.Z - s + 0.7))
		Man.chunks(at.Position, 3, 10, 0.5, at.Position.Y, dirt(f))
		Man.puff(at.Position, 0.55)
		Sound.play("step", 1.8, 0.35)
	end
	if once(f, "land", f.land) then
		Man.puff(Film.at(f, PLACE + V3(0, 0.5, 0)).Position, 1)
	end
	if once(f, "back", f.land + HOP) then
		Man.puff(Film.at(f, PLACE + V3(0, 0.2, 0)).Position, 0.6)
	end
	if once(f, "wind", f.kick - 0.5) then
		Sound.voice((Guard.rig :: Rig.Rig).id, "effort", nil, 0.6)
	end
	if once(f, "kick", f.kick) then
		f.spray = 0
		f.pal = nil
		-- Вспышка небольшая: видно, чем достали.
		local at = f.home * f.body.Position
		Fx.burst(CFrame.new(at + V3(0, -0.4, 0.6)), 14, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("FFE27A"), size = 1.5, life = 0.35, speed = 40 })
		Man.chunks(Film.at(f, V3(PLACE.X, 0.4, HIT + 0.5)).Position, 9, 26, 0.9, f.home.Position.Y, dirt(f))
		Fx.shake(4)
		Sound.play("snow_kick", 0.75, 1.4)
		Sound.play("crash", 1.3, 0.6)
	end
	if once(f, "whoosh", f.kick + (f.kind.hold or 0) + 0.1) then
		Sound.play("near", 0.8)
	end
	if once(f, "down", f.down) then
		local at = party:hindFrame() * V3(0, -1.6, 0)
		Man.puff(at - V3(0, 0.6, 0), 0.7) -- снег ниже его пояса: видно, как он сел
		Man.chunks(at, 9, 22, 0.9, f.home.Position.Y)
		party.dipV -= 17 -- сани просели под ним
		Fx.shake(3)
		Sound.play("snow_hit", 0.7, 1.4)
		Sound.play("land", 0.8)
	end
	if once(f, "again", f.down + 0.43) then
		party.dipV -= 5
		Sound.play("land", 1.3, 0.35)
	end
	-- Звери прижались: сзади хранитель. Рвут с места вместе с санями.
	party.cower += ((if raw > f.land and raw < f.over then 0.35 else 0) - party.cower) * (1 - exp(-dt * 9))
	-- Сани проседают под ним и качаются.
	local down = raw - f.down
	if down >= 0 and down < 1.1 then
		party.pitch = 0.2 * exp(-5 * down) * sin(12 * down + 0.5) * (1 - ease((down - 0.8) / 0.3))
	elseif down >= 1.1 and not f.said.calm then
		f.said.calm = true
		party.pitch = 0
	end
	return raw - was
end

-- Каюр: машет другу «сюда», вздрагивает от посадки хранителя, торопит, пригибается от удара, ведёт взглядом по дуге, подскакивает вместе с санями, хватает вожжи.
local LOOK = { "turn", "neck", "lean", "arm", "fold", "splay", "twist" }
function Film.driver(f: Film): { [string]: number }
	local land, kick, down = f.land, f.kick, f.down
	local keys = {
		{ 0, { 0.7, 0.05, -0.05, 1.3, 0.5, 0.15, 0.3 } },
		{ land - 0.25, { 0.85, 0.1, -0.05, 1.3, 0.5, 0.15, 0.35 } },
		{ land + 0.08, { 1.2, 0.4, -0.25, 2.3, 0.7, 0.5, 0.45 } },
		{ land + 0.4, { 1.25, 0.1, 0.05, 1.5, 0.9, 0.35, 0.6 } },
		{ kick - 0.12, { 1.25, 0.05, 0.12, 1.7, 0.5, 0.4, 0.6 } },
		{ kick + 0.1, { 1.15, -0.25, 0.55, 2.2, 1.2, 0.1, 0.35 } },
		{ kick + 0.42, { 1.0, 0.65, -0.18, 1.8, 0.6, 0.45, 0.35 } },
		{ down - 0.12, { 1.15, 0.45, -0.05, 1.9, 0.7, 0.5, 0.4 } },
		{ down + 0.1, { 0.6, -0.35, 0.7, 1.2, 0.8, 0.35, 0.15 } },
		{ down + 0.3, { 0.2, 0.1, 0.15, 1.3, 0.4, 0.2, 0 } },
	}
	local out = {}
	for i, name in LOOK do
		local one = {}
		for j, k in keys do
			one[j] = { k[1], (k[2] :: any)[i] }
		end
		out[name] = Film.track(one, f.t)
	end
	-- Торопит рукой, пока друг бежит.
	out.arm += 0.45 * sin((f.t - land) * 15) * ease((f.t - land - 0.35) / 0.15) * (1 - ease((f.t - kick + 0.15) / 0.12))
	return out
end

return Film
