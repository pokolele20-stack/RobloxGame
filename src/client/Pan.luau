--!strict
-- Глыба и сковорода на экране: хранитель вырывает своё и кидает в сани, друг выхватывает сковороду и отбивает. Правила и сроки в Shared.Foe.
-- q: секунд до касания у этого зрителя (до него минус): у друга касание в Foe.HIT, у каюра в Foe.END. w: секунд с начала замаха сковородой.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Foe = require(Shared:WaitForChild("Foe"))
local Hills = require(Shared:WaitForChild("Hills"))
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)
local Ammo = require(script.Parent.Ammo)
local Man = require(script.Parent.SnowMan)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local PanRock = require(script.Parent.PanRock)

local Pan = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp, max, min = math.sin, math.cos, math.pi, math.clamp, math.max, math.min
local ease, gate = Kit.ease, Kit.gate

local SIZE = 0.86 -- сковорода против модели
local DISK = 4.35 * SIZE -- от хвата до середины дна
local GRIPS: { [string]: Vector3 } = { LH = V3(0, 0.32, 0), RH = V3(0, -0.56, 0) } -- где на ручке левая и правая
local ARM = 2.02 -- рука, под которую записан хват от груди
local STEPS: { [string]: Vector3 } = { LF = Vector3.zero, RF = Vector3.zero }
local W = Foe.SWING -- столько сковорода летит до глыбы

-- На каких санях где стоят ноги (right: высота правой, если ступать неровно), от чего он отталкивается и где висит сковорода: в осях саней (Party.frame), x вправо по ходу, z назад.
type Deck = { feet: Vector3, right: number?, push: Vector3, rest: Vector3, lean: number, snug: number? }
local DECK: { [string]: Deck } = {
	sled_start = { feet = V3(1.12, 4.87, 3.6), push = V3(0.6, 3.66, 4.55), rest = V3(2.85, 5.6, 3.3), lean = 0.5 },
	sled_husky = { feet = V3(1.1, 6.2, 3), push = V3(0.6, 5.05, 3.85), rest = V3(2.99, 7, 3.45), lean = -0.2, snug = 0.8 },
	sled_moss = { feet = V3(0.55, 5.3, 4.65), right = 5.87, push = V3(0.5, 4.55, 5.05), rest = V3(2.81, 6.42, 3.54), lean = 0.7 },
	sled_crystal = { feet = V3(1, 6.05, 5.62), right = 6.2, push = V3(0.6, 4.75, 6.4), rest = V3(2.88, 6.35, 5.72), lean = -0.2, snug = 1.1 },
	sled_sun = { feet = V3(0.95, 6.2, 3.65), push = V3(0.6, 4.85, 4.6), rest = V3(3.09, 6.72, 3.98), lean = 0.5 },
	sled_candy = { feet = V3(1, 6.85, 3.4), push = V3(0.6, 5.2, 4.35), rest = V3(3.01, 6.99, 3.89), lean = 0.5 },
	sled_lava = { feet = V3(0.65, 5.6, 2.7), push = V3(0.25, 4.85, 4.5), rest = V3(2.94, 6.33, 2.99), lean = 0.9, snug = 0.6 },
	sled_shroom = { feet = V3(1.05, 6.75, 3.25), right = 6.95, push = V3(0.6, 6.75, 4.3), rest = V3(2.83, 7.62, 2.59), lean = 0.7 },
	sled_comet = { feet = V3(0.85, 6.8, 3.2), push = V3(0.6, 5.9, 3.75), rest = V3(2.81, 7.75, 2.4), lean = 1.1 },
	sled_yeti = { feet = V3(0.7, 7, 4.2), push = V3(0.6, 5.2, 4.5), rest = V3(2.9, 7.64, 3.9), lean = 1.1 },
	sled_aurora = { feet = V3(1, 5.55, 2.85), push = V3(0.6, 5.2, 3.45), rest = V3(3.4, 7.5, 2.9), lean = 0.5 },
	sled_drakkar = { feet = V3(0.8, 6.05, 2.85), push = V3(0.6, 5, 3.6), rest = V3(2.86, 6.9, 2.78), lean = -0.5, snug = 0.3 },
}

---------------------------------------------------------------------------
-- Партитура движения: у каждого сустава своя дорожка, ключи соединены плавно и без перелётов, которых не просили
---------------------------------------------------------------------------
local NAMES = { "hipL", "hipR", "kneeL", "kneeR", "armL", "armR", "foldL", "foldR", "wideL", "wideR", "lean", "neck", "turn", "twist", "x", "y", "z", "yaw", "pitch", "roll", "gx", "gy", "gz", "hy", "he", "fr", "own" }
-- x, y, z: таз от своего места. gx, gy, gz: хват от груди. hy, he, fr: куда смотрит ручка (0 к хранителю, pi/2 влево), насколько вверх и поворот вокруг неё. own: насколько тело слушается этой сцены.
local AT: { [string]: number } = {}
for i, name in NAMES do
	AT[name] = i
end
-- Удар идёт от таза: ноги и таз раньше груди, грудь раньше рук.
local LEAD: { [string]: number } = { x = 0.05, y = 0.05, z = 0.05, yaw = 0.045, pitch = 0.045, roll = 0.045, hipL = 0.05, hipR = 0.05, kneeL = 0.05, kneeR = 0.05, twist = 0.03, lean = 0.03 }
type Score = { { any } } -- { миг, { числа } }
local function score(from: { [string]: number }, keys: { { any } }): Score
	local row = table.create(#NAMES, 0)
	for name, v in from do
		row[AT[name]] = v
	end
	local out = {}
	for _, key in keys do
		row = table.clone(row)
		for name, v in key[2] do
			row[AT[name]] = v
		end
		table.insert(out, { key[1], row })
	end
	return out
end
-- Начало: с какого положения и с какой скоростью продолжает (from), иначе с первого ключа.
type Start = { at: { number }, v: { number } }
local function read(keys: Score, t: number, from: Start?): { number }
	local out = table.create(#NAMES, 0)
	local n = #keys
	for i, name in NAMES do
		local lead = (LEAD[name] or 0) * (if from then clamp(t / 0.08, 0, 1) else 1)
		local s = t + lead
		local j = 0
		while j < n and s >= keys[j + 1][1] do
			j += 1
		end
		local function value(k: number): number
			return if k == 0 then (if from then from.at[i] else keys[1][2][i]) else keys[k][2][i]
		end
		local function when(k: number): number
			return if k == 0 then 0 else keys[k][1]
		end
		if j == n then
			out[i] = value(n)
			continue
		elseif j == 0 and not from then
			out[i] = value(1)
			continue
		end
		local function slope(k: number): number
			if k == 0 then
				return if from then from.v[i] else 0
			elseif k == n or k == 1 and not from then
				return 0
			end
			local h0, h1 = when(k) - when(k - 1), when(k + 1) - when(k)
			local a, b = (value(k) - value(k - 1)) / h0, (value(k + 1) - value(k)) / h1
			return if a * b <= 0 then 0 else clamp((h1 * a + h0 * b) / (h0 + h1), -3 * min(math.abs(a), math.abs(b)), 3 * min(math.abs(a), math.abs(b)))
		end
		local h = when(j + 1) - when(j)
		local u = (s - when(j)) / h
		local a, b, va, vb = value(j), value(j + 1), slope(j), slope(j + 1)
		out[i] = a + u * (h * va + u * (3 * (b - a) - h * (2 * va + vb) + u * (2 * (a - b) + h * (va + vb))))
	end
	return out
end

local SIT = { hipL = 1.45, hipR = 1.35, kneeL = 1.2, kneeR = 1.05, armL = 0.8, armR = 1.25, foldL = 0.7, foldR = 1.35, wideL = 0.2, wideR = 0.3, gx = -0.6, gy = 0.2, gz = -1.2, hy = 1.8, he = 0.4 }
local BEFORE = score(SIT, {
	{ -2.35, {} },
	-- Увидел: вскинулся, руки врозь.
	{ -2.13, { own = 1, lean = -0.16, y = 0.14, armL = 1.35, armR = 1.75, foldR = 0.7, wideL = 0.55, wideR = 0.6, hipL = 1.5, hipR = 1.4, twist = -0.12 } },
	-- Тянется влево за сковородой, правая уходит вверх для равновесия.
	{ -1.88, { lean = 0.2, y = 0, x = -0.46, roll = 0.28, twist = 0.4, armL = 0.6, armR = 1.2, foldL = 0.3, foldR = 1.5, wideR = 0.1, hipL = 1.5, hipR = 1.45, kneeL = 1, kneeR = 1.2 } },
	-- Подобрал ноги, клюнул вперёд, присел перед прыжком.
	{ -1.66, { lean = 0.4, x = -0.34, y = -0.02, roll = 0.08, twist = 0.2, hipL = 1.85, hipR = 1.7, kneeL = 2, kneeR = 1.85, armR = -0.5, foldR = 0.6, wideR = 0.4, gx = -0.75, gy = 0, gz = -1, hy = 1.9, he = 0.5 } },
	{ -1.47, { lean = 0.2, x = -0.34, y = 0.58, roll = -0.02, twist = 0.08, hipL = 0.8, hipR = 0.7, kneeL = 0.8, kneeR = 0.7, armR = 0.25, foldR = 1.1, wideR = 0.5, gx = -0.62, gy = 0.2, gz = -1.2, hy = 1.65, he = 0.8 } },
	-- В воздухе поджал ноги: первой встаёт левая.
	{ -1.34, { lean = 0.22, x = 0.05, twist = 0.02, roll = -0.03, hipL = 1.2, hipR = 1.05, kneeL = 1.5, kneeR = 1.55, armR = 1.45, foldR = 0.55, wideR = 0.2, gx = -0.3, gy = 0.4, gz = -1.35, hy = 1.45, he = 1.05 } },
	{ -1.23, { y = -0.42, lean = 0.2, x = 0.06, hipL = 0.5, hipR = 0.6, kneeL = 0.8, kneeR = 1 } },
	{ -1.07, { y = -0.76, lean = 0.34, x = 0.04, roll = 0.02, twist = 0.06, hipL = 0.4, hipR = 0.35, kneeL = 0.7, kneeR = 0.65, gx = 0.02, gy = 0.5, gz = -1.4, hy = 1.4, he = 1.15 } },
	-- Стойка: сковорода за левым плечом тяжело ходит вверх-вниз, вес с ноги на ногу, колени пружинят.
	{ -0.9, { y = -0.3, lean = 0.06, x = -0.24, roll = 0.08, twist = 0.36, yaw = 0.12, gx = -0.02, gy = 0.58, gz = -1.35, hy = 2.12, he = 1.2 } },
	{ -0.72, { y = -0.72, lean = 0.26, x = 0.22, roll = -0.09, twist = 0.14, yaw = -0.04, gx = 0.06, gy = 0.36, hy = 1.74, he = 0.94 } },
	{ -0.53, { y = -0.38, lean = 0.08, x = -0.2, roll = 0.07, twist = 0.46, yaw = 0.18, gx = -0.04, gy = 0.56, hy = 2.24, he = 1.16 } },
	-- Замах: вес на левой ноге, корпус закручен, и до самого удара тянет дальше.
	{ -0.32, { y = -0.9, x = -0.42, roll = 0.09, twist = 0.6, yaw = 0.25, lean = 0.26, gx = -0.12, gy = 0.44, gz = -1.25, hy = 2.46, he = 0.92 } },
	{ -0.14, { y = -0.72, x = -0.34, twist = 0.74, yaw = 0.28, lean = 0.18, gy = 0.5, hy = 2.72, he = 0.74 } },
	{ 0.06, { y = -0.92, x = -0.42, twist = 0.62, lean = 0.26, gy = 0.38, hy = 2.5, he = 0.88 } },
	{ 0.3, { y = -0.74, x = -0.34, twist = 0.72, lean = 0.18, gy = 0.5, hy = 2.7, he = 0.76 } },
})
-- Прыжок: с сиденья на спинку и обратно. from, to: отрыв и касание, push: сколько разгоняется, land: сколько гасит. В воздухе падает с одним ускорением.
type Leap = { from: number, to: number, push: number, land: number, up: boolean }
local FALL = 100
local LEAP: Leap = { from = -1.47, to = -1.23, push = 0.13, land = 0.16, up = true }
-- Высота таза над сиденьем и насколько он уже наверху. up: на сколько спинка выше сиденья.
local function leap(l: Leap, t: number, rise: number, y: (number) -> number): (number, number)
	local lo, hi = if l.up then 0 else 1, if l.up then 1 else 0
	local function at(k: number): number
		return y(k) + rise * (if k <= l.from then lo else hi)
	end
	local span = l.to - l.from
	local a, b = at(l.from), at(l.to)
	local va = (b - a) / span + FALL * span / 2
	local vb = va - FALL * span
	local function join(t0: number, h: number, p: number, q: number, vp: number, vq: number): number
		local u = clamp((t - t0) / h, 0, 1)
		return p + u * (h * vp + u * (3 * (q - p) - h * (2 * vp + vq) + u * (2 * (p - q) + h * (vp + vq))))
	end
	local st = lo + (hi - lo) * ease((t - l.from) / span)
	if t <= l.from - l.push or t >= l.to + l.land then
		return at(t), st
	elseif t < l.from then
		local s = l.from - l.push
		return join(s, l.push, at(s), a, (at(s) - at(s - 0.02)) / 0.02, va), st
	elseif t > l.to then
		local s = l.to + l.land
		return join(l.to, l.land, b, at(s), vb, (at(s + 0.02) - at(s)) / 0.02), st
	end
	local s = t - l.from
	return a + va * s - FALL * s * s / 2, st
end
local STAND = { hipL = 0.35, hipR = 0.35, kneeL = 0.65, kneeR = 0.65, armL = 1.4, armR = 1.3, foldL = 0.5, foldR = 0.5, wideL = 0.2, wideR = 0.2, own = 1 }
local TOUCH = { yaw = 0, x = 0.25, y = -0.48, twist = 0, lean = 0.02, roll = -0.05, gx = -0.16, gy = 0.54, gz = -1.5, hy = pi / 2, he = 0.95, fr = 0 }
-- Обратно на место: соскочил на сиденье и повесил сковороду. b: когда оторвался.
local function home(keys: { { any } }, b: number): { { any } }
	for _, k in {
		{ b - 0.16, { y = -0.9, x = 0, lean = 0.42, twist = 0.1, roll = 0, hipL = 0.9, hipR = 1, kneeL = 1.3, kneeR = 1.4, armL = 0.9, armR = 1.1, foldR = 0.6, wideR = 0.5, gx = -0.6, gy = -0.05, gz = -1.25, hy = 1.5, he = 0.6 } },
		{ b, { y = -0.5, lean = 0.3, hipL = 0.8, hipR = 0.7, kneeL = 0.9, kneeR = 0.9 } },
		{ b + 0.22, { y = 0.02, lean = 0.2, hipL = 1.65, hipR = 1.5, kneeL = 1.3, kneeR = 1.1, armR = 1.6, foldR = 0.9, wideR = 0.15, x = -0.25, gx = -0.75, gy = -0.1, gz = -1.05, hy = 1.8, he = 0.35 } },
		{ b + 0.36, { y = -0.14, lean = 0.22, roll = 0.08, twist = 0.2, hipL = 1.5, hipR = 1.6, kneeL = 1.2, kneeR = 1.35, armR = 1.15, foldR = 1.1, wideR = 0.2, x = -0.3 } },
		{ b + 0.62, { y = 0.03, lean = 0.14, x = -0.44, roll = 0.28, twist = 0.4, armL = 0.6, foldL = 0.3, armR = 1.5, foldR = 1.7, wideR = 0, kneeL = 1 } },
		{ b + 0.92, { y = 0, lean = 0.05, x = -0.12, roll = 0, twist = 0, hipL = 1.45, hipR = 1.35, kneeL = 1.2, kneeR = 1.05, armL = 0.9, foldL = 0.7, armR = 1.35, foldR = 1.6, wideR = 0.08 } },
		{ b + 1.2, { own = 0 } },
	} do
		table.insert(keys, k)
	end
	return keys
end
type Act = { keys: Score, leap: Leap, sit: number, over: number, back: number } -- sit: соскакивает, back: сковорода на месте
local function act(list: { { any } }, sit: number): Act
	return { keys = score(STAND, home(list, sit)), leap = { from = sit, to = sit + 0.22, push = 0.1, land = 0.07, up = false }, sit = sit, back = sit + 0.68, over = sit + 1.2 }
end
local ACTS: { [string]: Act } = {
	-- Точно в морду: сковорода встала, отдача, добил всем телом.
	face = act({
		{ 0.07, { x = -0.08, y = -0.62, twist = 0.42, yaw = 0.2, lean = 0.18, gx = -0.12, gy = 0.52, gz = -1.35, hy = 2.25, he = 0.86 } },
		{ W, TOUCH },
		{ 0.21, { x = 0.1, y = -0.32, lean = -0.14, twist = 0.1, gz = -1.28, hy = 1.72, roll = 0.02 } },
		{ 0.33, { x = 0.42, y = -0.44, lean = 0.18, twist = -0.45, gx = -0.42, gy = 0.5, gz = -1.52, hy = 0.6, he = 0.6, yaw = -0.16 } },
		-- Сковорода утянула вниз и вбок, колени просели, правая рука слетела с ручки.
		{ 0.47, { x = 0.4, y = -0.76, lean = 0.38, twist = -0.66, gx = -0.2, gy = -0.02, gz = -1.24, hy = -0.42, he = 0.02, yaw = -0.24, roll = -0.13, armR = 0.5, foldR = 0.9, wideR = 0.9 } },
		-- Распрямился и тянется за глыбой, обе руки вверх: долетит?
		{ 0.64, { x = 0.24, y = -0.38, lean = -0.02, twist = -0.3, gx = -0.3, gy = 0.55, gz = -1.25, hy = 0.1, he = 0.95, yaw = -0.2, roll = 0.03, armR = 2.2, foldR = 0.4, wideR = 0.45 } },
		{ 0.73, { x = 0.18, y = -0.4, lean = 0.04, twist = -0.24, gy = 0.66, he = 1.1, armR = 2.4, foldR = 0.3 } },
		-- Попала: рубанул вниз и кулаком, и сковородой, подпрыгнул.
		{ 0.89, { x = 0.02, y = -0.74, lean = 0.34, twist = -0.1, gx = -0.45, gy = 0, gz = -1.3, hy = 0.3, he = 0.22, yaw = -0.16, roll = 0.05, armR = 0.85, foldR = 2, wideR = 0.6 } },
		{ 1.05, { x = 0.12, y = -0.34, lean = -0.06, twist = -0.2, gx = -0.45, gy = 0.5, gz = -1.3, hy = 0.6, he = 1.2, yaw = 0, roll = -0.05, armR = 1.7, foldR = 1.1, wideR = 0.7 } },
		-- Присел, развернулся к каюру и трясёт сковородой над головой, вес с ноги на ногу, правая бьёт кулаком воздух.
		{ 1.22, { y = -0.82, lean = 0.3, x = -0.05, yaw = -0.05, twist = -0.1, gx = -0.45, gy = 0.1, gz = -1.3, hy = 0.8, he = 1, armR = 0.9, foldR = 1.6, wideR = 0.55 } },
		{ 1.44, { y = -0.3, lean = -0.08, x = 0.2, roll = -0.09, yaw = -0.42, twist = -0.3, gx = -0.8, gy = 1.05, gz = -0.95, hy = 1.45, he = 1.3, fr = 0.35, armR = 1.75, foldR = 1.1, wideR = 0.95 } },
		{ 1.62, { y = -0.55, lean = 0.02, x = -0.18, roll = 0.09, yaw = -0.52, twist = -0.18, gy = 0.82, hy = 0.95, he = 1.1, fr = -0.35, armR = 1.05, foldR = 1.95, wideR = 0.8 } },
		{ 1.8, { y = -0.32, lean = -0.08, x = 0.2, roll = -0.08, yaw = -0.44, twist = -0.34, gy = 1.08, hy = 1.5, he = 1.32, fr = 0.35, armR = 1.75, foldR = 1.1, wideR = 0.95 } },
		{ 1.98, { y = -0.54, lean = 0.02, x = -0.16, roll = 0.08, yaw = -0.5, twist = -0.18, gy = 0.85, hy = 1, he = 1.12, fr = -0.3, armR = 1.1, foldR = 1.9, wideR = 0.8 } },
		{ 2.16, { y = -0.36, lean = -0.04, x = 0.12, roll = -0.05, yaw = -0.3, twist = -0.2, gy = 1, hy = 1.42, he = 1.28, fr = 0.15, armR = 1.6, foldR = 1.2, wideR = 0.85 } },
		{ 2.44, { y = -0.55, lean = 0.12, x = 0, roll = 0, yaw = 0, twist = 0.05, gx = -0.75, gy = 0.55, gz = -1.1, hy = 1.4, he = 0.95, fr = 0, armR = 1.3, foldR = 1, wideR = 0.6 } },
	}, 2.66),
	-- Вбок: сковороду развернуло, руки отсушило.
	side = act({
		{ 0.07, { x = -0.08, y = -0.62, twist = 0.42, yaw = 0.2, lean = 0.18, gx = -0.12, gy = 0.52, gz = -1.35, hy = 2.25, he = 0.86 } },
		{ W, TOUCH },
		{ 0.24, { x = -0.12, y = -0.62, lean = -0.28, twist = 0.35, gx = -0.2, gz = -1.2, hy = 2.05, he = 1.15, fr = 0.9, roll = 0.14 } },
		{ 0.4, { x = -0.3, y = -0.8, lean = -0.05, twist = 0.55, gx = -0.2, gy = 0.35, gz = -1.25, hy = 2.4, he = 0.9, fr = 0.5, armR = 1.1, foldR = 1.3, wideR = 0.8 } },
		{ 0.66, { x = 0.12, y = -0.5, lean = 0.22, twist = 0.1, gx = -0.2, gy = -0.1, gz = -1.4, hy = 1, he = 0.7, fr = 0.1, roll = -0.06, armR = 1.5, foldR = 0.6, wideR = 0.5 } },
		{ 0.95, { x = 0, y = -0.36, lean = 0.12, twist = 0, gx = -0.1, gy = -0.15, hy = 0.5, he = 0.9, fr = 0, roll = 0, armR = 0.9, foldR = 1.4, wideR = 0.6 } },
	}, 1.25),
	-- Мимо: сковорода утащила его на полный оборот, сел, голова кругом.
	miss = { keys = score(STAND, {
		{ 0.07, { x = -0.14, y = -0.78, twist = 0.42, yaw = 0.2, lean = 0.18, gx = -0.12, gy = 0.5, gz = -1.35, hy = 2.2, he = 0.8 } },
		{ W, { x = 0.22, y = -0.66, yaw = 0.04, twist = -0.02, lean = 0.05, roll = -0.08, gx = -0.25, gy = 0.3, gz = -1.45, hy = 1.35, he = 0.6 } },
		{ 0.28, { x = 0.7, z = 0.34, y = -0.75, twist = -0.2, yaw = -0.9, lean = 0.12, gx = -0.15, gy = 0.35, gz = -1.45, hy = 0.4, he = 0.5, wideL = 0.5 } },
		{ 0.42, { x = 0.95, z = -0.35, y = -1, yaw = -2.3, hipL = 1.75, kneeL = 0.7, roll = 0.16, lean = -0.05, gx = -0.45, hy = 0.1, he = 0.62, armR = 1.3, foldR = 0.4, wideR = 1.2 } },
		{ 0.56, { x = 0.95, y = -1.05, yaw = -3.9, roll = -0.1, lean = 0.02, he = 0.72 } },
		{ 0.74, { x = 0.7, y = -0.85, yaw = -5.5, roll = 0.12, lean = 0.1, he = 0.5 } },
		{ 0.94, { x = 0.3, z = 0, y = -0.7, yaw = -2 * pi - 0.12, roll = -0.1, twist = -0.3, lean = 0.3, gx = -0.4, gy = 0.05, gz = -1.4, hy = 0.3, he = 0.35, armR = 1.5, foldR = 0.5, wideR = 0.9 } },
		{ 1.12, { x = -0.1, y = -0.3, yaw = -2 * pi + 0.05, roll = 0.12, twist = 0.2, lean = 0.1, hipL = 1.2, hipR = 0.9, kneeL = 1.2, kneeR = 0.9, hy = 1, he = 0.5 } },
		{ 1.26, { y = -0.2, yaw = -2 * pi, lean = -0.12, twist = 0.1, hipL = 1.75, hipR = 1.6, kneeL = 0.6, kneeR = 0.4, gx = -0.6, gy = -0.28, gz = -1.15, hy = 1.55, he = 0.18, armR = 2.4, foldR = 0.5, wideR = 0.35 } },
		{ 1.42, { y = 0.1, x = -0.25, lean = 0.12, roll = -0.08, hipL = 1.45, hipR = 1.5, kneeL = 1.1, kneeR = 1.3, he = 0.25, armR = 1.9, foldR = 1.6, wideR = 0.1 } },
		{ 1.62, { y = 0, armR = 1.75, foldR = 2.1, wideR = 0, lean = 0.14, x = 0.1, roll = 0.2, turn = 0.5, neck = -0.25 } },
		{ 1.82, { x = -0.2, lean = 0.02, roll = -0.17, turn = -0.5, neck = 0.15 } },
		{ 2, { x = -0.05, lean = 0.12, roll = 0.08, turn = 0.3, neck = -0.15 } },
		-- Вешает сковороду и встряхивает головой.
		{ 2.2, { x = -0.42, roll = 0.28, twist = 0.42, lean = 0.14, turn = 0, neck = 0, armL = 0.5, foldL = 0.3, armR = 1.45, foldR = 2, wideR = 0 } },
		{ 2.56, { x = -0.14, roll = 0, twist = 0, lean = 0.05, hipR = 1.35, kneeL = 1.2, kneeR = 1.05, armL = 0.9, foldL = 0.7, armR = 1.35, foldR = 1.6, wideR = 0.08 } },
		{ 2.86, { own = 0 } },
	}), leap = { from = 1, to = 1.2, push = 0.08, land = 0.07, up = false }, sit = 1.02, back = 2.3, over = 2.86 },
}

---------------------------------------------------------------------------
-- Сцена
---------------------------------------------------------------------------
type Scene = {
	id: number, guest: boolean, a: number, q: number, w: number?, p: number, qc: number, kind: string, done: boolean, -- a: с начала замаха хранителя, p: в какой миг нажал, qc: когда касание
	did: { [string]: boolean }, from: Start?, last: { number }, before: { number }, dt: number, freeze: number, rock: any, dropped: boolean, struck: boolean, look: number?, over: Vector3?, prey: Vector3?, x: number?, caught: boolean?,
}
local now: Scene? = nil
local kit: { pan: Model, parts: { { part: BasePart, rest: CFrame } }, deck: Deck, dents: { { model: Model, at: CFrame, t: number } } }? = nil
local body: any = nil -- то, что нужно решателю рук: { pal, mark, dt }
local pan = CFrame.identity -- где сковорода
local eyes = { yaw = 0, pitch = 0, yv = 0, pv = 0, neck = 0, nod = 0 }
local clock = 0
local plumb = 0 -- на горке сковорода отвисает назад: и по весу верно, и не мешает рукам, когда меняются местами

local function once(c: Scene, name: string): boolean
	if c.did[name] then
		return false
	end
	c.did[name] = true
	return true
end

-- Где на этих санях стоят ноги друга и от чего он отталкивается.
function Pan.deck(sled: string): Deck
	return DECK[sled] or DECK.sled_start
end
function Pan.begin(sled: string)
	Pan.finish()
	local model = Rig.static("mate_pan", nil, CFrame.identity, nil, Rig.root)
	local parts = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(parts, { part = p, rest = CFrame.new(p.Position * SIZE) * p.CFrame.Rotation })
			p.Size *= SIZE
		end
	end
	kit = { pan = model, parts = parts, deck = DECK[sled], dents = {} }
end
function Pan.finish()
	local k = kit
	if k then
		k.pan:Destroy()
		for _, d in k.dents do
			d.model:Destroy()
		end
	end
	PanRock.clear()
	kit, now, body, Guard.near = nil, nil, nil, nil
end
-- Идёт ли сцена: друг занят, снежков не кидает.
function Pan.on(): boolean
	return now ~= nil and not (now :: Scene).done
end
function Pan.q(): number?
	return if now then (now :: Scene).q else nil
end
-- Для замеров (tools/preview/pannum.py): где что сейчас.
function Pan.probe(): any
	return if now then { c = now, pan = pan, limbs = body.mark.limbs, held = body.held, rock = { PanRock.where() } } else nil
end
-- Можно ли сейчас бить.
-- Лицо друга в этот миг (Face).
function Pan.mood(): string?
	local c = now
	if not c or c.done then
		return nil
	elseif not c.w then
		return if c.q < -0.75 then "scared" else "firm"
	end
	local q = c.w - W
	return if q < 0.3 then "effort" elseif c.kind == "miss" then "shock" elseif q < 1.7 then (if c.kind == "face" then "cheer" else "grin") else "grin"
end
function Pan.ready(): boolean
	local c = now
	return c ~= nil and c.guest and c.w == nil and c.q > -1.2
end
-- Глыба на подходе, друг ещё не бил: пора подсказать.
function Pan.waits(): boolean
	local c = now
	return c ~= nil and c.guest and c.w == nil and c.q < 0
end
-- С какой скоростью идёт картинка у друга: в точный удар замедляется и на касании встаёт.
function Pan.rate(): number
	local c = now
	local w = c and c.w
	if not c or not w or not c.guest or c.kind == "miss" then
		return 1
	end
	if w < W then
		return if c.kind == "face" then 0.34 else 0.8
	elseif c.freeze > 0 then
		return 0.03
	end
	return if c.kind == "face" then 0.3 + 0.7 * ease((w - W - 0.06) / 0.35) else 1
end
-- Друг нажал. Отдаёт, чем ответил: это уходит на сервер.
function Pan.press(): number?
	local c = now
	if not c or not Pan.ready() then
		return nil
	end
	local t = c.q + Foe.HIT
	local kind = Foe.judge(t)
	c.kind = if kind == Foe.FACE then "face" elseif kind then "side" else "miss"
	Pan.swing(c)
	return kind
end
function Pan.swing(c: Scene)
	c.w, c.p = 0, c.q
	c.qc = if c.kind == "miss" then c.q + W elseif c.guest then clamp(c.q + W, -0.05, 0.08) else 0
	local v = {}
	for i, x in c.last do
		v[i] = if c.dt > 0 then (x - c.before[i]) / c.dt else 0
	end
	c.from = { at = table.clone(c.last), v = v }
	Sound.play("snow_throw", 0.7, 0.9)
end

-- Часы сцены. Зовётся после физики, до хранителя и друга. dt уже с замедлением.
function Pan.tick(dt: number, s: Sim.State, guest: boolean)
	clock += dt
	plumb += ((if Hills.at(s.d) then 1 else 0) - plumb) * (1 - math.exp(-dt * 5))
	local f: Foe.Foe? = s.foe
	local c = now
	if f and not f.rush and kit and (not c or c.id ~= f.id) and not f.over and f.t < 1 then
		PanRock.clear()
		c = {
			id = f.id, guest = guest, a = f.t, q = f.t - (if guest then Foe.HIT else Foe.END), w = nil, p = 0, qc = 0, kind = "", done = false,
			did = {}, from = nil, last = BEFORE[1][2], before = BEFORE[1][2], dt = 0, freeze = 0, rock = nil, dropped = false, struck = false,
		} :: Scene
		now = c
		body = { stiff = true, mark = { fast = 10.4 } } -- сустав не крутится быстрее, чем рука живого человека
	end
	if not c then
		return
	end
	if s.caught then -- поймали посреди броска: дальше своя сцена, замах с хранителя снимается
		if not c.caught and Guard.rig then
			local anim = Guard.rig.anim :: any
			anim.clasp, anim.extra, anim.busy = nil, nil, nil
		end
		c.done, c.caught = true, true
		Guard.near = nil
		PanRock.clear()
		return
	end
	local w = c.w
	if c.freeze > 0 then
		c.freeze -= dt / 0.03
	end
	if f and not w and c.id == f.id then
		-- Пока не ударил, часы идут за правилами, без скачков.
		local goal = f.t - (if c.guest then Foe.HIT else Foe.END)
		c.q += dt
		c.q += clamp((goal - c.q) * 0.2, -0.4 * dt, 0.6 * dt)
	elseif w then
		local to = w + dt
		if w < W and to >= W then
			to = W -- кадр касания есть всегда
			c.freeze = if c.guest and c.kind == "face" then 0.1 elseif c.kind == "miss" then 0 else 0.05
		end
		c.w = to
		c.q = if c.kind ~= "miss" and to <= W then c.p + (c.qc - c.p) * to / W elseif c.kind ~= "miss" then c.qc + to - W else c.q + (to - w)
	else
		c.q += dt
	end
	c.a += dt
	if not c.w then
		if not c.guest then
			local back = if f and c.id == f.id then f.back else nil
			if back and c.q >= -W then
				c.kind = if back == Foe.FACE then "face" else "side"
				Pan.swing(c)
			end
		end
		if not c.w and c.q > (if c.guest then Foe.OPEN - W else 0.02) then
			c.kind = "miss" -- не ударил: глыба чиркнула по сковороде, и его закрутило
			c.did.late = true
			Pan.swing(c)
		end
	end
	-- Держится в кадре, пока получает в морду, и только потом отстаёт.
	Guard.near = if c.q < (if c.kind == "face" then 1.2 elseif c.kind == "miss" then 0.3 else 0.75) then 46 else nil
	if c.w and c.w > ACTS[c.kind].over then
		c.done = true
	end
	PanRock.tick(c, dt, s, f)
	if c.done and not PanRock.busy() and not s.foe then
		now = nil
	end
end

local function panTurn(hy: number, he: number, fr: number): CFrame
	local dir = V3(-sin(hy) * cos(he), sin(he), -cos(hy) * cos(he))
	local n = V3(cos(hy), 0, -sin(hy)) -- куда смотрит дно
	return CFrame.fromMatrix(Vector3.zero, dir:Cross(-n), dir, -n) * A(0, fr, 0)
end
local function place(at: CFrame)
	local k = kit
	if not k then
		return
	end
	pan = at
	for _, p in k.parts do
		p.part.CFrame = at * p.rest
	end
	for _, d in k.dents do
		d.model:PivotTo(at * d.at)
	end
end
-- Сковорода висит на борту слева от друга, ручкой к нему.
local function hung(party: any): CFrame
	local d = (kit :: any).deck :: Deck
	local lean = d.lean - plumb
	local dir = V3(0, -cos(lean), -sin(lean))
	local n = V3(1, 0, 0)
	local swing = 0.05 * sin(clock * 9) * clamp((party.dipV or 0) / 4, -1, 1) + 0.03 * sin(clock * 5.3)
	return party.frame * CFrame.new(d.rest + V3(0, 0, 0.6 * plumb)) * A(swing, 0, 0) * CFrame.fromMatrix(Vector3.zero, dir:Cross(-n), dir, -n)
end
-- Середина дна и куда оно смотрит.
function Pan.face(): (Vector3, Vector3)
	local at = pan * CFrame.new(0, DISK, -0.35)
	return at.Position, at.LookVector
end
function Pan.dent()
	local k = kit
	if not k then
		return
	end
	local n = #k.dents
	if n < 14 then
		local r, a = 0.45 + 0.4 * ((n * 0.61) % 1), 0.9 + n * 2.4
		local size = SIZE * (1 - 0.45 * ((n * 0.61) % 1)) -- первая самая большая, одинаковых нет
		local model = Rig.static("mate_dent", nil, CFrame.identity, nil, Rig.root)
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				local rest = p.CFrame
				p.Size *= size
				p.CFrame = CFrame.new(rest.Position * size) * rest.Rotation
			end
		end
		table.insert(k.dents, { model = model, at = CFrame.new(r * cos(a), DISK + r * sin(a), -0.36) * A(0, 0, a), t = 0 })
	end
end

-- Точки ручки и кромки: ими сковорода не заходит в грудь и голову, какого бы роста друг ни был.
local EDGE = { V3(0, -1.1, 0), V3(0, -0.6, 0), V3(0, 0, 0), V3(0, 0.7, 0), V3(0, 1.4, 0) }
for i = 1, 10 do
	table.insert(EDGE, V3(1.75 * cos(i * pi / 5), DISK + 1.75 * sin(i * pi / 5), 0))
end
local function apart(at: CFrame, boxes: { { at: CFrame, half: Vector3 } }): CFrame
	for _, b in boxes do
		local rel, push = b.at:Inverse() * at, 0
		for _, p in EDGE do
			local q = rel * p
			-- Вперёд от груди; у края меньше, чтобы не прыгала.
			push = max(push, math.min(b.half.Z + q.Z, 3 * (b.half.Z - q.Z), 3 * (b.half.X - math.abs(q.X)), 3 * (b.half.Y - math.abs(q.Y))))
		end
		at += b.at.LookVector * push
	end
	return at
end

-- Друг. sit: поза и место, если бы сцены не было. Отдаёт true, если тело поставил сам.
function Pan.pose(d: Double.Double, dt: number, sit: Film.Flat, root: CFrame, party: any, s: Sim.State): boolean
	local c, k = now, kit
	if not k then
		return false
	elseif not c or c.done then
		place(hung(party))
		return false
	end
	if not c.over then -- через кого глыбе перелетать, если промахнётся
		local tall = 0
		for _, one in party.pets do
			tall = max(tall, one.rig.height)
		end
		c.over = V3(0, tall, party.front or 0)
	end
	local w = c.w
	local how = if w then ACTS[c.kind] else nil
	local p = if how and w then read(how.keys, w, c.from) else read(BEFORE, c.q)
	c.before, c.last, c.dt = c.last, p, dt
	local function v(name: string): number
		return p[AT[name]]
	end
	local own = clamp(v("own"), 0, 1)
	-- Отсюда считаны ступеньки и взмах. Обычная посадка на каждых санях чуть своя (Seats), с неё и на неё переводит own.
	local hind: Vector3 = party.hind - V3(0, party.fit.pal[1], party.fit.pal[2])
	local seat: CFrame = party.frame * CFrame.new(hind) * A(0, pi, 0)
	local deck = k.deck
	local t = w or c.q
	local stiff = not d.knees -- R6: ни коленей, ни локтей, ни поясницы. Не приседает, а гнётся и крутится всем телом
	local slip = V3(0, -0.3 * clamp((1 - Kit.arm(d, "LH") / ARM) * 10, 0, 1), 0) -- короткие руки берут ручку ближе к концу
	local size = max(1, Kit.arm(d, "LH") / ARM) -- короткие руки тянут тело за собой, ближе к груди сковорода задела бы колени
	local squat = if stiff then 0.2 else min(1, (d.stand / Kit.STANDS) ^ 2) -- короткие ноги приседают меньше
	local high, st = leap(if how then how.leap else LEAP, t, deck.feet.Y + d.stand - hind.Y, function(k: number): number
		return (if how then read(how.keys, k, c.from) else read(BEFORE, k))[AT.y] * squat
	end)
	-- Тело: сидя на своём месте, стоя над ногами.
	-- Тесные сани: садится ближе к середине и чуть выше. Свесился за сковородой, там сдвиг нужен целиком.
	local snug = (deck.snug or 0) * (1 - st)
	local at = seat * CFrame.new(v("x") * (1 - snug * max(0, 1 - math.abs(v("roll")) / 0.25)) - (if stiff then 0.15 * (1 - st) else 0), high + snug * (0.4 * own + 3.5 * st), -(deck.feet.Z - hind.Z) * st + v("z")) * A(0, v("yaw"), 0) * A(v("pitch"), 0, v("roll") * (if stiff then 0.3 else 1))
	local pose: any = table.move(p, 1, 14, 1, {} :: { number })
	pose[15], pose[16] = 0, 0
	-- Дышит и держит равновесие: ни одна поза не стоит на месте.
	local e = 0.35 + 0.65 * st
	at *= CFrame.new(0.05 * e * sin(clock * 3.1), 0.045 * e * sin(clock * 5.3 + 1), 0) * A(0.014 * sin(clock * 4.1), 0.02 * sin(clock * 2.7 + 2), 0.018 * sin(clock * 3.7))
	pose[11] += 0.03 * sin(clock * 5.3)
	if stiff then
		at *= A(-0.5 * pose[11], 0.35 * pose[14], 0)
	end

	-- Взгляд: на лапу, на сковороду, на глыбу. Голова ведёт, тело за ней.
	local chest = at * CFrame.new(0, 1.2, 0)
	local see = PanRock.look(c)
	if not w and c.q > -2.1 and c.q < -1.84 then
		see = pan.Position
	elseif w and how and (w > how.sit + 0.3 and w < how.back or c.kind == "face" and w > 1 and w < 1.25) then
		see = (pan * CFrame.new(0, DISK * 0.6, 0)).Position
	end
	local proud = w ~= nil and c.kind == "face" and w > 1.2 and w < 2.28
	local dizzy = w ~= nil and c.kind == "miss" and w > 0.2 and w < 2.1
	local rel = at:VectorToObjectSpace(see - chest.Position)
	local wantYaw = clamp(math.atan2(-rel.X, -rel.Z), -1.35, 1.35)
	local wantPitch = clamp(math.atan2(rel.Y, Vector2.new(rel.X, rel.Z).Magnitude), -0.75, 0.75)
	if proud then
		wantYaw, wantPitch = -1.4, 0.05 -- через плечо на каюра: видел?
	elseif dizzy then
		wantYaw, wantPitch = v("turn") - 0.5 * gate(w :: number, 0.2, 0.9, 0.15), v("neck")
	end
	local steps = max(1, math.ceil(dt * 120))
	for _ = 1, steps do
		local h = dt / steps
		eyes.yv = clamp(eyes.yv + ((wantYaw - eyes.yaw) * 400 - eyes.yv * 34) * h, -6.5, 6.5)
		eyes.yaw += eyes.yv * h
		eyes.pv = clamp(eyes.pv + ((wantPitch - eyes.pitch) * 400 - eyes.pv * 34) * h, -6, 6)
		eyes.pitch += eyes.pv * h
	end
	-- Шея не крутится быстрее живой: на взмахе голова чуть едет за плечами.
	local neck = clamp(eyes.yaw - pose[14], -1.2, 1.2)
	eyes.neck = clamp(neck, eyes.neck - 8 * dt, eyes.neck + 8 * dt)
	pose[13] = pose[14] + eyes.neck
	eyes.nod = clamp(clamp(eyes.pitch + pose[11], -0.7, 0.85), eyes.nod - 5 * dt, eyes.nod + 5 * dt)
	pose[12] = eyes.nod

	pose = Kit.mix(sit, pose, own)
	at = root:Lerp(at, own)
	local solver = body
	solver.pal, solver.dt = d, dt
	Film.put(d, pose, nil, at)

	-- Сковорода: висит, вынута по дуге, в руках, обратно.
	local j: any = d.joints
	local trunk = at
	if j.Root and j.Waist then
		trunk = at * j.Root.motor.C0 * j.Root.motor.C1:Inverse() * j.Waist.motor.C0 * j.Waist.motor.C1:Inverse()
	end
	local level = seat * A(0, v("yaw"), 0)
	-- Короткой руке до ручки дальше: держит её ближе к своему плечу, вдвоём правее, одной левой левее.
	local aside = if stiff then 0 else -slip.Y * st * (if w then 0.4 - 1.1 * ease((w - 0.24) / 0.25) else 0.4)
	local hand = CFrame.new(trunk * (V3(v("gx") + aside, v("gy") - slip.Y * (if stiff then 2 * (1 - st) else 0.8), v("gz")) * size)) * level.Rotation * panTurn(v("hy"), v("he"), v("fr"))
	local rest = hung(party)
	local out = if w and how then 1 - ease((w - how.back + 0.42) / 0.42) else ease((c.q + 1.86) / 0.42)
	local where = rest:Lerp(hand, out)
	where += seat:VectorToWorldSpace(V3(-0.4, 0.5, -0.6) * (if stiff then 1.7 else 1)) * sin(pi * out) -- наружу, а не сквозь борт и колени
	place(where)

	local function grip(limb: string, soft: number)
		Kit.hold(solver, limb, "pan", where * (GRIPS[limb] + slip), { soft = soft, pole = V3(if limb == "LH" then -0.7 else 0.7, 0.48, -0.62) }) -- локти наружу и вперёд, а не в грудь
	end
	local q = c.q
	if w and how then
		if w < how.back + 0.05 then
			grip("LH", 0.12)
		end
		if w < 0.32 then -- удар отсушил правую
			grip("RH", 0.14)
		end
	else
		if q > -2.2 then
			grip("LH", 0.32)
		end
		if q > -1.34 then
			grip("RH", 0.34)
		end
	end
	-- Ноги: толкнулись от спинки, встали на неё левой и правой. В обороте стоит на правой, левая летит следом.
	local spin = w ~= nil and c.kind == "miss" and w > 0.2 and w < 0.86
	local down = how ~= nil and t > how.leap.from
	local frame: CFrame = party.frame
	local function foot(limb: string, side: number, on: number)
		if not how and t > LEAP.from - 0.28 and t < LEAP.from - 0.02 then
			if not stiff then
				Kit.hold(solver, limb, "push", frame * ((deck.push + V3(0, 0.05, 0.05)) * V3(-side, 1, 1)), { up = frame:VectorToWorldSpace(V3(0, 0.75, 0.66)), soft = 0.18 })
			end
		elseif not down and t > on then
			Kit.hold(solver, limb, "deck", frame * V3(-side * deck.feet.X, if side > 0 then deck.right or deck.feet.Y else deck.feet.Y, deck.feet.Z), { up = frame.UpVector, soft = 0.2, lift = 0.4 })
		end
	end
	if not spin then
		foot("LF", -1, LEAP.to - 0.2)
	end
	foot("RF", 1, LEAP.to - 0.15)
	-- Кисти на ручке при любом теле: сковорода отходит от груди и головы, а к прямым рукам R6 садится сама.
	local model = d.model :: any
	local breast, head = model:FindFirstChild(if stiff then "Torso" else "UpperTorso"), model:FindFirstChild("Head") or model.PrimaryPart
	local nape: any = j.Neck
	local above = if nape then nape.motor.C0 * nape.motor.C1:Inverse() else CFrame.new(0, 1.5, 0)
	local inner = at:Inverse() * trunk
	solver.fit = function(body_: CFrame, list: any)
		local chest_ = body_ * inner
		local boxes: { any } = {
			{ at = chest_, half = breast.Size / 2 + V3(0.15, 0.15, if stiff then 0.03 else 0.12) },
			{ at = chest_ * above, half = V3(math.min(head.Size.X, 1.3), head.Size.Y, head.Size.Z) / 2 + V3(0.1, 0.1, 0.04) },
			if stiff then nil else { at = body_ * j.Root.motor.C0 * j.Root.motor.C1:Inverse(), half = model.LowerTorso.Size / 2 + V3(0.15, 0.3, 0.25) },
		}
		local function meet(at_: CFrame, limbs: { string }): CFrame
			for _ = 1, 20 do
				at_ = apart(at_, boxes)
				for _, limb in limbs do
					local long, from = Kit.arm(d, limb)
					local grab = at_ * (GRIPS[limb] + slip)
					local far = grab - body_ * from
					at_ += far.Unit * (long - far.Magnitude)
				end
			end
			return at_
		end
		local spot = apart(where, boxes)
		if stiff then
			local left, right = if list.LH then list.LH.w else 0, if list.RH then list.RH.w else 0
			spot = meet(where:Lerp(meet(where, { "LH", "RH" }), right), { "LH" })
			if right >= 1 then
				spot = meet(spot, { "LH", "RH" })
			end
			spot = where:Lerp(spot, left)
		end
		spot = where:Lerp(spot, out)
		place(spot)
		for limb in GRIPS do
			local x = list[limb]
			if x and x.hold then
				x.hold.at = spot * (GRIPS[limb] + slip)
			end
		end
	end
	solver.held = table.clone(solver.mark.holds or {})
	Kit.limbs(solver, at)
	-- Сустав мог не успеть: тело садится не быстрее, чем гнутся ноги, а сковорода остаётся в кулаке, а не там, где её ждали.
	local function late(limbs: { [string]: Vector3 }): Vector3?
		local off, sum = Vector3.zero, 0
		for limb in limbs do
			local h, on, tip = solver.held[limb], solver.mark.limbs and solver.mark.limbs[limb], Kit.ends(d, limb)
			if h and on and on.w >= 1 and on.step >= 1 and tip then
				off += tip - h.at
				sum += 1
			end
		end
		return if sum > 0 then off / sum else nil
	end
	local sunk, off = late(STEPS), nil :: Vector3?
	if sunk then
		d.root.CFrame -= sunk
	end
	off = late(GRIPS)
	if off then
		place(pan + off * min(1, out * 4))
		for limb in GRIPS do
			if solver.held[limb] then
				solver.held[limb].at = pan * (GRIPS[limb] + slip)
			end
		end
	end
	local face, n = Pan.face()
	PanRock.touch(c, face, n, s)
	Pan.beats(c, party, d)
	return true
end

-- Толчки саней, снег и звук по ходу сцены.
function Pan.beats(c: Scene, party: any, d: Double.Double)
	local w = c.w
	if not w then
		if c.q > LEAP.to and once(c, "up") then
			party.dipV -= 5 -- встал: сани просели
			Sound.play("creak", 1.5, 0.35)
		end
		return
	end
	local how = ACTS[c.kind]
	if c.kind == "miss" then
		if w > 1.24 and once(c, "plop") then
			party.dipV -= 9
			Fx.shake(if c.guest then 2 else 0.8)
			Sound.play("land", 0.8, 0.8)
		end
	else
		if w >= W and once(c, "bong") then
			local true_ = c.kind == "face"
			local at, n = Pan.face()
			party:bump(1, if true_ then 0.4 else 0.25)
			party.dipV -= if true_ then 13 else 8
			party.noseV += if true_ then 1.7 else 1 -- отдача толкает сани вперёд
			Fx.shake(if c.guest then (if true_ then 4 else 2.5) else 1.4)
			Fx.burst(CFrame.new(at + n * 0.6), if true_ then 26 else 14, { color = Color3.new(1, 1, 1), size = 2.2, life = 0.5, speed = 34, smoke = true, gravity = 14 })
			Sound.play("bong", if true_ then 0.8 else 1.15, 1)
			Pan.dent()
		end
		if w > how.leap.to and once(c, "sat") then
			party.dipV -= 5
		end
	end
	if w > how.back - 0.02 and once(c, "hung") then
		Sound.play("click", 0.6, 0.6)
	end
end

---------------------------------------------------------------------------
-- Хранитель и камера
---------------------------------------------------------------------------
-- Хранитель уже встал в кадре: глыба ложится ему в лапу.
-- Друга ведёт другая сцена: сковорода едет на борту, а не остаётся висеть над дорогой.
function Pan.rest(party: any)
	if kit and not Pan.on() then
		place(hung(party))
	end
end
function Pan.after()
	if now and not now.caught then
		PanRock.inHand(now)
	end
end
function Pan.guard(rig: Rig.Rig, o: any, foot: any)
	local c = now
	if c and not c.caught and rig == Guard.rig then
		PanRock.guard(c, rig, o, foot)
	end
end
-- Каюр: в удар вздрогнул и пригнулся, потом оглянулся через плечо. nil: правит как всегда.
function Pan.driver(): { [string]: number }?
	local c = now
	local q = if c then c.q else 9
	if not c or c.done or q > 1.5 then
		return nil
	elseif c.kind == "miss" then
		-- Глыба прошла над головой.
		return if q > -0.12 and q < 0.5 then { lean = 0.95, arm = 1.5, fold = 0.75, splay = 0.2, neck = -0.3, hip = 1.65, knee = 1.7 } else nil
	elseif q > -1.15 and q < -0.55 and not c.w then
		return { lean = 0.1, turn = 0.95, twist = 0.3, neck = 0.06, skew = 0.15 } -- что там сзади топает
	elseif q > -0.02 and q < 0.24 then
		return { lean = 0.72, arm = 1.3, fold = 0.9, splay = 0.3, neck = -0.38, hip = 1.6, knee = 1.6 }
	elseif q >= 0.24 and q < (if c.kind == "face" then 1.5 else 0.95) then
		-- Рука с вожжами остаётся впереди, другая упёрлась в борт.
		return { lean = -0.08, turn = 1.3, twist = 0.62, neck = 0.1 + 0.05 * sin(clock * 9), skew = 0.45, fold = 0.5, splay = 0.22 }
	end
	return nil
end

-- Камера друга поверх обычной: чуть выше на замахе, в точный удар облёт вбок.
local cine = 0
-- Дорога под камерой: вбок едет мягче саней, их виляние картинку не трясёт.
local function ground(c: Scene, s: Sim.State, dt: number): CFrame
	c.x = if c.x then c.x + (s.x - c.x) * (1 - math.exp(-7 * dt)) else s.x
	return Path.frame(s.d, c.x, 0)
end
-- За чем следит камера, в осях саней: догоняет плавно, рывок головы и конец полёта её не дёргают.
local function follow(c: Scene, base: CFrame, dt: number): Vector3
	local p = base:PointToObjectSpace(PanRock.look(c))
	c.prey = if c.prey then (c.prey :: Vector3):Lerp(p, 1 - math.exp((if c.did.home then -5 else -13) * dt)) else p
	return c.prey :: Vector3
end
function Pan.view(dt: number, view: CFrame, fov: number, s: Sim.State, party: any): (CFrame, number)
	local c = now
	if not c or c.done and cine <= 0.001 then
		cine = 0
		return view, fov
	end
	local base = ground(c, s, dt)
	local w = c.w
	-- Отъехала, чтобы друг во весь рост и хранитель с глыбой были в кадре.
	local over = if w then ACTS[c.kind].sit else 0
	local wide = ease((c.q + 2.2) / 0.8) * (if w then 1 - ease((w - over) / 0.8) else 1)
	if wide > 0 then
		view = view:Lerp(CFrame.lookAt(base * (V3(-5.6, 13.8, -10) + PanRock.shot("view", Vector3.zero)), base * V3(1.2, 11.8, 30)), wide)
		fov += (66 - fov) * wide
	end
	local go = 0
	if w and c.kind == "face" then
		go = ease(w / (W * 0.95)) * (1 - ease((w - 1.22) / 0.5)) -- обратно к началу радости
	end
	cine = go
	if go > 0 then
		local ww = w :: number
		-- Сбоку и чуть спереди: сковорода и глыба в профиль, потом взгляд уходит за глыбой к морде.
		local fly = ease((ww - W - 0.05) / 0.42)
		local friend = base * V3(1, 10.2, 5.5)
		local prey = base * follow(c, base, dt)
		local aim = friend:Lerp(prey, 0.6 * fly)
		aim += V3(0, (prey.Y - aim.Y) * 0.36 * ease((ww - W) / 0.16), 0) -- глыба уходит вверх, взгляд за ней
		local eye = base * V3(-13 - 2 * fly, 10.6 + 2.4 * fly, 0.8 - 8 * fly)
		local shot = CFrame.lookAt(eye, aim)
		-- Летит по дуге вокруг друга, а не по прямой.
		local mid = view.Position:Lerp(eye, go) + base:VectorToWorldSpace(V3(-3 * sin(pi * go), 0, -2 * sin(pi * go)))
		view = CFrame.new(mid) * view.Rotation:Lerp(shot.Rotation, go)
		fov += (50 + 17 * ease((ww - W) / 0.16) - fov) * go
	end
	return view, fov
end
-- Каюр: короткий взгляд назад, пока дорога пуста. Обходит сани сбоку и всё время держит их в кадре.
local LOOK = { from = -0.55, turn = 0.48, back = 1.07, home = 0.62 } -- когда начинает, сколько разворачивается, когда и сколько идёт обратно
function Pan.back(dt: number, view: CFrame, fov: number, s: Sim.State): (CFrame, number)
	local c = now
	local f: Foe.Foe? = s.foe
	if not c or c.guest or not (c.kind == "face" or c.kind == "" and f and f.id == c.id and f.back == Foe.FACE) or c.q < LOOK.from then
		return view, fov
	end
	local from = c.look or c.q -- ответ друга мог прийти позже обычного
	c.look = from
	local k = ease((c.q - from) / LOOK.turn) * (1 - ease((c.q - LOOK.back) / LOOK.home))
	if k <= 0 then
		return view, fov
	end
	local base = ground(c, s, dt)
	local side = -Guard.side
	-- Сбоку от полёта: видно, как глыба уходит от сковороды и подлетает к морде.
	local eye = PanRock.shot("eye", V3(22, 17.5, 11)) * V3(side, 1, 1)
	local prey = follow(c, base, dt)
	local fly = ease((c.q - 0.02) / 0.45)
	local aim = V3(0, 9.5, 8):Lerp(prey, 0.3 + 0.12 * fly)
	aim -= V3(0, (prey.Y - 9.5) * 0.15 * fly, 0) -- друг не уходит за нижний край
	local a = base:PointToObjectSpace(view.Position)
	local ahead = base:PointToObjectSpace(view * V3(0, 0, -math.max(20, a.Z)))
	local ra, rb = Vector2.new(a.X, a.Z).Magnitude, Vector2.new(eye.X, eye.Z).Magnitude
	local wa, wb = math.atan2(a.X, a.Z), math.atan2(eye.X, eye.Z)
	local turn, r = wa + (wb - wa) * k, ra + (rb - ra) * k
	local at = V3(sin(turn) * r, a.Y + (eye.Y - a.Y) * k, cos(turn) * r)
	local shot = CFrame.lookAt(base * at, base * ahead:Lerp(aim, k))
	return CFrame.new(shot.Position) * view.Rotation:Lerp(shot.Rotation, ease(k * 5)), fov + (64 + 6 * fly - fov) * k
end

return Pan
