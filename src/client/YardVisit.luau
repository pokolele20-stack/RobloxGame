--!strict
-- Упряжка тоже ходит во двор: раз в день двора (50 с) один зверь спрыгивает с дорожки, гуляет и запрыгивает обратно. Очередь идёт по кругу.
-- Только вид: доход, тренировка и сервер об этом не знают. Гуляет тот же зверь, второго не строят, поэтому кадр не дорожает.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Yard"))
local Acting = require(script.Parent.Acting)
local Life = require(script.Parent.YardLife)

local Visit = {}
local V3, CF = Vector3.new, CFrame.new
local pi, abs, clamp, max, min = math.pi, math.abs, math.clamp, math.max, math.min
local LONG = Rules.LONG
local FIRE = 0.65 -- боком к огню, мордой к дороге
local GATE = 8 -- половина калитки на настил
local OUT, HOME = 34.6, 54.4 -- уходит и возвращается: за это время вожак, сторож и непоседа освобождают середину
Visit.OUT = OUT

-- Кто как гуляет. way: "dash" на горку и обратно, "stroll" вразвалку к огню, "fly" то же, что dash, но по воздуху. show: главный номер { движение, длится, сила }, rest: чем занят у огня.
type Do = { any }
local WHO: { [string]: { way: string, show: Do, rest: { Do } } } = {
	storm_wolf = { way = "dash", show = { "howl", 2.6, 1.1 }, rest = { { "yard_stretch", 2 }, { "yard_wag", 2 } } },
	frost_jerboa = { way = "dash", show = { "yard_listen", 2, 1 }, rest = { { "yard_groom", 2 }, { "sneeze", 1.3 } } },
	snow_markhor = { way = "dash", show = { "rear", 1.7, 1 }, rest = { { "stomp", 1.2 }, { "yard_eat", 2.6 } } },
	frost_narwhal = { way = "fly", show = { "shake", 1.6, 1 }, rest = { { "yard_sniff", 1.8 }, { "bow", 1.4 } } },
	frost_mammoth = { way = "stroll", show = { "howl", 2.6, 0.9 }, rest = { { "stomp", 1.4, 1.1 }, { "yard_sniff", 1.6, 1.2 }, { "shake", 1.5, 1.1 }, { "roar", 2 } } },
	leaf_pangolin = { way = "stroll", show = { "yard_dig", 2.6, 1.2 }, rest = { { "yard_listen", 2 }, { "yard_groom", 2 } } },
	moss_shoebill = { way = "stroll", show = { "yard_clap", 2.4, 1 }, rest = { { "yard_preen", 2.6 }, { "bow", 1.4 } } },
	grove_tortoise = { way = "stroll", show = { "yard_eat", 3, 0.8 }, rest = { { "yard_doze", 4.6 } } },
	spirit_stag = { way = "dash", show = { "rear", 2, 0.8 }, rest = { { "bow", 1.6 }, { "look", 2 } } },
	crystal_nautilus = { way = "fly", show = { "gather", 1.8, 1 }, rest = { { "curl", 2 }, { "look", 1.6 } } },
	prism_mantis = { way = "stroll", show = { "flare", 1.8, 1 }, rest = { { "tilt", 1.4 }, { "tilt", 1.4 } } },
	crystal_dimetrodon = { way = "stroll", show = { "flare", 2, 1 }, rest = { { "yard_lie", 5.4 } } },
	crystal_dragon = { way = "fly", show = { "flare", 2, 1 }, rest = { { "yard_wings", 2.4 }, { "roar", 1.8, 0.5 } } },
	sand_moloch = { way = "stroll", show = { "yard_dig", 2.4, 1 }, rest = { { "yard_lie", 5.4 } } },
	dune_secretary = { way = "stroll", show = { "stomp", 1.4, 1.2 }, rest = { { "yard_preen", 2.4 }, { "yard_strike", 2.2 } } },
	dune_ammit = { way = "dash", show = { "roar", 2, 0.9 }, rest = { { "yard_eat", 2.8 }, { "yard_wag", 1.8 } } },
	sun_lion = { way = "dash", show = { "roar", 2.4, 1 }, rest = { { "shake", 1.4 }, { "yard_lie", 4.4 } } },
	candy_glaucus = { way = "fly", show = { "curl", 1.8, 1 }, rest = { { "tilt", 1.6 }, { "bow", 1.4 } } },
	candy_baku = { way = "stroll", show = { "yard_sniff", 2.6, 1.2 }, rest = { { "yard_doze", 4.6 } } },
	candy_hippocampus = { way = "fly", show = { "rear", 1.8, 1 }, rest = { { "shake", 1.4 }, { "bow", 1.6 } } },
	candy_kraken = { way = "fly", show = { "gather", 2, 1 }, rest = { { "flare", 1.8 }, { "look", 1.6 } } },
	ember_tarsier = { way = "dash", show = { "yard_listen", 1.8, 1.2 }, rest = { { "tilt", 1.4 }, { "yard_groom", 2.2 } } },
	lava_babirusa = { way = "dash", show = { "stomp", 1.3, 1.1 }, rest = { { "yard_dig", 2.4 }, { "sneeze", 1.4 } } },
	magma_therizino = { way = "stroll", show = { "flare", 1.8, 1 }, rest = { { "yard_preen", 2.4 }, { "yard_eat", 2.4 } } },
	inferno_dragon = { way = "stroll", show = { "roar", 2.4, 1 }, rest = { { "yard_wings", 2.6 }, { "yard_doze", 3 } } },
	shroom_armadillo = { way = "stroll", show = { "curl", 2.4, 1 }, rest = { { "yard_sniff", 2 }, { "yard_dig", 2 } } },
	toxic_angler = { way = "fly", show = { "look", 1.8, 1.2 }, rest = { { "gather", 1.4 }, { "sneeze", 1.4 } } },
	night_panther = { way = "dash", show = { "crouch", 1.8, 1 }, rest = { { "yard_stretch", 2.2 }, { "yard_groom", 2.4 } } },
	toxic_hydra = { way = "stroll", show = { "sneeze", 1.6, 1.2 }, rest = { { "look", 2 }, { "yard_eat", 2.6 } } },
	moon_moth = { way = "fly", show = { "yard_wings", 2.2, 1 }, rest = { { "tilt", 1.6 }, { "bow", 1.4 } } },
	star_anomalocaris = { way = "fly", show = { "gather", 1.8, 1 }, rest = { { "whip", 1.4 }, { "yard_sniff", 1.8 } } },
	nebula_quetzal = { way = "stroll", show = { "yard_stop", 2.8, 1 }, rest = { { "yard_preen", 2.6 }, { "yard_clap", 1.6 } } },
	astral_leviathan = { way = "fly", show = { "howl", 2.6, 0.8 }, rest = { { "curl", 2.4 }, { "look", 2 } } },
	phoenix = { way = "stroll", show = { "yard_stop", 2.8, 1 }, rest = { { "yard_preen", 2.6 }, { "shake", 1.4 } } },
	yeti_king = { way = "stroll", show = { "roar", 2.2, 0.8 }, rest = { { "yard_doze", 4.4 } } },
	celestial_qilin = { way = "dash", show = { "rear", 2, 0.9 }, rest = { { "bow", 1.8 }, { "look", 1.8 } } },
	void_tarasque = { way = "stroll", show = { "stomp", 1.8, 1 }, rest = { { "yard_lie", 5.4 } } },
}

local LOUD: { [string]: { any } } = { howl = { 0.3, "howl" }, roar = { 0.3, "roar" }, stomp = { 0.58, "thud" }, yard_stop = { 0.2, "gust" }, yard_dig = { 0.12, "dig" }, sneeze = { 0.6, "sneeze" }, yard_eat = { 0.4, "chomp" }, yard_strike = { 0.56, "peck" } } -- доля движения и звук
type Runner = any -- CampView.Runner
export type Out = { p: Runner, rig: any, deck: any, pet: Life.Pet }

-- Весь поход в секундах от начала дня двора. Возвращает остановки и движения или nil, если такому во дворе не развернуться.
local function plan(base: CFrame, p: Runner, all: { Runner }): ({ any }?, { any }, { { any } })
	local who = WHO[p.rig.id] or WHO.dune_ammit
	local rig = p.rig
	local at = (base * CF(0, Rules.FLOOR, 0)):ToObjectSpace(p.at)
	local face = at.LookVector
	local x0, y0, z0, yaw0 = at.X, at.Y, at.Z, math.atan2(-face.X, -face.Z)
	local wide, long, tall = rig.size.X / 2, rig.size.Z / 2, rig.height
	if long > 11 or wide > 13.8 then
		return nil, {}, {}
	end
	-- Калитка посередине забора, между логовом и горкой. Кто в неё не проходит, перелетает забор.
	local fits = wide < GATE - 1.5
	local x1 = if fits then clamp(x0, wide + 1.5 - GATE, GATE - 1.5 - wide) else 0
	local z1 = if fits then 88 else 66 -- куда приземляется
	local ahead, high = not fits or abs(x1 - x0) > 14, if fits then 0 else 6 -- стоит ли кто на прямой дороге во двор
	for _, q in all do
		local o = base:PointToObjectSpace(q.at.Position)
		if q ~= p and o.Z < z0 - 4 then
			high = max(high, q.rig.height)
			ahead = ahead or abs(o.X - x0) < 9 * q.mill.scale + wide + 1
		end
	end
	local far = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
	local fly, big = who.way == "fly", wide > 4 or tall > 10
	local way = if big and who.way ~= "stroll" then "stroll" else who.way
	local go = if fly then "fly" elseif way == "stroll" then "walk" else "run"
	local pace = if go == "walk" then clamp(tall * 1.1, 7, 9) else clamp(tall * 2.2, 14, 18)
	local air = if fly then 1.6 else 0

	local stops, moves, cues = {} :: { any }, {} :: { any }, {} :: { { any } }
	local t = OUT
	local x, z, y = x0, z0, y0
	local function stop(time: number, sx: number, sz: number, sy: number, how: string?, yaw: number?, more: { [string]: any }?)
		t += time
		x, z, y = sx, sz, sy
		local s: any = { t, sx, sz, how = how, y = sy, yaw = yaw }
		for key, v in more or {} do
			s[key] = v
		end
		table.insert(stops, s)
	end
	local function walk(sx: number, sz: number, sy: number)
		stop(math.sqrt((sx - x) ^ 2 + (sz - z) ^ 2) / pace, sx, sz, sy, go)
	end
	local function leap(sx: number, sz: number, sy: number, up: number, time: number, yaw: number?, thud: number)
		stop(time, sx, sz, sy, "leap", yaw, { high = up, sink = 0.34, set = 0.32 })
		table.insert(cues, { t % LONG, "thud", thud })
	end
	local function loud(name: string, from: number, time: number)
		local l = LOUD[name]
		if l then
			table.insert(cues, { (from + time * l[1]) % LONG, l[2], 1 })
		end
	end
	local function act(m: Do, k: number?): number
		loud(m[1], t, m[2])
		table.insert(moves, { name = m[1], at = t, time = m[2], k = (m[3] or 1) * (k or 1), dir = if #moves % 2 == 0 then 1 else -1 })
		return m[2]
	end
	local heavy = clamp(tall / 8, 0.4, 1.4)
	local span = clamp(far / 40, 0.85, 1.3)
	local arc = max(high + 2, 5 + tall * 0.3)

	-- Встал, обернулся на двор и прыгнул: через спины передних или просто с края настила.
	stop(0, x0, z0, y0, nil, yaw0)
	stop(0.15, x0, z0, y0, nil, yaw0)
	stop(0.6, x0, z0, y0, nil, 0)
	if ahead then
		stop(0.3, x0, z0, y0, nil, math.atan2(x0 - x1, z0 - z1))
		leap(x1, z1, air, arc, span, nil, heavy)
	else
		local near = max(z0 - 6.5 * p.mill.scale - long, 101 + long)
		if near < z0 - 2 then
			leap(x0, near, 0.35 + air, 1.6, 0.42, 0, heavy * 0.6)
		end
		if z > 102 + long then
			walk(x1, 100.4 + long * 0.5, 0.35 + air)
		end
		leap(x1, z1, air, 2, 0.5, nil, heavy)
	end
	-- Прогулка и главный номер. Кто ходит вразвалку, до огня не успевает: гуляет у горки.
	local H = Rules.HILL
	if way == "stroll" then
		local fx = if big then 8 else 10
		walk(fx, 60, air)
		stop(0.5, fx, 60, air, nil, 0.4)
		stop(act(who.show) + 0.2, fx, 60, air, nil, 0.3)
	else
		if z > 70 then
			walk(2, 72, air)
		end
		if fly then
			walk(9, 72, H.h + 1.5)
		else
			walk(9, 66, 0)
		end
		leap(H.x, H.z, H.h + air, 3, 0.7, nil, heavy)
		stop(0.45, H.x, H.z, H.h + air, nil, 0.35)
		stop(act(who.show) + 0.1, H.x, H.z, H.h + air, nil, 0.25)
		leap(14, 64, air, 2.2, 0.62, nil, heavy)
		walk(15.5, 42, air)
	end
	if t > 49.4 then
		return nil, {}, {}
	end
	-- У огня: греется, занят своим. Потом домой тем же ходом.
	-- Крупным и летучим место подальше от огня, неспешным у горки.
	local slow = way == "stroll"
	local px, pz = if slow then (if big then 6 else 12) elseif fly then 13 else 18, if slow then 56 elseif fly then 29 else 24
	walk(px, pz, air)
	local rest = t + 0.5
	stop(0.5, px, pz, air, nil, if fly then 0 else FIRE)
	-- Дорога домой: к калитке между горкой и логовом.
	local back = math.sqrt((px - x1) ^ 2 + (pz - z1) ^ 2)
	local home = HOME - (if ahead then span else 1.1) - back / pace - 0.75
	local i = 0
	local u = t
	while u < home - 1.1 do
		i = i % #who.rest + 1
		local m = who.rest[i]
		local last = min(m[2], home - u)
		loud(m[1], u, last)
		table.insert(moves, { name = m[1], at = u, time = last, k = m[3] or 0.9, dir = if i % 2 == 0 then 1 else -1 })
		u += last + 0.3
	end
	if fly and home - t > 1 then -- висеть скучно: кружит над огнём
		local r, whole = 4.5, home - t
		for i = 1, 7 do
			local w = 2 * pi * i / 8
			stop(whole / 8, px - r + r * math.cos(w), pz + r * math.sin(w), air + 1.4 * math.sin(w / 2), "fly")
		end
		stop(whole / 8, px, pz, air, "fly")
	else
		-- Погрел морду, повернулся погреть спину, прошёлся и вернулся.
		local whole = max(home - t, 0.2)
		if whole > 6 then
			local qx, qz = px - 3, pz + (if slow then -8 else 9)
			stop(0.24 * whole, px, pz, air, nil, FIRE)
			stop(0.9, px, pz, air, nil, FIRE + pi)
			stop(0.2 * whole, px, pz, air, nil, FIRE + pi + 0.15)
			walk(qx, qz, air)
			stop(0.6, qx, qz, air, nil, FIRE - 0.7)
			local again = math.sqrt((qx - px) ^ 2 + (qz - pz) ^ 2) / pace
			stop(max(0.3, home - t - again), qx, qz, air, nil, FIRE - 0.6)
			walk(px, pz, air)
		else
			stop(whole, px, pz, air, nil, FIRE)
		end
	end
	if back > 1 then
		walk(x1, z1, air)
	end
	stop(0.45, x1, z1, air, nil, math.atan2(x1 - x0, z1 - z0))
	if ahead then
		leap(x0, z0, y0, arc, span, yaw0, heavy)
	else
		leap(x1, 100.5 + long * 0.5, 0.35 + air, 2.2, 0.45, nil, heavy * 0.7)
		leap(x0, z0, y0, max(3, tall * 0.35), 0.65, yaw0, heavy)
	end
	stop(0.4, x0, z0, y0, nil, yaw0)

	-- День кончается посреди похода: движения из хвоста повторены в начале дня.
	for _, m in table.clone(moves) do
		if m.at + m.time > LONG then
			local again = table.clone(m)
			again.at -= LONG
			table.insert(moves, again)
		end
	end
	return stops, moves, { cues :: any, { rest, home } }
end

-- Чья сегодня очередь. who: сколько зверей в упряжке.
function Visit.turn(plot: number, now: number, many: number): number
	return math.floor((now + plot * 17 + LONG - OUT) / LONG) % many + 1
end

-- Пора ли идти: первая секунда похода.
function Visit.due(clock: number): boolean
	return clock >= OUT and clock < OUT + 1
end

function Visit.go(y: any, p: Runner, all: { Runner }): Out?
	local stops, moves, more = plan(y.base, p, all)
	if not stops then
		return nil
	end
	local rest: any = more[2]
	-- Поход переходит через полночь двора: первые секунды дня это его хвост.
	local whole = Acting.path(stops)
	local pet = Life.wrap(y, "visit", p.rig, function(c: number): Acting.Place
		return whole(if c < OUT - 1 then c + LONG else c)
	end, moves, {
		moves = {}, look = { { 0, "", 0 }, { OUT + 0.2, "ball", 0.7 }, { OUT + 1.6, "", 0 }, { 44, "chief", 0.6 }, { 46, "", 0 } },
		hello = { { "yard_wag", 0.4, 2.4, 0.9 } }, watch = { { "tilt", 2, 1.3, 0.8, 1 }, { "yard_sniff", 5, 1.6, 0.7 }, { "tilt", 8, 1.3, 0.8, -1 } }, cues = more[1] :: any,
	}, function(c: number): number
		-- Замирает только у огня: на бегу доходит до него.
		if c < rest[2] - LONG or c >= rest[1] then
			return c
		end
		return if c >= OUT - 1 then rest[1] else OUT - 1
	end)
	pet.at = p.at
	local out: Out = { p = p, rig = p.rig, deck = p.rig.deck, pet = pet }
	p.rig.deck = nil
	p.out = out
	return out
end

-- Вернулся, или его место перестроили, или хозяин уехал: дальше им опять занимается площадка.
function Visit.over(out: Out, clock: number): boolean
	local c = out.pet.c
	return out.p.rig ~= out.rig or c >= HOME - LONG + 0.1 and c < OUT - 0.5 or clock > 9 and clock < OUT - 0.5
end
function Visit.back(out: Out)
	out.p.out = nil
	if out.p.rig == out.rig then
		local anim = out.rig.anim
		out.rig.deck = out.deck
		anim.act, anim.tau, anim.up, anim.gaze = nil, nil, 0, nil
	end
end

return Visit
