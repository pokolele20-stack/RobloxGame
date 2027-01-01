--!strict
-- Горячее яйцо у третьего: он сидит на ватрушке, а не в санях, и движения у него свои. Свешивается через бортик, загребает яйцо с дороги, падает с ним на спину и везёт на коленях, боком к дороге.
-- Здесь места, позы и камера. Кто что делает и когда, ведёт EggRide. Места от таза на ватрушке: x вправо от него, y вверх, -z туда, куда он лицом.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Rules = require(Shared:WaitForChild("Egg3"))
local Born = require(script.Parent.EggBorn)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)
local Path = require(script.Parent.Path)
local Shell = require(script.Parent.EggShell)

local Tow = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp, max, abs = math.sin, math.cos, math.pi, math.clamp, math.max, math.abs
local ease, gate, flat, mix, track, steps = Kit.ease, Kit.gate, Film.flat, Film.mix, Born.track, Born.steps
local R = Shell.R
type Key = { any }
-- Где ватрушка: at и x на дороге, high над ней, turn куда повёрнут он вместе с ней от хода саней, d его тело.
export type Spot = { at: number, x: number, high: number, turn: number, tube: CFrame, d: any }
-- body и vel: место тела (вбок, вверх, назад, поворот, крен, наклон вперёд) на пружинах. how: каким способом ловит. face: куда был повёрнут, когда яйцо взлетело.
-- Остальное читает Tube. side: с какой стороны яйцо, aside: повернуть ватрушку, tip: наклонить, pin: сам полос не меняет.
export type State = { spot: Spot, body: { number }, vel: { number }, from: { number }, rel: CFrame, how: number, face: number, high: number, side: number, aside: number, tip: number, pin: boolean, busy: boolean }

-- Место, от которого всё считается: 2,8 над низом ватрушки. Сам он сидит на LOWER ниже: колени лежат на бортике, и яйцо на них приходится туда же, куда другу в санях.
local LOWER = 0.5
Tow.RISE = 3.1 -- это место над дорогой
Tow.OUT = 3.4 -- на столько от середины ватрушки прикатывается яйцо
local LAP = V3(0, 0.5, -1.87)
Tow.AWAY = V3(0, 0, -0.25) -- он ниже друга, и лицо ближе к яйцу: оно лежит дальше на коленях
local START = 2.5 -- за сколько до хвата он поворачивается к яйцу
local ZERO = { 0, 0, 0, 0, 0, 0 }
local hold: any = nil -- ладони: palm и toward из EggRide
function Tow.use(kit: any)
	hold = kit
end
function Tow.new(side: number): State
	return { spot = { at = 0, x = 0, high = 0, turn = 0, tube = CFrame.identity, d = nil }, body = { 0, -LOWER, 0, 0, 0, 0 }, vel = table.clone(ZERO), from = ZERO, rel = CFrame.identity, how = 1, face = 0, high = 0, side = side, aside = 0, tip = 0, pin = false, busy = false }
end

---------------------------------------------------------------------------
-- Позы. Записаны для яйца, которое катится от его левой руки к правой: едет он лицом вправо. В другую сторону зеркалятся.
---------------------------------------------------------------------------
local function pose(h1: number, h2: number, k1: number, k2: number, a1: number, a2: number, f1: number, f2: number, w: number, lean: number, neck: number, twist: number?): { number }
	return flat({ hip = { h1, h2 }, knee = { k1, k2 }, arm = { a1, a2 }, folds = { f1, f2 }, wide = { w, w + 0.06 }, lean = lean, neck = neck, twist = twist or 0 })
end
Tow.REST = pose(2.13, 2.03, 0.65, 0.5, 0.35, 0.3, 0.7, 0.75, 0.5, 0.05, 0.05)
local PEER = pose(2.13, 2.03, 0.65, 0.5, 1.5, 0.3, 0.3, 0.6, 0.6, 0.2, 0.1)
local CLIMB = pose(1.45, 1.15, 2.1, 1.8, 1.5, 1.2, 0.5, 0.6, 0.5, 0.3, 0.25)
local HANG = pose(-0.62, -0.42, 0.5, 0.95, 1.95, 2.1, 0.3, 0.45, 0.3, 0.1, 0.4)
local COCK = pose(-0.4, -0.65, 0.75, 0.4, 2.5, 2.3, 0.7, 0.9, 0.7, -0.15, 0.5)
local DRAGGED = pose(-0.75, -0.35, 0.3, 1.05, 1.9, 1.9, 0.2, 0.2, 0.2, 0.35, 0.2, -0.3)
local HEAVE = pose(1.6, 1.4, 1.9, 1.7, 1.15, 1.15, 0.8, 0.8, 0.2, -0.15, 0.15)
local FLOP = pose(1.5, 1.42, 0.3, 0.5, 1.15, 1.15, 1.1, 1.1, 0.25, 0.15, 0.1)
local HUG = pose(2.15, 2.08, 0.75, 0.6, 1, 1, 1.4, 1.4, 0.15, 0.2, 0.1)
local GAPE = pose(2.13, 2.03, 0.65, 0.5, 2.1, 1.85, 0.6, 0.85, 0.6, -0.1, 0.4)
local CROUCH = pose(2.15, 2.05, 1, 0.9, 0.35, 0.1, 1.3, 1, 0.45, 0.35, 0.45)
local BACK = pose(0.55, 0.8, 0.4, 0.8, 2.95, 2.95, 0.25, 0.25, 0.2, -0.3, 0.6)
local BENT = pose(1.1, 0.75, 0.1, 0.35, 3.05, 3.05, 0.1, 0.1, 0.15, -0.45, 0.7)
local OVER = pose(2.13, 1.98, 0.6, 0.5, 2.8, 2.8, 0.35, 0.35, 0.15, 0.15, 0.25)
local BALL = pose(2.3, 2.2, 2.2, 2.1, 1.6, 1.5, 0.9, 0.9, 0.3, 0.3, 0.6)
local STAND = pose(0.05, 0.2, 0.1, 0.35, 2.95, 2.85, 0.15, 0.3, 0.15, -0.1, 0.65)
local SQUASH = pose(2.28, 2.13, 0.35, 0.55, 1.5, 1.5, 0.9, 0.9, 0.25, 0.4, 0.05)
local SOLES = pose(1.85, 1.8, 0.12, 0.12, 0.7, 0.7, 0.5, 0.5, 0.9, 0.1, 0.1)
local TUCK = pose(2.2, 2.15, 1, 1, 0.9, 0.9, 0.6, 0.6, 0.8, 0.3, 0.05)
local OOPS = pose(2.13, 2.03, 0.65, 0.5, 2.55, 2.55, 2, 2, 0.35, -0.05, 0.2)
local SAD = pose(2.13, 2.03, 0.65, 0.5, 0.45, 0.45, 0.35, 0.35, 0.1, 0.45, -0.35)

-- side: -1 зеркалит позу, место и точку.
local function turned(side: number, p: { number }): { number }
	if side > 0 then
		return p
	end
	local out = table.clone(p)
	for i = 1, 9, 2 do
		out[i], out[i + 1] = p[i + 1], p[i]
	end
	out[13], out[14], out[15] = -p[13], -p[14], -p[15]
	return out
end
local function placed(side: number, p: { number }): { number }
	return { p[1] * side, p[2] - LOWER, p[3], p[4] * side, p[5] * side, p[6] }
end
local function way_(side: number, p: Vector3): Vector3
	return V3(p.X * side, p.Y, p.Z)
end
-- Место: записано от того, как он сидит.
local function at(side: number, p: Vector3): Vector3
	return V3(p.X * side, p.Y - LOWER, p.Z)
end

-- Ниже всё от того, как он сидит. Свесился через бортик животом: руки у самой дороги, ноги держат равновесие с другой стороны.
local LOW = { 0, -0.24, -1.68, 0, 0, 1.24 }
-- Хват и всё, что после него. Яйцо ещё катится и тащит его за собой, потом он рвёт его к себе, падает с ним на спину и садится.
local LIFT: { Key } = { { 0, LOW }, { 0.1, { 0.22, -0.3, -1.84, -0.16, 0.1, 1.36 } }, { 0.24, { 0.45, -0.28, -1.88, -0.3, 0.2, 1.38 } }, { 0.4, { 0.3, 0.25, -1.25, -0.16, 0.08, 0.92 } }, { 0.54, { 0.06, 0.95, -0.45, 0, 0, 0.18 } }, { 0.7, { -0.06, 0.3, 0.15, 0.04, -0.06, -0.5 } }, { 0.84, { -0.04, -0.03, 0.25, 0.05, -0.08, -0.7 } }, { 1, { 0.03, 0.02, 0.2, 0, 0.04, -0.55 } }, { 1.24, { 0, 0.06, 0.04, 0, 0, 0.08 } }, { 1.42, ZERO } }
local LIFTING: { Key } = { { 0, HANG }, { 0.1, DRAGGED }, { 0.26, DRAGGED }, { 0.44, HEAVE }, { 0.56, HEAVE }, { 0.72, FLOP }, { 0.96, FLOP }, { 1.36, HUG } }
-- Яйцо: пока на дороге, от его места, у груди от тела.
local GROUND: { Key } = { { 0.1, V3(0.5, -1.78, -3.77) }, { 0.24, V3(0.85, -1.5, -3.7) }, { 0.32, V3(0.7, -1.25, -3.75) }, { 0.42, V3(0.4, -0.15, -3.65) }, { 0.53, V3(0.15, 1, -2.95) } }
local CHEST = V3(0, 0.55, -1.36)

-- Как ловит. air: место тела по доле дуги, catch: после касания, и позы к ним. spot: куда падает яйцо, path: где оно потом, lock: с какой и по какую секунду лежит на груди и едет с телом.
type Way = { air: { Key }, rise: { Key }, catch: { Key }, pose: { Key }, spot: Vector3, path: { Key }, lock: { number }?, long: number, dip: number }
local WAYS: { Way } = {
	{ -- Нырок: яйцо улетает туда, куда он лицом. Бросается через бортик и берёт его у самого снега.
		air = { { 0, ZERO }, { 0.3, { 0, -0.05, 0.25, 0, 0, -0.3 } }, { 0.42, { 0, 0.25, 0.15, 0, 0, -0.1 } }, { 0.58, { 0, 1, -0.45, 0, 0, 0.5 } }, { 0.76, { 0, 0.65, -1.3, 0, 0, 1.05 } }, { 0.94, LOW } },
		rise = { { 0.1, GAPE }, { 0.34, CROUCH }, { 0.55, CLIMB }, { 0.78, HANG }, { 1, HANG } },
		catch = LIFT, pose = LIFTING,
		spot = V3(0, -0.75, -4.85),
		path = { { 0.08, V3(0.1, -1.3, -4.45) }, { 0.24, V3(0.4, -1.4, -3.8) }, { 0.32, V3(0.35, -1.2, -3.75) }, { 0.42, V3(0.35, -0.15, -3.65) }, { 0.53, V3(0.12, 1, -2.95) } },
		lock = { 0.6, 1.12 }, long = 1.5, dip = 5,
	},
	{ -- Навзничь: яйцо улетает ему за спину. Ложится через бортик, ловит за головой и переносит над собой на колени.
		air = { { 0, ZERO }, { 0.3, { 0, -0.04, -0.2, 0, 0, 0.3 } }, { 0.46, { 0, 0.15, 0.1, 0, 0, -0.1 } }, { 0.66, { 0, 0.05, 0.7, 0, 0, -0.95 } }, { 0.88, { 0, -0.08, 1.05, 0, 0, -1.3 } } },
		rise = { { 0.1, GAPE }, { 0.34, CROUCH }, { 0.62, BACK }, { 1, BACK } },
		catch = { { 0, { 0, -0.08, 1.05, 0, 0, -1.3 } }, { 0.12, { 0, 0.1, 1.2, 0.05, 0.05, -1.42 } }, { 0.26, { 0, 0.3, 1.2, 0.08, 0.08, -1.42 } }, { 0.46, { 0, 0.1, 0.8, 0, 0, -0.95 } }, { 0.66, { 0, 0.1, 0.2, -0.04, -0.04, 0.05 } }, { 0.84, { 0, 0, -0.05, 0, 0, 0.25 } }, { 1.05, { 0, 0.02, 0, 0, 0, -0.06 } }, { 1.25, ZERO } },
		pose = { { 0, BACK }, { 0.14, BENT }, { 0.28, BENT }, { 0.5, BACK }, { 0.68, OVER }, { 0.8, OVER }, { 1, HUG } },
		spot = V3(0, 0.45, 3.95),
		path = { { 0.12, V3(0, 0.05, 4.05) }, { 0.26, V3(0, 0, 4.05) }, { 0.42, V3(0, 1.2, 3.6) }, { 0.56, V3(0, 2.9, 2) }, { 0.68, V3(0, 3.4, 0.3) }, { 0.8, V3(0, 2.75, -1.1) }, { 0.95, V3(0, 1.3, -1.8) }, { 1.05, V3(0, 0.85, -1.62) } },
		long = 1.3, dip = 4,
	},
	{ -- Над головой: подбросило вверх. Вскакивает в ватрушке на ноги и вытягивается, вес сажает его обратно, яйцо отскакивает от колен.
		air = { { 0, ZERO }, { 0.3, { 0, -0.08, 0.05, 0, 0, 0.2 } }, { 0.44, { 0, 0.5, -0.05, 0, 0, 0.25 } }, { 0.56, { 0, 1.5, -0.2, 0, 0, 0 } }, { 0.68, { 0, 1.3, -0.28, 0, 0.06, -0.05 } }, { 0.8, { 0, 1.02, -0.3, 0, -0.05, 0.04 } }, { 0.95, { 0, 1.1, -0.3, 0, 0, -0.05 } } },
		rise = { { 0.1, GAPE }, { 0.32, CROUCH }, { 0.46, BALL }, { 0.64, STAND }, { 1, STAND } },
		catch = { { 0, { 0, 1.1, -0.3, 0, 0, -0.05 } }, { 0.08, { 0, 0.95, -0.28, 0, 0.03, 0 } }, { 0.2, { 0, 0.5, -0.1, 0, 0.1, 0.05 } }, { 0.34, { 0, -0.05, 0.05, 0, 0.06, 0.16 } }, { 0.52, { 0, 0.34, 0.05, 0, -0.08, -0.1 } }, { 0.7, { 0, -0.02, 0, 0, 0.04, 0.1 } }, { 0.95, ZERO } },
		pose = { { 0, STAND }, { 0.07, STAND }, { 0.19, BALL }, { 0.32, SQUASH }, { 0.42, SQUASH }, { 0.58, HUG }, { 0.72, SQUASH }, { 1, HUG } },
		spot = V3(0, 4.3, -0.65),
		path = { { 0.08, V3(0, 3.95, -0.75) }, { 0.2, V3(0, 2.8, -1.45) }, { 0.34, V3(0, 1.05, -1.75) }, { 0.38, V3(0, 0.95, -1.75) }, { 0.54, V3(0, 1.8, -1.75) }, { 0.7, V3(0, 0.88, -1.65) } },
		long = 1.1, dip = 8,
	},
	{ -- На подошвы: опрокидывается на спину, яйцо садится ему на ноги. Пружинит, подкидывает и принимает в руки.
		air = { { 0, ZERO }, { 0.3, { 0, -0.05, -0.1, 0, 0, 0.25 } }, { 0.5, { 0, 0.1, 0.3, 0, 0, -0.3 } }, { 0.7, { 0, -0.2, 0.45, 0, 0.05, -0.85 } }, { 0.92, { 0, -0.3, 0.45, 0, 0, -0.9 } } },
		rise = { { 0.1, GAPE }, { 0.34, CROUCH }, { 0.6, TUCK }, { 0.84, SOLES }, { 1, SOLES } },
		catch = { { 0, { 0, -0.3, 0.45, 0, 0, -0.9 } }, { 0.14, { 0, -0.36, 0.5, 0, 0.05, -0.98 } }, { 0.32, { 0, -0.22, 0.4, 0, -0.03, -0.8 } }, { 0.56, { 0, 0, 0.2, 0, 0, -0.35 } }, { 0.72, { 0, 0.05, 0.05, 0, 0, 0.1 } }, { 0.95, ZERO } },
		pose = { { 0, SOLES }, { 0.14, TUCK }, { 0.32, SOLES }, { 0.44, SOLES }, { 0.62, GAPE }, { 0.76, HUG }, { 1, HUG } },
		spot = V3(0, 1.85, -1.75),
		path = { { 0.14, V3(0, 1.3, -1.5) }, { 0.32, V3(0, 2, -1.7) }, { 0.46, V3(0, 2.5, -1.75) }, { 0.64, V3(0, 1.5, -1.75) }, { 0.76, V3(0, 0.9, -1.65) } },
		long = 1.1, dip = 6,
	},
}

-- Каким способом: поворот саней уносит яйцо вбок, прыжок и удар подбрасывают. side: с какой стороны он сидит лицом.
function Tow.pick(t: State, side: number, way: number, egg: any?)
	local up, outs = egg ~= nil and egg.up == true, if egg then egg.outs else 1
	t.how = if up then 3 + (math.floor(if egg then egg.spec.at else 0) + outs) % 2 elseif way == side then 1 else 2
end
function Tow.way(t: State): Way
	return WAYS[t.how]
end
function Tow.spotOf(t: State, side: number): Vector3
	local head = if t.how == 2 and not t.spot.d.knees then V3(0, 0.42, -0.18) else Vector3.zero -- прямые руки R6 достают не так далеко
	return at(side, WAYS[t.how].spot + head)
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
-- Его место, как если бы дорога под ним была ровной. up: какая доля нынешней высоты ещё несёт яйцо.
function Tow.road(t: State, up: number): CFrame
	local p = t.spot
	if up >= 1 then
		t.high = p.high -- дальше её подскоки яйца не касаются
	end
	return Path.frame(p.at, p.x, 0) * CFrame.new(0, Tow.RISE + up * t.high, 0) * A(0, t.face, 0) * CFrame.new(0, 0, 0.3)
end
-- Яйцо обкатывает упряжку и сани, потом сворачивает к ватрушке.
function Tow.rolling(m: any, s: any, near: boolean): (number, number)
	local p = m.tow.spot
	local r, side = Rules.ROLL - m.t, m.side
	local wide = max(Rules.SIDE, m.wide)
	local x = m.spec.lane * Balance.LANE + side * wide
	local start = side * (Balance.TRACK_HALF + 7)
	x += (start - x) * (1 - ease(m.t / 1.15))
	if near then
		local to = p.x + side * Tow.OUT
		local past = side * max(side * s.x + m.half + R + 1, side * to) -- мимо борта саней, а если ватрушка прижата к ним, то снаружи от неё
		x += (s.x + side * max(wide, side * (past - s.x)) - x) * ease((2.6 - r) / 0.8)
		x += (past - x) * ease((1.35 - r) / 0.45)
		x += (to - x) * ease((0.75 - r) / 0.55)
	end
	return p.at + Rules.gap(m.t), x
end

-- Место тела для этой секунды.
local function want(m: any): { number }
	local t: State, side = m.tow, m.side
	if m.mode == "roll" then
		local r = Rules.ROLL - m.t
		local k = ease(m.reach)
		local put = table.clone(steps({ { 0, ZERO }, { 0.35, { 0, 0.65, -0.25, 0, 0, 0.3 } }, { 0.7, { 0, 0.5, -1.1, 0, 0, 0.85 } }, { 1, LOW } }, m.reach))
		-- Примеряется: покачивается над дорогой, перед самым яйцом приподнимается и бросается вниз.
		local sway = sin(m.t * 5.4)
		local cock = gate(r, 0.1, 0.34, 0.1, 0.12) * k
		put[1] += 0.12 * sway * k
		put[2] += 0.06 * (1 + sin(m.t * 5.4 + 1.2)) * k + 0.2 * cock
		put[5] += 0.07 * sway * k
		put[6] -= 0.16 * cock
		return placed(side, put)
	elseif m.mode == "grab" then
		return placed(side, steps(LIFT, m.t))
	elseif m.mode == "air" and m.arc > 0 then
		return placed(side, steps(WAYS[t.how].air, m.arc))
	elseif m.mode == "catch" then
		return placed(side, steps(WAYS[t.how].catch, m.t))
	elseif m.mode == "lost" then
		return steps({ { 0, t.from }, { 0.5, { 0, 0.1 - LOWER, 0, 0, 0, -0.05 } }, { 1.35, { 0, -LOWER, 0, 0, 0, 0 } } }, m.t)
	end
	return placed(1, ZERO)
end
-- Пружины тела и чего он хочет от ватрушки. Возвращает его место, как сиденье друга в санях. Ещё не занят яйцом: сидит, как сидел.
function Tow.seat(m: any, dt: number): CFrame
	local t: State = m.tow
	local r = Rules.ROLL - m.t
	local on = Tow.ready(m)
	t.busy = on
	t.pin = m.mode ~= "hold"
	t.aside = -m.side * (if not on then 0
		elseif m.mode == "roll" then 1.45
		elseif m.mode == "grab" then 1.45 - 0.3 * ease((m.t - 0.6) / 0.6)
		elseif m.mode == "hatch" then (if m.t < Rules.FILM - 0.6 then 1.75 else 0)
		elseif m.mode == "lost" then (if m.t < 2 then 1.15 else 0)
		else 1.15)
	local goal = want(m)
	local n = max(1, math.ceil(math.min(dt, 0.1) * 120 - 1e-6))
	local h = math.min(dt, 0.1) / n
	local w = if m.mode == "grab" or m.mode == "catch" then 24 else 17
	for _ = 1, n do
		for i = 1, 6 do
			t.vel[i] += ((goal[i] - t.body[i]) * w * w - t.vel[i] * 1.5 * w) * h
			t.body[i] += t.vel[i] * h
		end
	end
	local b = t.body
	t.tip = if on then clamp(-0.1 * b[3], -0.14, 0.16) else 0
	t.rel = CFrame.new(b[1], b[2], b[3]) * A(0, b[4], 0) * A(0, 0, b[5]) * A(-b[6], 0, 0)
	local d = t.spot.d
	return t.spot.tube * CFrame.new(0, 1.3 + LOWER + d.stand - d.leg, 0.3)
end
-- Яйцо ушло из рук или поймано: тело продолжает оттуда, где оно есть.
function Tow.leave(t: State)
	t.from = table.clone(t.body)
end

-- Где яйцо, пока он его поднимает: от его места. m.from: где оно было в миг хвата.
function Tow.path(m: any): Vector3
	local t: State, side, q = m.tow, m.side, m.t
	local way = if m.mode == "catch" then WAYS[t.how] else nil
	local keys: { Key } = { { 0, m.from } }
	for _, k in if way then way.path else GROUND do
		table.insert(keys, { k[1], at(side, k[2]) })
	end
	local lock: { number }? = if way then way.lock else { 0.6, 1.12 }
	if lock then
		local a, b = lock[1], lock[2]
		return track(keys, q):Lerp(t.rel * CHEST, ease((q - a + 0.14) / 0.2)):Lerp(LAP, ease((q - b) / 0.24))
	end
	table.insert(keys, { keys[#keys][1] + 0.16, LAP })
	return track(keys, q)
end
-- Сидя, он держит колени выше друга в санях: под ними бортик.
function Tow.legs(goal: { number }, clock: number): { number }
	local out = table.clone(goal)
	for i = 1, 2 do
		out[i] += 0.58 + 0.05 * sin(clock * 5 + 2.4 * i)
		out[i + 2] = max(0.1, out[i + 2] - 0.75 + 0.12 * sin(clock * 5 + 2.4 * i - 0.9)) -- стопы покачиваются на ходу
	end
	return out
end

-- Поза, руки и куда смотрит: подхват, последняя дуга, ловля, промах. hands зовётся, когда тело уже на месте.
function Tow.act(m: any, root: CFrame): ({ number }, ((CFrame, Vector3, Vector3) -> ())?, number)
	local t: State, side, c = m.tow, m.side, m.c
	local egg: Vector3 = m.at
	local lead, rear = if side > 0 then "LH" else "RH", if side > 0 then "RH" else "LH" -- lead: рука вперёд по ходу, rear: та, что примет яйцо сзади
	if m.mode == "roll" then
		local r = Rules.ROLL - m.t
		local u = m.reach
		local goal = steps({ { 0, PEER }, { 0.4, CLIMB }, { 0.8, HANG }, { 1, HANG } }, u)
		goal = mix(goal :: any, COCK, gate(r, 0.08, 0.36, 0.12, 0.1) * ease(u)) :: any
		goal = table.clone(goal)
		-- Ноги сзади машут противовесом.
		goal[1] += 0.28 * sin(m.t * 5.4 - 0.7) * u
		goal[2] -= 0.28 * sin(m.t * 5.4 - 1) * u
		goal[3] += 0.2 * sin(m.t * 5.4 - 1.4) * u
		return turned(side, goal), function(body: CFrame, l: Vector3, rh: Vector3)
			local mine, other = if lead == "LH" then l else rh, if lead == "LH" then rh else l
			local down = ease((u - 0.6) / 0.35)
			if r < 0.3 then
				-- Обе к яйцу: задняя ладонь уже там, куда оно прикатится.
				local meet = root * at(side, V3(0.15, -1.85, -3.65))
				Kit.hold(c, rear, "meet", meet + root:VectorToWorldSpace(way_(side, V3(0.95, 0.1, 0.25))), { soft = 0.16, free = true })
				Kit.hold(c, lead, "meet", meet + root:VectorToWorldSpace(way_(side, V3(-0.8, 1, 0.3))), { soft = 0.16, free = true })
			elseif u < 0.25 then
				-- Показывает каюру: сюда, ещё сюда.
				local wave = sin((m.t - 1.9) * 9)
				Kit.hold(c, lead, "point", mine + body:VectorToWorldSpace(way_(side, V3(-0.75, 0.55 + 0.35 * wave, -1.1))), { soft = 0.14, free = true })
				Kit.hold(c, rear, "rim", root * at(side, V3(1.3, -0.85, -1.4)), { soft = 0.2, free = true })
			else
				-- Одной держится за бортик, другой загребает воздух навстречу яйцу.
				local wave = sin(m.t * 7)
				Kit.hold(c, rear, "rim", root * at(side, V3(1.35, -0.85, -1.5)), { soft = 0.2, free = true })
				Kit.hold(c, lead, "scoop", mine:Lerp(other, 0.15) + root:VectorToWorldSpace(way_(side, V3(-0.55 + 0.35 * wave, -1.1 - 0.35 * down + 0.3 * cos(m.t * 7), -0.9))), { soft = 0.2, free = true })
			end
		end, 1
	elseif m.mode == "grab" or m.mode == "catch" and t.how == 1 then
		local q = m.t
		local goal = table.clone(steps(LIFTING, q))
		-- Завалился с яйцом на грудь: ноги дрыгаются.
		local kick = gate(q, 0.66, 1.05, 0.1, 0.16)
		goal[1] += 0.13 * sin(q * 17) * kick
		goal[2] -= 0.13 * sin(q * 17 - 0.5) * kick
		goal[3] += 0.45 * sin(q * 17 - 0.9) * kick
		goal[4] -= 0.45 * sin(q * 17 - 1.4) * kick
		return turned(side, goal), function(body: CFrame, l: Vector3, rh: Vector3)
			for _, limb in { "LH", "RH" } do
				local back = limb == rear
				-- Задняя ладонь держит снизу и сзади, передняя накрывает сверху.
				local dir = V3(if back then 0.75 else 0.85, if back then -0.5 else 0.35, if back then -0.15 else 0.2)
				hold.palm(m, limb, if limb == "LH" then l else rh, body, egg, { soft = if back then 0.05 else 0.12, dir = dir, bias = 0.8 * (1 - ease((q - 0.5) / 0.3)), free = q < 0.6 })
			end
		end, 1 - gate(q, 0.5, 1.1, 0.14, 0.2)
	elseif m.mode == "air" then
		local u = m.arc
		local way = WAYS[t.how]
		local goal = steps(way.rise, u)
		local near = ease((u - 0.78) / 0.22)
		local open = if m.pressed then 0.1 else 0.45
		local spot = root * Tow.spotOf(t, side)
		return turned(side, goal), function(body: CFrame, l: Vector3, rh: Vector3)
			if t.how == 4 and u > 0.5 then
				-- Ладони наготове у груди: яйцо примут ноги.
				for i, limb in { "LH", "RH" } do
					Kit.hold(c, limb, "ready", (if i == 1 then l else rh) + body:VectorToWorldSpace(V3(0.35 * (i * 2 - 3), 0.1 + 0.15 * sin(m.t * 10 + i), -1.15)), { soft = 0.2, free = true })
				end
				return
			end
			if near > 0.35 then
				hold.palm(m, "LH", l, body, spot, { key = "wait", gap = 0.25 + open * (1.3 - near), soft = 0.16, free = true })
				hold.palm(m, "RH", rh, body, spot, { key = "wait", gap = 0.25 + open * (1.3 - near), soft = 0.16, free = true })
				return
			end
			local ready = ease((u - 0.45) / 0.35)
			local aim = egg:Lerp(spot, ready)
			hold.toward(m, "LH", l, body, aim, 1.4 + 0.5 * ready, 0.3, 0.2, V3(0.12, -0.1, -1.2), 0.9 * gate(u, 0.16, 0.5, 0.14, 0.18))
			hold.toward(m, "RH", rh, body, aim, 1.4 + 0.5 * ready, 0.3, 0.2, V3(0.12, -0.1, -1.2), 0.9 * gate(u, 0.16, 0.5, 0.14, 0.18))
		end, 1
	elseif m.mode == "catch" then
		local q = m.t
		local way = WAYS[t.how]
		local goal = table.clone(steps(way.pose, q))
		if t.how == 2 then
			local kick = gate(q, 0.06, 0.5, 0.06, 0.12) -- ноги взлетают и тянут его обратно
			goal[1] += 0.5 * kick
			goal[2] += 0.35 * kick + 0.2 * sin(q * 20) * kick
		end
		return turned(side, goal), function(body: CFrame, l: Vector3, rh: Vector3)
			for i, limb in { "LH", "RH" } do
				local shoulder = if i == 1 then l else rh
				if t.how == 4 and q < 0.5 then
					if q > 0.28 then
						hold.palm(m, limb, shoulder, body, egg, { key = "wait", gap = 0.6, soft = 0.16, free = true })
					else
						Kit.hold(c, limb, "ready", shoulder + body:VectorToWorldSpace(V3(0.45 * (i * 2 - 3), 0.15, -1.1)), { soft = 0.14, free = true })
					end
				else
					hold.palm(m, limb, shoulder, body, egg, { soft = 0.06, free = t.how == 2 and q < 0.9 })
				end
			end
		end, if t.how == 2 then gate(q, -1, 0.3, 0.1, 0.15) + ease((q - 0.8) / 0.15) else 1
	end
	-- Не поймал: проводил взглядом, схватился за голову, сник.
	local q = m.t
	local goal = table.clone(steps({ { 0, m.pose or Tow.REST }, { 0.3, GAPE }, { 0.65, OOPS }, { 1.35, OOPS }, { 1.75, SAD }, { 2.2, SAD }, { 2.6, Tow.REST } }, q))
	if q > 0.7 and q < 1.35 then
		goal[13] += 0.22 * sin((q - 0.7) * 15)
	end
	return goal, if q < 0.3 then function(body: CFrame, l: Vector3, rh: Vector3)
		hold.toward(m, "LH", l, body, egg, 2.1, 0.2, 0.12)
		hold.toward(m, "RH", rh, body, egg, 2.1, 0.2, 0.12)
	end else nil, 1 - ease((q - 1.35) / 0.4)
end
-- Занят ли он яйцом: до этого едет, как ехал.
function Tow.ready(m: any): boolean
	return m.mode ~= "roll" or m.t > Rules.ROLL - START
end
-- Этими частями ведут его позы отсюда, остальное общее с другом в санях.
function Tow.owns(m: any): boolean
	return m.mode == "roll" or m.mode == "grab" or m.mode == "catch" or m.mode == "lost" or m.mode == "air" and m.arc > 0
end

-- Ловит ногами: подошвы держат яйцо.
function Tow.stand(m: any, root: CFrame)
	local t: State, c = m.tow, m.c
	if t.how == 4 and (m.mode == "air" and m.arc > 0.8 or m.mode == "catch" and m.t < 0.38) then
		local spot = if m.mode == "air" then root * Tow.spotOf(t, m.side) else m.at
		local way = root:VectorToWorldSpace(V3(0, -0.9, 0.44))
		for i, limb in { "LF", "RF" } do
			local out = (way + root.RightVector * 0.34 * (i * 2 - 3)).Unit
			local far = Shell.reach(m.shell, m.turn:VectorToObjectSpace(out)) - 0.06
			Kit.hold(c, limb, "sole", spot + out * far, { up = way, soft = 0.14, free = true })
		end
	end
end

---------------------------------------------------------------------------
-- Камера третьего: всегда с той стороны, куда он лицом, сзади сбоку. Ни один план не дальше трети круга от другого.
---------------------------------------------------------------------------
-- turn: насколько сбоку от линии хода, 0 точно сзади.
local function eye(side: number, turn: number, far: number, up: number): Vector3
	return V3(side * far * sin(turn), up, far * cos(turn))
end
local ROAD_EYE, ROAD_LOOK = { 0.5, 12.5, 4.2 }, V3(0.2, 0.9, -3)
-- egg: где яйцо от его места по дороге. high: докуда оно взлетит.
function Tow.shot(m: any, egg: Vector3, lead: number, g: number, main: number): (Vector3?, Vector3, number)
	local cs, t = m.side, m.tow :: State
	local beside = 0.6 * ease((60 - lead) / 22) -- хранитель сзади близко: камера уходит вбок, чтобы не стоять в нём
	local base, look = eye(cs, ROAD_EYE[1] + beside, ROAD_EYE[2], ROAD_EYE[3]), way_(cs, ROAD_LOOK)
	if m.mode == "roll" then
		local r = Rules.ROLL - m.t
		if r > 3.3 then
			return nil, V3(0, 0, 0), 0
		end
		-- Сперва яйцо на дороге за санями, потом бортик, куда оно прикатится.
		local k = ease((1.9 - r) / 1.3)
		local ahead = egg.Magnitude > 1 and egg.Unit * math.min(egg.Magnitude, 9) or egg
		return base:Lerp(eye(cs, 0.72 + 0.6 * beside, 10.5, 2.9), k), (ahead * 0.5 + V3(0, 0.7, 0)):Lerp(way_(cs, V3(1.3, -0.1, -0.4)), k), 56 - 2 * k
	elseif m.mode == "grab" then
		local k = ease((m.t - 0.4) / 1)
		return eye(cs, 0.72 + 0.6 * beside, 10.5, 2.9):Lerp(base, k), way_(cs, V3(1.3, -0.1, -0.4)):Lerp(look, k), 54 + 4 * k
	elseif m.mode == "hold" then
		return base, look, 58
	elseif m.mode == "air" or m.mode == "catch" then
		local k = if m.mode == "air" then ease((m.arc - 0.6) / 0.36) else 1
		local far, near = eye(cs, 0.66 + beside, 13.5, 2.6), eye(cs, 0.74 + 0.6 * beside, 10.5, 2.8)
		local wide = 13.5
		local high = math.atan(((if m.mode == "air" and m.arc < 0.5 then 2.5 + g * main * main / 8 else max(egg.Y, 3)) + 1.8 - far.Y) / wide)
		local low = math.atan((-2.4 - far.Y) / wide)
		local open = clamp(math.deg(high - low) + 5, 48, 76)
		local spot = Tow.spotOf(t, m.side)
		local world = A(0, t.spot.turn, 0) * spot
		local back = if m.mode == "catch" then ease((m.t - 0.55) / 0.6) else 0
		local aim = V3(egg.X * 0.3, far.Y + wide * math.tan((high + low) / 2), 0):Lerp(world * 0.45 + V3(0, 0.6, 0), k)
		return far:Lerp(near, k):Lerp(base, back), aim:Lerp(look, back), (open + (56 - open) * k) * (1 - back) + 58 * back
	elseif m.mode == "lost" and m.t < 4 then
		-- Один спокойный поворот: яйцо уходит к хранителю, он впереди кадра.
		if m.t < 0.3 then
			return base, look, 58
		end
		local off = clamp(math.atan2(egg.X, max(egg.Z, 0) + 9), -0.75, 0.75)
		local from = eye(cs, 2.4 + cs * off, 14, 6)
		local far = V3(egg.X, clamp(egg.Y, 1, 9), max(egg.Z, 6)) - from
		return from, from + ((V3(0, 1, 0) - from).Unit + far.Unit) * 10, 64 -- посередине между ним и яйцом
	elseif m.mode == "hatch" and m.t > 0.1 and m.t < Rules.FILM - 0.5 then
		-- Сцена снята от друга, который сидит лицом назад: поворачиваю её туда, куда лицом третий.
		local from, to, open = Born.shot(m.kind, m.t, m.pop, -cs)
		local spin = A(0, t.spot.turn + pi, 0)
		return spin * from, spin * to, open
	end
	return nil, V3(0, 0, 0), 0
end

return Tow
