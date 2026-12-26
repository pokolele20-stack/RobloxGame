--!strict
-- Горячее яйцо на экране: катится рядом, друг подхватывает его через борт, перекидывает из руки в руку, роняет, ловит, и оно вылупляется у него на коленях.
-- Когда и что случилось, решает Sim (shared/Egg3), здесь только движение, камера и строки. Предмет в EggShell, хранители в EggFate.
-- Места внутри саней: от сиденья друга, лицом он назад. x: его правая рука, y вверх, -z назад по дороге.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local PetData = require(Shared:WaitForChild("PetData"))
local Rules = require(Shared:WaitForChild("Egg3"))
local Sim = require(Shared:WaitForChild("Sim"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Animator = require(script.Parent.Animator)
local Art = require(script.Parent.Art)
local Env = require(script.Parent.Env)
local Fate = require(script.Parent.EggFate)
local Film = require(script.Parent.PairFilm)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.DiveKit)
local L = require(script.Parent.L10n)
local Party = require(script.Parent.Party)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Shell = require(script.Parent.EggShell)
local Sound = require(script.Parent.Sound)
local TrackView = require(script.Parent.TrackView)
local Ui = require(script.Parent.Ui)

local M = {}
local V2, V3, A = Vector2.new, Vector3.new, CFrame.Angles
local sin, cos, pi, exp, clamp, max, min, abs = math.sin, math.cos, math.pi, math.exp, math.clamp, math.max, math.min, math.abs
local ease, flat, mix, gate, kick = Kit.ease, Film.flat, Film.mix, Kit.gate, Kit.kick
local WHITE, WARM, HOT = Color3.new(1, 1, 1), Color3.fromHex("FFE08A"), Color3.fromHex("FF7A1F")
local G = 40 -- тяжесть для яйца: оно с человека ростом, на глаз падает именно так
local R, H = Shell.R, Shell.H
local LAP = V3(0, 0.5, -1.62) -- яйцо на коленях
local WATCH = 2.2 -- столько секунд ответа хранителя смотрят, потом друг снова за делом
-- Яйцо лежит на предплечье: рука согнута у бока, лицо между перебросами открыто.
local CUP, ARM = V3(1.42, 1.65, -1.82), 0.66 -- середина яйца над рукой и половина толщины руки
local function cup(sign: number, up: number?): Vector3
	return V3(CUP.X * sign, CUP.Y + (up or 0), CUP.Z)
end
-- Задок у саней разный. На сколько сдвинуть друга вверх и вперёд, чтобы он сидел на нём, а не в нём; высота и место уступа, на который он встаёт; половина ширины у сиденья.
-- Снято с сеток саней вместе с позами ниже: tools/preview/eggfit.py.
local SEAT: { [string]: { number } } = {
	sled_start = { 0, -0.2, -1.43, -0.3, 2 }, sled_husky = { 0, 0.1, -1.37, -0.2, 2 }, sled_moss = { 0.3, -0.2, -1.36, -0.1, 2.92 }, sled_crystal = { 0, 0, -1.09, -0.2, 2.18 },
	sled_sun = { 0, 0, -1.68, -0.2, 2.22 }, sled_candy = { 0, -0.1, -0.77, 0.2, 2.62 }, sled_lava = { 0.5, 0.4, -1.45, 0, 1.79 }, sled_shroom = { -0.4, 0.2, -0.67, 0, 1.92 },
	sled_comet = { 0.4, 0, -1.55, 0, 1.61 }, sled_yeti = { 0, 0, -0.98, 0, 2.99 }, sled_aurora = { 0.3, 0.1, -1.38, 0, 3.71 }, sled_drakkar = { 0.3, 0.2, -1.27, 0, 1.31 },
}
local MAIN = 1.35 -- большая дуга, секунд

type Key = { any } -- время, место
type Me = {
	-- mode: wait ждёт, roll катится, grab подхватил, hold везёт, air летит, catch поймал, lost упустил, tail друг уже сидит, а хранитель ещё занят, hatch вылупляется, over всё.
	spec: Rules.Spec, drive: boolean, shell: Shell.Shell?, mode: string, t: number, k: number, clock: number, side: number, half: number, rise: number, -- k: ход времени, half: половина ширины саней, rise: высота сиденья
	at: Vector3, turn: CFrame, from: Vector3, spun: CFrame, seat: CFrame?, was: CFrame?, c: any, body: { number }, vel: { number }, wide: number, did: { [string]: boolean },
	ct: number, tight: number, shaken: number, slid: number, hop: number, mouth: CFrame?, -- в руках: место в круге, насколько прижал, насколько выскользнуло и куда
	way: number, how: number, x0: number, hops: { number }, arc: number, pressed: boolean, sure: boolean, deaf: number, free: any, -- в воздухе и на дороге
	pet: { k: number }, rig: Rig.Rig?, pop: number?, petAt: CFrame, bang: number, dust: number, grab: number,
	eye: Vector3, look: Vector3, fov: number, cam: number, nest: { number }, sunk: number, relief: boolean, push: number, pushV: number, calm: number, pose: { number }?, put: { number }?, past: { { any } }, leg: any, said: string?, saidAt: number,
}
local me: Me? = nil
local gift: any = nil -- кого прислал сервер

---------------------------------------------------------------------------
-- Мелочи
---------------------------------------------------------------------------
-- Плавный путь через точки: { секунда, место }.
local function track(keys: { Key }, t: number): Vector3
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while t > keys[i + 1][1] do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local span = b[1] - a[1]
	local u = (t - a[1]) / span
	local function slope(j: number): Vector3
		if j <= 1 or j >= n then
			return Vector3.zero
		end
		return (keys[j + 1][2] - keys[j - 1][2]) / (keys[j + 1][1] - keys[j - 1][1])
	end
	local u2, u3 = u * u, u * u * u
	return a[2] * (2 * u3 - 3 * u2 + 1) + slope(i) * span * (u3 - 2 * u2 + u) + b[2] * (3 * u2 - 2 * u3) + slope(i + 1) * span * (u3 - u2)
end
-- То же для позы и для места тела: наборы чисел. Скорость на ключах не рвётся и не падает до нуля.
local function steps(keys: { Key }, t: number): { number }
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while t > keys[i + 1][1] do
		i += 1
	end
	local a, b, before, after = keys[i], keys[i + 1], keys[math.max(1, i - 1)], keys[math.min(n, i + 2)]
	local span = b[1] - a[1]
	local u, out = (t - a[1]) / span, {}
	local u2, u3 = u * u, u * u * u
	for j, x in a[2] do
		local y = b[2][j]
		local va = if i == 1 then 0 else (y - before[2][j]) / (b[1] - before[1]) * span
		local vb = if i + 1 == n then 0 else (after[2][j] - x) / (after[1] - a[1]) * span
		out[j] = x * (2 * u3 - 3 * u2 + 1) + va * (u3 - 2 * u2 + u) + y * (3 * u2 - 2 * u3) + vb * (u3 - u2)
	end
	return out
end
-- Удар с отдачей: просел, вернулся с перелётом, успокоился. Наибольшее около 0,1 с.
local function shock(t: number): number
	return if t <= 0 then 0 else 1.75 * exp(-5.5 * t) * sin(10.5 * t)
end
-- Движение идёт цепью: таз и корпус первыми, плечо, локоть и кисть за ними, правая сторона позже левой.
local LATE = { 0, 0.05, 0.03, 0.08, 0.05, 0.1, 0.08, 0.14, 0.05, 0.1, 0.02, 0.03, 0, 0.02, 0.02, 0 }
local function chain(m: Me, goal: { number }): { number }
	local now, past = m.c.t, m.past
	table.insert(past, { now, goal })
	while past[3] and past[2][1] < now - 0.2 do
		table.remove(past, 1)
	end
	local out = {}
	for i, late in LATE do
		local at = now - late
		local x = past[1][2][i]
		for n = #past, 2, -1 do
			local a, b = past[n - 1], past[n]
			if at >= a[1] then
				x = a[2][i] + (b[2][i] - a[2][i]) * clamp((at - a[1]) / max(1e-4, b[1] - a[1]), 0, 1)
				break
			end
		end
		out[i] = x
	end
	return out
end
-- Прыжок под тяжестью из a в b за span секунд.
local function lob(a: Vector3, b: Vector3, t: number, span: number): Vector3
	t = clamp(t, 0, span)
	return a:Lerp(b, t / span) + V3(0, 0.5 * G * t * (span - t), 0)
end
local function once(m: Me, name: string, now: boolean): boolean
	if now and not m.did[name] then
		m.did[name] = true
		return true
	end
	return false
end
local function set(m: Me, mode: string)
	m.mode, m.t = mode, 0
	m.from, m.spun = m.at, m.turn
	table.clear(m.did)
end

-- Позы. Сидит лицом назад, колени впереди.
local SIT = flat({ hip = { 1.45, 1.38 }, knee = { 1.25, 1.12 }, arm = { 1.05, 1.05 }, folds = { 1.1, 1.1 }, wide = { 0.25, 0.25 }, lean = 0.1, neck = 0.02 })
local HUG = flat({ hip = { 1.62, 1.55 }, knee = { 1.55, 1.45 }, arm = { 1.0, 1.0 }, folds = { 1.5, 1.5 }, wide = { 0.12, 0.12 }, lean = 0.26, neck = 0.1 })
local ELBOW = flat({ hip = { 1.7, 1.62 }, knee = { 1.6, 1.5 }, arm = { 0.95, 0.95 }, folds = { 2.35, 2.35 }, wide = { 0.32, 0.32 }, lean = 0.12, neck = 0.18 })
local JUGGLE = flat({ hip = { 1.45, 1.38 }, knee = { 1.25, 1.12 }, arm = { 0.15, 0.15 }, folds = { 1.5, 1.5 }, wide = { 0.12, 0.12 }, lean = 0, neck = 0.05 })
local GAPE = flat({ hip = { 1.4, 1.28 }, knee = { 1.2, 1.02 }, arm = { 2.1, 1.85 }, folds = { 0.6, 0.85 }, wide = { 0.7, 0.55 }, lean = -0.06, neck = 0.35 })
local CROUCH = flat({ hip = { 1.4, 1.52 }, knee = { 1.5, 1.38 }, arm = { 0.35, 0.1 }, folds = { 1.3, 1.0 }, wide = { 0.35, 0.55 }, lean = 0.3, neck = 0.35 })
-- Дальше таз сидит, как сидел, лицом назад, а к яйцу тянется корпус: поворот в поясе, наклон, крен. Дальняя нога задирается противовесом.
-- Записаны для яйца слева от друга, у каждой своё место тела. Подобраны так, чтобы ни одни сани не резали ноги.
type Stance = { pose: { number }, put: { number } }
local function mirror(side: number, s: Stance): ({ number }, { number })
	local p, b = table.clone(s.pose), table.clone(s.put)
	if side > 0 then
		for i = 1, 9, 2 do
			p[i], p[i + 1] = p[i + 1], p[i]
		end
		p[13], p[14], b[1], b[4], b[5] = -p[13], -p[14], -b[1], -b[4], -b[5]
	end
	return p, b
end
local POINT: Stance = { put = { -0.4, 0, -0.09, -0.1, 0.14 }, pose = flat({ hip = { 1.26, 1.25 }, knee = { 1.28, 0.96 }, arm = { 1.6, 0.85 }, folds = { 0.1, 1.25 }, wide = { 0.1, 0.15 }, lean = 0.14, neck = 0.1, twist = 0.55 }) }
local BACK: Stance = { put = { 0.1, 0, -0.3, 0.3, -0.1 }, pose = flat({ hip = { 1.29, 1.18 }, knee = { 1.19, 1.42 }, arm = { 0.85, 0.4 }, folds = { 1.7, 1.45 }, wide = { 1.0, 0.35 }, lean = 0.2, neck = 0.2, twist = 0.6 }) }
local OVER: Stance = { put = { -0.97, 0.14, -0.02, 0.43, 0.69 }, pose = flat({ hip = { 1.02, 2.1 }, knee = { 1.31, 1.05 }, arm = { 1.5, 0.35 }, folds = { 0.15, 0.4 }, wide = { 0.1, 1.55 }, lean = 0.53, neck = 0.3, twist = 1.09 }) }
local DEEP: Stance = { put = { -0.95, 0.14, -0.1, 0.6, 0.84 }, pose = flat({ hip = { 0.8, 1.89 }, knee = { 1.32, 1.1 }, arm = { 1.4, 1.3 }, folds = { 0.3, 0.4 }, wide = { 0.15, 0.3 }, lean = 0.85, neck = 0.3, twist = 1.05 }) }
local HEAVE: Stance = { put = { -0.24, 0.02, -0.14, -0.08, -0.14 }, pose = flat({ hip = { 1.33, 1.47 }, knee = { 1.4, 1.25 }, arm = { 1.6, 1.5 }, folds = { 0.7, 0.9 }, wide = { 0.4, 0.5 }, lean = -0.08, neck = 0.15, twist = 0.12 }) }
local OOPS = flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 2.55, 2.55 }, folds = { 2.0, 2.0 }, wide = { 0.35, 0.35 }, lean = -0.05, neck = 0.2 })
local SAD = flat({ hip = { 1.45, 1.35 }, knee = { 1.25, 1.1 }, arm = { 0.45, 0.45 }, folds = { 0.35, 0.35 }, wide = { 0.05, 0.05 }, lean = 0.5, neck = -0.35 })
local CHEER = flat({ hip = { 1.35, 1.25 }, knee = { 1.05, 0.95 }, arm = { 2.85, 2.85 }, folds = { 0.15, 0.15 }, wide = { 0.18, 0.18 }, lean = -0.2, neck = 0.4 })

-- Как ловит. body: сдвиг тела x, y, z, поворот вокруг оси, крен. spot: куда падает яйцо. path: где оно потом, last: ложится на колени. s: сторона, куда улетело (для друга).
type Way = { body: (number, number) -> { number }, pose: (number) -> { number }, spot: (number, number, number) -> Vector3, path: (number, Vector3) -> { Key }, long: number }
local WAYS: { Way } = {
	{ -- Над головой: вскочил на задок и вытянулся. Вес сажает его в присед, потом на место. up: где середина стоящего тела.
		body = function(s: number, up: number) return { 0, up, -0.25, 0, 0 } end,
		pose = function(s: number) return flat({ hip = { 0.3, 0.1 }, knee = { 0.5, 0.3 }, arm = { 2.95, 2.85 }, folds = { 0.15, 0.3 }, wide = { 0.12, 0.2 }, lean = -0.12, neck = 0.6 }) end,
		spot = function(s: number, half: number, up: number) return V3(0, up + 3.4, -0.55) end,
		path = function(s: number, p: Vector3) return { { 0, p }, { 0.19, p - V3(0.1 * s, 1.08, 0.45) }, { 0.31, p - V3(0.14 * s, 1.14, 0.45) }, { 0.52, p + V3(0.18 * s, -0.2, -0.15) }, { 0.7, p + V3(-0.08 * s, -0.7, -0.55) }, { 0.92, V3(0, 0.35 * p.Y + 1, -2) }, { 1.12, LAP }, { 1.19, LAP - V3(0, 0.1, 0) }, { 1.34, LAP } } end,
		long = 1.4,
	},
	{ -- За спиной: сложился вперёд, яйцо падает на лопатки. Разогнулся и перебросил его через плечо в руки.
		body = function(s: number) return { 0, 0.1, -0.25, 0, 0 } end,
		pose = function(s: number) return flat({ hip = { 1.55, 1.45 }, knee = { 1.35, 1.2 }, arm = { -0.9, -0.9 }, folds = { 0.55, 0.55 }, wide = { 0.5, 0.5 }, lean = 0.95, neck = 0.55, turn = -0.9 * s }) end,
		spot = function(s: number, half: number) return V3(0, 1.75, 0.25) end,
		path = function(s: number, p: Vector3) return { { 0, p }, { 0.1, p - V3(0, 0.12, 0) }, { 0.32, p + V3(0.22 * s, 0.03, 0.05) }, { 0.55, p + V3(0.1 * s, 0, 0) }, { 0.68, p + V3(0.2 * s, 1.0, 0) }, { 0.86, V3(0.45 * s, 4.1, -0.6) }, { 1.04, V3(0.2 * s, 2.7, -1.75) }, { 1.16, V3(0, 1.6, -1.8) }, { 1.35, LAP } } end,
		long = 1.45,
	},
	{ -- На колено: яйцо отскакивает от него, как мяч, и только потом в руки.
		body = function(s: number) return { 0, 0.12, 0.25, 0, 0 } end,
		pose = function(s: number) return flat({ hip = { if s < 0 then 2.2 else 1.3, if s < 0 then 1.3 else 2.2 }, knee = { if s < 0 then 1.9 else 1.2, if s < 0 then 1.2 else 1.9 }, arm = { 1.7, 1.7 }, folds = { 0.5, 0.5 }, wide = { 0.75, 0.75 }, lean = -0.2, neck = 0.1 }) end,
		spot = function(s: number, half: number) return V3(0.5 * s, 1.55, -1.25) end,
		path = function(s: number, p: Vector3) return { { 0, p }, { 0.07, p - V3(0, 0.12, 0) }, { 0.24, p + V3(-0.2 * s, 1.0, -0.15) }, { 0.43, p + V3(-0.35 * s, 0.1, -0.2) }, { 0.6, p + V3(-0.45 * s, -0.15, 0) }, { 0.9, LAP } } end,
		long = 1.0,
	},
	{ -- За бортом: повис на животе, яйцо пляшет на кончиках пальцев.
		body = function(s: number) return { 1.55 * s, 0.15, -0.1, -1.5 * s, 0 } end,
		pose = function(s: number) return flat({ hip = { 0.35, 0.05 }, knee = { 1.25, 0.9 }, arm = { 1.9, 1.9 }, folds = { 0.05, 0.05 }, wide = { 0.05, 0.05 }, lean = 1.22, neck = 0.45 }) end,
		spot = function(s: number, half: number) return V3((half + 2.45) * s, -0.45, -0.1) end,
		path = function(s: number, p: Vector3) return { { 0, p }, { 0.08, p - V3(0, 0.2, 0) }, { 0.22, p + V3(0.18 * s, 0.42, 0) }, { 0.36, p + V3(0.24 * s, -0.12, -0.05) }, { 0.47, p + V3(0.3 * s, 0.14, -0.05) }, { 0.58, p + V3(0.24 * s, -0.15, 0) }, { 0.82, V3(3.3 * s, 1.3, -1.6) }, { 1.02, V3(1.5 * s, 1.6, -2.3) }, { 1.25, LAP } } end,
		long = 1.35,
	},
}

---------------------------------------------------------------------------
-- Кто, где, куда
---------------------------------------------------------------------------
function M.on(): boolean
	return me ~= nil and me.mode ~= "wait"
end
-- Где середина тела, когда он стоит на задке саней.
local function stood(m: Me): number
	return m.nest[3] + 2.95
end
-- Для замера раскадровки: tools/preview/scenes/egg.luau.
function M.spy(): any
	return me
end
-- Руки заняты: кидать нечем.
function M.busy(): boolean
	local m = me
	return m ~= nil and m.mode ~= "wait" and m.mode ~= "over" and not (m.mode == "roll" and m.t < 0.3) and (m.mode ~= "tail" or M.watch())
end
-- Яйцо упущено, и видно, что с ним будет.
function M.watch(): boolean
	local m = me
	if not m or m.mode ~= "lost" and m.mode ~= "tail" or m.t < 0.1 then
		return false
	end
	local at, _, t = Fate.focus()
	return if at then t < WATCH else m.shell ~= nil and m.t < 4
end
-- Каюр оборачивается: 0 смотрит на дорогу, 1 на друга. И в какую сторону.
function M.glance(): (number, number)
	local m = me
	if not m then
		return 0, 1
	elseif m.mode == "hatch" then
		return gate(m.t, 0.3, Rules.FILM - 0.75, 0.45, 0.5), 1
	elseif m.mode == "grab" then
		return 0.8 * gate(m.t, 0.2, 0.95, 0.22, 0.3), m.side
	elseif m.mode == "air" then
		return 0.7 * gate(m.t, 0.15, 0.8, 0.18, 0.3), -m.way
	elseif m.mode == "catch" then
		return 0.6 * gate(m.t, 0.1, 0.55, 0.2, 0.3), m.side
	end
	return 0, 1
end
-- Как идёт время: рядом с хватом и в миг, когда скорлупа лопается, медленнее. У обоих одинаково, чтобы лента пассажира не отставала.
function M.slow(): number
	return if me then me.k else 1
end
local function pace(m: Me, dt: number)
	local to = 1
	if m.mode == "grab" then
		to = if m.t < 0.2 then 0.5 else 1
	elseif m.mode == "hatch" then
		local at = m.pop or 1.9
		to = if m.t > 1.72 and m.t < at + 0.3 then 0.38 else 1
	elseif m.mode == "catch" and not m.drive then
		to = if m.t < 0.13 then 0.42 else 1
	end
	m.k += (to - m.k) * (1 - exp(-dt * (if to < m.k then 26 else 9)))
end

-- Дорога у сиденья друга: выровнена, без качки саней. Лицом назад, как друг.
local function roadAt(s: any, party: any, m: Me): CFrame
	local d = s.d - party.hind.Z
	return Path.frame(d, s.x + party.hind.X, 0) * CFrame.new(0, m.rise, 0) * A(0, pi, 0)
end

-- Ладони на скорлупе: кисть подходит с той стороны, где локоть, и ложится плашмя.
local function palm(m: Me, limb: string, shoulder: Vector3, body: CFrame, egg: Vector3, o: any?)
	local opt: any = o or {}
	local side = if limb == "LH" then -1 else 1
	local elbow = shoulder:Lerp(egg, 0.42) + body:VectorToWorldSpace(V3(0.62 * side, -0.4, 0.1))
	local dir = (elbow - egg).Unit
	if opt.dir then
		dir = dir:Lerp(body:VectorToWorldSpace(V3(opt.dir.X * side, opt.dir.Y, opt.dir.Z)).Unit, opt.bias or 0.6).Unit
	end
	local far = shoulder - egg
	if far.Magnitude > R + (if m.mode == "grab" then 3.2 else 2.6) then
		return -- не достаёт: рука идёт в позе
	end
	local deep = Shell.reach(m.shell :: Shell.Shell, m.turn:VectorToObjectSpace(dir))
	Kit.hold(m.c, limb, opt.key or "shell", egg + dir * (deep + (opt.gap or 0.02)), { soft = opt.soft or 0.12, lift = opt.lift })
end
-- Рука тянется к яйцу, но не касается.
local function under(m: Me): number
	return Shell.reach(m.shell :: Shell.Shell, m.turn:VectorToObjectSpace(V3(0, -1, 0))) + ARM
end
local function toward(m: Me, limb: string, shoulder: Vector3, body: CFrame, to: Vector3, far: number, spread: number, soft: number?)
	local side = if limb == "LH" then -1 else 1
	local way = to - shoulder
	local len = min(far, max(0.8, way.Magnitude - R - 0.35))
	Kit.hold(m.c, limb, "toward", shoulder + way.Unit * len + body.RightVector * side * spread, { soft = soft or 0.2 })
end
-- Голова и плечи поворачиваются к точке.
local function gaze(pose: { number }, body: CFrame, to: Vector3, k: number, waist: boolean)
	local p = body:PointToObjectSpace(to) - V3(0, 1.5, 0)
	local turn = math.atan2(-p.X, -p.Z)
	local up = math.atan2(p.Y, V2(p.X, p.Z).Magnitude)
	if waist then -- пояс уже повёрнут позой: голова доворачивает, насколько может шея
		local mid = if pose[14] > 0 then pi / 2 else -pi / 2 -- яйцо почти точно за спиной: голова не мечется от плеча к плечу
		turn = mid + (turn - mid + pi) % (2 * pi) - pi
		pose[13] += (clamp(turn, pose[14] - 0.95, pose[14] + 0.95) - pose[13]) * k
	else
		turn = clamp(turn, -1.5, 1.5)
		pose[13] += (turn * 0.62 - pose[13]) * k
		pose[14] += (turn * 0.32 - pose[14]) * k
	end
	pose[12] += (clamp(up + pose[11] * (if waist then 0.5 else 0.85), -0.55, 0.8) - pose[12]) * k
end

local function smoke(at: Vector3, count: number, size: number, way: Vector3?)
	Fx.burst(if way then CFrame.lookAt(at, at + way) * A(-pi / 2, 0, 0) else CFrame.new(at), count, { color = WHITE, color2 = Color3.fromHex("FFE9D2"), size = size, life = 0.55, speed = if way then 16 else 7, spread = if way then 16 else nil, smoke = true, gravity = -9 })
end
local function sparks(at: Vector3, count: number, size: number, speed: number)
	Fx.burst(CFrame.new(at), count, { color = WARM, color2 = HOT, size = size, life = 0.55, speed = speed, glow = 1, gravity = 45, tex = Art.ember })
end
---------------------------------------------------------------------------
-- Яйцо по дороге
---------------------------------------------------------------------------
-- За сколько до хвата подскакивает на кочке: ровно столько, чтобы у борта быть в верхней точке.
local function bump(m: Me, high: number): number
	return math.sqrt(2 * max(0.5, high - R) / G)
end
-- Где у борта яйцо встречается с руками, от сиденья друга.
local function rim(m: Me): Vector3
	return V3(-m.side * (m.half + 0.95), -0.6, 0.1)
end
local function rolling(m: Me, s: any, party: any): (Vector3, CFrame)
	local t = m.t
	local r = Rules.ROLL - t
	local d = s.d - party.hind.Z + Rules.gap(t)
	local lane = m.spec.lane * Balance.LANE
	-- Упряжка шире саней: яйцо обкатывает её и у самых саней подваливает к борту.
	local x = lane + m.side * max(Rules.SIDE, m.wide)
	local start = m.side * (Balance.TRACK_HALF + 7)
	x += (start - x) * (1 - ease(t / 1.15))
	local near = abs(s.x - lane) < Rules.NEAR + 1.5
	if near then
		x += (s.x + m.side * (m.half + 0.95) - x) * ease((1.25 - r) / 1.1)
	end
	local y = R + abs(sin(min(t, 1.38) / 0.46 * pi)) * 5 * exp(-t * 2)
	local high = m.rise + s.y + rim(m).Y
	local b = bump(m, high)
	local fly = 0
	if near and r < b then
		local u = max(0, r)
		y = high - 0.5 * G * u * u
		fly = 1 - u / b
		if once(m, "bump", true) then
			Fx.burst(Path.frame(d, x, 0.4), 16, { color = WHITE, color2 = WARM, size = 1.5, life = 0.5, speed = 22, smoke = true, gravity = 30 })
			Sound.play("jump", 1.3, 0.7)
		end
	end
	local road = Path.frame(d, x, y)
	-- Катится на боку. Быстрее 13 радиан в секунду глаз видит рябь.
	local roll = road.Rotation * A(-t * 13, 0, 0) * A(0, 0, pi / 2)
	return road.Position, roll:Lerp((road * A(0, pi, 0)).Rotation, ease(fly))
end

-- Полёт от дороги road, а не от саней: пока яйцо в воздухе, их качка его не касается, руки сами идут туда, где оно.
-- Возвращает место и поворот, насколько поворот ещё от саней, и долю большой дуги.
local function flying(m: Me, t: number, road: CFrame, root: CFrame): (Vector3, CFrame, number, number)
	local s = -m.way
	local leg = m.leg
	while not leg or t >= leg.at + leg.span and leg.n <= #m.hops do
		local n = if leg then leg.n + 1 else 1
		local span = m.hops[n]
		local to = if span then road:PointToObjectSpace(root * cup((if n % 2 == 1 then 1 else -1) * s, 0.12 * n)) else WAYS[m.how].spot(s, m.half, stood(m))
		leg = { n = n, at = if leg then leg.at + leg.span else 0, span = span or MAIN, from = if leg then leg.to else road:PointToObjectSpace(root * m.from), to = to }
		m.leg = leg
	end
	local u = clamp((t - leg.at) / leg.span, 0, 1)
	local p = lob(leg.from, leg.to, t - leg.at, leg.span)
	if leg.n <= #m.hops then
		return p, A(0.5 * sin(pi * u), 0, 0.6 * s * sin(pi * u)), 1, 0
	end
	return p, A(4 * pi * u, 0, 0) * A(0, 0, 2 * pi * u * s), max(1 - u * 5, u * 5 - 4, 0), u
end
local function flight(m: Me): number
	local sum = MAIN
	for _, h in m.hops do
		sum += h
	end
	return sum
end

-- Упало: летит и прыгает по дороге само, теряет ход, хранитель его догоняет.
local function loose(m: Me, s: any, dt: number)
	local f = m.free
	f.v -= V3(0, 62 * dt, 0)
	local d = Path.START_Z - f.p.Z
	local road = Path.frame(d, 0)
	local ahead = road.LookVector
	local along = f.v:Dot(ahead)
	local want = s.v * (if f.hit then 0.5 else 0.72)
	f.v += ahead * (want - along) * (1 - exp(-dt * (if f.hit then 3.4 else 1.5)))
	-- К хранителю под нос, а не мимо.
	local rel = road:PointToObjectSpace(f.p)
	f.v += road.RightVector * ((Guard.x - rel.X) * 1.6 - f.v:Dot(road.RightVector)) * (1 - exp(-dt * 2.2)) * (if f.hit then 1 else 0)
	f.p += f.v * dt
	local floor = road.Position.Y + R
	if f.p.Y < floor and f.v.Y < 0 then
		f.p = V3(f.p.X, floor, f.p.Z)
		local slam = -f.v.Y
		f.v = V3(f.v.X, if slam > 7 then slam * 0.52 else 0, f.v.Z)
		f.hit = true
		if slam > 9 then
			Sound.play("land", 1.35, clamp(slam / 40, 0.2, 0.8))
			Fx.burst(CFrame.new(f.p - V3(0, R, 0)), 7, { color = WHITE, color2 = WARM, size = 1.4, life = 0.5, speed = 14, smoke = true, gravity = 14 })
			f.press = 0.3
		end
	end
	f.press = (f.press or 0) * exp(-dt * 14)
	f.w = min(f.w + dt * 20, 13)
	f.rot = CFrame.fromAxisAngle(road.RightVector, -f.w * dt * 0.8) * f.rot
	m.at, m.turn = f.p, f.rot
end
local function spill(m: Me, s: any, throw: Vector3)
	local road = Path.frame(s.d, 0)
	set(m, "lost")
	m.free = { p = m.at, v = road.LookVector * s.v * 0.9 + road:VectorToWorldSpace(throw), rot = m.turn, w = 5, hit = false }
end

---------------------------------------------------------------------------
-- Друг
---------------------------------------------------------------------------
-- Круг в пути: перекинул из руки в руку, подул, остудил пальцы, прижал локтями.
local LOOP, HOP, DWELL = 6.6, 0.44, 0.14
local TOSS = 4 * (HOP + DWELL)
type Hold = { at: Vector3, pose: { number }, left: string, right: string, tilt: number }
local function carrying(m: Me): Hold
	local t = m.ct % LOOP
	if t < TOSS then
		local n = math.floor(t / (HOP + DWELL))
		local from = if n % 2 == 0 then 1 else -1
		local q = t - n * (HOP + DWELL)
		local a, b = cup(from), cup(-from)
		local at = if q < DWELL then a - V3(0, 0.2 * sin(pi * q / DWELL), 0) else lob(a, b, q - DWELL, HOP)
		local pose = mix(JUGGLE, JUGGLE, 0)
		pose[15] += 0.1 * from * (if q < DWELL then 1 else 1 - 2 * (q - DWELL) / HOP) -- клонится за яйцом
		return { at = at, pose = pose, left = "toss", right = "toss", tilt = -0.3 * from * (if q < DWELL then 1 else 1 - 2 * (q - DWELL) / HOP) }
	elseif t < 3.9 then
		-- Набрал воздуха и дует. Два раза.
		local q = t - TOSS
		local blow = max(gate(q, 0.35, 0.68, 0.12), gate(q, 0.98, 1.3, 0.12))
		local wind = max(gate(q, 0.05, 0.3, 0.18, 0.1), gate(q, 0.72, 0.95, 0.12, 0.08))
		local pose = mix(SIT, HUG, 0.9)
		pose[11] += 0.05 * blow - 0.42 * wind
		pose[12] += -0.3 * blow + 0.3 * wind
		return { at = LAP + V3(0, 0.1 * wind, 0), pose = pose, left = "side", right = "side", tilt = 0.06 * sin(t * 9) }
	elseif t < 5.2 then
		-- Левая держит, правую трясёт и дует на пальцы.
		local q = t - 3.9
		local pose = mix(SIT, HUG, 0.6)
		local cool = gate(q, 0.42, 1.05, 0.16)
		pose[6], pose[8], pose[10] = 1.5 + 0.25 * cool, 1.1 + 0.95 * cool, 0.75 - 0.6 * cool
		return { at = LAP + V3(-0.12, 0.02, 0), pose = pose, left = "side", right = if q > 1.12 then "side" else "shake", tilt = 0.12 }
	end
	-- Ладоням горячо: держит локтями, кисти в воздухе.
	local q = t - 5.2
	local pose = mix(HUG, ELBOW, gate(q, 0, 1.1, 0.2, 0.25))
	return { at = LAP + V3(0, -0.02, 0.1 * gate(q, 0, 1.1, 0.2, 0.25)), pose = pose, left = if q > 1.12 then "side" else "elbow", right = if q > 1.12 then "side" else "elbow", tilt = 0.05 * sin(t * 14) }
end

-- Вскочил: стоит на уступе задка. Левая нога встаёт первой, обе перешагивают через край.
local function stand(m: Me, root: CFrame)
	if m.how == 1 and (m.mode == "air" and m.arc > 0.42 or m.mode == "catch" and m.t < 1.04) then
		for i, limb in { "LF", "RF" } do
			if i == 1 or m.mode == "catch" or m.arc > 0.48 then
				local up = if m.mode == "air" then m.arc < 0.5 + 0.06 * i else m.t > 0.76 + 0.04 * i -- вставая, переносит стопу над краем, садясь, свешивает за него
				Kit.hold(m.c, limb, if up then "lift" else "step", root * V3((i * 2 - 3) * 0.48, m.nest[3] + (if up then 0.55 else 0), m.nest[4] - (if up then 0.7 else 0)), { up = root.UpVector, soft = if up then 0.14 else 0.25, lift = 0.15 })
			end
		end
	end
end

local SPRING = { 15, 15, 15, 13, 13 }
-- Тело съезжает по скамье и поворачивается на пружинах: у сцен нет стыков.
local function shift(m: Me, dt: number, want: { number }): CFrame
	local n = max(1, math.ceil(min(dt, 0.1) * 120 - 1e-6))
	local h = min(dt, 0.1) / n
	for i = 1, 5 do
		local w = SPRING[i]
		for _ = 1, n do
			m.vel[i] += ((want[i] - m.body[i]) * w * w - m.vel[i] * 1.35 * w) * h
			m.body[i] += m.vel[i] * h
		end
	end
	local b = m.body
	return CFrame.new(b[1], b[2], b[3]) * A(0, b[4], 0) * A(0, 0, b[5])
end

-- Сиденье друга, поправленное под задок этих саней.
local function nested(m: Me?, root: CFrame): CFrame
	local k = if m then ease(m.sunk) else 0
	return if m and k > 0 then root * CFrame.new(0, m.nest[1] * k, m.nest[2] * k) else root
end
-- Ставит и друга, и яйцо. now: поза, в которой он сидел бы сам, root: его место. Ничего не вернул: ведёт обычный код.
function M.pal(d: any, dt: number, s: any, party: any, now: Film.Flat, root: CFrame): boolean
	local m = me
	root = nested(m, root)
	if not m or m.mode == "wait" or m.mode == "over" or m.mode == "roll" and m.t < 0.3 then
		return false
	end
	dt *= m.k
	local c = m.c
	c.pal, c.dt = d, dt
	c.t += dt
	if not c.mark.pose1 then
		c.mark.pose1, c.mark.pose2 = table.clone(now), table.create(16, 0)
	end
	local egg = m.at
	local side = -m.side -- сторона яйца для друга
	local goal: { number } = now
	local put = { 0, 0, 0, 0, 0 }
	local hands: ((CFrame, Vector3, Vector3) -> ())? = nil
	local look: Vector3?, eyes = egg, 1
	local waist = false -- поясом правит поза
	if m.mode == "roll" then
		local r = Rules.ROLL - m.t
		local lead, rear = if side > 0 then "RH" else "LH", if side > 0 then "LH" else "RH" -- ведущая рука та, что ближе к носу саней
		waist = true
		eyes = ease((m.t - 0.3) / 0.7)
		if r > 1.15 then
			-- Увидел. Тычет рукой раз за разом: отвёл, выбросил, плечо и таз идут следом. Паузы неровные.
			local u = ease((m.t - 0.3) / 0.4)
			local jab = (m.t - 0.35) % 1.9
			local pull = (gate(jab, 0.05, 0.26, 0.2, 0.09) + 0.7 * gate(jab, 0.62, 0.78, 0.14, 0.09)) * u
			local a, b = mirror(side, POINT)
			goal = mix(now, a :: any, u)
			for i = 1, 5 do
				put[i] = b[i] * u
			end
			put[1] -= 0.12 * side * pull
			put[4] += 0.3 * side * pull
			goal[11] -= 0.12 * pull
			goal[14] += 0.25 * side * pull
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				toward(m, lead, if lead == "LH" then l else rh, body, egg + V3(0, 0.05 * sin(m.t * 21), 0), 1.85 - 0.7 * pull, 0, 0.3)
			end
		else
			-- Замах: отвалился от борта. Потом выбросился к яйцу: одна рука тянется, другая откинута назад противовесом и догоняет в самом конце.
			local u = ease((0.68 - r) / 0.42)
			local a, b = mirror(side, BACK)
			local a2, b2 = mirror(side, OVER)
			goal = mix(a :: any, a2 :: any, u)
			for i = 1, 5 do
				put[i] = b[i] + (b2[i] - b[i]) * u
			end
			goal[if side > 0 then 5 else 6] += 0.25 * sin(m.t * 11) * u
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				if r < 0.6 then
					toward(m, lead, if lead == "LH" then l else rh, body, egg + V3(0, 1.1 * ease((r - 0.12) / 0.35), 0), 1.85, 0.12, 0.2) -- над бортом, потом вниз
				end
				if r < 0.15 then
					toward(m, rear, if rear == "LH" then l else rh, body, egg, 1.8, 0.25, 0.14)
				end
			end
		end
	elseif m.mode == "grab" then
		local t = m.t
		local lead = if side > 0 then "RH" else "LH"
		local over, deep, heave, at = { mirror(side, OVER) }, { mirror(side, DEEP) }, { mirror(side, HEAVE) }, { 0, 0, 0, 0, 0 }
		put = steps({ { 0, over[2] }, { 0.13, deep[2] }, { 0.24, deep[2] }, { 0.47, heave[2] }, { 0.68, heave[2] }, { 0.92, at } }, t)
		goal = steps({ { 0, over[1] }, { 0.13, deep[1] }, { 0.24, deep[1] }, { 0.47, heave[1] }, { 0.64, heave[1] }, { 0.88, HUG }, { 1.05, SIT } }, t) :: any
		waist = t < 0.75
		-- Ожёгся: ладони отдёрнулись, трясёт ими. Левая раньше, правая дольше.
		local burn = gate(t, 0.98, 1.42, 0.07, 0.16)
		goal = mix(goal, ELBOW, burn)
		goal[11] -= 0.15 * burn
		hands = function(body: CFrame, l: Vector3, rh: Vector3)
			for i, limb in { "LH", "RH" } do
				local shoulder = if i == 1 then l else rh
				if t < 0.98 + 0.05 * i then
					if limb == lead or t > 0.04 then
						palm(m, limb, shoulder, body, egg, { soft = if limb == lead then 0.05 else 0.08 })
					end
				else
					Kit.hold(c, limb, "burn", shoulder + body:VectorToWorldSpace(V3((i * 2 - 3) * (0.6 + 0.16 * sin(m.t * (43 + 4 * i) + i)), 0.2 + 0.25 * i + 0.12 * sin(m.t * (57 - 5 * i)), -1.3)), { soft = 0.06 + 0.03 * i })
				end
			end
		end
	elseif m.mode == "hold" then
		local h = carrying(m)
		local tight = m.tight
		goal = mix(h.pose :: any, HUG, tight)
		if s.duck > 0 or s.slow > 0.45 then
			goal[11] += 0.55
		end
		if m.shaken > 0.05 then
			goal[5] += 0.05 * sin(m.clock * 41) * m.shaken
		end
		eyes = 0.85
		-- Поймал и выдохнул: вытер лоб, оглянулся на каюра, похлопал яйцо по макушке.
		local q = m.t
		local beat = m.relief and q < 1.75
		local wipe, pat = gate(q, 0.2, 0.62, 0.2, 0.16), gate(q, 1.05, 1.5, 0.18, 0.2)
		if beat then
			local back = gate(q, 0.58, 1.05, 0.32, 0.32)
			goal = mix(goal, SIT, 0.5 * max(wipe, back))
			goal[11] += -0.22 * wipe + 0.05 * pat
			goal[15] += 0.06 * wipe - 0.05 * pat
			eyes = 0.85 * (1 - max(wipe, back))
			goal[12] += 0.4 * wipe
			goal[13] += 1.45 * back + 0.35 * wipe * sin(q * 9)
			goal[14] += 0.25 * back
		end
		if h.right == "shake" and tight < 0.45 then
			look = root * V3(1.1, 1.75, -1.3)
		end
		hands = function(body: CFrame, l: Vector3, rh: Vector3)
			for i, limb in { "LH", "RH" } do
				local kind = if tight > 0.45 then "side" elseif i == 1 then h.left else h.right
				local shoulder = if i == 1 then l else rh
				local sign = i * 2 - 3
				if beat and i == 2 and q > 0.12 and q < 1.55 then
					if q < 0.85 then
						Kit.hold(c, limb, "brow", shoulder + body:VectorToWorldSpace(V3(-0.55 - 0.45 * sin((q - 0.2) * 7.5), 0.95 + 0.08 * sin(q * 15), -0.95)), { soft = 0.18 })
					else
						local top = Shell.reach(m.shell :: Shell.Shell, V3(0, 1, 0))
						Kit.hold(c, limb, "pat", egg + root:VectorToWorldSpace(V3(0.35, top + 0.42 + 0.3 * abs(sin((q - 1.05) * 9)), -0.25)), { soft = 0.2, lift = 0.35 })
					end
				elseif kind == "side" then
					palm(m, limb, shoulder, body, egg)
				elseif kind == "toss" and m.ct < 0.1 + 0.03 * i then
					palm(m, limb, shoulder, body, egg, { soft = 0.07 }) -- подкидывает обеими ладонями
				elseif kind == "toss" then
					-- Ладонь под яйцом, пока оно в ней, и раньше яйца там, куда оно упадёт. Пустая дрожит: горячо.
					local rel = root:PointToObjectSpace(egg) - cup(sign)
					local own = clamp(1 - abs(rel.X) / 0.4, 0, 1)
					local rest = V3(0.1 * sign, -0.2 + 0.09 * sin(m.clock * 44 + i), 0.05)
					local at = cup(sign, -under(m)) + V3(0, clamp(rel.Y, -0.25, 0.1), 0) * own + rest * (1 - own)
					Kit.hold(c, limb, "toss", root * at, { soft = 0.14 })
				elseif kind == "shake" then
					-- Пальцы у самого рта: трясёт ими и дует.
					local q = m.ct % LOOP - 3.9
					Kit.hold(c, limb, "shake", shoulder + body:VectorToWorldSpace(V3(-0.1 + 0.16 * sin(q * 44), 0.75 + 0.1 * sin(q * 37), -1.15)), { soft = 0.16 })
				end
			end
		end
	elseif m.mode == "air" then
		local u = m.arc
		local way = WAYS[m.how]
		local w = -m.way
		if u <= 0 then
			goal = mix(SIT, GAPE, 0.55)
			goal[11] -= 0.3 * gate(m.t, 0, 0.2, 0.04, 0.15) -- яйцо выбило у самого лица: отшатнулся
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				if m.t < 0.13 then -- руки раскидало
					for i, limb in { "LH", "RH" } do
						local sign = i * 2 - 3
						Kit.hold(c, limb, "open", (if i == 1 then l else rh) + body:VectorToWorldSpace(if i == 1 then V3(-1.1, 0.1, -0.9) else V3(0.1, 0.45, -1.2)), { soft = 0.05 })
					end
					return
				end
				-- Подбивает снизу то одной, то другой.
				local low = egg - V3(0, under(m), 0)
				local which = if root:PointToObjectSpace(egg).X > 0 then 2 else 1
				for i, limb in { "LH", "RH" } do
					local at = if i == which then low else root * cup(i * 2 - 3, -H - ARM - 0.15)
					Kit.hold(c, limb, "bat" .. (if i == which then 1 else 0), at, { soft = 0.12 })
				end
			end
		else
			local ready = ease((u - 0.48) / 0.4)
			-- Сперва присел под него, потом вытянулся навстречу.
			local wind = gate(u, 0.12, 0.5, 0.2, 0.2)
			goal = mix(mix(GAPE, way.pose(w) :: any, ready) :: any, CROUCH, 0.85 * wind)
			local to = way.body(w, stood(m))
			for i = 1, 5 do
				put[i] = to[i] * ready
			end
			put[1] -= 0.18 * w * wind
			put[2] -= 0.06 * wind
			put[3] -= 0.12 * wind
			if m.how == 1 then
				-- Прыжок на задок: таз взлетает раньше ног, сел на корточки на уступе и только потом выпрямился.
				local up = to[2]
				put = steps({ { 0, { 0, 0, 0, 0, 0 } }, { 0.3, { -0.18 * w, -0.1, -0.1, 0.1 * w, 0.04 * w } }, { 0.4, { -0.16 * w, -0.12, -0.16, 0.1 * w, 0.05 * w } }, { 0.58, { 0.05 * w, up - 0.62, -0.3, -0.05 * w, -0.04 * w } }, { 0.7, { 0.08 * w, up - 0.7, -0.3, -0.04 * w, -0.03 * w } }, { 0.92, to } }, u)
			end
			local spot = root * way.spot(w, m.half, stood(m))
			local near = ease((u - 0.72) / 0.28)
			local open = if m.pressed then 0.12 else 0.45
			if m.how == 4 or m.how == 2 then
				eyes = 0.9
			end
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				if m.how == 2 and ready > 0.4 or m.how == 3 and near > 0.5 then
					if m.pressed or m.how == 2 then
						palm(m, "LH", l, body, spot, { key = "wait", gap = 0.35 + open, soft = 0.2 })
						palm(m, "RH", rh, body, spot, { key = "wait", gap = 0.35 + open, soft = 0.2 })
					end
					return
				end
				local aim = egg:Lerp(spot, ready)
				toward(m, "LH", l, body, aim, 1.5 + 0.65 * near, 0.3 + open * near, 0.22)
				toward(m, "RH", rh, body, aim, 1.5 + 0.65 * near, 0.3 + open * near, 0.22)
			end
		end
	elseif m.mode == "catch" then
		local t, way, w = m.t, WAYS[m.how], -m.way
		local back = if m.how == 2 then ease((t - 0.5) / 0.42) else ease((t - way.long + 0.62) / 0.4)
		goal = mix(way.pose(w) :: any, HUG, back)
		local to = way.body(w, stood(m))
		local hit, lag = shock(t), shock(t - 0.05)
		for i = 1, 5 do
			put[i] = to[i] * (1 - back)
		end
		if m.how == 1 then
			-- Сперва сгибаются руки, за ними ноги. Выжал, покачнулся и сел.
			local up = to[2]
			put = steps({ { 0, to }, { 0.14, { 0.1 * w, up - 0.72, -0.35, 0.05 * w, 0.05 * w } }, { 0.28, { 0.14 * w, up - 0.8, -0.35, 0.08 * w, 0.07 * w } }, { 0.48, { -0.16 * w, up - 0.15, -0.3, -0.1 * w, -0.1 * w } }, { 0.68, { 0.06 * w, up - 0.4, -0.25, 0.06 * w, 0.05 * w } }, { 1.02, { 0, 0.04, 0, 0, 0 } } }, t)
			goal[5] += 0.12 * sin(t * 13)
			goal[6] -= 0.1 * sin(t * 11)
		end
		-- Яйцо тяжёлое: приседает под ним, одна нога глубже, и его ведёт в сторону.
		put[1] += 0.16 * w * lag
		put[2] -= (if m.how == 1 then 0 else 0.5) * hit
		put[5] -= 0.07 * w * lag
		goal[1] += 0.3 * hit
		goal[2] += 0.2 * lag
		goal[3] += 0.45 * hit
		goal[4] += 0.3 * lag
		goal[11] += 0.16 * lag
		goal[12] -= 0.12 * shock(t - 0.09)
		local got = if m.how == 3 then 0.34 elseif m.how == 4 then 0.5 else 0
		hands = function(body: CFrame, l: Vector3, rh: Vector3)
			if m.how == 2 and t > 0.6 and t < 0.92 then
				toward(m, "LH", l, body, egg, 1.9, 0.5, 0.16)
				toward(m, "RH", rh, body, egg, 1.9, 0.5, 0.16)
			elseif t >= got then
				palm(m, "LH", l, body, egg, { soft = 0.07 })
				palm(m, "RH", rh, body, egg, { soft = 0.07 })
			elseif m.how == 4 then
				-- Кончики пальцев: ладони снизу, яйцо на них подпрыгивает.
				for i, limb in { "LH", "RH" } do
					Kit.hold(c, limb, "tips", egg - V3(0, under(m), 0) + body.RightVector * (i * 2 - 3) * 0.5, { soft = 0.06 })
				end
			else
				palm(m, "LH", l, body, egg, { key = "wait", gap = 0.5, soft = 0.15 })
				palm(m, "RH", rh, body, egg, { key = "wait", gap = 0.5, soft = 0.15 })
			end
		end
	elseif m.mode == "lost" then
		-- Проводил взглядом, схватился за голову, сник.
		local t = m.t
		goal = steps({ { 0, m.pose or SIT }, { 0.25, GAPE }, { 0.6, OOPS }, { 1.35, OOPS }, { 1.75, SAD }, { 2.3, SAD }, { 2.7, now } }, t) :: any
		put = steps({ { 0, m.put or put }, { 0.45, { 0, 0.05, 0, 0, 0 } }, { 1.35, { 0, 0, 0, 0, 0 } } }, t)
		eyes = 1 - ease((t - 1.35) / 0.4)
		if t > 0.62 and t < 1.35 then
			goal[13] += 0.22 * sin((t - 0.62) * 15) -- не верит
		end
		if t < 0.3 then
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				toward(m, "LH", l, body, egg, 2.1, 0.2, 0.12)
				toward(m, "RH", rh, body, egg, 2.1, 0.2, 0.12)
			end
		elseif t > 2.9 then
			m.mode = if m.shell then "tail" else "over"
		end
	elseif m.mode == "tail" then
		if not m.shell then
			m.mode = "over"
		end
		return false
	elseif m.mode == "hatch" then
		local t = m.t
		local pop = m.pop or 9
		local q = t - pop
		if q < 0 then
			goal = mix(HUG, SIT, ease(t / 0.4))
			local still = gate(t, 1.45, 1.9, 0.12)
			goal[11] += -0.1 + 0.05 * sin(t * 31) * (1 - still) * min(1, t)
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				palm(m, "LH", l, body, egg)
				palm(m, "RH", rh, body, egg)
			end
		else
			local got = q > 0.82
			local up = gate(q, 1.25, 2.35, 0.35, 0.3)
			goal = steps({ { 0, GAPE }, { 0.12, flat({ hip = { 1.75, 1.6 }, knee = { 0.7, 0.55 }, arm = { 2.2, 2.3 }, folds = { 0.3, 0.3 }, wide = { 0.95, 0.95 }, lean = -0.55, neck = 0.3 }) }, { 0.5, GAPE }, { 0.8, HUG }, { 1.2, SIT }, { 1.6, CHEER }, { 2.35, CHEER }, { 2.7, SIT } }, q) :: any
			put[2] = 0.35 * up
			put[3] = 0.45 * kick(q, 0, 4)
			look = m.petAt.Position + V3(0, 1, 0)
			if m.rig and got and q < 2.55 then
				local rig = m.rig :: Rig.Rig
				hands = function(body: CFrame, l: Vector3, rh: Vector3)
					local mid = m.petAt * V3(0, rig.height * 0.34, 0)
					local wide = clamp(rig.size.X * 0.36, 0.45, 1.1)
					for i, limb in { "LH", "RH" } do
						Kit.hold(c, limb, "pet", mid + body:VectorToWorldSpace(V3((i * 2 - 3) * wide, 0, 0.15)), { soft = 0.1 })
					end
				end
			elseif m.rig and not got and q > 0.35 then
				hands = function(body: CFrame, l: Vector3, rh: Vector3)
					local to = m.petAt * V3(0, 0.6, 0)
					toward(m, "LH", l, body, to, 1.9, 0.35, 0.2)
					toward(m, "RH", rh, body, to, 1.9, 0.35, 0.2)
				end
			end
		end
	end
	put[3] -= 0.9 * max(0, -goal[11]) -- за спиной спинка саней: откидывается, подав таз от неё
	m.c.mark.fast = 10.4
	local shell = if m.mode == "roll" or m.mode == "lost" or m.pop then nil else m.shell
	c.mark.clear = if shell
		then function(p: Vector3): number
			local far = p - egg
			return far.Magnitude - Shell.reach(shell, m.turn:VectorToObjectSpace(far.Unit)) - 0.45
		end
		else nil
	local body = root * shift(m, dt, put)
	local pose = chain(m, goal)
	if look and eyes > 0 then
		gaze(pose, body, look, eyes, waist)
	end
	if m.mode == "catch" and m.how == 2 or m.mode == "air" and m.how == 2 and m.arc > 0.55 then
		pose[13], pose[14] = 1.05 * m.way, 0.25 * m.way -- смотрит через плечо
	end
	m.pose, m.put = goal, put
	pose = Kit.live(c, pose :: any) :: any
	Film.put(d, pose :: any, nil, body)
	if hands then
		local l, r, head = Kit.joints(d, body)
		local act: any = hands
		act(body, l, r)
		m.mouth = head * CFrame.new(0, -0.25, -0.62)
	end
	stand(m, root)
	Kit.limbs(c, body)
	return true
end
-- Поза, на которой отпустил друга: обычный код продолжает с неё.
function M.last(): { number }?
	local m = me
	return if m and m.c.mark.pose1 then table.clone(m.c.mark.pose1) else nil
end

---------------------------------------------------------------------------
-- Яйцо в руках, в полёте и на коленях
---------------------------------------------------------------------------
local CRACK = { 0.32, 0.62, 0.88, 1.1, 1.28, 1.42 }
-- Зверёк: вылетел, упал в руки, его подняли, спрыгнул.
local function born(m: Me, root: CFrame, dt: number, q: number)
	local rig = m.rig :: Rig.Rig
	local size = 1
	local feet, yaw
	local ARMS, HIGH = V3(0, -0.15, -1.6), V3(0, 2.35, -0.75)
	if q < 0.82 then
		feet = lob(V3(0, 0.45, -1.75), ARMS, q, 0.82) - V3(0, 5.5 * q * (0.82 - q), 0) -- чуть ниже честной дуги: иначе уходит за край кадра
		yaw = 2 * pi * ease(q / 0.78)
		size = 0.35 + 0.65 * ease(q / 0.2)
	elseif q < 2.5 then
		local up = gate(q, 1.25, 2.3, 0.36, 0.2)
		feet = ARMS:Lerp(HIGH, up) - V3(0, 0.3 * kick(q, 0.82, 9), 0) + V3(0, 0.1 * up * sin(q * 15), 0)
		yaw = 0.22 * up * sin(q * 7)
	else
		local s = q - 2.5
		feet = lob(ARMS + V3(0, 0.1, 0), V3(1.2, 1.4, -2.2), s, 0.45)
		yaw = 1.2 * s
		size = 1 - 0.85 * ease((s - 0.22) / 0.2)
		if once(m, "bye", s > 0.36) then
			Fx.burst(m.petAt * CFrame.new(0, 1, 0), 26, { color = Color3.fromHex("FFE04A"), color2 = WHITE, size = 1.2, life = 0.6, speed = 18, glow = 1, tex = Art.star })
			Sound.play("near", 1.35, 0.8)
			rig:destroy()
			m.rig = nil
			return
		end
	end
	if abs(size - m.pet.k) > 0.03 or size == 1 and m.pet.k ~= 1 then
		rig:resize(size / m.pet.k)
		m.pet.k = size
	end
	m.petAt = root * CFrame.new(feet) * A(0, yaw, 0)
	Animator.step(rig, dt, m.petAt, if q < 0.82 then "panic" else "idle", 0)
end

local function carry(m: Me, dt: number, s: any, party: any, root: CFrame)
	local sh = m.shell
	if not sh then
		return
	end
	if once(m, "start", true) then
		local was = m.was or root -- яйцо стоит там, где его оставил прошлый кадр, и сиденье берётся оттуда же
		m.from, m.spun = was:PointToObjectSpace(m.at), was.Rotation:Inverse() * m.turn
	end
	local t, side = m.t, -m.side
	local p, rot, press = LAP, CFrame.identity, 0
	local soft = 0.22 -- за сколько догоняет новый путь
	if m.mode == "grab" then
		local a = m.from
		p = track({ { 0, a }, { 0.2, a + V3(0.12 * side, -0.16, -0.95) }, { 0.39, V3(3.05 * side, 0.4, -2.25) }, { 0.57, V3(1.75 * side, 1.4, -2.08) }, { 0.74, V3(0.5 * side, 1.5, -1.9) }, { 0.9, LAP }, { 0.97, LAP - V3(0, 0.1, 0) }, { 1.1, LAP } }, t)
		rot = m.spun:Lerp(CFrame.identity, ease(t / 0.55)) * A(0.35 * gate(t, 0.02, 0.3, 0.12), 0, 0)
		press = 0.2 * kick(t, 0, 12) + 0.25 * kick(t, 0.92, 11)
		if once(m, "sit", t > 0.92) then
			Sound.play("land", 1.2, 0.6)
			smoke(m.at, 6, 0.9)
		end
		if once(m, "hot", t > 0.99) then
			Sound.play("steam", 1.5, 0.5)
		end
	elseif m.mode == "hold" then
		local h = carrying(m)
		p = h.at:Lerp(LAP + V3(0, 0.02, 0.06), m.tight)
		local slip = m.shaken * -m.slid -- съезжает туда, куда его бросило
		p += V3(0.55 * slip, 0.12 * m.shaken * abs(sin(m.clock * 13)), 0)
		rot = A(0.03 * sin(m.clock * 31), 0.05 * sin(m.clock * 3), h.tilt * (1 - m.tight) - 0.5 * slip + 0.035 * sin(m.clock * 37))
		local q = m.ct % LOOP
		if m.tight < 0.4 then
			local n = math.floor(q / (HOP + DWELL))
			if q < TOSS and m.hop ~= n then
				m.hop = n
				Sound.play("lane", 1.5 + 0.1 * (n % 2), 0.5)
			elseif q >= TOSS then
				m.hop = -1
			end
			if m.mouth then
				for i, at in { 2.68, 3.31, 4.42, 4.72 } do
					local key = "puff" .. i
					if q > at and q < at + 0.2 and not m.did[key] then
						m.did[key] = true
						local mouth: CFrame = m.mouth
						if i < 3 then
							smoke(mouth.Position, 7, 0.55, m.at - mouth.Position)
							Sound.play("snow_throw", 1.5, 0.35)
						else
							smoke(mouth.Position, 4, 0.35, mouth.LookVector)
						end
					elseif q < 1 then
						m.did[key] = nil
					end
				end
			end
		end
	elseif m.mode == "air" then
		local road = roadAt(s, party, m)
		local q, r, w, u = flying(m, t, road, root)
		m.arc = u
		if u >= 1 then
			q += V3(0, 0.4 * abs(sin((t - flight(m)) * 8.5)), 0) -- у каюра ответ друга ещё в пути: яйцо пляшет на пальцах
		end
		-- Сани уходят из-под него вбок и вперёд, к концу дуги оно их догоняет.
		m.at = road * (q + V3(-clamp(m.x0 - s.x, -6, 6) * (if u > 0 then 1 - ease(u) else 0), 0, -4.4 * u * (1 - u)))
		m.turn = road.Rotation:Lerp(root.Rotation, w) * r
		press = -0.12 * (1 - w)
		Shell.put(sh, CFrame.new(m.at) * m.turn, press)
		return
	elseif m.mode == "catch" then
		local w = -m.way
		local way = WAYS[m.how]
		p = track(way.path(w, way.spot(w, m.half, stood(m))), t)
		local wob = exp(-t * 3) * sin(t * 24)
		rot = A(0.16 * wob, 0, 0.2 * wob * w)
		press = 0.3 * kick(t, 0, 13) + (if m.how == 3 then 0.25 * kick(t, 0.43, 13) elseif m.how == 4 then 0.14 * kick(t, 0.36, 13) else 0)
		soft = 0.08
	elseif m.mode == "hatch" then
		local pop = m.pop
		if not pop then
			local q = min(t, 1.45)
			local rock = ease(q / 0.4) * (0.1 + 0.16 * q) * (1 - ease((t - 1.42) / 0.12))
			p = LAP:Lerp(V3(0, 1.05, -1.75), ease((t - 0.1) / 1.1))
			local jolt, bang = 0, 0
			for i, at in CRACK do
				if t >= at then
					Shell.crack(sh, i, Path.frame(s.d, 0).LookVector * s.v)
					jolt += kick(t, at, 14)
					bang = i
				end
			end
			if bang > m.bang then
				m.bang = bang
				Sound.play("crack", 0.9 + 0.08 * bang, 0.6 + 0.08 * bang)
				sparks(m.at, 5 + bang, 0.4, 10)
			end
			p += V3(0, 0.16 * jolt, 0)
			rot = A(rock * 0.5 * sin(t * 17), 0, rock * sin(t * 13)) * A(0.1 * jolt, 0, 0)
			press = -0.1 * jolt + 0.1 * ease((t - 1.6) / 0.25)
			if t > 1.9 and (gift or t > 2.6) then
				m.pop = t
				m.at = root * p
				Shell.put(sh, CFrame.new(m.at) * root.Rotation, 0)
				local road = Path.frame(s.d, 0)
				Shell.burst(sh, road.LookVector * s.v + road.RightVector * s.vx, 1)
				Fx.burst(CFrame.new(m.at), 1, { color = WARM, size = 9, life = 0.3, speed = 0.1, glow = 1, tex = Art.glow })
				Fx.burst(CFrame.new(m.at), 34, { color = WARM, color2 = HOT, size = 0.9, life = 0.8, speed = 24, glow = 1, gravity = 22, tex = Art.star })
				smoke(m.at, 14, 1.5)
				Fx.shake(1.1)
				Sound.play("hatch", 1.05)
				if gift then
					m.pet = { k = 1 }
					m.rig = Party.petRig(gift.s, gift.m, 3.1)
					local pet = PetData.pets[gift.s]
					Hud.pop(L.t("egg_both", L.name(pet)), gift.s .. "." .. gift.m)
					gift.shown = true
				end
				return
			end
		else
			if m.rig then
				born(m, root, dt, t - pop)
			end
			if once(m, "yay", t - pop > 1.35) then
				Sound.play("win", 1.1, 0.8)
				for i = 1, 2 do
					Fx.burst(root * CFrame.new((i * 2 - 3) * 1.8, 1.4, -1), 16, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 0.9, life = 0.9, speed = 22, spread = 60, gravity = 34, tex = Art.star })
				end
			end
			return
		end
	else
		return
	end
	if m.mode == "hold" and not m.relief and t < 0.3 then
		soft = 0.3
		p += V3(0, 0.75, -0.3) * sin(pi * t / 0.3)
	end
	local gap = 1 - ease(t / soft)
	if gap > 0 and m.mode ~= "grab" then
		p = p:Lerp(m.from, gap)
		rot = rot:Lerp(m.spun, gap)
	end
	m.at, m.turn = root * p, root.Rotation * rot
	Shell.put(sh, CFrame.new(m.at) * m.turn, press)
end

---------------------------------------------------------------------------
-- События заезда
---------------------------------------------------------------------------
local function launch(m: Me, s: any, way: number)
	local egg = s.egg3
	set(m, "air")
	m.did.start = true -- место уже пересчитано ниже, от сиденья
	m.way, m.x0, m.arc, m.leg = way, s.x, 0, nil
	m.how = if egg then Rules.how(egg) else 1
	m.hops = if m.drive then { 0.4, 0.55 } else { 0.4 } -- у каюра друг дольше жонглирует: пока летит дуга, его ответ успевает дойти
	m.pressed, m.sure, m.deaf = false, false, 0
	if m.seat then
		m.from = m.seat:PointToObjectSpace(m.at)
	end
	smoke(m.at, 4, 0.6)
	Sound.play("oops", 1, 0.8)
	Fx.shake(0.7)
end
local function got(m: Me, party: any)
	set(m, "catch")
	party.dipV -= 4.4
	party.tiltV -= 0.9 * m.way
	Sound.play("snow_hit", 1.1, 0.8)
	Sound.play("tame", 1.25, 0.7)
	Fx.burst(CFrame.new(m.at), 12, { color = WARM, color2 = WHITE, size = 0.9, life = 0.45, speed = 20, glow = 1, tex = Art.star })
	Fx.shake(0.9)
end
local function miss(m: Me, s: any)
	Sound.play("oops", 0.8, 0.8)
	spill(m, s, V3(m.way * 11, 11, 0))
end

-- Что случилось по правилам. react в RunView отдаёт сюда всё, что начинается на egg_.
function M.event(kind: string, value: any, s: any, party: any)
	local m = me
	if not m then
		return
	end
	if kind == "egg_roll" then
		gift = nil
		m.shell = Shell.new(Eggs.forZone(m.spec.zone))
		m.at, m.turn = Path.frame(s.d + Rules.FAR, m.side * 34, R).Position, CFrame.identity
		m.rise = party:hindFrame().Position.Y - Path.frame(s.d - party.hind.Z, 0).Position.Y - s.y
		set(m, "roll")
		m.said, m.saidAt = if m.drive then "egg_near" else "egg_grab", 0
		Sound.play("wild", 1.2, 0.6)
	elseif not m.shell then
		return
	elseif kind == "egg_got" then
		set(m, "grab")
		m.grab = s.d
		party.dipV -= 4
		party.tiltV += 1.2 * m.side -- вес повис на борту
		m.said, m.saidAt = if m.drive then "egg_soft" else "egg_tap", 0
		Sound.play("snow_hit", 0.85, 0.9)
		Sound.play("steam", 1.2, 0.5)
		smoke(m.at, 12, 1.2)
		Fx.shake(1)
	elseif kind == "egg_by" then
		Sound.play("near", 0.7, 0.6)
		spill(m, s, Vector3.zero)
		m.free.hit, m.free.w = true, 13
	elseif kind == "egg_out" then
		launch(m, s, value or 1)
	elseif kind == "egg_catch" then
		if m.mode == "air" then
			m.sure = true
		end
	elseif kind == "egg_lost" then
		if m.mode ~= "lost" then
			miss(m, s)
		end
	elseif kind == "egg_gone" then
		if m.mode ~= "lost" then
			spill(m, s, V3(m.side * 14, 12, 0))
		end
	elseif kind == "egg_hatch" then
		set(m, "hatch")
		m.pop, m.bang = nil, 0
	elseif kind == "egg_done" then
		Shell.destroy(m.shell :: Shell.Shell)
		m.shell = nil
		if m.rig then
			m.rig:destroy()
			m.rig = nil
		end
		m.mode = "over"
	end
end

-- Друг нажал. Говорит, ушло ли нажатие яйцу: снежок тогда не летит.
function M.press(): boolean
	local m = me
	if not m or not M.busy() then
		return false
	end
	if m.mode == "air" and not m.pressed and m.deaf <= 0 then
		local left = flight(m) - m.t
		if left <= Rules.OPEN then
			m.pressed = true
			Net.Send("Pair.Egg", true)
			Sound.play("near", 1.4, 0.8)
		else
			m.deaf = Rules.MISS -- рано: хлопнул по воздуху
			Sound.play("lane", 0.8, 0.6)
		end
	end
	return m.mode ~= "lost" or M.watch()
end

---------------------------------------------------------------------------
-- Строки: сколько осталось и одна подсказка
---------------------------------------------------------------------------
local sheet: Frame? = nil
local pill: ImageLabel?, far: TextLabel?, tip: TextLabel?, ring: Frame?, line: UIStroke? = nil, nil, nil, nil, nil
local tipped, farText = "", ""
local function build(m: Me)
	local screen, safe = Ui.screen("HotEgg", 2)
	sheet = screen
	local p = Ui.panel(safe, UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(176, 56), Ui.INK, V2(0.5, 0), "chip")
	Ui.sticker(p, Eggs.forZone(m.spec.zone), UDim2.new(0, 26, 0.5, -3), UDim2.fromOffset(70, 70)).Rotation = -8
	pill = p
	far = Ui.text(p, "", UDim2.fromOffset(58, 0), UDim2.new(1, -66, 1, -5), 28, { raw = true })
	local r = Ui.box(screen, UDim2.new(), UDim2.fromOffset(100, 100), V2(0.5, 0.5))
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, r)
	line = Ui.new("UIStroke", { Thickness = 7, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
	ring = r
end
local function words(m: Me, dt: number, s: any)
	if not sheet then
		build(m)
	end
	local egg = s.egg3
	local carry_ = m.shell ~= nil and (m.mode == "grab" or m.mode == "hold" or m.mode == "air" or m.mode == "catch");
	(pill :: ImageLabel).Visible = carry_
	if carry_ and egg then
		local text = L.t("far", L.far(Rules.left(s)))
		if text ~= farText then
			farText = text;
			(far :: TextLabel).Text = text
		end
	end
	m.saidAt += dt
	local key = if m.said and m.saidAt < 3 and m.mode ~= "air" then m.said else ""
	if key ~= tipped then
		tipped = key
		if tip then
			tip:Destroy()
			tip = nil
		end
		if key ~= "" then
			local text = L.t(key)
			tip = Ui.text(sheet, text, UDim2.new(0.5, 0, 1, -76), UDim2.fromOffset(700, 40), Ui.fitpx(text, 680, 30, true), { anchor = V2(0.5, 1), over = true })
		end
	end
	-- Кольцо сходится к яйцу: сошлось, значит сейчас упадёт. Пожелтело: пора.
	local r = ring :: Frame
	local on = m.mode == "air" and not m.drive and m.arc > 0 and not m.pressed
	r.Visible = on
	if on then
		local cam, view = Env.camera(), Env.view()
		local q = cam.CFrame:PointToObjectSpace(m.at)
		if q.Z < -1 then
			local f = view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -q.Z
			local left = flight(m) - m.t
			local size = 2 * f * R * (1.25 + 2.2 * clamp(left / MAIN, 0, 1))
			r.Position = UDim2.fromScale(0.5 + q.X * f / view.X, 0.5 - q.Y * f / view.Y)
			r.Size = UDim2.fromOffset(size, size);
			(line :: UIStroke).Color = if m.deaf > 0 then Ui.C.red elseif left <= Rules.OPEN then Ui.C.yellow else Ui.WHITE
		end
	end
end
-- Пора жать: кнопка друга пульсирует.
function M.hot(): number
	local m = me
	return if m and m.mode == "air" and not m.pressed and flight(m) - m.t <= Rules.OPEN then 0.5 + 0.5 * sin(m.clock * 22) else 0
end
function M.zone(): string?
	return if me then Eggs.forZone(me.spec.zone) else nil
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
-- До позы друга: часы, дорога, хранитель. free: заезд идёт сам по себе, сцен поимки нет.
function M.step(dt: number, s: any, party: any, free: boolean)
	local m = me
	if not m then
		return
	end
	pace(m, dt)
	dt *= m.k
	m.clock += dt
	m.t += dt
	m.deaf = max(0, m.deaf - dt)
	local egg = s.egg3
	if egg and (m.mode == "roll" or m.mode == "hatch") then
		m.t += clamp(egg.t - m.t, -0.4 * dt, 0.4 * dt) -- часы правил у пассажира идут порциями
	end
	words(m, dt, s)
	Fate.see(m.mode, m.t, m.at, if m.mode == "roll" then Rules.ROLL - m.t else flight(m) - m.t)
	local sh = m.shell
	if not sh then
		return
	end
	local heat = 0.45
	if m.mode == "roll" then
		if m.t > Rules.ROLL + 0.5 then
			m.t = Rules.ROLL + 0.5
		end
		m.at, m.turn = rolling(m, s, party)
		-- Вдали крупнее: иначе за упряжкой его не разглядеть. У саней уже своего роста.
		Shell.put(sh, CFrame.new(m.at) * m.turn, 0, 1 + 2.4 * ease((Rules.gap(m.t) - 12) / 120))
		m.dust -= dt
		if m.dust <= 0 then
			m.dust = 0.09
			Fx.burst(CFrame.new(m.at - V3(0, R * 0.8, 0)), 3, { color = WHITE, color2 = WARM, size = 1.8, life = 0.7, speed = 9, smoke = true, gravity = -7 })
		end
	elseif m.mode == "hold" and egg then
		local left = Rules.left(s) / max(s.v, 1)
		local tight = s.air or s.y > 0.4 or s.duck > 0 or s.slow > 0.3 or egg.shake > 0.3 or abs(s.vx) > 22 or left < Rules.HUG or party.climb > 0.05 or party.drop ~= nil
		m.tight += ((if tight then 1 else 0) - m.tight) * (1 - exp(-dt * (if tight then 16 else 6)))
		m.ct += dt * (1 - m.tight)
		m.shaken += (egg.shake - m.shaken) * (1 - exp(-dt * 18))
		if abs(s.vx) > 8 then
			m.slid = -math.sign(s.vx)
		end
		heat = 0.35 + 0.45 * clamp(1 - Rules.left(s) / max(1, m.spec.goal - m.grab), 0, 1) + (if left < Rules.HUG then 0.2 else 0)
		if left < Rules.HUG then
			local level = if left < 0.9 then 3 else 2
			if sh.level < level then
				Shell.crack(sh, level, Path.frame(s.d, 0).LookVector * s.v)
				Sound.play("crack", 0.8 + 0.1 * level, 0.6)
				sparks(m.at, 6, 0.4, 9)
			end
		end
	elseif m.mode == "grab" and m.t >= 1.45 then
		set(m, "hold")
		m.ct, m.tight, m.hop, m.relief = 0, 0, -1, false
	elseif m.mode == "catch" and m.t >= WAYS[m.how].long then
		set(m, "hold")
		m.ct, m.tight, m.hop, m.relief = TOSS, 1, -1, true
	elseif m.mode == "air" then
		heat = 0.7
		local land = m.t >= flight(m)
		if m.drive then
			if land and m.sure then
				got(m, party)
			end
		elseif land then
			if m.pressed then
				got(m, party)
			else
				Net.Send("Pair.Egg", false)
				miss(m, s)
			end
		end
	elseif m.mode == "hatch" then
		heat = 1
	elseif m.mode == "lost" or m.mode == "tail" then
		if not Fate.busy() then
			loose(m, s, dt)
			local rig = Guard.rig
			local front = if rig then Path.frame(Guard.d, 0):PointToObjectSpace(m.at).Z else 0 -- отрицательно: яйцо ещё впереди него
			if rig and free and -front < Fate.reach(rig) then
				Fate.start(rig, sh, m.at, m.turn, m.free.v)
			elseif not rig or not free and m.t > 1 or front > 20 or m.t > 6 then
				Shell.destroy(sh)
				m.shell = nil
				return
			end
			Shell.put(sh, CFrame.new(m.at) * m.turn, m.free.press)
		elseif Fate.step(dt) then
			Shell.destroy(sh)
			m.shell = nil
			return
		end
	end
	Shell.step(sh, dt, heat)
end
-- Место сиденья известно только в позе друга: яйцо в руках встаёт здесь, раньше ладоней.
function M.sit(dt: number, s: any, party: any, root: CFrame)
	local m = me
	if m then
		local leave = m.mode == "lost" and m.t > 2.3 or m.mode == "tail" or m.mode == "over" or m.mode == "hatch" and m.t > Rules.FILM - 0.6
		m.sunk = clamp(m.sunk + (if m.mode == "wait" or leave or m.mode == "roll" and m.t < 0.05 then -1 else 1) * dt * m.k * 2.5, 0, 1)
		party.tuck = ease(m.sunk)
		root = nested(m, root)
		m.was, m.seat = m.seat, root
		carry(m, dt * m.k, s, party, root)
	end
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Где стоит и куда смотрит, от сиденья друга по дороге: x вправо, y вверх, z назад. Второе число угол.
local function shot(m: Me, egg: Vector3, home: CFrame): (Vector3?, Vector3, number)
	local cs = m.side
	if m.mode == "roll" and m.t > 0.25 then
		local r = Rules.ROLL - m.t
		-- Сперва вдоль борта, по которому прикатится яйцо: друг у края тычет в него рукой, упряжка не заслоняет. К хвату уходит вбок: друг перегибается прямо на камеру.
		local k = ease((2 - r) / 1.5)
		local far = V3(cs * 8.4, 4.8, 11)
		local ahead = egg + V3(-cs * 0.12 * (egg - far).Magnitude, 1, 0)
		return far:Lerp(V3(cs * 10.5, 3.6, 2.2), k), ahead:Lerp(V3(cs * 2.4, 0.2, 0), k), 48 + 2 * k
	elseif m.mode == "grab" then
		local k = ease((m.t - 0.3) / 0.8)
		return V3(cs * 10.5, 3.6, 2.2):Lerp(V3(cs * 6.4, 3.1, 5.4), k), V3(cs * 2.2, 0.2, 0.2):Lerp(V3(-cs * 0.8, 1.1, -0.8), k), 50 + 9 * k
	elseif m.mode == "hold" or m.mode == "catch" and m.t > WAYS[m.how].long - 0.5 then
		-- Лицо друга, яйцо, за ними каюр, упряжка и дорога: друг заранее видит, где сани дёрнет.
		return V3(cs * 5.6, 3.1, 6.2), V3(-cs * 1.2, 1.3, -1.5), 60
	elseif m.mode == "air" or m.mode == "catch" then
		local u = if m.mode == "catch" then 1 else m.arc
		local p = WAYS[m.how].spot(-m.way, m.half, stood(m))
		local spot = V3(-p.X, p.Y, -p.Z) -- от друга к дороге
		local k = ease((u - 0.6) / 0.38)
		local eye = if m.how == 4 then V3(m.way * 6.5, 1.8, 7.5) elseif m.how == 2 then V3(cs * 6.5, 3.6, -5.5) else V3(cs * 8, 0.9, 5.5)
		-- Пока летит, в кадре и друг целиком, и яйцо. К хвату кадр сходится на руках.
		local far = V3(eye.X * 1.75, 3, eye.Z * 1.75)
		local wide = V2(far.X, far.Z).Magnitude
		local high = math.atan(((if u < 0.5 then (3 + p.Y) / 2 + G * MAIN * MAIN / 8 else max(egg.Y, 3)) + 1.8 - far.Y) / min(wide, V2(egg.X - far.X, egg.Z - far.Z).Magnitude))
		local low = math.atan((-2.2 - far.Y) / wide)
		local open = clamp(math.deg(high - low) + 5, 48, 78)
		return far:Lerp(eye, k), V3(egg.X * 0.4, far.Y + wide * math.tan((high + low) / 2), 0):Lerp(spot * 0.5 + V3(0, 0.6, 0), k), open + (58 - open) * k
	elseif M.watch() then
		-- Взгляд летит за яйцом, а у хранителя кадр сужается на нём: ответ виден крупно, друг у края.
		local eye = V3(cs * 4.6, 5.2, -5)
		local at, tall = Fate.focus()
		if at then
			local to = home:PointToObjectSpace(at)
			return eye, to, clamp(2 * math.deg(math.atan(tall / 2 / (to - eye).Magnitude)), 20, 62)
		end
		return eye, V3(0, 1, 6):Lerp(egg, ease((m.t - 0.1) / 0.4)), 62
	elseif m.mode == "hatch" and m.t > 0.1 and m.t < Rules.FILM - 0.5 then
		local t = m.t
		local x = cs
		local push = ease((t - 0.3) / 1.5)
		local pull = ease((t - (m.pop or 9)) / 0.5)
		local eye = V3((4.6 - 1.2 * push) * x, 2.6 - 0.6 * push + 0.8 * pull, 9 - 2.6 * push + 2.4 * pull)
		return eye * V3(1 - 0.35 * ease((t - 2.4) / 2), 1, 1), V3(0, 0.95 + 1.35 * pull, 1.2), 50 + 9 * pull
	end
	return nil, V3(0, 0, 0), 0
end
-- at: камера, какой она была бы без яйца. Уходит от неё и возвращается по дуге вокруг друга.
function M.view(dt: number, s: any, party: any, at: CFrame, fov: number): (CFrame, number)
	local m = me
	if not m or m.mode == "wait" then
		return at, fov
	end
	m.calm += (s.x - m.calm) * (if m.cam <= 0 then 1 else 1 - exp(-dt * 28))
	local home = Path.frame(s.d - party.hind.Z, m.calm + party.hind.X, m.rise + 0.7 * s.y)
	local eye, look, angle = shot(m, home:PointToObjectSpace(m.at), home)
	if m.drive and m.mode ~= "hatch" then
		eye = nil -- каюр в пути видит дорогу
		-- Но на хвате и на ловле камера подъезжает к саням. Дорога и сани остаются почти там же, где были, только крупнее.
		local near = if m.mode == "roll" and Rules.ROLL - m.t < 0.9 or m.mode == "grab" and m.t < 1.1 then 0.46 elseif m.mode == "air" then 0.32 elseif m.mode == "catch" and m.t < 0.9 or m.mode == "lost" and m.t < 0.8 then 0.4 else 0
		local w = if near > m.push then 6 else 3.6
		for _ = 1, 4 do
			m.pushV += ((near - m.push) * w * w - 2 * w * m.pushV) * dt / 4
			m.push += m.pushV * dt / 4
		end
		at = (at + (home * V3(0, 1.5, 0) - at.Position) * m.push) * A(-0.16 * m.push, 0, 0)
	end
	if eye then
		local k = if m.cam <= 0 then 1 else 1 - exp(-dt * (if m.mode == "air" or m.mode == "catch" then 7.5 else 5))
		-- Место камеры хранится углом вокруг друга, расстоянием и высотой: из плана в план она обходит его, а не едет насквозь.
		local round_ = math.atan2(eye.X, eye.Z)
		if m.cam <= 0 then
			m.eye = V3(round_, 0, 0)
		end
		local want = V3(m.eye.X + (round_ - m.eye.X + pi) % (2 * pi) - pi, V2(eye.X, eye.Z).Magnitude, eye.Y)
		m.eye, m.look, m.fov = m.eye:Lerp(want, k), m.look:Lerp(look, if m.cam <= 0 then 1 else min(1, k * 1.5)), m.fov + (angle - m.fov) * k
	end
	m.cam = clamp(m.cam + (if eye then dt / 0.9 else -dt / 0.8), 0, 1)
	if m.cam <= 0 then
		return at, fov
	end
	local w = ease(m.cam)
	local own = CFrame.lookAt(V3(sin(m.eye.X) * m.eye.Y, m.eye.Z, cos(m.eye.X) * m.eye.Y), m.look) * A(0.007 * math.noise(m.clock * 0.9, 1), 0.009 * math.noise(m.clock * 0.7, 5), 0.006 * math.noise(m.clock * 0.6, 9))
	local base = home:ToObjectSpace(at)
	local a, b = base.Position, own.Position
	local ra, rb = V2(a.X, a.Z).Magnitude, V2(b.X, b.Z).Magnitude
	local wa, wb = math.atan2(a.X, a.Z), math.atan2(b.X, b.Z)
	local arc = (wb - wa + pi) % (2 * pi) - pi
	if abs(arc) > 2 then
		-- Почти полкруга: всегда с той стороны, где яйцо.
		local mid = m.side * pi / 2
		arc = (mid - wa + pi) % (2 * pi) - pi + (wb - mid + pi) % (2 * pi) - pi
	end
	local turn = wa + arc * w
	local r = ra + (rb - ra) * w
	local pos = V3(sin(turn) * r, a.Y + (b.Y - a.Y) * w, cos(turn) * r)
	local mid = (V3(0, 1, 0) - pos).Unit
	local dir = if w >= 1 then own.LookVector else base.LookVector:Lerp(mid, ease(2 * w)):Lerp(own.LookVector, ease(2 * w - 1) ^ 2) -- друг не выпадает из кадра, пока камера идёт
	local out = home * CFrame.lookAt(pos, pos + dir)
	if out.Position.Y < home.Position.Y - m.rise + 1.6 then
		out += V3(0, home.Position.Y - m.rise + 1.6 - out.Position.Y, 0) -- не ниже дороги
	end
	return out, fov + (m.fov - fov) * w
end

---------------------------------------------------------------------------
-- Начало и конец
---------------------------------------------------------------------------
function M.begin(spec: Rules.Spec, drive: boolean, s: any, party: any)
	M.finish()
	local wide = 0
	for _, p in party.pets do
		wide = max(wide, abs(p.x) + p.rig.size.X / 2)
	end
	local nest = SEAT[party.sled.id] or SEAT.sled_start
	me = {
		spec = spec, drive = drive, shell = nil, mode = "wait", t = 0, k = 1, clock = 0, side = spec.side, half = nest[5] + 0.35, rise = party.hind.Y,
		at = Vector3.zero, turn = CFrame.identity, from = Vector3.zero, spun = CFrame.identity, seat = nil, was = nil, c = { t = 0, dt = 0, mark = {} }, body = { 0, 0, 0, 0, 0 }, vel = { 0, 0, 0, 0, 0 }, wide = min(wide + R + 0.4, 8.2), did = {},
		ct = 0, tight = 0, shaken = 0, slid = 1, hop = -1, mouth = nil,
		way = 1, how = 1, x0 = 0, hops = {}, arc = 0, pressed = false, sure = false, deaf = 0, free = nil,
		pet = { k = 1 }, rig = nil, pop = nil, petAt = CFrame.identity, bang = 0, dust = 0, grab = s.d,
		eye = Vector3.zero, look = Vector3.zero, fov = 60, cam = 0, nest = nest, sunk = 0, relief = false, push = 0, pushV = 0, calm = s.x, pose = nil, put = nil, past = {}, leg = nil, said = nil, saidAt = 9,
	}
	Rules.begin(s, spec, Sim.clear)
	TrackView.off = s.taken
end
function M.finish()
	local m = me
	if not m then
		return
	end
	me = nil
	Fate.clear()
	if m.shell then
		Shell.destroy(m.shell)
	end
	if m.rig then
		m.rig:destroy()
	end
	TrackView.off = nil
	if sheet then
		(sheet.Parent :: ScreenGui):Destroy()
		sheet, pill, far, tip, ring, line, tipped, farText = nil, nil, nil, nil, nil, nil, "", ""
	end
end
function M.init()
	Net.On("Pair.Pet", function(pet: any)
		gift = pet
		if not me or me.mode ~= "hatch" then
			task.delay(3, function()
				-- Сцены на экране не было, а питомец в сумке есть: хотя бы строка.
				if gift == pet and not pet.shown and (not me or me.mode ~= "hatch") then
					Hud.pop(L.t("egg_both", L.name(PetData.pets[pet.s])), pet.s .. "." .. pet.m)
				end
			end)
		end
	end)
end

return M
