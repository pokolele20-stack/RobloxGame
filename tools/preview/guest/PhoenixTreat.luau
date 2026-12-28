-- Угостить: феникс и початок. Осмотрел одним глазом, другим, взял клювом, подбросил и раскрыл крылья: жар, початок вспыхнул попкорном.
-- Главный миг: крылья во всю ширь, над двором белый взрыв, гость под ним с руками вверх. Потом дождь из попкорна, одно зёрнышко феникс снимает у гостя с макушки.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local K = require(script.Parent.Phoenix).kit
local OF = require(script.Parent.Phoenix).of

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs, max, min = math.sin, math.cos, math.pi, math.abs, math.max, math.min
local hill, ease = Cuddle.hill, Cuddle.ease
local TAKE, TOSS, POP = 1.98, 2.42, 2.94 -- взял, подбросил, вспыхнуло
local CATCH, SNAP1, SNAP2, PICK = 4.02, 3.72, 4.62, 5.72 -- гость поймал рукой, феникс щёлкнул раз, другой, снял с макушки
local BEAK = V3(0, 8.95, -4.05)
local TOP = V3(0, 11.2, -4.6) -- где вспыхнет
local Z = -9.3
local HANDS = V3(-0.85, 7.05, Z - 0.5) -- куда гость тянется за зерном
local PEEK, OFFER, PLUCK = { -0.12, -0.25, -0.2, 0.35 }, { -0.2, -0.3, -0.22, 0.2 }, { -0.25, -0.4, -0.28, 0.2 }

local HIGH, WIDE = { V3(0, 0.1, -0.3), V3(0, 0.05, -0.25), V3(0, 0, -0.2) }, { V3(0, -0.12, 0.3), V3(0, 0, 0.04), V3(0, 0, -0.12) } -- замах над спиной и удар во всю ширь
local bones = Kit.chain(K.NAMES, 0.03, {
	{ 0, K.PROUD, V3(0.12, 0.45, 0) }, { 0.45, K.PROUD, V3(0.12, 0.45, 0.05) }, { 0.75, K.PROUD, V3(0, -0.1, 0.1) }, { 1.0, PEEK, V3(0.05, 0.85, 0.25), snap = true }, { 1.36, PEEK, V3(0.08, 0.9, 0.35) }, { 1.47, PEEK, V3(0.05, -0.85, -0.25), snap = true }, { 1.76, PEEK, V3(0.08, -0.9, -0.35) },
	{ 1.86, { -0.15, -0.3, -0.25, 0.5 } }, { TAKE, OFFER, snap = true }, { TAKE + 0.1, OFFER }, { TOSS - 0.1, { -0.22, -0.2, -0.15, -0.1 } }, { TOSS + 0.03, { 0.18, 0.3, 0.2, 0.35 }, snap = true }, { 2.66, { 0.1, 0.2, 0.15, 0.35 } }, { POP - 0.08, { 0.02, 0.05, 0.1, 0.4 } }, { POP + 0.05, { 0.22, 0.35, 0.2, 0.05 }, snap = true }, { 3.35, { 0.2, 0.3, 0.2, 0.1 } },
	{ SNAP1 - 0.12, { 0.05, 0.15, 0.1, 0.3 }, V3(0, 0.6, 0) }, { SNAP1, { 0.12, 0.25, 0.2, 0.3 }, V3(0, 0.75, 0.1), snap = true }, { SNAP1 + 0.2, { 0.1, 0.2, 0.1, 0 }, V3(0, 0.3, 0) }, { SNAP2 - 0.14, { 0.02, 0.05, 0.05, 0.3 }, V3(0, -0.6, 0) }, { SNAP2, { 0.05, 0.1, 0.1, 0.3 }, V3(0, -0.8, -0.1), snap = true }, { SNAP2 + 0.2, { 0.05, 0.1, 0.05, 0 } },
	{ 5.05, PEEK, V3(-0.1, 0.35, 0.3) }, { 5.4, PEEK, V3(-0.1, 0.3, 0.35) }, { 5.55, { -0.2, -0.38, -0.28, 0.3 } }, { PICK, PLUCK, snap = true }, { PICK + 0.12, PLUCK }, { 6.0, { 0.05, 0.15, 0.1, 0.35 }, snap = true }, { 6.2, { 0.05, 0.1, 0.1, 0.25 } }, { 6.6, K.PROUD, V3(0, 0.1, 0.15) }, { 7.1, K.PROUD, V3(0.08, 0.15, 0.2) }, { 9, K.PROUD, V3(0.08, 0.15, 0.2) },
})
bones.Jaw = { { 0, 0 }, { TAKE - 0.16, 0 }, { TAKE - 0.05, -0.5 }, { TAKE + 0.02, -0.22, snap = true }, { TOSS - 0.02, -0.2 }, { TOSS + 0.06, -0.5 }, { 2.7, -0.1 }, { POP, -0.6 }, { 3.35, -0.5 }, { SNAP1 - 0.05, -0.6 }, { SNAP1 + 0.02, 0, snap = true }, { SNAP2 - 0.15, 0 }, { SNAP2 - 0.05, -0.6 }, { SNAP2 + 0.02, 0, snap = true }, { PICK - 0.15, 0 }, { PICK - 0.04, -0.3 }, { PICK + 0.02, -0.06, snap = true }, { 6.02, -0.35 }, { 6.12, 0 }, { 9, 0 } }
for _, s in { "L", "R" } do
	K.wing(bones, s, {
		{ 0, K.REST }, { 1.9, K.REST }, { TOSS, K.REST }, { 2.74, HIGH }, { POP - 0.09, HIGH }, { POP + 0.05, WIDE, snap = true }, { 3.5, WIDE }, { 3.95, K.GLORY }, { 4.4, K.REST }, { 5.1, K.REST }, { 5.6, K.FOLD }, { 5.95, K.FOLD }, { 6.35, K.GLORY }, { 6.8, K.REST }, { 9, K.REST },
	})
end
local feet = K.stay()
for name, keys in feet do
	local s, late = if name == "LegBL" then -1 else 1, if name == "LegBL" then 0 else 0.16
	-- Переступил ближе, на вспышке подпрыгнул, к гостю шагнул ещё раз.
	for _, k in { { 0.72 + late, "s", 0, 0, 0 }, { 0.92 + late, "s", 0, -0.7, 0, lift = 0.6 }, { POP - 0.02 + 0.1 * late, "s", 0, -0.7, 0 }, { POP + 0.12 + 0.1 * late, "Body", 0.85 * s, 0.9, 0.5, pitch = -0.5 }, { POP + 0.36 + 0.1 * late, "s", 0, -0.7, 0 }, { 5.02 + late, "s", 0, -0.7, 0 }, { 5.24 + late, "s", 0, -2.7, 0, lift = 0.6 }, { 6.2 + late, "s", 0, -2.7, 0 }, { 6.42 + late, "s", 0, -0.7, 0, lift = 0.5 } } do table.insert(keys, k) end
end

local WAY = {
	id = "phoenix", long = 7.1, of = OF, spot = V3(0.3, -15.5, pi), quick = { { TOSS, POP + 0.5 }, { PICK - 0.2, PICK + 0.4 } },
	warp = { { 0, 0 }, { POP - 0.03, POP - 0.03 }, { POP + 0.06, POP + 0.055 }, { POP + 0.4, POP + 0.16 }, { POP + 0.58, POP + 0.28 }, { 7.42, 7.1 } },
	body = { { 0, 0, 0, 0 }, { 0.7, 0, 0, 0 }, { 1.0, 0, -0.1, -0.7 }, { 1.76, 0, -0.1, -0.7 }, { TAKE, -0.75, 0, -0.5, snap = true }, { TAKE + 0.12, -0.75, 0, -0.5 }, { TOSS - 0.1, 0, -0.55, -0.7 }, { TOSS + 0.05, 0, 0.05, -0.5 }, { 2.72, 0, -0.75, -0.3 }, { POP - 0.06, 0, -0.95, -0.3 }, { POP + 0.12, 0, 0.95, -0.7 }, { POP + 0.24, 0, 0.75, -0.7 }, { POP + 0.42, 0, -0.45, -0.7 }, { 3.7, 0, 0, -0.7 }, { SNAP1, 0.15, 0.05, -0.8 }, { 4.2, 0, -0.05, -0.7 }, { SNAP2, -0.15, 0, -0.9 }, { 5.0, 0, 0, -0.7 }, { 5.4, 0.1, 0, -2.5 }, { PICK, 0.22, 0.25, -3.45 }, { PICK + 0.12, 0.22, 0.25, -3.45 }, { 6.1, 0, 0, -2.4 }, { 6.6, 0, 0, -0.7 }, { 9, 0, 0, -0.7 } },
	turn = { { 0, 0, 0.1, 0 }, { 0.7, 0, 0.05, 0 }, { 1.0, -0.1, 0, 0 }, { 1.76, -0.1, 0, 0 }, { TAKE, -0.22, 0, 0 }, { TAKE + 0.12, -0.22, 0, 0 }, { TOSS - 0.1, -0.12, 0, 0 }, { TOSS + 0.05, 0.16, 0, 0 }, { 2.72, -0.05, 0, 0 }, { POP - 0.06, -0.12, 0, 0 }, { POP + 0.1, 0.24, 0, 0 }, { 3.4, 0.14, 0, 0 }, { 3.9, 0.05, 0.05, 0 }, { SNAP2, 0, -0.08, 0 }, { 5.2, -0.1, 0, 0 }, { PICK, -0.16, 0, 0 }, { 6.1, 0.05, 0, 0 }, { 6.6, 0, 0.1, 0 }, { 9, 0, 0.1, 0 } },
	bones = bones, feet = feet,
	eyes = { { 0, 0 }, { 6.5, 0 }, { 6.7, 1 }, { 7.05, 1 }, { 7.15, 0 }, { 9, 0 } },
	man = {
		at = { { 0, 0.3, -0.04, -15.5 }, { 0.95, 0, -0.05, Z }, { 1.6, 0, -0.03, Z }, { TAKE, 0, -0.03, Z + 0.1 }, { 2.3, 0, -0.04, Z - 0.3 }, { 2.7, 0, -0.08, Z - 0.5 }, { POP, 0, -0.05, Z - 0.5 }, { POP + 0.2, 0, -0.35, Z - 1.3 }, { 3.5, 0, -0.12, Z - 1.2 }, { CATCH - 0.3, 0, -0.2, Z - 0.9 }, { CATCH, -0.1, 0.08, Z - 0.6 }, { 4.35, 0, -0.06, Z - 0.7 }, { 5.3, 0, -0.04, Z - 0.6 }, { 5.55, 0, -0.38, Z - 0.6 }, { PICK + 0.1, 0, -0.46, Z - 0.6 }, { 6.1, 0, -0.03, Z - 0.6 }, { 9, 0, -0.03, Z - 0.6 } },
		turn = { { 0, -0.12, pi, 0 }, { 0.95, 0, pi, 0 }, { 1.6, 0, pi + 0.1, 0 }, { 2.7, 0.08, pi, 0 }, { POP, 0.1, pi, 0 }, { POP + 0.16, 0.3, pi, 0 }, { 3.5, 0.12, pi + 0.2, 0 }, { CATCH, 0.12, pi + 0.45, 0 }, { 4.5, 0, pi + 0.75, 0 }, { 5.2, 0, pi + 0.6, 0 }, { PICK, -0.1, pi + 0.4, 0 }, { 6.1, 0.02, pi + 0.55, 0 }, { 9, 0.02, pi + 0.65, 0 } },
		chest = { { 0, -0.05 }, { 0.95, 0.05, -0.15 }, { TAKE, -0.05, -0.2 }, { 2.4, 0.08, 0 }, { POP, 0.12 }, { POP + 0.16, 0.3 }, { 3.5, 0.15 }, { CATCH, 0.22, 0, 0.1 }, { 4.5, -0.05 }, { 5.3, 0 }, { PICK, -0.25 }, { 6.1, 0.08 }, { 9, 0.05 } },
		nod = { { 0, 0.1 }, { 1.0, 0.25 }, { TAKE, 0.05 }, { 2.4, 0.45 }, { POP, 0.6 }, { POP + 0.16, 0.7 }, { 3.6, 0.5 }, { CATCH, 0.6 }, { 4.4, 0 }, { 4.75, -0.06 }, { 5.3, 0.3 }, { PICK - 0.06, -0.25 }, { PICK + 0.12, -0.25 }, { 6.1, 0.35, 0, 0.1 }, { 9, 0.2, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 9.5, -3, hold = 2.2 }, { 2.6, "w", 0, 12, -4.6, hold = 1.0 }, { 3.85, "w", HANDS.X, HANDS.Y + 1.5, HANDS.Z + 1.5, hold = 0.2 }, { 4.5, "w", 7, 5, -10, hold = 0.4 }, { 5.1, "w", 4.5, 6.5, -3, hold = 0.95 }, { 6.45, "w", 7, 7, -7, hold = 2 } },
		-- Правая даёт початок. Лицом к зверю она со стороны −x.
		R = {
			{ 0, "r", 0.0, -0.75, -1.1, hold = 0.6 }, { 1.0, "r", -0.1, 0.35, -1.6, hold = 0.75 }, { TAKE, "r", -0.15, 0.5, -1.65 }, { TAKE + 0.06, "r", -0.15, 0.45, -1.65 }, { 2.3, "r", 0.35, -0.3, -1.1 }, { 2.7, "r", 0.7, -0.1, -0.9 }, { POP, "r", 0.7, 0.2, -0.9 }, { POP + 0.14, "r", 1.05, 1.45, -0.5 }, { 3.35, "r", 1.0, 1.35, -0.6 }, { 3.7, "r", 0.6, 0.9, -1.1 },
			{ CATCH, "w", HANDS.X, HANDS.Y, HANDS.Z }, { CATCH + 0.1, "w", HANDS.X, HANDS.Y - 0.35, HANDS.Z - 0.05 }, { 4.5, "h", 0.15, -0.2, -0.95, hold = 0.18 }, { 5.0, "r", 0.5, -1.1, -0.9 }, { 5.5, "r", 0.7, -0.6, -0.8 }, { PICK, "r", 0.6, -0.4, -0.9 }, { 6.15, "h", 0.35, 0.6, -0.3, hold = 0.35 }, { 6.8, "r", 0.3, -1.6, -0.5 }, { 9, "r", 0.3, -1.6, -0.5 },
		},
		L = {
			{ 0, "l", 0.1, -0.95, -1.0, hold = 0.6 }, { 1.0, "l", 0.35, -1.2, -0.6, hold = 0.9 }, { 2.3, "l", 0.45, -0.6, -1.0 }, { POP, "l", 0.7, 0.1, -0.9 }, { POP + 0.14, "l", 1.05, 1.5, -0.45 }, { 3.35, "l", 1.05, 1.35, -0.6 }, { 3.8, "l", 0.9, 0.5, -1.0 }, { CATCH, "l", 0.9, 0.1, -0.6 }, { 4.5, "l", 0.4, -1.5, -0.3 }, { 5.3, "l", 0.5, -1.2, -0.5 }, { PICK, "l", 0.6, -0.5, -0.9 }, { 6.1, "l", 0.3, -1.75, -0.1 }, { 9, "l", 0.25, -1.85, -0.1 },
		},
	},
	show = { 20, 21 },
	cam = {
		{ 0, 12.5, 5.6, -15, 0, 5.9, -5.8, 54 }, { 1.0, 11.4, 5.6, -13.5, 0, 6.2, -5.6, 53 }, { 1.9, 10.4, 5.2, -14, 0, 6.6, -5.8, 54 }, { 2.5, 10.4, 3.2, -15.2, 0.4, 7.6, -5, 57 }, { POP, 10.2, 1.9, -15.6, 0.6, 8.6, -4.4, 60 }, { 3.35, 10.4, 1.9, -15.6, 0.6, 8.6, -4.6, 60 }, { 3.75, 11.6, 3.0, -14, 0, 7.6, -5.6, 59 },
		{ 4.3, 12.6, 4.6, -11.8, 0, 6.3, -6.6, 56 }, { 5.2, 12.6, 5.4, -9.6, -0.1, 6.1, -7.0, 54 }, { 6, 12.2, 5.6, -9.8, -0.1, 6.1, -7.0, 54 }, { 7.5, 12.4, 5.4, -10.8, 0, 6.0, -6.6, 54 },
	},
	live = function(c, v, t)
		K.fan(v, 0.6 + 1.6 * hill(t, POP - 0.02, POP + 0.12, 3.6, 4.1) - 0.8 * hill(t, 2.5, 2.7, POP - 0.05, POP + 0.02) + 0.8 * hill(t, 6.1, 6.35, 7.2, 9), t)
		v.body += V3(0, 0.05 * sin(t * 2.2), 0)
		-- Птичье: голова замирает и дёргается, дыхание видно по крыльям.
		for i = 1, 3 do
			local w = 0.05 * sin(t * 2.4 - 0.5 * i) + 0.09 * hill(t, POP + 0.1, POP + 0.2, 3.5, 3.8) * sin(t * 30 - 0.7 * i)
			v.add(`WingL{i}`, 0, 0, w) v.add(`WingR{i}`, 0, 0, -w)
		end
		-- Жар копится в груди.
		local heat = hill(t, 2.6, POP - 0.05, POP, POP + 0.1)
		v.add("Chest", 0.03 * heat * sin(t * 44), 0, 0)
		-- Глотает после каждого щелчка.
		for _, s in { SNAP1 + 0.1, SNAP2 + 0.1, 6.12 } do v.add("Head", 0.22 * hill(t, s, s + 0.06, s + 0.08, s + 0.2), 0, 0) v.add("Neck2", -0.16 * hill(t, s + 0.05, s + 0.1, s + 0.12, s + 0.26), 0, 0) end
		-- Встряхнулся, довольный.
		local shake = hill(t, 6.25, 6.4, 6.7, 6.95)
		v.add("Head", 0, 0, 0.22 * shake * sin(t * 30)) v.add("Neck", 0, 0, 0.1 * shake * sin(t * 30 - 0.8))
		-- Гость жуёт и жмурится.
		v.man.nod += V3(0.07 * hill(t, 4.6, 4.7, 5.1, 5.25) * sin(t * 22), 0, 0)
		v.man.chest += V3(0.08 * hill(t, 6.5, 6.7, 9, 10) * sin(t * 13), 0, 0)
		v.man.at += V3(0, 0.05 * hill(t, 6.5, 6.7, 9, 10) * abs(sin(t * 6.5)), 0)
	end,
	cues = {
		{ 1.0, function() Sound.play("click", 1.4, 0.3) end }, { 1.47, function() Sound.play("click", 1.6, 0.3) end }, { TAKE, function() Sound.play("click", 0.9, 0.5) end },
		{ 2.62, function(c) K.embers(c, "Chest", V3(0, 6, -2), 10) Sound.play("steam", 1.2, 0.4) end }, { 2.78, function(c) K.embers(c, "Chest", V3(0, 6, -2), 14) end },
		{ POP, function(c)
			K.fire(c, 0, TOP.Y - 1, TOP.Z, 40, 22, 1.4) Kit.snow(c, 0, -3, 22, 1.8, 18)
			Fx.burst(c.base * CF(TOP), 12, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("FFE9B0"), size = 1.6, life = 0.5, speed = 16, smoke = true, gravity = 2, spread = 180 })
			Fx.shake(0.6) Sound.play("fire", 1.1, 0.7) end },
		{ POP + 0.06, function() Sound.play("roar", 1.7, 0.4) end }, { CATCH, function() Sound.play("click", 1.1, 0.5) end }, { SNAP1, function() Sound.play("click", 1.3, 0.4) end }, { SNAP2, function() Sound.play("click", 1.35, 0.4) end }, { PICK, function() Sound.play("click", 1.5, 0.4) end },
		{ 6.35, function(c) K.embers(c, "Head", V3(0, 11, -2), 10) Sound.play("bo_hum", 1.6, 0.35) end },
	},
}
WAY.spotYard = { -2, 60, 0 }

-- Палка вдоль оси: от точки at в сторону up, лицом к side.
local function stick(at, up, side)
	local y = up.Unit
	local x = (side - y * side:Dot(y)).Unit
	return CFrame.fromMatrix(at, x, y)
end
local G = 42
local function throw(p0, p1, T) return (p1 - p0) / T + V3(0, G / 2 * T, 0) end
-- Куда падают особые зёрна: сняты по кадрам, место клюва и макушки в эти секунды.
local GOAL = { S1 = V3(-1.3, 10.9, -2.5), S2 = V3(1.45, 10.2, -3.85), HEAD = V3(0.36, 4.6, -12.0) }
local LANDS, MANY = 3.62, 52
local Make, Rig = require(script.Parent.Parent.Make), require(script.Parent.Parent.Rig)
function WAY.begin(c, Thing)
	c.rays = {}
	for i = 1, 24 do
		local p = Make.wedge(Vector3.one * 0.05, CF(0, -60, 0), Color3.fromHex(if i % 4 < 2 then "FFE27A" else "FF8A2E"), Rig.root)
		p.Material, p.CastShadow, c.rays[i] = Enum.Material.Neon, false, p
	end
	c.corn = Thing.new("treat_corn")
	local list = {}
	for i = 1, MANY do
		local function h(k) return (sin(i * k) * 43758.5453) % 1 end
		local a, up = 2 * pi * h(12.98), h(78.23) * 1.5 - 0.35
		local s, flat = 7 + 21 * h(37.7) ^ 0.7, math.sqrt(max(0, 1 - up * up * 0.7))
		local v = V3(cos(a) * flat * s, up * s + 7, sin(a) * flat * s)
		if v.Z < 0 and v.X > -2 then v *= V3(0.45, 1, 0.35) end -- в объектив не летит
		if v.X > 0 then v *= V3(0.4, 1, 1) end
		list[i] = { POP + 0.03 * h(5.3), TOP + V3(cos(a), up, sin(a)) * 0.9, v, 1.15 + 0.75 * h(91.1), true, "treat_pop" }
	end
	list[MANY + 1] = { POP, TOP, throw(TOP, HANDS + V3(0, 0.45, 0), CATCH - POP), 1.15, true, "treat_pop" }
	list[MANY + 2] = { POP, TOP, throw(TOP, GOAL.S1, SNAP1 - POP), 1.1, true, "treat_pop" }
	list[MANY + 3] = { POP, TOP, throw(TOP, GOAL.S2, SNAP2 - POP), 1.1, true, "treat_pop" }
	list[MANY + 4] = { POP, TOP, throw(TOP, GOAL.HEAD, LANDS - POP), 1.15, true, "treat_pop" }
	c.bits = BITS.new(c, Thing, list)
	for i = MANY + 1, MANY + 4 do c.bits[i].held = true end
end
function WAY.also(c)
	local t, hand, S = c.t, c.double.model.RightHand.CFrame, c.S
	BITS.step(c, c.bits, t)
	-- Вспышка: лучи огня бьют из початка и гаснут.
	for i, p in c.rays do
		local n = (i + 1) // 2
		local k = hill(t, POP - 0.01, POP + 0.05, POP + 0.09, POP + 0.24)
		if k < 0.01 then p.CFrame = CF(0, -60, 0) continue end
		local a = n * 2 * pi / 12 + 0.2 * sin(n * 7)
		local out = 1.2 + 5 * ease((t - POP) / 0.2)
		local high, wide = (if n % 2 == 0 then 5.2 else 3.4) * k, 1.1 * k
		p.Size = V3(0.3, high, wide)
		local lens = CFrame.lookAt(TOP, V3(10.2, 1.9, -15.6)) -- веер лицом к камере
		local foot = c.base * lens * CFrame.Angles(0, 0, a) * CF(0, out, 0) * CFrame.Angles(0, pi / 2, 0)
		p.CFrame = foot * CF(0, high / 2, 0) * (if i % 2 == 0 then CF(0, 0, wide / 2) * CFrame.Angles(0, pi, 0) else CF(0, 0, -wide / 2))
	end
	local head = c.doll.at.Head
	local beak = CF(Cuddle.on(c, "Head", BEAK)) * head.Rotation
	-- Початок: рука держит за хвостик, клюв берёт поперёк, потом честный полёт с вращением.
	local y = Vector3.yAxis
	local lean = ease((t - 0.7) / 0.35)
	local held = stick(hand.Position - hand.UpVector * 0.25 - y * 0.1, -hand.UpVector * (0.35 + 0.35 * lean) + y * 0.75, hand.RightVector) * CF(0, -0.35, 0)
	local flat = beak * CFrame.Angles(0, 0, pi / 2) * CF(0, -1.7, 0.1)
	if t < TAKE then c.corn.put(held) c.hold = held c.cornBeak = nil
	elseif t < TOSS + 0.04 then
		c.cornBeak = c.cornBeak or beak:ToObjectSpace(c.hold)
		c.last = beak * c.cornBeak:Lerp(beak:ToObjectSpace(flat), ease((t - TAKE - 0.05) / 0.2))
		c.corn.put(c.last) c.t1 = t
	elseif t < POP then
		c.v0 = c.v0 or throw(c.base:PointToObjectSpace(c.last * V3(0, 1.7, 0)), TOP, POP - c.t1)
		local from = c.base:PointToObjectSpace(c.last * V3(0, 1.7, 0))
		local u = t - c.t1
		local p = from + c.v0 * u - V3(0, G / 2 * u * u, 0)
		local swell = 1 + 0.3 * ease((t - POP + 0.2) / 0.2)
		c.corn.put(c.base * CF(p) * (c.base:ToObjectSpace(c.last).Rotation) * CFrame.Angles(u * 15, 0, u * 4) * CF(0, -1.7 * swell, 0), swell)
	else c.corn.put(CF(0, -60, 0), 0.05) end
	if t > TAKE - 0.1 and t < TAKE then local p, q = c.base:PointToObjectSpace(beak.Position), c.base:PointToObjectSpace(held * V3(0, 2.3, 0)) c.note = string.format("%.2f берёт: клюв %.2f %.2f %.2f початок %.2f %.2f %.2f", t, p.X, p.Y, p.Z, q.X, q.Y, q.Z) end
	-- Особые зёрна.
	local function fly(i, stop) local b = c.bits[i] return c.base * CF((BITS.at(b, min(t, stop)))) * CFrame.Angles(t * 5, t * 4, 0) end
	local none = CF(0, -60, 0)
	local size = ease((t - POP) / 0.08)
	if t < POP then for i = MANY + 1, MANY + 4 do c.bits[i].o.put(none, 0.05) end return end
	if t < CATCH then c.bits[MANY + 1].o.put(fly(MANY + 1, CATCH), 1.15 * size) c.palm = hand:ToObjectSpace(c.bits[MANY + 1].o.at)
	elseif t < 4.62 then c.bits[MANY + 1].o.put(hand * c.palm:Lerp(CF(0, -0.45, -0.25), ease((t - CATCH) / 0.12)), 1.15 * (1 - 0.6 * ease((t - 4.5) / 0.1))) else c.bits[MANY + 1].o.put(none, 0.05) end
	for i, s in { [MANY + 2] = SNAP1, [MANY + 3] = SNAP2 } do
		if t < s then
			if t > s - 0.12 then local p = c.base:PointToObjectSpace(beak.Position) c.note = string.format("%.2f щелчок %d клюв %.2f %.2f %.2f", t, i, p.X, p.Y, p.Z) end
			c.bits[i].o.put(fly(i, s), 1.1 * size)
		elseif t < s + 0.12 then c.bits[i].o.put(beak * CF(0, 0, 0.35), 0.8) else c.bits[i].o.put(none, 0.05) end
	end
	local crown = c.double.model.Head.CFrame
	if t < LANDS then local p = c.base:PointToObjectSpace((crown * CF(0, 0.75, 0)).Position) if t > LANDS - 0.1 then c.note = string.format("%.2f макушка %.2f %.2f %.2f", t, p.X, p.Y, p.Z) end c.bits[MANY + 4].o.put(fly(MANY + 4, LANDS), 1.15 * size)
	elseif t < PICK then
		c.sit = c.sit or crown:ToObjectSpace(c.bits[MANY + 4].o.at)
		local hop = 0.35 * abs(sin(min(t - LANDS, 0.4) / 0.4 * 2 * pi)) * (1 - ease((t - LANDS) / 0.4))
		c.bits[MANY + 4].o.put(crown * CF(0, hop, 0) * c.sit:Lerp(CF(0, 0.78, 0), ease((t - LANDS) / 0.1)), 1.15)
		if t > PICK - 0.1 then local p, q = c.base:PointToObjectSpace(beak.Position), c.base:PointToObjectSpace((crown * CF(0, 0.85, 0)).Position) c.note = string.format("%.2f снял: клюв %.2f %.2f %.2f макушка %.2f %.2f %.2f", t, p.X, p.Y, p.Z, q.X, q.Y, q.Z) end
	elseif t < 6.08 then c.bits[MANY + 4].o.put(beak * CF(0, 0, 0.1), 1.1 * (1 - 0.5 * ease((t - 6.0) / 0.08))) else c.bits[MANY + 4].o.put(none, 0.05) end
end
return WAY
