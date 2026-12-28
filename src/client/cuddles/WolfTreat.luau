--!strict
-- Угостить: грозовой волк и косточка на носу. Сел, терпит, дрожит до кончиков хвостов. Гость махнул рукой: подбросил носом и поймал на дыбах.
-- Главный миг: волк во весь рост на задних лапах щёлкает пастью в небе, косточка поперёк зубов.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local OF = require(script.Parent.Wolf).of

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs = math.sin, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local LAY, FREE, NOD, FLICK, SNAP, DOWN = 1.72, 2.0, 3.6, 3.98, 4.68, 5.02 -- положил, отпустил, махнул, подбросил, поймал, опустился
local Z = -10.6
local NOSE, MOUTH = V3(0, 7.42, -4.5), V3(0, 6.55, -4.6) -- косточка на переносице и в зубах, в мерках головы
local TOP: Vector3 = V3(0, 14.57, -1.86) -- где пасть ловит: снято по кадрам

local feet = Kit.legs()
for name, keys in feet do
	local fore, s = string.sub(name, 4, 4) == "F", if string.sub(name, -1) == "L" then -1 else 1
	local late = if s > 0 then 0.03 else 0
	local function add(k: any) table.insert(keys, k) end
	if fore then
		-- Приплясывает передними, пока несут; на дыбах молотит воздух.
		local tap = if s > 0 then 0.16 else 0
		for i = 0, 1 do
			add { 0.12 + tap + 0.34 * i, "s", 0, 0, 0 }
			add { 0.27 + tap + 0.34 * i, "s", 0, 0, 0, lift = 0.7 }
		end
		add { 0.95 + late, "s", 0, 0, 0 } add { 1.12 + late, "s", 0, 0.3, 0, lift = 0.4 }
		add { 4.12 + late, "s", 0, 0.3, 0 } add { 4.32 + late, "Body", 1.2 * s, 2.3, -3.6, pitch = -1.1 } add { SNAP + late, "Body", 1.35 * s, 3.0, -4.3, pitch = -0.7 } add { DOWN - 0.12 + late, "Body", 1.25 * s, 2.0, -4.2, pitch = -0.3 }
		add { DOWN + late, "s", 0, -0.4, 0 } add { 5.5 + late, "s", 0, -0.4, 0 } add { 5.72 + late, "s", 0, 0.3, 0, lift = 0.6 }
	else
		add { 0.5 + late, "s", 0, 0, 0 } add { 0.72 + late, "s", 0.12 * s, -1.0, 0, lift = 0.4 }
		add { 3.95 + late, "s", 0.12 * s, -1.0, 0 } add { 4.12 + late, "s", 0.2 * s, -0.7, 0, lift = 0.5 }
		add { DOWN + 0.05 + late, "s", 0.2 * s, -0.7, 0 } add { DOWN + 0.25 + late, "s", 0, 0, 0, lift = 0.5 } add { 5.75 + late, "s", 0, 0, 0 } add { 5.95 + late, "s", 0.12 * s, -1.0, 0, lift = 0.4 }
	end
end
-- Шея и голова: пляшет, морду ровно под косточку, ждёт, нырнул, подбросил, тянется, поймал.
local EAGER, UNDER, LEVEL, DIP, FLING, REACH, PROUD = { -0.05, 0, 0.1 }, { -0.18, -0.7, 0.55 }, { -0.1, -0.62, 0.3 }, { -0.16, -0.78, 0.05 }, { 0.1, 0.05, 0.5 }, { 0, -0.2, 0 }, { 0, -0.1, -0.12 }
local bones = Kit.chain({ "Chest", "Neck", "Head" }, 0.03, {
	{ 0, EAGER, V3(0, 0.1, 0.1) }, { 0.3, EAGER, V3(0, -0.1, -0.12) }, { 0.6, EAGER, V3(0, 0.1, 0.12) }, { 0.95, { 0, 0.05, -0.1 } }, { 1.15, { 0, 0.05, -0.1 } }, { 1.45, UNDER }, { FREE + 0.03, UNDER }, { 2.5, LEVEL }, { NOD, LEVEL }, { FLICK - 0.12, DIP }, { FLICK - 0.06, DIP }, { FLICK + 0.05, FLING, snap = true }, { 4.3, { 0, -0.05, 0.3 } }, { SNAP - 0.1, REACH }, { SNAP, { 0.05, -0.05, -0.1 }, snap = true },
	{ SNAP + 0.14, { 0, -0.15, -0.15 } }, { DOWN + 0.06, { -0.15, -0.35, -0.1 } }, { 5.3, PROUD, V3(0, 0.1, 0.12) }, { 5.55, PROUD, V3(0, -0.1, -0.12) }, { 5.85, PROUD }, { 6.2, { -0.02, -0.2, -0.05 }, V3(0, 0, 0.35) }, { 9, { -0.02, -0.2, -0.05 }, V3(0, 0, 0.35) },
})
bones.Jaw = { { 0, -0.45 }, { 0.9, -0.4 }, { 1.05, 0 }, { FLICK, 0 }, { 4.2, -0.3 }, { SNAP - 0.1, -0.85 }, { SNAP + 0.01, -0.3, snap = true }, { 5.2, -0.3 }, { 5.3, -0.45 }, { 5.38, -0.28 }, { 5.55, -0.45 }, { 5.63, -0.28 }, { 9, -0.3 } }
Kit.ears(bones, "EarL", "EarR", { { 0, 0, 0, 0.3 }, { 0.9, 0, 0, 0.3 }, { 1.05, 0.2, 0, -0.1 }, { 2.0, 0.2, 0, -0.1 }, { 2.9, -0.1, 0.3, 0.3 }, { NOD, -0.1, 0.3, 0.3 }, { NOD + 0.08, 0.25, 0, -0.1 }, { FLICK, -0.5, 0.2, 0 }, { SNAP, -0.6, 0.3, 0 }, { DOWN + 0.05, 0.4, 0, 0 }, { 5.4, 0, 0, 0.3 }, { 9, 0, 0, 0.3 } })

local WAY: Cuddle.Way = {
	id = "storm_wolf", long = 7.2, of = OF, spot = V3(0, -13.8, pi), firm = true, quick = { { 3.8, 5.3 } },
	warp = { { 0, 0 }, { 2.4, 2.4 }, { 3.05, 3.35 }, { SNAP - 0.42, SNAP - 0.12 }, { SNAP - 0.14, SNAP - 0.01 }, { SNAP, SNAP + 0.09 }, { 7.11, 7.2 } },
	leave = { { 3.9, 5.3, nil :: any, 5.35 } },
	body = {
		{ 0, 0, 0, 0 }, { 0.25, 0.12, -0.15, 0 }, { 0.5, -0.12, -0.25, 0 }, { 0.8, 0, -2.0, 0.2 }, { 1.1, 0, -2.1, 0.2 }, { 1.45, 0, -2.5, -0.7 }, { FREE + 0.03, 0, -2.5, -0.7 }, { 2.5, 0, -2.1, 0.2 }, { NOD, 0, -2.1, 0.2 }, { FLICK - 0.1, 0, -2.45, 0.35 }, { FLICK + 0.05, 0, -1.9, 0.1 }, { 4.14, 0, -2.2, 0.5 }, { 4.4, 0, -0.4, 0.2 }, { SNAP, 0, 0.35, 0 }, { SNAP + 0.12, 0, 0.3, 0 }, { DOWN, 0, -0.5, 0 }, { DOWN + 0.14, 0, -1.1, 0 }, { 5.4, 0, -0.1, 0 },
		{ 5.7, 0, -0.1, 0 }, { 6.0, 0, -2.0, 0.2 }, { 9, 0, -2.1, 0.2 },
	},
	turn = {
		{ 0, 0 }, { 0.5, 0.02 }, { 0.8, 0.4 }, { 1.1, 0.42 }, { 1.45, 0.06 }, { FREE + 0.03, 0.06 }, { 2.5, 0.42 }, { NOD, 0.42 }, { FLICK - 0.1, 0.33 }, { FLICK + 0.05, 0.5 }, { 4.14, 0.42 }, { 4.4, 0.66 }, { SNAP, 0.8 }, { SNAP + 0.12, 0.76 }, { DOWN, 0.05 }, { DOWN + 0.14, -0.12 }, { 5.4, 0 }, { 5.7, 0 }, { 6.0, 0.4 }, { 9, 0.42 },
	},
	bones = bones, feet = feet,
	eyes = { { 0, 0 }, { 6.4, 0 }, { 6.42, 1 }, { 6.75, 1 }, { 6.77, 0 }, { 9, 0 } },
	man = {
		at = { { 0, 0, -0.04, -13.8 }, { 0.9, 0, -0.06, Z }, { 1.3, 0, -0.02, Z }, { LAY, 0, 0, Z + 0.5 }, { FREE, 0, -0.03, Z + 0.35 }, { 2.4, 0, -0.3, Z - 0.9 }, { 3.3, 0, -0.35, Z - 0.9 }, { NOD - 0.1, 0, -0.1, Z - 0.9 }, { NOD + 0.08, 0, -0.35, Z - 0.9 }, { 4.15, 0, -0.1, Z - 1.2 }, { 4.5, 0, -0.05, Z - 1.5 }, { DOWN, 0, -0.25, Z - 1.6 }, { 5.35, 0, -0.05, Z - 1.5 }, { 9, 0, -0.04, Z - 1.3 } },
		turn = { { 0, -0.12, pi, 0 }, { 0.9, 0, pi, 0 }, { LAY, -0.08, pi, 0 }, { 2.4, -0.12, pi - 0.1, 0 }, { 3.3, -0.18, pi - 0.1, 0 }, { NOD + 0.08, -0.2, pi, 0 }, { 4.5, 0.15, pi, 0 }, { DOWN, 0.18, pi, 0 }, { 5.35, 0.02, pi + 0.2, 0 }, { 9, 0.02, pi + 0.3, 0 } },
		chest = { { 0, 0 }, { 0.9, -0.05 }, { LAY, 0, 0.2 }, { 2.4, -0.15 }, { 3.3, -0.25 }, { NOD - 0.1, 0.05, 0.2 }, { NOD + 0.08, -0.3, -0.2 }, { 4.5, 0.2 }, { DOWN, 0.15 }, { 5.35, 0 }, { 9, 0, 0.1 } },
		nod = { { 0, 0.05 }, { LAY, 0.2 }, { 2.4, 0.05 }, { 3.3, 0.05, 0, 0.12 }, { NOD, 0 }, { 4.4, 0.5 }, { DOWN, 0.35 }, { 5.4, 0.1 }, { 9, 0.1, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 7.4, -4, hold = 3.7 }, { 4.3, "w", TOP.X, TOP.Y, TOP.Z, hold = 0.45 }, { 5.1, "Head", 0, 7.4, -4, hold = 1 }, { 6.6, "w", 6, 6, -6, hold = 2 } },
		-- Правая кладёт косточку, левая поднимает палец: ждать. Правая же рубит воздух: можно.
		R = {
			{ 0, "r", 0.2, -0.7, -1.2 }, { 0.5, "r", 0.3, 0.7, -1.2 }, { 0.8, "r", 0.35, 0.8, -1.1, hold = 0.45 }, { LAY - 0.1, "Head", 0.0, 8.6, -4.7 }, { LAY, "Head", 0.0, 7.95, -4.6, hold = FREE - LAY - 0.06 }, { FREE + 0.1, "Head", 0.3, 9.6, -5.0 }, { 2.45, "r", 0.7, 0.2, -1.2, hold = 0.85 },
			{ NOD - 0.08, "r", 0.45, 1.5, -0.6 }, { NOD + 0.06, "r", 0.35, -0.7, -1.4 }, { 3.9, "r", 0.5, -0.7, -1.2 }, { 4.4, "r", 1.0, 0.9, -0.8 }, { 4.7, "r", 0.9, 1.5, -0.4 }, { 5.3, "r", 0.95, 1.45, -0.4 }, { 5.6, "r", 0.1, -0.45, -1.3, hold = 0.9 }, { 6.8, "r", 0.35, -1.5, -0.5 }, { 9, "r", 0.35, -1.5, -0.5 },
		},
		L = {
			{ 0, "l", 0.3, -1.7, -0.2 }, { 0.7, "l", 0.4, -1.2, -0.6 }, { 0.95, "l", 0.45, 0.75, -1.25, hold = 0.35 }, { LAY, "l", 0.6, -0.4, -1.1 }, { 2.35, "l", 0.45, 0.8, -1.25, hold = 0.95 }, { NOD, "l", 0.6, -0.6, -0.7 }, { 4.4, "l", 1.0, 0.9, -0.8 }, { 4.7, "l", 0.9, 1.5, -0.4 }, { 5.3, "l", 0.95, 1.45, -0.4 }, { 5.6, "l", 0.1, -0.55, -1.3, hold = 0.9 }, { 6.8, "l", 0.6, -1.25, 0.1 }, { 9, "l", 0.6, -1.25, 0.1 },
		},
	},
	show = { 20, 21 },
	cam = {
		{ 0, 17.4, 5.2, -2.4, 0, 5.0, -6.6, 58 }, { 1.0, 16, 5.2, -5.6, 0, 4.9, -6.8, 57 }, { LAY, 13, 5.0, -9, 0, 4.5, -7.6, 53 }, { 2.6, 11.2, 5.0, -13.6, 0, 4.8, -7.4, 57 }, { NOD, 10.4, 4.4, -15, 0, 5.3, -6.8, 59 }, { 4.2, 10, 3.0, -16.4, 0, 7.8, -5.8, 61 }, { SNAP, 10, 2.4, -16.8, 0, 9.0, -5.0, 62 },
		{ DOWN, 12.4, 3.4, -15, 0, 6.6, -6.4, 60 }, { 5.6, 13.6, 4.6, -11.8, 0, 5.6, -7.2, 56 }, { 7.5, 13.0, 4.8, -11.2, 0, 5.3, -7.4, 53 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Терпит: дрожь нарастает, от плеч к носу и по хвостам.
		local wait = ease((t - 2.2) / 1.3) * (1 - ease((t - NOD - 0.02) / 0.06))
		v.add("Chest", 0, 0.02 * wait * sin(t * 47), 0.02 * wait * sin(t * 41)) v.add("Neck", 0.012 * wait * sin(t * 44 + 1), 0, 0) v.add("Head", 0, 0.03 * wait * sin(t * 47 - 1), 0.05 * wait * sin(t * 7))
		v.body += V3(0.03 * wait * sin(t * 45), 0, 0)
		local ear = 0.16 * wait * sin(t * 24)
		v.add("EarL", 0, 0, ear) v.add("EarR", 0, 0, ear)
		-- Хвосты: пляшут, замерли, стучат по снегу, метут.
		local wag = 0.4 * hill(t, -1, 0, 0.9, 1.05) + 0.1 * hill(t, 1.6, 2.2, NOD - 0.1, NOD) + 0.42 * hill(t, DOWN, 5.4, 9, 10)
		for i, n in { "TailA", "TailBL", "TailBR", "TailCL", "TailCR" } do
			v.add(n, -0.25 * hill(t, 0.6, 0.9, 3.9, 4.2) - 0.25 * hill(t, 5.7, 6, 9, 10), wag * sin(t * (if t > 1.5 and t < NOD then 22 else 15) - 0.25 * i), 0)
		end
		v.turn += V3(0, 0, 0.05 * hill(t, DOWN, 5.4, 9, 10) * sin(t * 15 - 1))
		local fan = hill(t, 4.2, 4.5, DOWN, 5.4) -- на дыбах веер
		v.add("TailBL", 0.1 * fan, 0.25 * fan, 0) v.add("TailBR", 0.1 * fan, -0.25 * fan, 0) v.add("TailCL", 0, 0.45 * fan, 0) v.add("TailCR", 0, -0.45 * fan, 0)
		-- Гость грозит пальцем, потом хлопает.
		v.hands.L = V3(0.2, 0, 0) * hill(t, 2.4, 2.5, 3.2, 3.35) * sin(t * 11)
		local clap = hill(t, 5.5, 5.62, 6.45, 6.6)
		v.hands.R = V3(-0.45, 0, 0) * clap * (0.5 + 0.5 * sin(t * 26))
		v.hands.L += V3(0.45, 0, 0) * clap * (0.5 + 0.5 * sin(t * 26))
		v.man.at += V3(0, 0.09 * hill(t, 4.7, 4.85, 5.4, 5.6) * abs(sin(t * 10)), 0)
	end,
	cues = {
		{ 0.27, function(c) Kit.snow(c, -1, -2, 4, 0.7, 6) end }, { 0.43, function(c) Kit.snow(c, 1, -2, 4, 0.7, 6) end }, { 0.82, function(c) Kit.snow(c, 0, 2, 10, 1.1, 9) Sound.play("land", 1.3, 0.3) end },
		{ LAY, function() Sound.play("click", 1.3, 0.35) end }, { 2.7, function() Sound.play("bo_hum", 1.9, 0.25) end }, { NOD + 0.04, function() Sound.play("click", 1.0, 0.45) end }, { FLICK, function() Sound.play("bo_breath", 1.7, 0.35) end },
		{ 4.14, function(c) Kit.snow(c, 0, 1, 12, 1.2, 12) end }, { SNAP, function() Sound.play("click", 0.8, 0.7) end }, { SNAP + 0.02, function() Sound.play("bo_growl", 1.6, 0.3) end },
		{ DOWN, function(c) Kit.snow(c, 0, -3, 24, 1.8, 16) Fx.shake(0.35) Sound.play("land", 0.9, 0.6) end }, { 5.38, function() Sound.play("click", 1.1, 0.35) end }, { 5.63, function() Sound.play("click", 1.15, 0.35) end },
	},
}

function WAY.begin(c: Cuddle.Scene)
	c.own.bone = Props.new(c, "treat_bone")
end
local ACROSS = CFrame.Angles(0, 0, pi / 2) -- поперёк морды
local BIG = 1.15
function WAY.also(c: Cuddle.Scene, t: number)
	local own: any, base = c.own, c.base
	local hand, head = Props.palm(c, "Right"), c.doll.at.Head
	local nose = CF(Cuddle.on(c, "Head", NOSE)) * head.Rotation * ACROSS
	local mouth = CF(Cuddle.on(c, "Head", MOUTH)) * head.Rotation * ACROSS
	local at: CFrame? = nil
	if t < FREE - 0.04 then
		if hand then
			-- В руке за середину, к носу ложится поперёк морды.
			local held = hand * CF(0, -0.42, 0)
			at = CF(held.Position) * (held.Rotation * CFrame.Angles(0, 0, pi / 2)):Lerp(nose.Rotation, ease((t - 1.3) / 0.35))
			at = (at :: CFrame):Lerp(nose, ease((t - LAY + 0.02) / 0.08))
			if t > LAY - 0.06 and t < LAY + 0.06 then
				own.note = string.format("%.2f S %.2f рука %.2f %.2f %.2f нос %.2f %.2f %.2f", t, c.S, held.X - base.X, held.Y - base.Y, held.Z - base.Z, nose.X - base.X, nose.Y - base.Y, nose.Z - base.Z)
			end
		end
	elseif t < FLICK + 0.03 then
		-- Лежит, качается, как весы.
		local tip = ease((t - 2.2) / 1.3) * 0.13 * sin(t * 7 - 0.6)
		at = nose * CFrame.Angles(tip, 0, 0)
		own.from, own.turn, own.t = base:PointToObjectSpace((at :: CFrame).Position), base.Rotation:Inverse() * (at :: CFrame).Rotation, t
	elseif t < SNAP and own.from then
		local u, time = t - own.t, SNAP - own.t
		local from: Vector3 = own.from
		at = base * CF(from + Props.throw(from, TOP, time) * u - V3(0, Props.G / 2 * u * u, 0)) * CFrame.Angles(0, 0, 2 * pi * u / time) * own.turn
		own.free = at
		if t > SNAP - 0.06 then
			own.note = string.format("%.2f пасть %s", t, tostring(base:PointToObjectSpace(mouth.Position)))
		end
	elseif own.free then
		own.held = own.held or mouth:ToObjectSpace(own.free)
		at = mouth * (own.held :: CFrame):Lerp(CFrame.identity, ease((t - SNAP) / 0.08))
	end
	if at then
		Props.put(own.bone, at, BIG)
	else
		Props.drop(own.bone)
	end
end
return WAY
