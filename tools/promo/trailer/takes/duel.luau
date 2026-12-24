-- «He was winning»: гонка вдвоём, хвастун и тот, кто едет ровно (docs/tiktok10.md, 04). ARG: go, show, ours, crash, pass, cup, again.
--PLAY
local DT, RulesT, WorldT = mod("DuelTrack"), require(Shared.Duel), mod("World")
local GAP = 64 -- дорожки ближе, чем в игре: в узкий кадр должны влезть обе
local LINE = DT.BASE + 600 -- клетчатая линия
local OUR, HIS = 1, 5 -- снег и конфеты
RulesT.chunk = function() return {} end -- препятствия ставит сцена
local function lanes(d, back) -- back: дорожка нужна и позади линии
	stage(1, d)
	TV.clear() for _, f in Rig.root:GetChildren() do if string.match(f.Name, "^Chunk") then f:Destroy() end end
	for _, f in behind:GetChildren() do f:Destroy() end
	DT.GAP = GAP
	DT.start(7, OUR, HIS, 0)
	DT.fill(d - DT.BASE + (if back then 0 else 200))
	WorldT.zone(1)
	for _ = 1, 40 do World.update(0.1) end
	for i, name in { "flag_gold", "flag" } do
		local out, x = i * 2 - 3, (i - 1) * GAP
		for row = 0, 1 do for k = 0, 8 do MakeRec.part(V(6, 0.24, 3), on(LINE + row * 3, x - 24 + k * 6, 0.02), Color3.fromHex(if (k + row) % 2 == 0 then "FFFFFF" else "22194A"), set) end end
		Rig.static(name, nil, on(LINE, x + out * 29.5, 1), nil, set)
	end
end
local function lane(p, dt, d, side, x, y, v, vx, mood)
	PathT.lane = (side - 1) * GAP p:update(dt, d, x, y, v, vx or 0, mood or "run") PathT.lane = 0
end
local function part(size, hex, d, at) local p = MakeRec.part(size, CF(), Color3.fromHex(hex), d.model) p.Anchored = false p.CanCollide = false p.Massless = true local w = Instance.new("Weld") w.Part0, w.Part1, w.C0 = d.model:FindFirstChild("Head"), p, at w.Parent = p return p, w end
-- Хвастун: рыжая голова, лиловая куртка, тёмные очки.
local function rival(bare)
	local d = man()
	for _, p in d.model:GetDescendants() do if p:IsA("BasePart") then local n = p.Name p.Color = Color3.fromHex(if n == "Head" or string.find(n, "Arm") or string.find(n, "Hand") then "E9A36B" elseif string.find(n, "Torso") then "8E3FF0" else "3A2A6B") end end
	local g = {}
	if not bare then
		for _, x in { -0.29, 0.29 } do table.insert(g, { part(V(0.5, 0.32, 0.12), "15122B", d, CF(x, 0.14, -0.62)) }) end
		table.insert(g, { part(V(1.24, 0.1, 0.1), "15122B", d, CF(0, 0.28, -0.6)) })
		for _, x in { -0.63, 0.63 } do table.insert(g, { part(V(0.08, 0.1, 0.62), "15122B", d, CF(x, 0.26, -0.3)) }) end
	end
	-- вихор
	for i, q in { { 0, 0.66, -0.12, 0.5 }, { -0.28, 0.6, 0.08, 0.2 }, { 0.28, 0.6, 0.08, 0.8 }, { 0, 0.62, 0.3, 0.3 } } do part(V(0.46, 0.5, 0.5), if i % 2 == 0 then "7A2E12" else "93391A", d, CF(q[1], q[2], q[3]) * A(-0.5, 0, (q[1]) * -1)) end
	return d, g
end
local CUP = { { V(0.5, 1.7, 1.7), 0.2, "FFB81F", 1 }, { V(0.8, 0.5, 0.5), 0.75, "FFE27A", 1 }, { V(2, 2, 2), 1.8, "FFB81F" }, { V(1, 2.2, 2.2), 2.35, "FFB81F", 1 }, { V(0.35, 2.5, 2.5), 2.85, "FFE27A", 1 } }
local function trophy(big)
	big = big or 1
	local list = {}
	for _, q in CUP do table.insert(list, { p = MakeRec.part(q[1] * big, CF(), Color3.fromHex(q[3]), set, nil, if q[4] then Enum.PartType.Cylinder else Enum.PartType.Ball), at = CF(0, q[2] * big, 0) * (if q[4] then A(0, 0, pi / 2) else CF()) }) end
	return function(at) for _, q in list do q.p.CFrame = at * q.at end end
end
local function party1(sub) local p = sledge("snow_markhor:normal:70", "sled_start") return p end
local function party2() local p = sledge("night_panther:normal:90", "sled_lava") return p end
-- Поза по словам: чего нет, берётся как сидя.
local function ride(d, party, o)
	o = o or {}
	local at = party:seatFrame()
	if o.stand then -- стоит на санях
		DoubleT.act(d, at * CF(0, (o.up or 0) - 0.4, o.back or 0) * A(0, o.yaw or 0, 0), { hip = o.hip or { 0.1, -0.1 }, knee = o.knee or { 0.15, 0.15 }, arm = o.arm or { 0.1, 0.1 }, fold = o.fold or 0.2, folds = o.folds, lean = o.lean or 0, neck = o.neck or 0, turn = o.turn or 0, twist = o.twist, splay = o.splay or 0.1, wide = o.wide, fall = o.fall })
	else
		at = at * CF(0, 1.6 + (o.up or 0), o.back or 0) * A(0, o.yaw or 0, 0) * A(o.fall or 0, 0, 0)
		DoubleT.act(d, at, { hip = o.hip or { 1.5, 1.5 }, knee = o.knee or { 1.4, 1.4 }, arm = o.arm or { 1.2, 1.2 }, fold = o.fold or 0.3, folds = o.folds, lean = o.lean or 0, neck = o.neck or 0, turn = o.turn or 0, twist = o.twist, splay = o.splay, wide = o.wide })
		d.root.CFrame = at
	end
end
local function arc(d, at, half, tall) local u = (d - at + half) / (2 * half) return if u > 0 and u < 1 then tall * 4 * u * (1 - u) else 0 end
local function block(id, tall, d, x, yaw) return Rig.static(id, tall, on(d, x, -0.3) * A(0, yaw or 0, 0), nil, set) end
-- Хранитель проломил камень: осколки и пыль на его месте.
local function burst(m, hexes, v)
	local at = m:GetPivot() m:PivotTo(CF(0, -300, 0))
	puff(at * CF(0, 4, 0), 16, 3.6, 24)
	for i = 1, 14 do local r = 0.8 + math.random() * 2 chunk(at * CF((math.random() - 0.5) * 10, 1 + math.random() * 6, 0), V(r, r, r), hexes[i % #hexes + 1], V((math.random() - 0.5) * 40, 10 + math.random() * 26, -(v or 40) * (0.6 + math.random() * 0.8)), nil, { low = at.Position.Y }) end
end
local ICE, SWEET = { "7FD3F7", "F4F9FD", "2E63D8" }, { "FF8AC9", "FFF0FA", "8BE0F5" }
if ARG == "kraken" then
	-- проба: как ходит и хватает кракен
	lanes(LINE)
	local k = actor("candy_kraken", 30, CF())
	local moods = { "idle", "run", "grab", "roar", "air", "pin" }
	play(6, function(t, dt) local m = moods[min(6, math.floor(t) + 1)] k.stand(on(LINE + 60, GAP, 0) * A(0, pi * 0.8, 0), m, if m == "run" or m == "grab" then 60 else 0) s.d = LINE end)
elseif ARG == "go" then
	-- Старт: оба с линии, хвастун уходит вперёд первым же рывком.
	lanes(LINE, true)
	local a, b = party1(), party2()
	local me, he = man(), rival()
	local GO = 0.55
	local cup = trophy(2.4)
	play(5, function(t, dt)
		local k = max(0, t - GO)
		local d1, d2 = LINE - 7 + 58 * k * k / (k + 0.5), LINE - 7 + 104 * k * k / (k + 0.35)
		local v1, v2 = if k > 0 then 58 else 0, if k > 0 then 104 else 0
		lane(a, dt, d1, 1, 18, 0, v1, 0, if k > 0 then "run" else "idle") lane(b, dt, d2, 2, -18, 0, v2, 0, if k > 0 then "run" else "idle")
		cup(on(LINE + 4, GAP / 2, 4.6 + 0.5 * sin(t * 3)) * A(0, t * 1.5, 0))
		local jerk = exp(-k * 5) * min(1, k * 12)
		ride(me, a, { lean = 0.35 * hill(t, 0.1, 0.4, 0.7, 1.2) - 0.3 * jerk, turn = -0.9 * hill(t, 1.3, 1.6, 2.6, 3) })
		ride(he, b, { lean = 0.3 * hill(t, 0.1, 0.4, 0.6, 0.9) - 0.3 * jerk, turn = 1.9 * hill(t, 1.0, 1.3, 9, 10), twist = 0.7 * hill(t, 1.0, 1.3, 9, 10), arm = { mix(1.2, 2.7 + 0.35 * sin(t * 15), hill(t, 1.1, 1.4, 9, 10)), 1.2 }, wide = { 0.25, 0 } })
		if k > 0 and k < 1 and math.floor(t * 60) % 5 == 0 then for _, q in { { d1, 15 }, { d2, GAP - 15 } } do puff(on(q[1] - 4, q[2], 1), 5, 2.4, 18) end end
		s.d, s.x = d1, 15
	end)
elseif ARG == "show" then
	-- Хвастун на своей дорожке: едет спиной вперёд и машет, позирует стоя, лежит. Препятствия перелетает не глядя.
	lanes(LINE)
	local b = party2()
	local he = rival()
	local V0 = 92
	local kr = actor("candy_kraken", 30, CF())
	local B1, B2 = LINE + V0 * 4.7, LINE + V0 * 8.6
	local m1, m2 = block("candy_o1", 10, B1, GAP + 1, 0.2), block("candy_o1", 7, B2, GAP, 1)
	cue(4.7 + 62 / V0, function() burst(m1, SWEET, 60) end) cue(8.6 + 62 / V0, function() burst(m2, SWEET, 60) end)
	play(10.4, function(t, dt)
		local d = LINE + V0 * t
		local y = arc(d, B1, 34, 13) + arc(d, B2, 34, 13)
		lane(b, dt, d, 2, 0, y, V0, 0, "run")
		if t < 3.1 then -- спиной вперёд, машет двумя руками
			local w = sin(t * 14)
			ride(he, b, { yaw = pi, arm = { 2.75 + 0.3 * w, 2.75 - 0.3 * w }, wide = { 0.3, 0.3 }, lean = 0.1 + 0.06 * sin(t * 7), neck = 0.12, turn = 0.25 * sin(t * 3) })
		elseif t < 6.7 then -- стоит, качает бицепсы: левый, правый, оба
			local up = ease((t - 3.1) / 0.3)
			local k = math.floor((t - 3.3) / 0.62) % 3
			local bump = sin(clamp(((t - 3.3) % 0.62) / 0.24, 0, 1) * pi)
			local L, R = k == 0 or k == 2, k == 1 or k == 2
			ride(he, b, { stand = true, yaw = pi + 0.25 * sin(t * 2.2), up = -0.8 * (1 - up), hip = { 0.15 + 0.5 * bump * 0.4, -0.1 + 0.2 * bump }, knee = { 0.2 + 0.3 * bump, 0.2 + 0.3 * bump }, arm = { if L then 1.5 else 0.4, if R then 1.5 else 0.4 }, wide = { if L then 1.25 else 0.5, if R then 1.25 else 0.5 }, folds = { if L then 1.9 + 0.25 * bump else 1.2, if R then 1.9 + 0.25 * bump else 1.2 }, neck = 0.1, turn = if L and not R then 0.5 elseif R and not L then -0.5 else 0 })
		else -- лежит, руки за головой, нога качается
			local down = ease((t - 6.7) / 0.35)
			ride(he, b, { fall = 1.15 * down, up = 0.1, back = -0.6 * down, hip = { 0.95, 0.35 }, knee = { 1.75, 0.35 + 0.12 * sin(t * 6) }, arm = { 2.6, 2.6 }, wide = { 0.75, 0.75 }, fold = 2.2, neck = -0.45 * down })
		end
		kr.stand(on(d - 62, GAP, 0.7 * abs(sin(t * 5))), "run", V0)
		s.d, s.x, s.y = d, GAP, y
	end)
elseif ARG == "ours" then
	-- Наш едет ровно: прыжок, объезд, прыжок. Йети за спиной сносит то, что он перепрыгнул.
	lanes(LINE)
	local a = party1()
	local me = man()
	local V0 = 60
	local yeti = actor("yeti_king", 26, CF())
	local list = { { 1.5, 0, "snow_o1", "hop" }, { 3.1, 11, "snow_o2" }, { 4.1, -11, "snow_o1" }, { 5.6, 0, "snow_o2", "hop" } }
	for i, q in list do
		local m = block(q[3], 9, LINE + V0 * q[1], q[2], i * 0.7)
		cue(q[1] + 40 / V0, function() burst(m, ICE, 40) end)
	end
	yeti.foot = function(at) puff(at, 3, 3, 12) end
	play(7.4, function(t, dt)
		local d = LINE + V0 * t
		local function xAt(t) return -9 * hill(t, 2.5, 3.0, 3.35, 3.85) + 9 * hill(t, 3.4, 3.95, 4.3, 4.9) end
		local x = xAt(t)
		local y = arc(d, LINE + V0 * 1.5, 24, 11) + arc(d, LINE + V0 * 5.6, 24, 11)
		lane(a, dt, d, 1, x, y, V0, (xAt(t + 0.02) - x) / 0.02, "run")
		ride(me, a, { lean = 0.14 + 0.35 * (if y > 0 then 1 - y / 11 else 0) * 0.6, arm = { 1.25, 1.25 }, twist = -0.02 * (xAt(t + 0.05) - x) * 4, neck = 0.05, turn = -0.5 * hill(t, 4.6, 4.9, 5.2, 5.4) })
		yeti.stand(on(d - 38, xAt(t - 0.35) * 0.7, 0), if t > 4.2 and t < 5.2 then "grab" else "run", V0)
		s.d, s.x, s.y = d, x, y
	end)
elseif ARG == "crash" then
	-- Хвастун машет назад и не видит стену. Удар, тишина, хранитель ложится сверху.
	lanes(LINE + 200)
	local W = LINE + 500 -- стена
	local V0, HIT = 92, 3.4
	local b = party2()
	local he, glass = rival()
	local kr = actor("candy_kraken", 30, CF())
	local wall = {}
	for i = -2, 2 do table.insert(wall, block(if i % 2 == 0 then "candy_o1" else "candy_o2", if i % 2 == 0 then 22 else 25, W + 11, GAP + i * 10.5, i * 0.8 + 0.3)) end
	local STOP, BX = W - 34, 11 -- зверь затормозил у самой стены
	local far = V(GAP + 3, 0, 0)
	cue(HIT + 0.3, function() SoundRec.play("smash", 0.7, 1.4) for _, x in { -9, 7 } do puff(on(W - 3, GAP + x, 11), 9, 3, 24) end
		for i = 1, 12 do local r = 0.6 + math.random() * 1 chunk(on(W - 2, GAP + (if i % 2 == 0 then 9 else -13) + math.random() * 5, 6 + math.random() * 10), V(r, r, r), SWEET[i % 3 + 1], V((math.random() - 0.5) * 34, 8 + math.random() * 22, 10 + math.random() * 24), nil, { low = on(W, GAP, 0).Position.Y }) end
		for _, g in glass do g[2]:Destroy() local p = g[1] chunks[#chunks + 1] = { p = p, at = p.CFrame, v = V(5, 26, 14), w = V(6, 5, 3), low = on(W, GAP, 0).Position.Y, r = 0.1 } p.Anchored = true p.Parent = set end end)
	local FLY, SIT = HIT + 0.42, W - 24 -- где сел в снег
	local COVER = 6.6
	cue(COVER + 0.3, function() SoundRec.play("smash", 0.5, 1.6) puff(on(SIT + 6, GAP - 7, 1), 30, 4.4, 30) end)
	play(9.6, function(t, dt)
		local d = if t < HIT then STOP - V0 * (HIT - t) else STOP - 2.2 * (1 - exp(-(t - HIT) * 9))
		lane(b, dt, d, 2, BX, 0, if t < HIT then V0 else 0, 0, if t < HIT then "run" else "idle")
		if t < HIT then
			local w = sin(t * 13)
			ride(he, b, { yaw = pi, arm = { 2.75 + 0.35 * w, 2.75 - 0.35 * w }, wide = { 0.35, 0.35 }, lean = 0.12, neck = 0.12, turn = 0.2 * sin(t * 3) })
		else
			-- перелетел спиной вперёд, стукнулся о стену, сполз и сел
			local k = t - HIT
			local seatAt = b:seatFrame().Position
			local hitAt, ground = on(W - 3.2, GAP - 1, 12).Position, on(SIT + 14, GAP - 7, 0.0).Position
			local u = clamp(k / 0.3, 0, 1)
			local pos
			if k < 0.3 then pos = seatAt:Lerp(hitAt, u) + V(0, 5 * sin(pi * u), 0)
			elseif k < 0.95 then pos = hitAt - V(0, 0.8 * ease((k - 0.5) / 0.45), 0)
			else local f = clamp((k - 0.95) / 0.42, 0, 1) pos = (hitAt - V(0, 0.8, 0)):Lerp(ground, f) * V(1, 0, 1) + V(0, mix(hitAt.Y - 0.8, ground.Y, f * f), 0) end
			local face = CF(pos) * on(W, GAP, 0).Rotation * A(0, pi, 0) -- лицом назад, туда, откуда едет наш
			local hold, sat = 1 - ease((k - 0.95) / 0.3), ease((k - 1.1) / 0.3)
			local star = min(1, k / 0.15) * hold
			local up = ease((t - 5.3) / 0.35) -- поднял голову: над ним тень
			local daze = hill(k, 1.3, 1.5, 1.9, 2.2)
			DoubleT.act(he, face * CF(0, -2.2 * star, 0.2 * star), { hip = { 0.1 * star + 1.5 * sat, 0.1 * star + 1.5 * sat }, knee = { 0.2 * star + 0.25 * sat, 0.2 * star + 0.25 * sat }, arm = { mix(0.5, 2.6, star), mix(0.5, 2.6, star) }, wide = { 0.95 * star + 0.35 * sat, 0.95 * star + 0.35 * sat }, fold = 0.25, lean = -0.05 * star + 0.1 * sat, neck = 0.12 * star + 0.55 * up + 0.12 * daze * sin(t * 9), turn = 0.35 * daze * sin(t * 7), hop = 0 })
		end
		-- кракен подъехал, навис, лёг
		local kd = W - 24 - 14 - (if t < 4.4 then 62 + V0 * max(0, 3.6 - t) * 0.9 else 62 * (1 - ease((t - 4.4) / 1.6)))
		local lay = ease((t - COVER) / 0.34)
		kr.stand(on(kd + 22 * lay, GAP - 9 * ease((t - 4.4) / 1.6), 16 * sin(pi * clamp((t - COVER + 0.35) / 0.7, 0, 1)) - 4 * lay), if t < 4.6 then "run" elseif t < COVER - 0.35 then "roar" else "pin", if t < 4.6 then V0 else 20 * (1 - ease((t - 5.4) / 0.5)))
		s.d, s.x = if t < HIT then d else W - 16, GAP
	end)
elseif ARG == "pass" then
	-- Наш проезжает мимо. Рядом лежит хранитель, из-под него торчит хвастун.
	lanes(LINE + 200)
	local W = LINE + 500
	local b = party2()
	local he = rival(true)
	local a = party1()
	local me = man()
	local kr = actor("candy_kraken", 30, CF())
	local yeti = actor("yeti_king", 26, CF())
	for i = -2, 2 do block(if i % 2 == 0 then "candy_o1" else "candy_o2", if i % 2 == 0 then 22 else 25, W + 11, GAP + i * 10.5, i * 0.8 + 0.3) end
	local V0, AT = 60, 3.2 -- поравнялись
	play(6, function(t, dt)
		local d = W - 20 + V0 * (t - AT)
		lane(b, dt, W - 36.2, 2, 11, 0, 0, 0, "idle")
		lane(a, dt, d, 1, 10, 0, V0, 0, "run")
		local near = hill(t, AT - 0.9, AT - 0.5, AT + 0.5, AT + 0.8)
		ride(me, a, { turn = -1.3 * near, twist = -0.3 * near, arm = { 1.2, mix(1.2, 2.5 + 0.3 * sin(t * 12), hill(t, AT - 0.7, AT - 0.4, AT + 0.6, AT + 0.8)) }, wide = { 0, 0.35 }, lean = 0.1 })
		-- лежит на животе лицом вперёд, провожает взглядом
		local yaw = keyed({ { 0, 0 }, { 1.2, 0 }, { 1.6, 0.9 }, { AT + 0.1, 0.8 }, { AT + 0.8, -0.1 }, { 9, -0.1 } }, t)
		DoubleT.act(he, on(W - 27, GAP - 10, 0.55) * A(0, 0, 0), { fall = 1.42, hip = { 0, 0 }, knee = { 0, 0 }, arm = { 2.3, 2.5 }, wide = { 0.45, 0.55 }, fold = 0.5, lean = -0.12, neck = 0.95 - 0.35 * ease((t - AT - 1.1) / 0.4), turn = yaw })
		kr.stand(on(W - 45, GAP - 5, -4) * A(0, -0.1, 0), "pin", 0)
		yeti.stand(on(d - 40, 3, 0), "run", V0)
		s.d, s.x = d, 10
	end)
elseif ARG == "cup" then
	lanes(LINE)
elseif ARG == "again" then
	-- Снова у линии. Хвастун в конфетной крошке показывает вперёд: ещё раз.
	lanes(LINE, true)
	local a, b = party1(), party2()
	local me, he = man(), rival(true)
	local cup, prize = trophy(), trophy(2.4)
	for i = 1, 9 do local p, w = part(V(0.34, 0.3, 0.3) * (0.8 + 0.1 * (i % 4)), SWEET[i % 3 + 1], he, CF(0.62 * sin(i * 2.1), 0.1 + 0.5 * cos(i * 1.7), 0.62 * cos(i * 2.1))) end
	play(6, function(t, dt)
		lane(a, dt, LINE - 7, 1, 18, 0, 0, 0, "idle") lane(b, dt, LINE - 7, 2, -18, 0, 0, 0, "idle")
		local ask, look = hill(t, 1.75, 2.0, 9, 10), hill(t, 1.4, 1.6, 9, 10)
		local nod = hill(t, 3.3, 3.5, 4.0, 4.2) * sin((t - 3.3) * 15)
		if t < 0.05 then for _, q in { -9, 9 } do FxRec.burst(on(LINE - 4, 18 + q, 6), 40, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 1.3, life = 1.6, speed = 34, gravity = 28 }) end end
		ride(he, b, { turn = 1.1 * look * (1 - ease((t - 4.4) / 0.3)), twist = 0.3 * look, arm = { 1.2, mix(1.2, 1.55 + 0.35 * abs(sin(t * 5)) * hill(t, 2.0, 2.1, 3.0, 3.2), ask) }, fold = mix(0.3, 0.02, ask), neck = 0.05 - 0.1 * hill(t, 0, 0.1, 0.4, 0.7), lean = 0.3 * ease((t - 4.7) / 0.4) })
		ride(me, a, { turn = -1.1 * hill(t, 1.5, 1.7, 4.2, 4.5), twist = -0.3 * hill(t, 1.5, 1.7, 4.2, 4.5), neck = 0.12 * nod, arm = { 1.2, 1.2 }, lean = 0.35 * ease((t - 4.7) / 0.4) })
		local show = 1 - ease((t - 1.35) / 0.1)
		if t < 1.4 then ride(me, a, { stand = true, arm = { 2.85, 2.85 }, fold = 0.3, neck = 0.25, up = 0.5 * abs(sin(t * 7)), yaw = -0.5, hip = { 0.1, 0.1 }, knee = { 0.2, 0.2 } }) end
		local at = if t < 1.4 then me.root.CFrame * CF(0, 2.5, -0.5) else a:seatFrame() * CF(0, 1.0, 3.4)
		cup(if t < 4.35 then at else on(LINE, 0, -60)) prize(if t < 4.35 then on(LINE, 0, -60) else on(LINE + 4, GAP / 2, 4.6 + 0.5 * sin((t - 5.9) * 3)) * A(0, (t - 5.9) * 1.5, 0))
		s.d, s.x = LINE - 7, 18
	end)
end
return tapeOut()
