--!strict
-- Угостить: снежный козёл и сноп. Отвернулся гордо, цапнул исподтишка, а гость не отпускает. Тянут каждый к себе, пока сноп не лопнул.
-- Главный миг: оба откинулись назад, сноп рвётся, солома фонтаном, гость летит в сугроб. Последний пучок козёл снимает у гостя с головы.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local MAIN: any = require(script.Parent.Markhor)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi = math.sin, math.cos, math.pi
local hill, ease = Cuddle.hill, Cuddle.ease
local GRAB, TEAR, SITS, PICK = 1.55, 3.7, 4.0, 5.72 -- цапнул, порвалось, гость сел, снял пучок с макушки
local Z, SIT = -7.35, -9.8
local MOUTH = V3(0, 4.42, -3.45)
local NEAR = -5.0 -- докуда подошёл к сидящему

local feet = Kit.legs()
local function step(t: number, z: number, lift: number?)
	Kit.stand(feet, t - 0.17)
	Kit.step(feet, t, 0, z, 0, lift or 0.5)
end
step(2.02, 0.35) step(2.62, -0.1) step(3.16, 0.45, 0.4)
Kit.stand(feet, TEAR - 0.02)
Kit.step(feet, TEAR + 0.16, 0, 1.5, 0, 0.7)
Kit.stand(feet, 4.7)
Kit.walk(feet, { { 4.7, 0, 1.5, 0 }, { 5.0, 0, -0.5, 0 }, { 5.35, 0, -3.9, 0 }, { 5.55, 0, NEAR, 0 }, { 9, 0, NEAR, 0 } }, 4.7, 5.5, 0.42, 0.7)

local PROUD, AWAY, BITE, PULL, LOW = { 0, 0.15, -0.1 }, { 0, 0.25, 0.05 }, { -0.05, -0.1, 0.0 }, { 0.05, -0.55, 0.55 }, { -0.05, -0.3, 0.0 }
local bones = Kit.chain({ "Chest", "Neck", "Head" }, 0.03, {
	{ 0, PROUD }, { 0.45, PROUD, V3(0, 0.15, 0.1) }, { 0.75, PROUD, V3(0, 0.1, 0.1) }, { 1.0, AWAY, V3(0.05, -0.85, -0.1) }, { 1.38, AWAY, V3(0.08, -0.9, -0.12) }, { GRAB, BITE, V3(0, 0, 0), snap = true }, { 1.75, BITE },
	{ 2.02, PULL, V3(0, 0, 0.12) }, { 2.4, PULL, V3(0, 0, -0.1) }, { 2.62, { -0.1, -0.7, 0.55 } }, { 2.95, { -0.1, -0.7, 0.55 }, V3(0, 0, 0.12) }, { 3.2, PULL }, { 3.55, PULL }, { TEAR - 0.05, { 0, -0.65, 0.4 } }, { TEAR + 0.08, { 0.12, 0.35, 0.1 }, snap = true },
	{ 4.05, { 0.02, 0.2, -0.05 } }, { 4.6, { 0.02, 0.25, -0.12 }, V3(0, 0.1, 0) }, { 5.1, { 0, 0.05, -0.05 } }, { PICK - 0.12, { 0, -0.05, 0 } }, { PICK, LOW, snap = true }, { PICK + 0.1, LOW }, { 6.05, { 0, 0.1, -0.05 }, snap = true }, { 6.4, { 0.02, 0.25, -0.1 }, V3(0, 0.25, 0.05) }, { 9, { 0.02, 0.25, -0.1 }, V3(0, 0.3, 0.08) },
})
bones.Jaw = { { 0, 0 }, { GRAB - 0.1, -0.1 }, { GRAB - 0.03, -0.5 }, { GRAB + 0.02, -0.2, snap = true }, { TEAR, -0.2 }, { 4.2, -0.12 }, { 5.45, -0.05 }, { PICK - 0.03, -0.45 }, { PICK + 0.02, -0.12, snap = true }, { 9, -0.05 } }
Kit.ears(bones, "EarL", "EarR", { { 0, 0, 0, 0 }, { 0.9, 0, 0, 0.1 }, { 1.05, -0.2, 0.2, 0 }, { GRAB, 0.3, 0, 0 }, { 1.8, -0.4, 0.2, 0.2 }, { TEAR - 0.05, -0.45, 0.2, 0.2 }, { TEAR + 0.1, 0.5, 0, 0 }, { 4.2, 0, 0, 0 }, { 5.4, 0.2, 0, 0 }, { 9, 0, 0, 0.15 } })

local WAY: Cuddle.Way = {
	id = "snow_markhor", long = 7.1, of = MAIN.of, spot = V3(0, -10.4, pi), firm = true, quick = { { 1.45, 1.8 }, { TEAR - 0.1, 4.3 }, { PICK - 0.1, 6.1 } },
	warp = { { 0, 0 }, { TEAR - 0.02, TEAR - 0.02 }, { TEAR + 0.12, TEAR + 0.05 }, { TEAR + 0.4, TEAR + 0.2 }, { TEAR + 0.52, TEAR + 0.3 }, { 7.32, 7.1 } },
	leave = { { TEAR, 4.2, nil :: any, 4.4 }, { 4.65, 5.6, nil :: any, 5.7 } },
	room = { V3(0, 2.5, 3.5) },
	body = {
		{ 0, 0, -0.12, 0 }, { 0.9, 0, -0.02, 0.05 }, { 1.38, 0, -0.02, 0.55 }, { GRAB, 0, -0.12, 0.4, snap = true } :: any, { 1.75, 0, -0.3, 0.35 }, { 2.05, 0, -0.65, 0.75 }, { 2.4, 0, -0.6, 0.7 }, { 2.62, 0, -0.45, -0.2 }, { 2.95, 0, -0.45, -0.15 }, { 3.2, 0, -0.8, 1.0 }, { 3.55, 0, -0.85, 1.05 }, { TEAR - 0.05, 0, -0.65, 0.6 },
		{ TEAR + 0.08, 0, -0.45, 1.6, snap = true } :: any, { TEAR + 0.26, 0, -0.55, 2.1 }, { 4.2, 0, -0.1, 1.5 }, { 4.7, 0, -0.08, 1.45 }, { 5.0, 0, -0.15, -0.3 }, { 5.35, 0, -0.15, -3.8 }, { PICK - 0.12, 0, -0.35, NEAR }, { PICK, 0, -0.3, NEAR - 0.6 }, { PICK + 0.1, 0, -0.3, NEAR - 0.6 }, { 6.05, 0, -0.1, NEAR + 0.1 }, { 9, 0, -0.1, NEAR },
	},
	turn = {
		{ 0, 0 }, { 0.9, 0.03 }, { 1.38, 0.03 }, { GRAB, -0.08 }, { 2.05, 0.13, 0, 0.03 }, { 2.4, 0.12, 0, -0.03 }, { 2.62, -0.03 }, { 2.95, -0.03 }, { 3.2, 0.16, 0, -0.03 }, { 3.55, 0.17, 0, 0.03 }, { TEAR - 0.05, 0.05 }, { TEAR + 0.08, 0.32 }, { TEAR + 0.26, 0.12 }, { 4.2, 0.02 }, { 5.35, -0.02 }, { PICK, -0.1 }, { PICK + 0.1, -0.1 }, { 6.05, 0.03 }, { 9, 0.02 },
	},
	bones = bones, feet = feet,
	eyes = { { 0, 0 }, { 0.92, 0 }, { 0.94, 1 }, { 1.36, 1 }, { 1.38, 0 }, { 4.3, 0 }, { 4.32, 1 }, { 4.85, 1 }, { 4.87, 0 }, { 6.35, 0 }, { 6.37, 1 }, { 9, 1 } },
	man = {
		at = { { 0, 0, -0.04, -10.4 }, { 0.85, 0, -0.05, Z }, { GRAB, 0, -0.03, Z }, { 1.75, 0, -0.08, Z - 0.25 }, { 2.05, 0, -0.18, Z + 0.45 }, { 2.4, 0, -0.32, Z + 0.4 }, { 2.62, 0, -0.45, Z - 0.75 }, { 2.95, 0, -0.45, Z - 0.75 }, { 3.2, 0, -0.35, Z + 0.35 }, { 3.55, 0, -0.45, Z + 0.35 }, { TEAR - 0.02, 0, -0.4, Z - 0.1 }, { TEAR + 0.1, 0, -0.5, Z - 1.1 }, { SITS, 0, -1.6, SIT, snap = true } :: any, { 9, 0, -1.6, SIT } },
		turn = { { 0, -0.1, pi, 0 }, { 0.85, 0.02, pi, 0 }, { GRAB, 0, pi, 0 }, { 1.75, 0.15, pi, 0 }, { 2.05, 0.05, pi, 0 }, { 2.4, 0.2, pi, 0.04 }, { 2.62, 0.42, pi, 0 }, { 2.95, 0.45, pi, -0.04 }, { 3.2, 0.3, pi, 0 }, { 3.55, 0.38, pi, 0.04 }, { TEAR, 0.45, pi, 0 }, { TEAR + 0.14, 0.7, pi, 0 }, { SITS, 0.3, pi, 0 }, { SITS + 0.12, 0.42, pi, 0 }, { 4.6, 0.08, pi, 0 }, { 9, 0.05, pi + 0.1, 0 } },
		chest = { { 0, 0 }, { 0.85, -0.05 }, { GRAB, 0 }, { 1.75, 0.1 }, { 2.4, 0.05, 0.12 }, { 2.95, 0.12, -0.12 }, { 3.55, 0.12, 0.12 }, { TEAR + 0.14, 0.2 }, { SITS, -0.4 }, { SITS + 0.15, -0.1 }, { 4.6, -0.05 }, { 5.5, -0.08 }, { 6.2, 0.05, 0.1 }, { 9, 0.05, 0.15 } },
		nod = { { 0, 0 }, { 0.9, 0, 0, 0.1 }, { 1.35, 0.05, 0, 0.18 }, { GRAB + 0.1, 0.2 }, { 2.4, -0.15, 0, 0.12 }, { 2.95, -0.1, 0, -0.12 }, { 3.55, -0.2, 0, 0.1 }, { TEAR + 0.14, 0.2 }, { SITS, -0.4 }, { SITS + 0.18, 0.15 }, { 4.4, -0.35 }, { 5.0, -0.3 }, { 5.4, 0.1 }, { PICK, -0.05 }, { 6.1, 0.35 }, { 6.6, 0.2, 0, 0.12 }, { 9, 0.2, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 4.8, -3, hold = 3.7 }, { 4.35, "w", 0, 2.2, SIT + 2, hold = 0.5 }, { 5.2, "Head", 0, 4.8, -3, hold = 1.2 }, { 6.8, "w", 6, 5, -6, hold = 2 } },
		-- Сноп держит обеими, одна над другой, у перевязи.
		R = {
			{ 0, "r", -0.25, -0.9, -0.9 }, { 0.85, "r", -0.3, -0.35, -1.4 }, { GRAB, "r", -0.3, -0.3, -1.45 }, { 2.05, "r", -0.35, -0.2, -1.65 }, { 2.62, "r", -0.3, -0.35, -1.55 }, { 2.95, "r", -0.3, -0.35, -1.55 }, { 3.2, "r", -0.35, -0.2, -1.65 }, { TEAR, "r", -0.35, -0.2, -1.65 },
			{ TEAR + 0.12, "r", 0.7, 0.9, -0.9 }, { SITS, "r", 0.9, 0.4, -0.6 }, { SITS + 0.14, "r", 0.6, -0.7, -0.4 }, { 4.45, "r", 0.35, -0.45, -1.15, hold = 0.55 }, { 5.35, "r", 0.8, -0.5, -0.7 }, { PICK, "r", 1.1, 0.0, -0.6 }, { 6.15, "h", 0.35, 0.6, -0.1, hold = 0.3 }, { 6.9, "r", 0.6, -1.2, 0.0 }, { 9, "r", 0.6, -1.2, 0.0 },
		},
		L = {
			{ 0, "l", -0.25, -1.1, -0.8 }, { 0.85, "l", -0.3, -0.75, -1.15 }, { GRAB, "l", -0.3, -0.7, -1.2 }, { 2.05, "l", -0.35, -0.6, -1.35 }, { 2.62, "l", -0.3, -0.75, -1.25 }, { 2.95, "l", -0.3, -0.75, -1.25 }, { 3.2, "l", -0.35, -0.6, -1.35 }, { TEAR, "l", -0.35, -0.6, -1.35 },
			{ TEAR + 0.12, "l", 0.75, 0.75, -0.9 }, { SITS, "l", 0.95, 0.3, -0.6 }, { SITS + 0.14, "l", 0.6, -0.8, -0.3 }, { 4.45, "l", 0.35, -0.5, -1.15, hold = 0.55 }, { 5.35, "l", 0.8, -0.55, -0.7 }, { PICK, "l", 1.1, -0.1, -0.6 }, { 6.2, "l", 0.6, -1.1, -0.1 }, { 9, "l", 0.6, -1.1, -0.1 },
		},
		seat = { { SITS - 0.2, 0 }, { SITS, -1 }, { 10, -1 } }, air = { { TEAR + 0.06, SITS, 0.35 } },
	},
	show = { 20, 21 },
	cam = {
		{ 0, 14.2, 4.8, -1.6, 0, 4.7, -5.0, 57 }, { 0.9, 12.8, 4.4, -3.4, 0, 4.5, -4.7, 55 }, { GRAB, 11.8, 4.0, -4.6, 0, 4.5, -4.6, 55 }, { 2.6, 11.2, 3.2, -6.0, 0, 4.2, -4.5, 58 }, { 3.5, 10.4, 2.6, -6.4, 0, 4.2, -4.4, 60 }, { TEAR + 0.1, 11, 2.6, -7.0, 0, 4.2, -5.2, 64 }, { 4.2, 12.6, 3.4, -8.2, 0, 4.0, -5.4, 63 },
		{ 5.0, 12.4, 3.8, -9.0, 0, 3.9, -6.4, 59 }, { PICK, 10.6, 3.8, -10.2, 0, 4.0, -7.8, 56 }, { 7.3, 10.4, 3.9, -10.4, 0, 4.2, -7.8, 55 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Упираются: дрожь от натуги, сноп ходит ходуном.
		local pull = hill(t, 1.9, 2.1, 2.5, 2.62) + hill(t, 2.65, 2.75, 2.9, 3.0) + 1.5 * hill(t, 3.1, 3.3, TEAR - 0.1, TEAR)
		v.add("Head", 0, 0.07 * pull * sin(t * 26), 0.05 * pull * sin(t * 17)) v.add("Neck", 0.025 * pull * sin(t * 31), 0, 0)
		v.man.chest += V3(0.03 * pull * sin(t * 29), 0.05 * pull * sin(t * 13), 0)
		v.man.nod += V3(0, 0.08 * pull * sin(t * 27), 0)
		-- Жуёт вбок, свысока.
		local chew = hill(t, 4.05, 4.2, 5.3, 5.45) + hill(t, 6.05, 6.15, 9, 10)
		v.add("Jaw", -0.09 * chew * (1 + sin(t * 15)), 0.24 * chew * cos(t * 15), 0)
		v.add("Head", 0.02 * chew * sin(t * 15), 0, 0.04 * chew * sin(t * 7.5))
		v.add("Tail", 0.2 * hill(t, 4.0, 4.2, 9, 10), 0.4 * hill(t, 4.0, 4.2, 9, 10) * sin(t * 19), 0)
		-- Ищет, куда делся сноп, потом смеётся.
		v.man.nod += V3(0, 0.45 * hill(t, 4.4, 4.5, 4.9, 5.1) * sin((t - 4.4) * 12), 0)
		v.man.chest += V3(0.07 * hill(t, 6.4, 6.6, 9, 10) * sin(t * 13), 0, 0)
		v.hands.R = V3(0.12, 0.1, 0) * hill(t, 6.15, 6.2, 6.4, 6.45) * sin(t * 24)
	end,
	cues = {
		{ 1.0, function() Sound.play("hic", 0.7, 0.3) end }, { GRAB, function() Sound.play("click", 0.9, 0.5) end }, { 2.02, function(c) Kit.snow(c, 0, 0, 8, 1.0, 9) Kit.snow(c, 0, Z + 0.4, 7, 0.9, 8) end }, { 2.62, function(c) Kit.snow(c, 0, Z - 0.8, 9, 1.0, 9) end }, { 3.18, function(c) Kit.snow(c, 0, 1, 10, 1.1, 10) Kit.snow(c, 0, Z + 0.4, 8, 0.9, 8) end },
		{ 3.3, function() Sound.play("bo_growl", 1.9, 0.25) end },
		{ TEAR, function(c: Cuddle.Scene)
			Fx.burst(c.base * CF(0, 3.6, -4.3), 26, { color = Color3.fromHex("EDC468"), color2 = Color3.fromHex("FFF0D2"), size = 0.9, life = 0.9, speed = 20, gravity = 22, spread = 180 })
			Fx.shake(0.4) Sound.play("snow_hit", 1.5, 0.6) end },
		{ SITS, function(c) Kit.snow(c, 0, SIT, 22, 1.8, 15) Sound.play("snow_hit", 0.8, 0.6) end }, { 4.3, function() Sound.play("bo_hum", 1.4, 0.3) end }, { PICK, function() Sound.play("click", 1.3, 0.4) end },
	},
}

-- Солома: веером от разрыва, часть ложится на снег.
local STRAW: { any } = {}
for i = 1, 16 do
	local a, k = i * 2.4, (i * 0.618) % 1
	table.insert(STRAW, { TEAR + 0.004 * i, V3(0.3 * cos(a), 3.6 + 0.2 * k, -4.4 + 0.3 * sin(a)), V3((5 + 9 * k) * cos(a) * (if cos(a) > 0 then 0.6 else 1), 9 + 10 * ((i * 0.37) % 1), (5 + 9 * k) * sin(a)), 0.14 + 0.1 * k, true, "treat_hay" })
end
function WAY.begin(c: Cuddle.Scene)
	local own = c.own
	own.whole, own.half, own.tuft = Props.new(c, "treat_hay"), Props.new(c, "treat_hay"), Props.new(c, "treat_hay")
	Props.bits(c, STRAW)
end
local LONG, WIDE = 3.92, 0.95
local function between(a: Vector3, b: Vector3, side: Vector3): CFrame
	local y = (b - a).Unit
	return CFrame.fromMatrix((a + b) / 2, (side - y * side:Dot(y)).Unit, y)
end
local HAIR = { 3.72, 4.12 } -- пучок летит и садится на макушку
function WAY.also(c: Cuddle.Scene, t: number)
	local own: any, base: CFrame = c.own, c.base
	local left, right, head = Props.palm(c, "Left"), Props.palm(c, "Right"), c.doll.at.Head
	local mouth = CF(Cuddle.on(c, "Head", MOUTH)) * head.Rotation
	local hold = left and right and (left.Position + right.Position) / 2 - V3(0, 0.1, 0)
	if t < TEAR then
		if t < GRAB then
			if hold and right then
				-- Держит у перевязи, колосьями к морде.
				local to = (mouth.Position - hold).Unit:Lerp(base:VectorToWorldSpace(V3(0, 0.45, 1)).Unit, 0.4).Unit
				local at = between(hold - to * 0.9, hold + to * (LONG * WIDE - 0.9), base.RightVector)
				Props.put(own.whole, at, WIDE)
				own.end_ = hold + to * (LONG * WIDE - 0.9)
			else
				Props.drop(own.whole)
			end
		elseif hold then
			-- Один конец в зубах, другой в руках: тянется, сколько тянут.
			own.slip = own.slip or mouth:PointToObjectSpace(own.end_ or mouth.Position)
			local far = mouth * ((own.slip :: Vector3):Lerp(V3(0, 0, -0.1), ease((t - GRAB) / 0.12)))
			local near = hold - (far - hold).Unit * 0.9
			local long = (far - near).Magnitude / LONG
			local thin = WIDE * math.clamp((WIDE / long) ^ 0.5, 0.75, 1.15)
			Props.put(own.whole, between(near, far, base.RightVector), V3(thin, long, thin))
			local e, q = base:PointToObjectSpace(own.end_), base:PointToObjectSpace(mouth.Position) own.note = string.format("%.2f длина %.2f зазор %.2f %.2f / %.2f %.2f", t, (far - near).Magnitude, e.Y, e.Z, q.Y, q.Z)
		else
			Props.put(own.whole, mouth * CFrame.Angles(0, 0, pi / 2), WIDE * 0.6) -- гость бросил: всё козлу
		end
		return
	end
	-- Половина торчит из зубов поперёк и убывает.
	local left_ = 1 - 0.5 * ease((t - 4.2) / 1.2)
	if t < 5.45 then
		local k = 0.55 * left_ * (1 - ease((t - 5.35) / 0.1))
		Props.put(own.whole, mouth * CF(0.25 * left_, -0.05, -0.1) * CFrame.Angles(0, 0, pi / 2 + 0.25), V3(0.7 * WIDE, k, 0.7 * WIDE) * (0.5 + 0.5 * left_))
	else
		Props.hide(own.whole)
	end
	-- Вторая вылетает из рук.
	if hold and t < TEAR + 0.14 then
		Props.put(own.half, CF(hold) * base.Rotation * CFrame.Angles(0.5, 0, 0), V3(0.8, 0.42, 0.8))
	else
		Props.drop(own.half)
	end
	-- Пучок на макушке.
	local skull = c.man and (c.double :: any).model.Head.CFrame
	if t < HAIR[2] then
		if skull then
			local a, u, time = V3(0, 3.8, -5.0), t - HAIR[1], HAIR[2] - HAIR[1]
			own.spot = own.spot or V3(0, 3.55, SIT - 0.55)
			local b: Vector3 = base:PointToObjectSpace(skull * V3(0, 0.8, 0))
			Props.put(own.tuft, base * CF(a + Props.throw(a, b, time) * u - V3(0, Props.G / 2 * u * u, 0)) * CFrame.Angles(u * 9, 0, 1), 0.5)
		end
	elseif t < PICK then
		if skull then
			own.on = own.on or skull:ToObjectSpace(own.tuft.at)
			own.top = skull * own.on:Lerp(CF(0.1, 0.95, 0) * CFrame.Angles(0.15, 0.4, 0.35), ease((t - HAIR[2]) / 0.1))
			Props.put(own.tuft, own.top, 0.5)
			if t > PICK - 0.05 then
				local p, q = base:PointToObjectSpace(own.top.Position), base:PointToObjectSpace(mouth.Position)
				own.note = string.format("%.2f пучок %.2f %.2f %.2f пасть %.2f %.2f %.2f", t, p.X, p.Y, p.Z, q.X, q.Y, q.Z)
			end
		else
			Props.drop(own.tuft)
		end
	elseif own.top and t < 6.75 then
		own.bit = own.bit or mouth:ToObjectSpace(own.top)
		Props.put(own.tuft, mouth * own.bit:Lerp(CF(0, 0, -0.1) * CFrame.Angles(0, 0, pi / 2), ease((t - PICK) / 0.08)), 0.5 * (1 - ease((t - 6.3) / 0.45)))
	else
		Props.hide(own.tuft)
	end
end
return WAY
