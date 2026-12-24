--!strict
-- Ворота мира: арка с живым хозяином, две створки и замок на цепи. Модели лепит tools/sculpt/gates.py, сцены у ворот ставит GateFilm.
-- Всё здесь держится на пружинах: сцена говорит, чего хочет хозяин, тело доходит само, с инерцией и запаздыванием.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Rig = require(script.Parent.Rig)
local Path = require(script.Parent.Path)
local Make = require(script.Parent.Make)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local Gate = {}

local sin, exp, clamp, abs, pi, min, max = math.sin, math.exp, math.clamp, math.abs, math.pi, math.min, math.max
local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Горб: ноль по краям, единица посередине.
local function hump(t: number, from: number, to: number): number
	local u = clamp((t - from) / (to - from), 0, 1)
	return sin(pi * ease(u))
end

export type Spring = { x: number, v: number, to: number, w: number, z: number }
local function spring(w: number, z: number, x: number?): Spring
	return { x = x or 0, v = 0, to = x or 0, w = w, z = z }
end
local function run(s: Spring, dt: number): number
	local steps = math.ceil(dt * s.w / 0.35)
	local h = dt / max(1, steps)
	for _ = 1, steps do
		s.v += (s.w * s.w * (s.to - s.x) - 2 * s.z * s.w * s.v) * h
		s.x += s.v * h
	end
	return s.x
end

-- Что умеет хозяин. up, turn, tilt: голова, lean: корпус вперёд, rise: корпус вверх, lid: веки (1 закрыты), brow: брови (-1 сердится, 1 удивлён),
-- ear: уши (-1 прижаты), a и b: свои жесты мира, look: насколько голова следит за игроком, gx и gy: взгляд в сторону.
local CHANNEL: { [string]: { number } } = {
	up = { 13, 0.62 }, turn = { 12, 0.6 }, tilt = { 10, 0.5 }, jaw = { 20, 0.6 }, lid = { 30, 0.9 }, brow = { 18, 0.7 }, ear = { 15, 0.35 },
	lean = { 8, 0.55 }, rise = { 9, 0.42 }, a = { 11, 0.5 }, b = { 11, 0.5 }, look = { 7, 0.9 }, gx = { 26, 0.9 }, gy = { 26, 0.9 },
}
type Pose = { [string]: number }
type Act = (t: number, h: any) -> Pose
type World = {
	face: number, eyes: { { any } }, neck: string?, head: string?, chin: number?, limit: number, lock: Vector3, drop: { number }?, -- drop: замок выпадает из-под подбородка: с какой высоты и насколько перед мордой
	draw: (h: any, c: Pose, t: number) -> (), no: Act, glad: Act, sleep: Pose?,
}
export type Host = {
	id: string, world: number, rig: Rig.Rig, at: CFrame, d: number, c: { [string]: Spring }, t: number, seed: number,
	mode: string, since: number, eye: Vector3?, blink: number, F: CFrame, G: CFrame,
	doors: { { side: number, hinge: Spring, bend: { Spring }, was: number } }, wide: boolean, lamp: { Spring }, step: ((Host, string) -> ())?, said: { [string]: boolean },
}

-- Поворот кости в осях хозяина: up вверх, left влево, roll против часовой стрелки, если смотреть ему в затылок. by: сдвиг там же, вперёд это -Z.
local function turn(h: any, name: string, up: number, left: number?, roll: number?, by: Vector3?, F: CFrame?)
	local f: CFrame = F or h.F
	local r = f * CFrame.fromEulerAnglesYXZ(up, left or 0, roll or 0) * f:Inverse() :: CFrame
	if by then
		local shift = f.Rotation * (by :: Vector3)
		r = CFrame.new(shift) * r
	end
	h.rig:shift(name, r)
end

local function lamps(h: any, dt: number, names: { string }, push: number)
	for i, name in names do
		local s = h.lamp[i]
		if not s then
			s = spring(3.4 + 0.5 * (i % 3), 0.09)
			h.lamp[i] = s
		end
		s.v += push * dt * (1 + 0.2 * (i % 2))
		run(s, dt)
		h.rig:set(name, s.x + 0.03 * sin(h.t * 1.3 + i * 1.7), 0, 0.6 * s.x * (if i % 2 == 0 then 1 else -1) + 0.05 * sin(h.t * 1.1 + i * 2.3))
	end
end

-- Нет: размашисто мотает головой, размах гаснет.
local function shake(t: number, from: number, n: number, rate: number, wide: number): number
	local u = (t - from) * rate
	return if u < 0 or u > n then 0 else wide * sin(u * 2 * pi) * (1 - 0.35 * u / n)
end

local WORLD: { [string]: any } = {
	-- Олень: старый и строгий. Опускает морду к игроку, медленно мотает рогами и фыркает паром.
	pine = {
		face = pi, neck = "Neck", head = "Head", limit = 0.7, lock = Vector3.new(0, 32, 5.2), drop = { 4.5, 14 }, eyes = { { "EyeL", "LidL", 0.45, "BrowL" }, { "EyeR", "LidR", -0.45, "BrowR" } },
		draw = function(h: any, c: Pose, t: number)
			turn(h, "Jaw", -0.5 * c.jaw)
			for side, name in { [-1] = "EarL", [1] = "EarR" } do
				turn(h, name, 0.1 * c.ear, side * -0.3 * c.ear + 0.06 * sin(t * 2.1 + side), side * -0.45 * c.ear)
			end
			h.rig:set("CrownL", 0.012 * sin(t * 0.9), 0, 0.02 * sin(t * 0.8 + 1) + 0.03 * c.rise)
			h.rig:set("CrownR", 0.012 * sin(t * 0.8 + 2), 0, 0.02 * sin(t * 0.9 + 3) - 0.03 * c.rise)
		end,
		no = function(t: number)
			local s = shake(t, 0.42, 2, 1.55, 0.62)
			return { up = -0.16 * ease(t / 0.35) - 0.12 * abs(s), turn = s, tilt = -0.32 * s, brow = -1, ear = -1, lid = 0.22, look = 1, jaw = 0.8 * hump(t, 1.72, 2.1), lean = 0.6, rise = 0.4 }
		end,
		glad = function(t: number)
			local bow = ease((t - 0.25) / 0.4) * (1 - ease((t - 1.5) / 0.6))
			return { up = 0.35 * hump(t, 0, 0.45) - 0.85 * bow, brow = 1, ear = 1 - bow, lid = 0.75 * bow, jaw = 0.7 * hump(t, 0.02, 0.5), lean = 0.5 * bow, look = 1 - bow, rise = 0.8 }
		end,
	},
	-- Хамелеон: сначала на игрока смотрит один глаз, потом голова. Отказывает кончиком хвоста, как пальцем.
	crystal = {
		face = -pi / 2, head = "Head", limit = 0.85, lock = Vector3.new(0, 32, 7.2), eyes = { { "EyeL", "LidL", 1.29 }, { "EyeR", "LidR", -1.29 } },
		draw = function(h: any, c: Pose, t: number)
			h.rig:shift("Belly", CFrame.new(0, 0.5 * sin(t * 1.5) + 2.2 * c.rise, 0))
			-- Хвост лежит в плоскости ворот и грозит в ней же.
			for i = 1, 6 do -- поворот поделён на все суставы, волна бежит к кончику: завиток раскрывается и не мнётся
				h.rig:set("Tail" .. i, 0, 0, -0.19 * c.a + (0.02 + 0.016 * i) * c.b + 0.016 * sin(t * 0.9 - 0.45 * i))
			end
		end,
		no = function(t: number)
			-- Большое «нет»: голова ходит влево и вправо, гребень запаздывает, хвост разворачивается над аркой и грозит кончиком.
			local wag, late = shake(t, 0.25, 3, 1.8, 1), shake(t, 0.35, 3, 1.8, 1)
			return { look = ease(t / 0.25), turn = 0.62 * wag, tilt = 0.34 * late, a = -1.05 * ease(t / 0.3) * (1 - ease((t - 2.1) / 0.4)), b = shake(t, 0.3, 3.5, 1.8, 1.1), lid = 0.32, up = 0.06, gx = 0, rise = 0.25 }
		end,
		glad = function(t: number)
			local bow = ease((t - 0.3) / 0.4) * (1 - ease((t - 1.6) / 0.5))
			return { up = 0.3 * hump(t, 0, 0.5) - 0.55 * bow, look = 0.7, a = -1.2 * ease(t / 0.4), b = 1.2 * sin(t * 9), rise = 1.1 * hump(t, 0, 0.7) + 0.3, lid = 0.4 * bow, tilt = 0.25 * bow }
		end,
	},
	-- Два феника: стража. Мотают головой в лад, поднимают лапу, потом переглядываются и кивают друг другу.
	desert = {
		face = pi, limit = 0.8, lock = Vector3.new(0, 31, 5.2), eyes = {},
		draw = function(h: any, c: Pose, t: number)
			for side, k in { [1] = "L", [-1] = "R" } do -- L стоит слева, если смотреть глазами игрока, наоборот
				local f = CFrame.Angles(0, pi + 0.349 * side, 0)
				local own = t + side * 0.06
				turn(h, "Fox" .. k, -0.1 * c.lean + 0.012 * sin(own * 1.7), 0, 0.02 * sin(own * 0.8), nil, f)
				local see, down = h:aim("Head" .. k, f, 0.75)
				local pair = c.a -- переглядываются: правый поворачивается влево, левый вправо
				turn(h, "Head" .. k, c.up + down * c.look * (1 - pair) - 0.02 * sin(own * 1.7), (see * c.look + c.turn) * (1 - pair) + side * 1.15 * pair, c.tilt, nil, f)
				for i, e in { "A", "B" } do
					local way = if i == 1 then side else -side -- у правого лиса глаза зеркальны
					turn(h, "Ear" .. e .. k, 0.5 * c.ear * (if c.ear < 0 then 1 else 0.3) + 0.05 * sin(own * 2.7 + i), 0, way * (0.35 * c.ear + 0.03 * sin(own * 1.9 + i)), nil, f)
					local yaw = CFrame.Angles(0, 0.593 * way, 0)
					turn(h, "Eye" .. e .. k, clamp(down * 0.5 + c.gy, -0.45, 0.45), clamp(c.gx + side * 0.5 * pair, -0.5, 0.5) - 0.2 * way, 0, nil, f * yaw)
					turn(h, "Lid" .. e .. k, -1.32 * c.lid, 0, 0, nil, f * yaw)
					turn(h, "Brow" .. e .. k, 0, 0, way * 0.28 * c.brow, Vector3.new(0, 0.3 * c.brow, 0), f * yaw)
				end
				turn(h, "Paw" .. k, 1.35 * c.b + 0.07 * c.b * sin(own * 9), 0, side * 0.16 * c.b * sin(own * 9 - 0.7), nil, f) -- помахивает, а не держит палкой
				h.rig:set("Tail" .. k .. "1", 0, 0, side * 0.025 * sin(t * 1.1))
				h.rig:set("Tail" .. k .. "2", 0, 0.03 * sin(t * 0.9), side * 0.03 * sin(t * 1.1 - 0.6))
			end
			h.spin = (h.spin or 0) + (h.fast or 0.25) * h.dt
			h.rig:set("Sun", 0, 0, h.spin)
		end,
		no = function(t: number)
			local s = shake(t, 0.35, 2, 2.0, 0.5)
			local pair = ease((t - 1.42) / 0.22) * (1 - ease((t - 2.05) / 0.2))
			return { look = 1, turn = s, tilt = -0.22 * s, brow = -1, ear = -0.7 + 1.2 * pair, lid = 0.2 + 0.3 * pair, b = ease((t - 0.15) / 0.25) * (1 - ease((t - 1.35) / 0.25)), a = pair, up = 0.08 - 0.3 * hump(t, 1.66, 1.98), lean = 0.3 }
		end,
		glad = function(t: number, h: any)
			h.fast = 0.25 + 9 * hump(t, 0, 2.6)
			local bow = ease((t - 0.25) / 0.35) * (1 - ease((t - 1.5) / 0.5))
			return { up = 0.3 * hump(t, 0, 0.45) - 0.75 * bow, lean = 3.2 * bow, brow = 1, ear = 1 - 1.6 * bow, b = 0.75 * ease(t / 0.3) * (1 - ease((t - 1.5) / 0.4)), lid = 0.7 * bow, look = 1 - bow }
		end,
	},
	-- Мармеладный мишка: жадина. Прячет пончик за бок, машет лапой и мотает головой, как малыш.
	candy = {
		face = pi, neck = "Chest", head = "Head", limit = 0.7, lock = Vector3.new(0, 33, 5.4), eyes = { { "EyeL", "LidL", 0.35, "BrowL" }, { "EyeR", "LidR", -0.35, "BrowR" } },
		draw = function(h: any, c: Pose, t: number)
			turn(h, "Hips", -0.1 * c.lean, 0, 0.05 * sin(t * 1.2) + 0.25 * c.gx, Vector3.new(0, max(-0.3, 1.6 * c.rise), 0))
			turn(h, "Belly", 0, 0, 0, Vector3.new(0, -0.18 * h.c.rise.v * 0.12, -0.12 * sin(t * 1.9) - 0.25 * c.rise))
			turn(h, "Jaw", -0.55 * c.jaw)
			-- a: лапа поднята ладонью к игроку, b: машет ею из стороны в сторону.
			turn(h, "ArmL1", 0.2 * c.a, 0, -1.1 * c.a - 0.12 * c.b)
			turn(h, "ArmL2", 0.55 * c.a + 0.42 * c.b, 1.5 * min(1, c.a), 0)
			turn(h, "ArmR1", 0.12 * sin(t * 1.9) * 0.3 + 0.2 * c.ear, -0.55 * max(0, -c.ear), 0.35 * max(0, c.ear))
			turn(h, "ArmR2", 0.25 * max(0, -c.ear), -0.35 * max(0, -c.ear), 0)
			turn(h, "LegL", 0.16 * sin(t * 1.6) + 0.3 * c.rise, 0, 0)
			turn(h, "LegR", 0.16 * sin(t * 1.6 + 2) + 0.3 * c.rise, 0, 0)
		end,
		no = function(t: number)
			-- Поднял ладонь, трижды повёл ею «нет» вместе с телом, потом надулся и обнял пончик.
			local wag = shake(t, 0.26, 3, 2.3, 1)
			local hug = ease((t - 1.5) / 0.22)
			return { look = 0.8, turn = -0.34 * wag, tilt = -0.12 * wag, brow = -1, ear = -0.3 - 0.9 * hug, lid = 0.25 + 0.6 * hug, a = ease(t / 0.2) * (1 - hug), b = wag, gx = -0.7 * wag, jaw = 0.35 * (1 - hug) * hump(t, 0.2, 1.5), rise = 0.75 * hug, up = 0.1 + 0.12 * hug, lean = 0.3 }
		end,
		glad = function(t: number)
			local bow = ease((t - 0.9) / 0.3) * (1 - ease((t - 1.8) / 0.4))
			return { rise = 1.5 * abs(sin(t * 5.2)) * (1 - ease((t - 0.8) / 0.2)), a = 1.5 * (1 - bow), b = sin(t * 11), ear = 1 - bow, brow = 1, jaw = 1 - bow, up = 0.25 - 0.8 * bow, lean = 3 * bow, look = 1 - bow, tilt = 0.12 * sin(t * 10) }
		end,
	},
	-- Каменный титан: глаза разгораются, он рычит, заносит кулак и бьёт им о землю.
	lava = {
		face = pi, neck = "Chest", head = "Head", limit = 0.42, lock = Vector3.new(0, 29, 9), drop = { 4, 15 }, eyes = {},
		draw = function(h: any, c: Pose, t: number)
			turn(h, "Jaw", -0.3 * c.jaw - 0.02 * sin(t * 1.1))
			for side, k in { [-1] = "L", [1] = "R" } do
				turn(h, "Lid" .. k, 0, 0, 0, Vector3.new(0, -3.1 * c.lid, 0))
				turn(h, "Eye" .. k, 0, 0, 0, Vector3.new(clamp(c.gx * -2 - h.see * 1.2, -0.8, 0.8), clamp(c.gy + h.down * 0.8, -0.5, 0.4), 0))
				turn(h, "Brow" .. k, 0, 0, side * 0.16 * c.brow, Vector3.new(0, 0.7 * c.brow, 0))
			end
			-- a: левый кулак поднят, b: правый. Плечо тянет предплечье за собой.
			turn(h, "ArmL1", 0.05 * c.a, 0, -0.05 * c.a, Vector3.new(0, 5.2 * c.a, -0.6 * c.a))
			turn(h, "ArmL2", 0.34 * max(0, c.a), 0, -0.1 * c.a)
			turn(h, "ArmR1", 0.05 * c.b, 0, 0.05 * c.b, Vector3.new(0, 5.2 * c.b, -0.6 * c.b))
			turn(h, "ArmR2", 0.34 * max(0, c.b), 0, 0.1 * c.b)
		end,
		no = function(t: number, h: any)
			local up = ease((t - 0.45) / 0.45)
			local down = if t > 1.0 then 1 else 0
			if t > 1.06 and not h.said.thump then
				h.said.thump = true
				h:say("thump")
			end
			local s = shake(t, 1.25, 1.5, 1.7, 0.34)
			return { look = 1, turn = s, tilt = 0.12 * up * (1 - down) - 0.25 * s, brow = -1, jaw = 0.1 + 1.0 * hump(t, 0.05, 0.75) + 0.3 * hump(t, 1.3, 2.0), a = up * (1 - down) - 0.02 * down, up = 0.12 * up * (1 - down) - 0.06 * down, lean = 0.2 * down, rise = 0.5 * up * (1 - down), lid = 0.18 }
		end,
		glad = function(t: number, h: any)
			local up = ease(t / 0.3)
			local down = if t > 0.62 then 1 else 0
			if t > 0.68 and not h.said.thump then
				h.said.thump = true
				h:say("thump")
			end
			local bow = ease((t - 0.75) / 0.35) * (1 - ease((t - 1.9) / 0.5))
			return { a = up * (1 - down), b = up * (1 - down), jaw = 1.1 * hump(t, 0, 0.8), up = 0.2 * up * (1 - down) - 0.42 * bow, lean = 1.3 * bow, brow = 1, rise = 0.6 * up * (1 - down), lid = 0.5 * bow, look = 1 - bow }
		end,
	},
	-- Жаба-привратник: надувает горло, квакает «не-а», шапка-гриб подпрыгивает.
	shroom = {
		face = pi, neck = "Hips", head = "Head", limit = 0.35, lock = Vector3.new(0, 31, 5.8), eyes = { { "EyeL", "LidL", 0.35 }, { "EyeR", "LidR", -0.35 } },
		draw = function(h: any, c: Pose, t: number)
			turn(h, "Throat", -0.1 * c.a, 0, 0, Vector3.new(0, -0.7 * c.a, -3.4 * c.a - 0.35 * sin(t * 2.6)))
			turn(h, "Jaw", -0.42 * c.jaw)
			turn(h, "Hat", 0.03 * sin(t * 1.4) - 0.02 * h.c.rise.v + 0.05 * max(0, c.b), 0, -0.5 * c.tilt, Vector3.new(0, clamp(0.34 * c.b, -0.3, 0.9), 0)) -- край шляпки не выше макушки: просвет читался поломкой
			turn(h, "ArmL", 0.5 * max(0, c.ear), 0, -0.45 * max(0, c.ear))
			turn(h, "ArmR", 0.5 * max(0, c.ear), 0, 0.45 * max(0, c.ear))
			h.rig:set("StemL", 0, 0, 0.012 * sin(t * 0.7) + 0.02 * c.rise)
			h.rig:set("StemR", 0, 0, 0.012 * sin(t * 0.7 + 1.5) - 0.02 * c.rise)
		end,
		no = function(t: number)
			-- Два кваканья: раздулся, выдохнул, шапка подскочила.
			local one, two = hump(t, 0.05, 0.62), hump(t, 0.95, 1.5)
			local s = shake(t, 1.45, 1.6, 2.2, 0.34)
			return { look = 1, a = 1.15 * one + 1.15 * two, jaw = 1.4 * hump(t, 0.5, 0.9) + 1.4 * hump(t, 1.38, 1.8), b = 2.6 * hump(t, 0.5, 0.76) + 2.6 * hump(t, 1.38, 1.64), rise = 0.7 * one + 0.7 * two, up = 0.14 * (one + two), lid = 0.3, turn = s, tilt = -0.5 * s, lean = 0.4 * hump(t, 0.5, 0.9) }
		end,
		glad = function(t: number)
			local bow = ease((t - 0.35) / 0.35) * (1 - ease((t - 1.6) / 0.5))
			return { rise = 1.6 * hump(t, 0, 0.5), b = 3.4 * ease(t / 0.25) * (1 - ease((t - 1.7) / 0.4)), ear = 1, a = 0.9 * hump(t, 0, 0.5), jaw = 1.2 * (1 - bow), up = 0.2 - 0.5 * bow, lean = 2.6 * bow, lid = 0.8 * bow, look = 1 - bow }
		end,
	},
	-- Лунный заяц: выглядывает из кратера и складывает уши крестом.
	space = {
		face = pi, neck = "Chest", head = "Head", limit = 0.6, lock = Vector3.new(0, 32.5, 5.4), eyes = { { "EyeL", "LidL", 0.52, "BrowL" }, { "EyeR", "LidR", -0.52, "BrowR" } },
		draw = function(h: any, c: Pose, t: number)
			turn(h, "Jaw", -0.5 * c.jaw)
			-- a: уши крестом. b: уши торчком, минус это обвисли.
			for side, k in { [-1] = "L", [1] = "R" } do
				turn(h, "Ear" .. k .. "1", (if side < 0 then 0.1 else -0.12) * c.a + 0.45 * min(0, c.b) + 0.04 * sin(t * 1.7 + side), 0, side * (0.52 * c.a + 0.75 * min(0, c.b) + 0.1 * c.ear))
				turn(h, "Ear" .. k .. "2", 0.05 * sin(t * 1.7 - 0.8 + side) - 0.35 * min(0, c.b), 0, side * (0.42 * c.a + 0.55 * min(0, c.b) + 0.12 * c.ear))
				turn(h, "Arm" .. k, 0.12 * c.rise + 0.35 * hump((t * 0.5 + side) % 7, 0, 0.6) * (1 - abs(c.a)), 0, 0)
			end
			h.rig:set("Moon", 0.3, t * 0.4, 0)
		end,
		no = function(t: number)
			local s = shake(t, 0.75, 2.5, 2.3, 0.42)
			return { look = 1, rise = 1, lean = 1, a = ease((t - 0.3) / 0.22) * (1 - ease((t - 2.1) / 0.3)), b = 0.2, turn = s, tilt = -0.25 * s, brow = -1, lid = 0.2, jaw = 0.35 * hump(t, 0.75, 1.8), up = 0.06 }
		end,
		glad = function(t: number)
			local bow = ease((t - 0.45) / 0.3) * (1 - ease((t - 1.6) / 0.5))
			return { rise = 1.3, lean = 1.5 + 1.2 * bow, b = 0.6 - 1.5 * bow, ear = 1.4 * sin(t * 13) * (1 - ease((t - 0.45) / 0.2)), jaw = 1 - 0.6 * bow, up = 0.3 * hump(t, 0, 0.5) - 0.75 * bow, brow = 1, lid = 0.8 * bow, look = 1 - bow }
		end,
	},
}
local LAMPS = { pine = { "Lamp1", "Lamp2", "Lamp3", "Lamp4" }, space = { "Star1", "Star2", "Star3", "Star4", "Star5" } }

local live: { [number]: Host } = {}

local Host = {}
Host.__index = Host

-- Куда повернуть голову к игроку: влево и вверх, в осях хозяина.
function Host.aim(self: any, name: string, f: CFrame, limit: number): (number, number)
	local eye = self.eye :: Vector3?
	if not eye then
		return 0, 0
	end
	local p = (self.at * f):VectorToObjectSpace(eye - self.rig:node(name).Position)
	return clamp(math.atan2(-p.X, -p.Z), -limit, limit), clamp(math.atan2(p.Y, math.sqrt(p.X * p.X + p.Z * p.Z)), -0.62, 0.4)
end

function Host.say(self: any, word: string)
	if self.hear ~= nil then
		(self.hear :: (string) -> ())(word)
	end
end

function Host.play(self: any, mode: string)
	if self.mode ~= mode then
		self.mode, self.since = mode, 0
		self.said = {}
	end
end

local IDLE: { [string]: Pose } = {
	sleep = { up = -0.38, lid = 1, ear = -0.5, b = -0.9, rise = -0.3, lean = -0.6 },
	watch = { look = 1, lid = 0, ear = 0.4, rise = 0.4, lean = 0.2 },
}

-- Один шаг жизни хозяина. dt настоящее время.
function Host.live(self: any, dt: number)
	local w = WORLD[self.id]
	self.t += dt
	self.since += dt
	self.dt = dt
	local t = self.since
	local want: Pose
	if self.mode == "no" then
		want = w.no(t, self)
	elseif self.mode == "glad" then
		want = w.glad(t, self)
	else
		want = table.clone(IDLE[self.mode] or IDLE.watch)
		if self.id == "candy" or self.id == "crystal" or self.id == "desert" or self.id == "lava" then
			want.b = 0
		end
		if self.mode == "watch" then
			-- Проснулся: веки дрогнули, вскинул голову, дальше следит за игроком.
			want.up = 0.3 * hump(t, 0, 0.55)
			want.brow = hump(t, 0, 0.9)
			want.rise = (want.rise or 0) + 0.6 * hump(t, 0, 0.5)
			if self.peek then
				want.gy, want.up = -0.5, -0.14 -- смотрит, как падает замок
			end
		end
	end
	local breath = sin(self.t * 1.7 + self.seed)
	local c: Pose = {}
	for name, s in self.c do
		s.to = want[name] or 0
		c[name] = run(s, dt)
	end
	-- Моргает сам, чаще когда проснулся.
	if self.t > self.blink then
		self.blink = self.t + 1.4 + math.random() * 3
	end
	local shut = self.blink - self.t < 0.13 and self.mode ~= "sleep"
	c.lid = clamp(max(c.lid, if shut then 1 else 0), 0, 1)
	local see, down = 0, 0
	if w.head then
		see, down = self:aim(w.head, self.F, 1.9)
	end
	self.see, self.down = see, down
	if w.head then
		local yaw = clamp(see, -w.limit, w.limit) * c.look
		local up = c.up + down * 0.75 * c.look + 0.02 * breath
		local share = if w.neck == "Neck" then 0.45 else 0
		if w.neck == "Neck" then
			turn(self, "Neck", up * share - 0.04 * c.lean, (yaw + c.turn) * share, 0, Vector3.new(0, 0.3 * c.rise, -0.8 * c.lean))
		elseif w.neck == "Chest" and self.id == "space" then
			turn(self, "Chest", -0.05 * c.lean + 0.02 * breath, 0, 0, Vector3.new(0, 0.25 * c.rise, -1.4 * c.lean - 0.6 * c.rise))
		elseif w.neck == "Chest" and self.id == "lava" then
			turn(self, "Chest", -0.05 * c.lean + 0.008 * breath, 0, 0, Vector3.new(0, 1.1 * c.rise + 0.15 * breath, 0))
		elseif w.neck then
			turn(self, w.neck, -0.12 * c.lean + 0.025 * breath, 0.25 * (yaw + c.turn), 0, if w.neck == "Hips" then Vector3.new(0, max(-0.4, 1.2 * c.rise), 0) else nil)
		end
		turn(self, w.head, up * (1 - share), (yaw + c.turn) * (1 - share), c.tilt)
		for i, e in w.eyes do
			-- Глаз доворачивает туда, куда голова не дошла.
			local f = self.F * CFrame.Angles(0, e[3], 0)
			local left = see * c.look - yaw - c.turn * 0.7 - (if abs(e[3]) > 1 then e[3] else 0.35 * e[3]) + c.gx * 0.6
			if abs(e[3]) > 1 then -- глаза хамелеона живут порознь: дальний смотрит на замок
				local mine = see - yaw - e[3]
				left = if abs((mine + pi) % (2 * pi) - pi) < 1.1 then (mine + pi) % (2 * pi) - pi else 0.5 * sin(self.t * 1.3 + i)
				left *= c.look
				left += (1 - c.look) * 0.35 * sin(self.t * 0.6 + i * 2)
			end
			turn(self, e[1], clamp(down * 0.3 * c.look + c.gy + 0.1 * (1 - c.look) * sin(self.t * 0.9 + i * 2), -0.5, 0.5), clamp(left, -0.62, 0.62), 0, nil, f)
			turn(self, e[2], -1.4 * c.lid, 0, 0, nil, f)
			if e[4] then
				turn(self, e[4], 0, 0, (if e[3] > 0 then 1 else -1) * 0.3 * c.brow, Vector3.new(0, 0.42 * c.brow, 0), f)
			end
		end
	end
	w.draw(self, c, self.t)
	local names = LAMPS[self.id]
	if names then
		lamps(self, dt, names, self.gust or 0)
	end
	self.gust = (self.gust or 0) * exp(-dt * 6)
end

-- Створки. to: угол, на который распахнуть. Дальние от петли доски запаздывают: полотно гнётся волной.
function Host.swing(self: any, dt: number)
	for _, d in self.doors do
		local before = d.hinge.v
		run(d.hinge, dt)
		-- Дошла до столба: отскакивает.
		if d.hinge.x > 1.72 and d.hinge.v > 0 then
			d.hinge.x, d.hinge.v = 1.72, -0.32 * d.hinge.v
		end
		local jerk = clamp((d.hinge.v - before) / max(dt, 1e-3), -90, 90)
		local k = if d.side < 0 then "L" else "R"
		self.rig:set("Door" .. k .. "1", 0, -d.side * d.hinge.x, 0)
		for i, b in d.bend do
			b.v -= jerk * dt * (0.16 + 0.05 * i)
			self.rig:set("Door" .. k .. (i + 1), 0, -d.side * clamp(run(b, dt), -0.22, 0.22), 0)
		end
	end
end

-- Толкнули створки: сила в долях, side: какую сильнее.
function Host.bump(self: any, power: number, side: number?)
	for _, d in self.doors do
		local k = if side and side ~= 0 and side ~= d.side then 0.45 else 1
		d.hinge.w, d.hinge.z = 26, 0.13
		d.hinge.v += 1.5 * power * k
		for i, b in d.bend do
			b.v += 1.2 * power * k * (if i == 2 then 1 else -0.6)
		end
	end
	self.gust = (self.gust or 0) + 14 * power
end

function Host.burst(self: any)
	self.wide = true
	for _, d in self.doors do
		d.hinge.w, d.hinge.z, d.hinge.to = 9.5, 0.55, 1.6
		d.hinge.v = max(d.hinge.v, 7)
	end
	self.gust = (self.gust or 0) + 40
end

-- Ставит арку мира index. shut: створки закрыты.
function Gate.put(index: number, shut: boolean): Host
	local had = live[index] :: any
	if had and had.wide == not shut then
		return had -- сцена поставила ворота раньше, чем дорога до них достроилась
	end
	Gate.drop(index)
	local z = Zones.list[index]
	local rig = Rig.new("host_" .. z.id)
	local w = WORLD[z.id]
	local self: any = setmetatable({
		id = z.id, world = index, rig = rig, at = Path.frame(z.start, 0, -1), d = z.start, c = {}, t = math.random() * 10, seed = math.random() * 6, dt = 0,
		mode = if shut then "sleep" else "watch", since = 9, blink = 0, F = CFrame.Angles(0, w.face, 0), doors = {}, wide = not shut, lamp = {}, said = {}, see = 0, down = 0,
	}, Host)
	for name, k in CHANNEL do
		self.c[name] = spring(k[1], k[2], (IDLE[self.mode] :: Pose)[name] or 0)
	end
	for side = -1, 1, 2 do
		local open = if shut then 0 else 1.6
		table.insert(self.doors, { side = side, hinge = spring(26, 0.13, open), bend = { spring(17, 0.16), spring(14, 0.14) }, was = open })
	end
	live[index] = self
	self:live(0)
	self:swing(0)
	rig:place(self.at)
	return self
end

function Gate.get(index: number): any
	return live[index]
end

function Gate.drop(index: number)
	local h = live[index]
	if h then
		h.rig:destroy()
		live[index] = nil
	end
end

function Gate.clear()
	for index in live do
		Gate.drop(index)
	end
end

-- Раз в кадр. d: где сани, eye: куда смотреть хозяину. Дальние стоят неподвижно.
function Gate.update(dt: number, d: number, eye: Vector3?)
	for _, h in live :: any do
		local gap = h.d - d
		if gap < 620 and gap > -90 then
			h.eye = eye
			if h.mode == "sleep" and h.wide then
				h:play("watch")
			end
			h:live(dt)
			h:swing(dt)
			h.rig:place(h.at)
		end
	end
end

-- ===== замок =====
export type Lock = { rig: Rig.Rig, host: any, fall: Spring, sway: Spring, roll: Spring, lag: Spring, board: Spring, twist: Spring, t: number, plate: Part, bar: Part, fill: Frame, have: TextLabel, need: TextLabel, more: TextLabel, broke: number?, gap: number }

local GRAVITY = 190
local Lock = {}
Lock.__index = Lock

local function sheet(size: Vector3, parent: Instance): (Part, SurfaceGui)
	local p = Make.anchor(CFrame.new(0, -500, 0), parent)
	p.Size = size
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 40, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, p) :: SurfaceGui
	return p, g
end

-- hang: замок уже висит (ворота, которые сейчас откроются), иначе он упадёт сверху.
function Gate.lock(h: any, hang: boolean): any
	local z = Zones.list[h.world]
	local rig = Rig.new("gate_lock", nil, nil, nil, "lock_" .. h.id)
	local self: any = setmetatable({
		rig = rig, host = h, t = 0, gap = 0, half = {}, loose = not hang,
		fall = { x = if hang then 0 elseif WORLD[h.id].drop then WORLD[h.id].drop[1] * 0.42 else 15, v = if WORLD[h.id].drop then -5 else 0 }, sway = spring(4.6, 0.09), roll = spring(4.1, 0.1), lag = spring(11, 0.12), board = spring(9, 0.1), twist = spring(3, 0.12),
	}, Lock)
	local plate, g = sheet(Vector3.new(10.4, 4.9, 0.1), rig.model)
	local bar, b = sheet(Vector3.new(15.6, 3.2, 0.1), rig.model)
	self.plate, self.bar = plate, bar
	self.need = Ui.text(g, L.num(z.need), UDim2.fromScale(0.03, 0.34), UDim2.fromScale(0.94, 0.66), 124, { over = true, color = Ui.C.yellow })
	self.need.TextScaled = true
	self.more = Ui.text(g, L.t("speed"), UDim2.fromScale(0.03, 0.02), UDim2.fromScale(0.94, 0.37), 64, { over = true })
	self.more.TextScaled = true
	local back = Ui.new("Frame", { Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("120C2E"), BorderSizePixel = 0, ClipsDescendants = true }, b)
	self.fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.C.green, BorderSizePixel = 0 }, back)
	self.have = Ui.text(b, "", UDim2.fromScale(0.02, 0.06), UDim2.fromScale(0.96, 0.88), 96, { over = true })
	self.have.TextScaled = true
	local spot = WORLD[h.id].lock
	self.hang = h.at * CFrame.new(-spot.X, spot.Y, spot.Z) * CFrame.Angles(0, pi, 0)
	self:pose()
	return self
end

-- Полоса «есть / нужно»: u от 0 до 1, доля роста. Ставит надписи только когда число сменилось.
function Lock.show(self: any, have: number, need: number, u: number)
	local now = have * u
	local text = L.num(math.floor(now)) .. " / " .. L.num(need)
	if self.have.Text ~= text then
		self.have.Text = text
	end
	-- Доля растёт как корень: сотая часть нужной скорости тоже видна.
	local share = clamp(now / need, 0, 1)
	self.fill.Size = UDim2.fromScale(max(if u > 0 then 0.03 else 0, share), 1)
	self.fill.BackgroundColor3 = if share > 0.66 then Ui.C.green elseif share > 0.33 then Ui.C.yellow else Ui.C.orange
end

function Lock.left(self: any, text: string)
	if self.more.Text ~= text then
		self.more.Text = text
	end
end

function Lock.push(self: any, x: number, z: number)
	self.sway.v += x
	self.roll.v += z
	self.lag.v += x * 0.8
	self.twist.v += z * 0.8
end

-- Возвращает true в тот кадр, когда цепь натянулась.
function Lock.step(self: any, dt: number): boolean
	self.t += dt
	local hit = false
	local f = self.fall
	if self.loose then
		f.v -= GRAVITY * dt
		f.x += f.v * dt
		if f.x <= 0 then
			self.loose, hit = false, true
			f.x = 0
			self.sway.v += 2.1
			self.roll.v += 0.75
			self.lag.v -= 3.4
			self.board.v += 6
			self.twist.v += 1.4
		end
	else
		-- Цепь пружинит: замок подпрыгивает и оседает.
		f.v += (-900 * f.x - 11 * f.v) * dt
		f.x = clamp(f.x + f.v * dt, -1.2, 1.5)
	end
	local before = self.sway.v
	for _, s in { self.sway, self.roll, self.lag, self.board, self.twist } do
		run(s, dt)
	end
	local pull = (self.sway.v - before)
	self.lag.v -= pull * 0.7
	self.board.v -= pull * 0.9
	if self.broke then
		self.broke += dt
	end
	self:pose()
	return hit
end

-- Раскололся: половинки разлетаются в стороны и вперёд, доска падает.
function Lock.crack(self: any)
	self.broke = 0
	self.plate.Parent, self.bar.Parent = nil, nil
end

function Lock.pose(self: any)
	local rig = self.rig
	local b = self.broke
	rig:set("Chain1", self.sway.x, 0, self.roll.x)
	-- Падает из-под арки, из-за головы хозяина: верх цепи висит на месте, нижняя часть с замком летит вниз и вперёд. Перед лицом у него -Z.
	-- Кто держит морду низко, роняет его из-под подбородка: замок вылетает перед мордой и качелью уходит под неё.
	local x = self.fall.x
	if not b then -- пока замок летит из-за хозяина, надписи светили бы сквозь него
		local home = if self.loose then nil else rig.model
		if self.plate.Parent ~= home then
			self.plate.Parent, self.bar.Parent = home, home
		end
	end
	local from = WORLD[self.host.id].drop
	local ahead = if from then -from[2] * sin(clamp(x / from[1], 0, 1) * pi / 2) else 6.5 * clamp(x / 9, 0, 1)
	rig:shift("Chain2", CFrame.new(0, x, ahead) * CFrame.Angles(self.lag.x * 0.35, self.twist.x * 0.5, self.roll.x * 0.3))
	if not b then
		rig:set("Lock", self.lag.x * 0.4, self.twist.x * 0.5, 0)
		rig:set("Board", self.board.x * 0.6, self.twist.x * 0.25, -self.roll.x * 0.5)
		for i, k in { "HalfL", "HalfR" } do
			local s = if i == 1 then -1 else 1
			rig:shift(k, CFrame.new(s * self.gap * 0.5, 0, 0) * CFrame.Angles(0, 0, s * -0.05 * self.gap))
		end
	else
		rig:set("Lock", 0, 0, 0)
		for i, k in { "HalfL", "HalfR" } do
			local s = if i == 1 then -1 else 1
			rig:shift(k, CFrame.new(s * (2 + 46 * b), 20 * b - 60 * b * b, 70 * b) * CFrame.Angles(5 * b, s * 4 * b, s * -7 * b))
		end
		rig:shift("Board", CFrame.new(5 * b, 16 * b - 75 * b * b, 85 * b) * CFrame.Angles(-6 * b, 2 * b, 3 * b))
		if b > 1.2 and not self.gone then
			self.gone = true
			rig.model.Parent = nil
		end
	end
	rig:place(self.hang)
	if not b then
		-- Надписи лежат на пластине замка и на доске, качаются вместе с ними.
		local face = rig:node("HalfL") * CFrame.new(3.6, 13.4 - 14.65, -3.2)
		local low = rig:node("Board") * CFrame.new(0, 18.6 - 22.9, -1.15)
		table.insert(Rig.moveParts, self.plate)
		table.insert(Rig.moveFrames, face)
		table.insert(Rig.moveParts, self.bar)
		table.insert(Rig.moveFrames, low)
	end
end

function Lock.at(self: any): CFrame
	return self.rig:node("Lock") * CFrame.new(0, -9.6, 0)
end

function Lock.destroy(self: any)
	self.plate:Destroy()
	self.bar:Destroy()
	self.rig:destroy()
end

return Gate
