--!strict
-- Угостить: снежный зайчик и орех. Дразнят орехом: прыгнул раз, прыгнул выше, не достал. Тогда заскочил гостю на голову и грызёт там.
-- Главный миг: зайчик с орехом сидит у гостя на макушке, скорлупа летит во все стороны, гость растопырил руки и боится дышать.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Sound = require(script.Parent.Parent.Sound)
local MAIN: any = require(script.Parent.Jerboa)

local V3, CF = Vector3.new, CFrame.new
local sin, pi, min = math.sin, math.pi, math.min
local hill, ease = Cuddle.hill, Cuddle.ease
local TUCK = V3(0.62, 0.6, 0.55)
local HOP1, HOP2, UP, ON = { 1.12, 1.46 }, { 1.9, 2.36 }, 2.86, 3.24 -- два прыжка мимо, толчок и посадка на макушку
local TAKE, DONE, PEEP, OFF, DOWN = 2.885, 4.95, 5.25, 5.85, 6.36 -- выхватил орех, доел, заглянул гостю в лицо, спрыгнул
local Z, LAND, TOP = -5.4, 0.7, 0.6 -- где гость, куда зайчик спрыгнет, макушка над серединой головы
local BIG = 1.05 -- орех гостю на две ладони
local BITES = { 3.62, 3.95, 4.28, 4.6 }

local feet: { [string]: { Cuddle.Key } } = { LegBL = { { 0, "s", 0, 0, 0 } }, LegBR = { { 0, "s", 0, 0, 0 } } }
Cuddle.hop(feet, TUCK, HOP1[1], HOP1[2], V3(0, 0, 0), V3(0, 0, -0.3))
Cuddle.hop(feet, TUCK, HOP2[1], HOP2[2], V3(0, 0, -0.3), V3(0, 0, 0.2))
for name, keys in feet do
	local s, late = if name == "LegBL" then -1 else 1, if name == "LegBL" then 0 else 0.03
	for _, k in {
		{ UP + late, "s", 0, 0.2, 0, stay = true }, { UP + 0.12 + late, "Body", 0.6 * s, 0.5, 1.2, pitch = -1.0 }, { ON - 0.12 + late, "Body", 0.62 * s, 0.95, 0.1, pitch = 0.1 },
		{ ON + late, "h", 0.78 * s, TOP + 1.3, 1.1 }, { OFF + late, "h", 0.78 * s, TOP + 1.3, 1.1, stay = true }, { OFF + 0.14 + late, "Body", 0.75 * s, 0.85, 0.9, pitch = -0.9 }, { DOWN - 0.12 + late, "Body", 0.62 * s, 0.6, 0.3, pitch = 0 },
		{ DOWN + late, "s", 0, LAND, 2 * pi },
	} :: { any } do
		table.insert(keys, k)
	end
end

local WAY: Cuddle.Way = {
	id = "frost_jerboa", long = 7.4, of = MAIN.of, spot = V3(0, -8, pi), firm = true,
	quick = { { 1.05, 1.6 }, { 1.85, 2.5 }, { UP - 0.05, ON + 0.2 }, { OFF - 0.05, 6.6 } },
	warp = { { 0, 0 }, { 3.08, 3.08 }, { 3.4, 3.22 }, { 3.58, 3.34 }, { 7.64, 7.4 } },
	leave = { { 1.05, 2.5, nil :: any, 2.6 }, { UP, OFF, OFF, 6.8 }, { OFF, 6.8, nil :: any, 6.8 } },
	room = { V3(0, 3, 0), V3(0, 2.5, 2.2) },
	-- С толчка и до прыжка вниз место считает live: зайчик держится макушки, куда бы она ни качнулась.
	body = {
		{ 0, 0, 0, 0 }, { 0.3, 0, 0, 0 }, { 0.5, 0, 0.22, -0.15 }, { 0.85, 0, 0.15, -0.1 }, { 1.04, 0, -0.6, 0.1 }, { HOP1[1], 0, 0.1, 0, snap = true } :: any, { 1.29, 0, 1.35, -0.3 }, { HOP1[2], 0, 0, -0.35, snap = true } :: any, { 1.56, 0, -0.5, -0.3 }, { 1.68, 0, -0.35, -0.3 }, { 1.82, 0, -0.75, -0.15 },
		{ HOP2[1], 0, 0.1, -0.3, snap = true } :: any, { 2.13, 0, 2.55, -0.45 }, { HOP2[2], 0, 0, 0.1, snap = true } :: any, { 2.46, 0, -0.65, 0.2 }, { 2.58, 0, -0.45, 0.25 }, { 2.78, 0, -0.95, 0.2 }, { UP, 0, 0, 0.2, snap = true } :: any,
		{ ON, 0, 0, 0, snap = true } :: any, { ON + 0.1, 0, -1.35, 0 }, { ON + 0.3, 0, -0.75, 0 }, { 3.7, 0, -1.15, 0 }, { DONE, 0, -1.1, 0 }, { PEEP - 0.05, 0, -0.8, 0 }, { PEEP + 0.12, 0, -1.0, 0 }, { OFF - 0.2, 0, -1.0, 0 }, { OFF - 0.08, 0, -1.3, 0 }, { OFF, 0, 0, 0, snap = true } :: any,
		{ DOWN, 0, 0, LAND, snap = true } :: any, { DOWN + 0.1, 0, -0.8, LAND }, { DOWN + 0.28, 0, -0.35, LAND }, { DOWN + 0.45, 0, 0.12, LAND - 0.1 }, { 9, 0, 0.08, LAND - 0.1 },
	},
	turn = {
		{ 0, 0 }, { 0.3, 0 }, { 0.5, 0.22 }, { 0.85, 0.2 }, { 1.04, -0.18 }, { 1.2, 0.35 }, { HOP1[2], 0.05 }, { 1.56, -0.18 }, { 1.82, -0.22 }, { 2.0, 0.42 }, { 2.2, 0.25 }, { HOP2[2], -0.05 }, { 2.46, -0.25 }, { 2.78, -0.32 }, { UP + 0.04, 0.45, 0, 0 }, { ON - 0.1, 0.05, 0.8 * pi, 0 }, { ON, -0.05, pi, 0 },
		{ ON + 0.1, -0.2, pi, 0 }, { ON + 0.35, 0.02, pi, 0 }, { DONE, 0, pi, 0 }, { PEEP, -0.35, pi, 0 }, { OFF - 0.2, -0.35, pi, 0 }, { OFF - 0.06, 0.1, pi, 0 }, { OFF + 0.08, 0.25, pi, 0 }, { DOWN - 0.12, 0.1, 1.85 * pi, 0 }, { DOWN, -0.05, 2 * pi, 0 }, { DOWN + 0.1, -0.28, 2 * pi, 0 }, { DOWN + 0.45, 0.12, 2 * pi, 0 }, { 9, 0.1, 2 * pi, 0 },
	},
	bones = {
		Chest = { { 0, 0 }, { 0.5, 0.12 }, { 1.04, -0.15 }, { 1.25, 0.25 }, { 1.56, -0.15 }, { 2.05, 0.3 }, { 2.46, -0.2 }, { 2.78, -0.2 }, { 2.95, 0.25 }, { ON + 0.1, -0.15 }, { 3.6, -0.02 }, { DONE, 0 }, { PEEP, -0.35 }, { OFF - 0.15, -0.35 }, { OFF + 0.05, 0.1 }, { DOWN + 0.1, -0.2 }, { 6.85, 0.1 }, { 9, 0.1 } },
		Head = {
			{ 0, -0.1, 0.3, 0 }, { 0.28, -0.1, 0.3, 0 }, { 0.42, 0.3, 0, 0.1, snap = true } :: any, { 0.65, 0.3, 0, -0.15 }, { 0.85, 0.32, 0, 0.12 }, { 1.04, 0.35, 0, 0 }, { 1.27, 0.4, 0, 0 }, { HOP1[2], 0.35, 0, 0 }, { 1.7, 0.45, 0, 0.12 }, { 2.13, 0.5, 0, 0 }, { 2.4, 0.4, 0, 0 }, { 2.52, 0.35, 0.35, 0 }, { 2.64, 0.35, -0.35, 0 }, { 2.78, 0.6, 0, 0 },
			{ ON - 0.05, 0.1, 0, 0 }, { ON + 0.12, -0.15, 0, 0 }, { 3.52, 0.05, 0, 0 }, { 4.12, 0, 0.12, 0.12 }, { 4.4, 0, -0.12, -0.12 }, { DONE, 0.1, 0, 0 }, { DONE + 0.12, 0.15, 0.25, 0 }, { PEEP, -0.75, 0, 0, snap = true } :: any, { PEEP + 0.25, -0.75, 0, 0.3 }, { OFF - 0.2, -0.7, 0, 0.3 }, { OFF, 0.1, 0, 0 }, { DOWN + 0.1, -0.15, 0, 0 }, { DOWN + 0.45, 0.1, 0, 0 }, { 7.1, 0, 0, 0.22 }, { 9, 0, 0, 0.22 },
		},
		Jaw = { { 0, 0 }, { 1.2, -0.3 }, { 1.4, 0 }, { 2.05, -0.4 }, { 2.35, 0 }, { 2.95, -0.4 }, { 3.2, 0 }, { 9, 0 } },
		EarL1 = { { 0, -0.5, 0, 0.2 }, { 0.3, -0.5, 0, 0.2 }, { 0.42, 0.2, 0, -0.05, snap = true } :: any, { 1.04, 0.1 }, { 1.2, -0.7 }, { 1.36, 0.5 }, { 1.6, 0 }, { 2.0, -0.8 }, { 2.26, 0.6 }, { 2.5, 0 }, { 2.78, -0.7 }, { 3.0, -0.9 }, { ON, 0.7 }, { ON + 0.3, 0.1, 0, 0.1 }, { PEEP - 0.1, 0.1 }, { PEEP + 0.1, 0.9 }, { OFF - 0.1, 0.8 }, { OFF + 0.2, -0.8 }, { DOWN, 0.6 }, { 6.8, 0 }, { 9, 0.1, 0, 0.1 } },
		EarR1 = { { 0, -0.5, 0, -0.2 }, { 0.36, -0.5, 0, -0.2 }, { 0.5, 0.2, 0, 0.05, snap = true } :: any, { 1.06, 0.1 }, { 1.23, -0.7 }, { 1.39, 0.5 }, { 1.63, 0 }, { 2.03, -0.8 }, { 2.3, 0.6 }, { 2.54, 0 }, { 2.8, -0.7 }, { 3.03, -0.9 }, { ON + 0.03, 0.7 }, { ON + 0.36, 0.1, 0, -0.1 }, { PEEP - 0.07, 0.1 }, { PEEP + 0.14, 0.9 }, { OFF - 0.07, 0.8 }, { OFF + 0.23, -0.8 }, { DOWN + 0.03, 0.6 }, { 6.84, 0 }, { 9, 0.1, 0, -0.1 } },
		ArmL1 = { { 0, 0.5 }, { 0.5, 0.9 }, { 1.0, 0.5 }, { 1.2, 1.7 }, { 1.5, 0.6 }, { 1.85, 0.4 }, { 2.05, 2.0 }, { 2.4, 0.6 }, { 2.78, 0.2 }, { 2.98, 1.9 }, { TAKE + 0.05, 1.5 }, { ON + 0.2, 1.05 }, { DONE, 1.05 }, { DONE + 0.2, 0.5 }, { OFF, 0.5 }, { OFF + 0.2, 1.2, 0, -0.8 }, { DOWN + 0.1, 0.3 }, { 7.2, 0.8 }, { 9, 0.8 } },
		ArmR1 = { { 0, 0.55 }, { 0.5, 0.95 }, { 1.0, 0.5 }, { 1.22, 1.8 }, { 1.5, 0.6 }, { 1.85, 0.4 }, { 2.08, 2.1 }, { 2.4, 0.6 }, { 2.78, 0.2 }, { 2.98, 1.9 }, { TAKE + 0.05, 1.5 }, { ON + 0.2, 1.05 }, { DONE, 1.05 }, { DONE + 0.24, 0.5 }, { OFF, 0.5 }, { OFF + 0.2, 1.2, 0, 0.8 }, { DOWN + 0.1, 0.3 }, { 7.2, 0.85 }, { 9, 0.85 } },
		ArmL2 = { { 0, 0.6 }, { 1.2, 0.1 }, { 1.5, 0.6 }, { 2.05, 0 }, { 2.4, 0.6 }, { 2.98, 0.1 }, { ON + 0.2, 0.5 }, { 9, 0.6 } }, ArmR2 = { { 0, 0.7 }, { 1.22, 0.1 }, { 1.5, 0.6 }, { 2.08, 0 }, { 2.4, 0.6 }, { 2.98, 0.1 }, { ON + 0.2, 0.5 }, { 9, 0.6 } },
		Tail = { { 0, 0 }, { 1.04, 0.2 }, { 1.2, -0.4 }, { 1.5, 0.2 }, { 1.85, 0.25 }, { 2.05, -0.5 }, { 2.4, 0.2 }, { 2.78, 0.35 }, { 2.98, -0.5 }, { ON + 0.1, 0.3 }, { 3.7, 0.1 }, { OFF + 0.1, -0.4 }, { DOWN + 0.1, 0.3 }, { 9, 0 } },
	},
	eyes = { { 0, 0 }, { 3.7, 0 }, { 3.72, 1 }, { 3.9, 1 }, { 3.92, 0 }, { 4.62, 0 }, { 4.64, 1 }, { DONE, 1 }, { DONE + 0.02, 0 }, { 9, 0 } },
	feet = feet,
	man = {
		at = { { 0, 0, -0.03, -8 }, { 0.8, 0, -0.06, Z }, { 1.2, 0, -0.03, Z - 0.05 }, { 1.7, 0, -0.08, Z }, { 2.1, 0, 0.02, Z - 0.1 }, { UP, 0, -0.08, Z }, { ON - 0.04, 0, -0.03, Z }, { ON + 0.12, 0, -0.52, Z }, { ON + 0.32, 0, -0.12, Z }, { ON + 0.5, 0, -0.24, Z }, { DONE, 0, -0.2, Z }, { OFF - 0.06, 0, -0.24, Z }, { OFF + 0.08, 0, -0.5, Z - 0.1 }, { OFF + 0.3, 0, -0.04, Z - 0.2 }, { 6.7, 0, -0.04, Z }, { 9, 0, -0.03, Z } },
		turn = { { 0, -0.1, pi, 0 }, { 0.8, 0.12, pi, 0 }, { 1.25, -0.04, pi, 0 }, { 1.7, 0.08, pi, 0 }, { 2.1, -0.08, pi, 0 }, { TAKE, 0.18, pi, 0 }, { ON + 0.1, 0, pi, 0 }, { 3.7, -0.02, pi, 0 }, { OFF, 0, pi, 0 }, { OFF + 0.12, 0.12, pi, 0 }, { 6.5, 0, pi, 0 }, { 9, 0.06, pi + 0.1, 0 } },
		chest = { { 0, 0 }, { 0.8, 0.2, 0.2, 0 }, { 1.25, -0.05 }, { 1.7, 0.1, 0.15, 0 }, { 2.1, -0.12, 0, 0 }, { TAKE, 0.15, 0.3, 0 }, { ON + 0.1, 0.12, 0, 0 }, { 3.6, -0.02, 0, 0 }, { OFF, -0.02 }, { OFF + 0.12, 0.2 }, { 6.5, 0 }, { 9, 0.12, 0.05, 0 } },
		nod = { { 0, 0 }, { 0.8, 0.05 }, { 2.7, 0.1 }, { ON - 0.02, 0.05 }, { ON + 0.1, -0.12 }, { 3.6, 0.05 }, { OFF, 0.05 }, { OFF + 0.2, -0.25 }, { 6.5, -0.1, 0, 0.12 }, { 9, -0.05, 0, 0.16 } },
		gaze = { { 0, "Head", 0, 2.8, -1, hold = 2.75 }, { 3.2, "w", 6, 4.5, 4, hold = 2.6 }, { 6.15, "Head", 0, 2.8, -1, hold = 3 } },
		-- Лицом к зверю правая со стороны −x. Орех каждый раз уходит выше ушей.
		R = {
			{ 0, "r", 0.1, -0.9, -0.9 }, { 0.65, "r", -0.1, 0.2, -1.5 }, { 1.05, "r", -0.1, 0.25, -1.5 }, { 1.26, "r", 0.7, 1.4, 0.3 }, { 1.52, "r", 0.7, 1.35, 0.3 }, { 1.72, "r", -0.05, 0.35, -1.5 }, { 1.95, "r", -0.05, 0.4, -1.5 }, { 2.14, "r", 0.9, 0.3, 1.15 }, { 2.5, "r", 0.85, 0.3, 1.1 }, { 2.72, "r", 0.0, 1.1, -1.4 }, { TAKE, "r", -0.55, 1.05, -1.75 }, { TAKE + 0.1, "r", 0.35, 1.6, -0.3 },
			{ ON + 0.16, "r", 1.4, 0.35, -0.4 }, { 3.7, "r", 1.5, -0.25, -0.45, hold = 2.05 }, { OFF + 0.12, "r", 1.3, 0.3, -0.6 }, { 6.35, "h", 0.35, 0.72, 0.0, hold = 0.45 }, { 7.1, "r", 0.45, -1.35, -0.5 }, { 9, "r", 0.45, -1.35, -0.5 },
		},
		L = {
			{ 0, "l", 0.3, -1.6, -0.2 }, { 0.8, "l", 0.5, -1.35, -0.5, hold = 1.0 }, { 2.1, "l", 0.8, -1.0, -0.4 }, { UP, "l", 0.6, -1.3, -0.3 }, { ON + 0.14, "l", 1.45, 0.45, -0.4 }, { 3.7, "l", 1.5, -0.2, -0.5, hold = 2.05 }, { OFF + 0.12, "l", 1.35, 0.3, -0.5 }, { 6.5, "l", 0.35, -1.6, -0.3 }, { 7.1, "l", 0.4, -1.2, -0.75 }, { 9, "l", 0.4, -1.2, -0.75 },
		},
	},
	show = { 20, 21 },
	cam = {
		{ 0, 15.6, 5.2, -0.4, 0, 3.8, -2.9, 55 }, { 0.8, 14.8, 5.0, 0.6, 0, 4.0, -2.6, 55 }, { 1.7, 14.6, 4.6, 1.6, 0, 4.9, -2.5, 57 }, { 2.7, 14.4, 4.4, 3.0, 0, 5.4, -2.8, 59 }, { ON, 13.4, 5.2, 5.6, 0, 7.0, -4.8, 61 }, { 3.8, 10.2, 5.8, 5.4, 0, 6.6, -5.0, 57 }, { DONE, 9.0, 5.8, 5.2, 0, 7.1, -5.1, 60 },
		{ OFF - 0.1, 10.2, 5.8, 5.4, 0, 7.0, -4.6, 61 }, { DOWN, 14.2, 5.0, 3.6, 0, 4.8, -2.6, 60 }, { 6.9, 14.8, 4.8, 1.6, 0, 4.0, -2.4, 56 }, { 7.9, 14.4, 4.8, 1.2, 0, 3.9, -2.4, 55 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local own: any = c.own
		if t > UP and t < DOWN then
			-- Место на макушке: середина стоп и поворот головы. Голова прошлого кадра, гость ушёл: последнее известное.
			if c.man then
				local head = c.base:ToObjectSpace(c.man.head)
				local look = head.LookVector
				own.top, own.yaw = head.Position + head.UpVector * TOP, (math.atan2(-look.X, -look.Z) + 2 * pi) % (2 * pi) - pi
			end
			local up, down = min(1, (t - UP) / (ON - UP)), math.clamp((t - OFF) / (DOWN - OFF), 0, 1)
			if own.top then
				local k, back = up * (1 - down), V3(0, 0, c.home.Body.Z)
				v.turn += V3(0, own.yaw * k, 0)
				local feet = if down > 0 then V3(0, 0, LAND):Lerp(own.top, 1 - down) + V3(0, 4 * 2.8 * down * (1 - down), 0) else V3(0, 0, 0.2):Lerp(own.top, up) + V3(0, 4 * 1.25 * up * (1 - up), 0)
				local low = if t > ON and t < OFF then v.body.Y else 0
				v.body = feet + V3(0, low, 0) + CFrame.Angles(0, v.turn.Y, 0) * back - back
			end
		end
		-- Нос и усы: чует орех. На макушке грызёт часто и мелко.
		v.add("Head", 0.05 * hill(t, 0.4, 0.5, 0.9, 1.0) * sin(t * 30), 0, 0)
		local gnaw = hill(t, 3.5, 3.58, DONE - 0.05, DONE)
		v.add("Jaw", -0.16 * gnaw * (1 + sin(t * 38)), 0, 0)
		v.add("Head", 0.05 * gnaw * sin(t * 38 - 0.6), 0, 0)
		v.add("Chest", 0.025 * gnaw * sin(t * 38 - 1.2), 0, 0)
		for _, b in BITES do v.add("Head", 0.16 * hill(t, b - 0.07, b, b, b + 0.12), 0, 0) end
		local ears = 0.09 * gnaw * sin(t * 19)
		v.add("EarL1", 0, 0, ears) v.add("EarR1", 0, 0, -ears)
		-- Гость держит равновесие.
		local sway = hill(t, ON + 0.1, 3.7, OFF - 0.2, OFF)
		v.man.at += V3(0.12 * sway * sin(t * 4.6), 0, 0.05 * sway * sin(t * 3.7 + 1))
		v.man.turn += V3(0, 0, 0.045 * sway * sin(t * 4.6 + 0.5))
		v.man.chest += V3(0, 0, -0.07 * sway * sin(t * 4.6 + 0.2))
		v.hands.R = V3(0, 0.42 * sway * sin(t * 4.6), 0) + V3(0, 0.1, 0) * hill(t, 6.4, 6.45, 6.75, 6.85) * sin(t * 26)
		v.hands.L = V3(0, -0.42 * sway * sin(t * 4.6), 0)
		-- Смеётся.
		v.man.chest += V3(0.07 * hill(t, 6.8, 7, 9, 10) * sin(t * 13), 0, 0)
	end,
	cues = {
		{ 0.42, function() Sound.play("click", 1.8, 0.25) end }, { HOP1[1], function(c) Kit.snow(c, 0, 0, 7, 0.9, 8) end }, { HOP1[2], function(c) Kit.snow(c, 0, -0.3, 6, 0.9, 8) Sound.play("land", 1.7, 0.25) end }, { HOP2[1], function(c) Kit.snow(c, 0, -0.3, 9, 1.0, 10) end }, { HOP2[2], function(c) Kit.snow(c, 0, 0.2, 9, 1.0, 9) Sound.play("land", 1.6, 0.3) end },
		{ UP, function(c) Kit.snow(c, 0, 0.2, 14, 1.2, 12) Sound.play("bo_breath", 1.9, 0.3) end }, { TAKE, function() Sound.play("click", 1.2, 0.5) end }, { ON + 0.02, function(c) Kit.snow(c, 0, Z, 12, 1.1, 10) Sound.play("land", 1.2, 0.5) end },
		{ DONE, function() Sound.play("bo_hum", 1.9, 0.3) end }, { OFF, function() Sound.play("bo_breath", 1.8, 0.3) end }, { DOWN, function(c) Kit.snow(c, 0, LAND, 14, 1.2, 11) Sound.play("land", 1.5, 0.4) end },
	},
}
for i, b in BITES do
	table.insert(WAY.cues, 7 + i, { b, function(c: Cuddle.Scene)
		Sound.play("click", 1.5 + 0.1 * i, 0.35)
	end })
end

-- Скорлупа: от каждого укуса веером, вниз мимо лица гостя.
local SHELL: { any } = {}
for i, b in BITES do
	for n = 1, 5 do
		local a = (n - 3) * 0.55 + 0.2 * sin(i * 5 + n * 3)
		table.insert(SHELL, { b + 0.02 * n, V3(0.3 * (n - 3), 7.4, -2.9), V3(7 * math.sin(a), 5 + 3 * sin(i * 3 + n * 7), 6.5 * math.cos(a)), 0.2 + 0.03 * (n % 3), nil, "treat_nut" })
	end
end
function WAY.begin(c: Cuddle.Scene)
	c.own.nut = Props.new(c, "treat_nut")
	Props.bits(c, SHELL)
end
function WAY.also(c: Cuddle.Scene, t: number)
	local own: any = c.own
	local hand = Props.palm(c, "Right")
	local paws = CF(Cuddle.on(c, "Head", V3(0, 1.78, -1.75))) * c.doll.at.Head.Rotation -- у самых зубов, под носом
	if t < TAKE then
		if hand then
			own.last = hand * CF(0, -0.85, -0.1)
			Props.put(own.nut, own.last, BIG)
		else
			Props.drop(own.nut)
		end
	elseif t < DONE and own.last then
		own.held = own.held or paws:ToObjectSpace(own.last)
		local size = BIG
		for i, b in BITES do
			size -= (if i == #BITES then 0.34 else 0.2) * ease((t - b) / 0.06)
		end
		Props.put(own.nut, paws * own.held:Lerp(CF(0, 0, 0), ease((t - TAKE) / 0.12)), size * (1 - ease((t - DONE + 0.1) / 0.1)))
		if t < TAKE + 0.16 then
			local q, m = c.base:PointToObjectSpace(own.last.Position), c.base:PointToObjectSpace(Cuddle.on(c, "Head", V3(0, 1.78, -1.75)))
			own.note = string.format("%.2f S %.2f home %.2f %.2f таз %.2f %.2f пасть %.2f %.2f %.2f орех %.2f %.2f %.2f", t, c.S, c.home.LegBL3.Y, c.home.LegBL3.Z, c.home.Body.Y, c.home.Body.Z, m.X, m.Y, m.Z, q.X, q.Y, q.Z)
		end
	else
		Props.hide(own.nut)
	end
end
return WAY
