-- «His side of the story»: погоня глазами йети (docs/tiktok10.md, 07). ARG: nest, wall, ramp, bell, gate, home, down.
--PLAY
local CREW = "sun_lion:normal:40"
local PLACE = 1500
-- Логово у дороги: пещера за спиной, гнездо под носом, морда к дороге и вперёд по ней.
local NEST = V(-0.5, 1.7, -17.5)
local function lair()
	TV.clearing(PLACE - 90, PLACE + 90, 84, 74)
	local B = on(PLACE, 84, -2.4) * A(0, 0.9, 0)
	Rig.static("cave", nil, B * CF(0, 0, 30), nil, set)
	Rig.static("nest", 2.6, B * CF(NEST), nil, set)
	for _, q in { { 0, 0, 0, 13 }, { 2.4, -0.3, -1, 11 }, { -2.6, -0.4, 0.8, 11 } } do MakeRec.part(V(q[4], 4, q[4] * 0.86), B * CF(NEST.X + q[1], q[2] - 0.1, NEST.Z + q[3]), Color3.fromHex("EEF5FC"), set, nil, Enum.PartType.Ball) end -- кочка под гнездом
	for _, q in { { "snow_b", 38, -6, 0.4 }, { "snow_a", -40, 4, 1.2 }, { "snow_c", -30, -20, 2 }, { "snow_bit2", 15, -31, 1 }, { "snow_bit1", -17, -33, 2 }, { "snow_a", 56, 14, 0 } } do Rig.static(q[1], nil, B * CF(q[2], 0, q[3]) * A(0, q[4], 0), nil, set) end
	return B
end
local function eggAt(B, side) return B * CF(NEST + V(side * 1.9, 0.9, 0)) * A(0, pi + side * 0.3, side * -0.12) end
local function breath(yeti, n, size, speed) puff(yeti.rig:node("Head") * CF(0, -3.4, -7.4) * A(-pi / 2 - 0.3, 0, 0), n, size, speed, { spread = 16, gravity = 0, life = 1.3 }) end
-- Шапка снега, что свалилась с ёлки: держится на голове до конца истории.
local function cap()
	local list = {}
	for _, q in { { 0, 4.2, -2.8, 7.4 }, { 2.7, 3.9, -3.4, 5 }, { -2.8, 3.8, -3.2, 5.4 }, { 0.4, 6.2, -1.8, 5 }, { -0.6, 3.9, -5, 4 } } do
		local p = MakeRec.part(V(q[4], q[4] * 0.72, q[4]), CF(0, -300, 0), Color3.fromHex(if #list % 2 == 0 then "FFFFFF" else "EAF3FB"), set, nil, Enum.PartType.Ball)
		table.insert(list, { p = p, at = V(q[1], q[2], q[3]) })
	end
	return function(head, k, down)
		for _, q in list do q.p.CFrame = if k > 0 then head * CF(q.at + V(0, 0, -(down or 0) * 1.6) - V(0, (down or 0) * 3.2, 0)) else CF(0, -300, 0) end
	end
end
local function king(B)
	local yeti = actor("yeti_king", 26, B)
	return yeti, yeti.rig.anim
end
if ARG == "nest" then
	stage(1, PLACE)
	local B = lair()
	local yeti, an = king(B)
	local one, two = Rig.new("egg_snow", 4.6), Rig.new("egg_snow", 4.6)
	two:place(eggAt(B, -1))
	local thief = man()
	yeti.stand(B, "sleep")
	an.crouch = 1
	local party = sledge(CREW, "sled_husky")
	local rider = man()
	party.loot = Rig.new("egg_snow", 4)
	local pat = function(t) return hill(t, 3.3, 3.55, 3.6, 3.78) + 0.8 * hill(t, 3.85, 4.0, 4.02, 4.16) + 0.7 * hill(t, 4.2, 4.32, 4.34, 4.46) end
	yeti.a.hand = function(t)
		local go = hill(t, 3.0, 3.4, 7.9, 8.2)
		return {
			ArmL = { to = B * V(-8.5, 0, -12.5), turn = -0.5, w = 1 - ease((t - 7.9) / 0.3) },
			ArmR = { to = B * V(mix(9.5, 3.6, go), 4.6 * pat(t), mix(-11, -13.6, go)), tilt = -0.5 * pat(t), turn = 0.45, w = 1 - ease((t - 7.9) / 0.3) },
		}
	end
	an.tweak = function(o, foot)
		local t = now
		local up, down, asleep = hill(t, 6.1, 6.7, 7.9, 8.2), hill(t, 5.35, 5.6, 5.95, 6.3), 1 - ease((t - 4.95) / 0.4)
		local lean = hill(t, 3.0, 3.4, 5, 5.5)
		o.slide -= 0.06 * lean
		o.roll -= 0.05 * lean
		o.pitch -= 0.24 * lean
		o.neck += 0.16 * lean
		o.pitch -= 0.1 * asleep
		o.neck += 0.35 * up - 0.16 * down - 0.2 * asleep
		o.head += 0.12 * up - 0.3 * down - 0.05 * asleep
		o.look += -0.55 * up - 0.14 * down
		o.tilt += 0.16 * hill(t, 6.6, 6.9, 7.6, 7.9) + 0.12 * asleep
	end
	cue(1.0, function() breath(yeti, 8, 1.8, 12) end)
	cue(6.95, function() breath(yeti, 7, 2, 8) end)
	for i, at in { 3.77, 4.15, 4.45 } do cue(at, function() puff(B * CF(3.6, 4, -17.5), 6, 1.5, 9) SoundRec.play("step", 0.6, 0.6 - 0.1 * i) end) end
	play(10, function(t, dt)
		local up, squat = ease((t - 0.55) / 0.7), 1 - ease((t - 0.55) / 0.6)
		local step = 0.75 * (1 - ease((t - 1.9) / 0.4))
		local stand, face = B * V(1.8, step, NEST.Z - 4.9), B * V(1.4, step, NEST.Z)
		if t < 1.75 then
			local fear = if t > 1.0 and t < 1.6 then sin(t * 70) * 0.03 else 0
			DoubleT.act(thief, CFrame.lookAt(stand, face) * CF(fear, 0, 0), { hip = { 1.45 * squat + 0.1, 1.45 * squat + 0.1 }, knee = { 2.2 * squat + 0.12, 2.2 * squat + 0.12 }, arm = { mix(1.0, OVER, up), mix(1.0, OVER, up) }, fold = mix(0.9, 0.12, up), lean = 0.5 * squat, neck = 0.2 * squat + 0.35 * hill(t, 1.0, 1.1, 1.6, 1.75) })
			one:place(eggAt(B, 1):Lerp(aloft(thief, 0), up) * CF(0, 0, -0.9 * sin(pi * up)))
		elseif t < 6 then
			local way = max(0, 6.2 * (t - 1.75) - 0.6 * sin((t - 1.75) * 2 * pi / 0.63))
			local dir = CFrame.lookAt(stand, B * V(-8, step, -60))
			local at = CFrame.lookAt(stand, face):Lerp(dir * A(0, 0.01, 0), ease((t - 1.75) / 0.35))
			tiptoe(thief, CF(stand) * CF(dir.LookVector * way) * at.Rotation, way / 3.9, { over = true, turn = 1.1 * hill(t, 2.5, 2.7, 3.2, 3.4) })
			one:place(aloft(thief, 0.06 * sin(t * 9)))
		else thief.root.CFrame = CF(0, -300, 0) one:place(CF(0, -300, 0)) end
		an.awake = ease((t - 4.95) / 0.35)
		an.crouch = 1 - 0.5 * an.awake
		if t > 8.0 then
			an.crouch = 0.5 * (1 - ease((t - 8) / 0.4))
			yeti.stand(B * A(0, -0.35 * ease((t - 8.0) / 0.5), 0) * CF(0, 0, -30 * max(0, t - 8.35) ^ 1.4), if t > 8.35 then "run" else "idle", 40)
		end
		party:update(dt, PLACE + 95 + 44 * max(0, t - 5.6), 0, 0, 44, 0, "run")
		seat(rider, party)
	end)
elseif ARG == "wall" then
	-- Стена с лазом: сани проскочили, лоб нет.
	local W = 2100
	stage(1, W)
	local B = on(W, 0, 0)
	local wall = {}
	local function brick(id, tall, x, y, yaw, lie) local at = B * CF(x, y, 0) * A(0, yaw, 0) * (if lie then A(0, pi / 2, 0) else CF()) table.insert(wall, { m = Rig.static(id, tall, at, nil, set), at = at, x = x, y = y }) end
	brick("snow_o1", 21, 17.5, -0.4, 0.3) brick("snow_o1", 21, -17.5, -0.4, 2.7) brick("snow_o2", 17, 33, -2, 0.9) brick("snow_o2", 17, -33, -2, 2.1)
	brick("snow_side", 8, 0, 16.2, 0, true) brick("snow_side", 6.5, 3, 22, 0.12, true) brick("snow_side", 6, -14, 20.4, -0.1, true) brick("snow_side", 6, 17, 20.6, 0.2, true)
	local yeti, an = king(B)
	local party = sledge(CREW, "sled_husky")
	local rider = man()
	party.loot = Rig.new("egg_snow", 4)
	local HIT, STOP = 2.2, 17.5 -- секунда удара и где в этот миг тело
	local FALL = HIT + 1.75
	yeti.a.hand = function(t) return nil end
	an.tweak = function(o, foot)
		local t = now - HIT
		if t < 0 then return end
		local bang, daze = exp(-t * 7), hill(t, 0.05, 0.3, 1.5, 1.75)
		o.slide += -0.06 * bang + 0.05 * daze
		o.neck += 0.5 * bang + 0.12 * daze
		o.head += -0.35 * bang + 0.1 * daze
		o.pitch += 0.12 * daze - 0.12 * bang
		o.look += 0.35 * daze * sin(t * 6.5) o.tilt += 0.3 * daze * sin(t * 6.5 - 0.9)
		o.roll += 0.05 * daze * sin(t * 6.5 - 1.4)
		o.blink = t < 0.12
	end
	cue(HIT, function()
		SoundRec.play("smash", 0.5, 1.5)
		puff(B * CF(0, 14, 3), 26, 3.4, 24) puff(B * CF(-14, 21, 0), 12, 3, 12) puff(B * CF(14, 21, 0), 12, 3, 12)
		for i = 1, 16 do local r = 0.8 + math.random() * 1.6 chunk(B * CF((math.random() - 0.5) * 24, 15 + math.random() * 7, 5), V(r, r, r), if i % 3 == 0 then "7FD3F7" else "F4F9FD", V((math.random() - 0.5) * 24, 6 + math.random() * 18, 8 + math.random() * 22), nil, { low = B.Position.Y }) end
	end)
	play(6, function(t, dt)
		-- разгон прямо в стену, удар, отскок на полшага
		local z = if t < HIT then STOP + 58 * (HIT - t) else STOP + 3.2 * (1 - exp(-(t - HIT) * 6)) + 2.5 * ease((t - HIT - 0.55) / 0.5)
		yeti.stand(B * CF(0, 0, z), if t < HIT then "run" else "idle", 58)
		yeti.body.want.sit = if t > HIT + 0.5 and t < FALL + 0.7 then 1 else 0
		yeti.a.still = if t > HIT and t < HIT + 0.3 then 0 else yeti.a.still
		-- стена дрогнула, постояла и рухнула от него
		for i, q in wall do
			local k = t - HIT
			local shiver = if k > 0 then 0.05 * exp(-k * 6) * sin(k * 60 + i) else 0
			local lag = 0.05 * (i % 3) + 0.012 * abs(q.x)
			local tip = clamp((t - FALL - lag) / 0.62, 0, 1)
			local a = -(pi / 2) * tip * tip
			local bounce = if tip >= 1 then 0.09 * exp(-(t - FALL - lag - 0.62) * 9) * abs(sin((t - FALL - lag - 0.62) * 16)) else 0
			local foot = B * CF(q.x, 0, -3)
			q.m:PivotTo(foot * A(a + bounce + shiver + 0.05 * hill(t, HIT + 0.9, HIT + 1.7, 90, 91), 0, 0) * foot:Inverse() * q.at)
			if tip >= 1 and not q.down then q.down = true puff(foot * CF(0, 1, -12), 16, 4.4, 26) SoundRec.play("smash", 0.55, 0.9) end
		end
		local d = W + 58 * (t - 0.95)
		party:update(dt, d, 0, 0, 58, 0, "run")
		seat(rider, party, { turn = pi * 0.75 * hill(t, 1.7, 2.0, 3.0, 3.3), twist = 0.5 * hill(t, 1.7, 2.0, 3.0, 3.3) })
		s.d = min(d, W + 60)
	end)
elseif ARG == "ramp" then
	-- Трамплин: сани взлетели, под ним лёд лопнул. Плюхнулся на живот и проехал носом по снегу.
	local W = 2500
	stage(1, W)
	local B = on(W, 0, 0)
	local Track, Bal = require(Shared.Track), require(Shared.Balance)
	local ramp = Rig.static("ramp", nil, B * CF(0, -0.2, 0), nil, set)
	local yeti, an = king(B)
	local party = sledge(CREW, "sled_husky")
	local rider = man()
	party.loot = Rig.new("egg_snow", 4)
	local STEP = 2.35 -- лапы на трамплине, лёд лопнул
	local V0 = 52
	local FLOP = STEP + 0.42
	local function body(t) -- где тело вдоль дороги: до удара бежит, потом летит вперёд и тормозит животом
		if t < FLOP then return 4 - V0 * (t - STEP) end
		local k = t - FLOP
		return 4 - V0 * 0.42 - 30 * (1 - exp(-k * 2.6))
	end
	yeti.a.hand = function(t)
		local k = ease((t - STEP - 0.12) / 0.25)
		if k <= 0 then return nil end
		local at = B * CF(0, 0, body(t))
		return { ArmL = { to = at * V(-16, 0.6, -13), w = k, turn = 0.7, tilt = -0.2 }, ArmR = { to = at * V(16, 0.6, -14), w = k, turn = -0.7, tilt = -0.2 }, LegL = { to = at * V(-8, 0, 13), w = k, tilt = -0.8 }, LegR = { to = at * V(8, 0, 13.5), w = k, tilt = -0.8 } }
	end
	an.tweak = function(o, foot)
		local t = now - STEP
		if t < 0 then return end
		local fall, flat = hill(t, 0, 0.3, 0.42, 0.6), ease((t - 0.2) / 0.25)
		local peek = ease((t - 1.75) / 0.3)
		o.lift -= 0.235 * flat
		o.pitch += 0.22 * fall - 0.05 * flat
		o.neck += 0.4 * fall - 0.42 * flat * (1 - 0.75 * peek)
		o.head += 0.3 * fall + 0.06 * flat + 0.1 * peek
		o.jaw -= 0.7 * fall
		o.tilt += 0.1 * flat + 0.12 * peek
		o.blink = t > 0.42 and t < 1.5
	end
	cue(STEP, function()
		SoundRec.play("smash", 0.7, 1.2)
		for i = 1, 26 do local r = 1 + math.random() * 2.6 chunk(B * CF((math.random() - 0.5) * 34, 1 + math.random() * 3, (math.random() - 0.5) * 14), V(r * 1.6, r * 0.5, r), if i % 3 == 0 then "5FD0F5" elseif i % 3 == 1 then "BFE6FA" else "F4F9FD", V((math.random() - 0.5) * 40, 16 + math.random() * 26, -10 - math.random() * 30), nil, { low = B.Position.Y }) end
		puff(B * CF(0, 2, 0), 24, 4, 26)
	end)
	cue(FLOP, function() SoundRec.play("smash", 0.45, 1.5) puff(B * CF(0, 1, body(FLOP) - 14), 40, 5, 40) puff(B * CF(-14, 1, body(FLOP)), 16, 4, 30) puff(B * CF(14, 1, body(FLOP)), 16, 4, 30) end)
	for i = 1, 11 do cue(FLOP + i * 0.07, function() puff(B * CF((i % 3 - 1) * 5, 1, body(now) - 19), 7, 3.6 - 0.2 * i, 22 - i) end) end
	cue(FLOP + 1.75, function() breath(yeti, 9, 2.2, 12) end)
	local pile = {}
	for i = 1, 9 do pile[i] = MakeRec.part(V(5, 3.2, 4), CF(0, -300, 0), Color3.fromHex(if i % 2 == 0 then "FFFFFF" else "EAF3FB"), set, nil, Enum.PartType.Ball) end
	play(5.4, function(t, dt)
		local z = body(t)
		yeti.stand(B * CF(0, 0, z), if t < STEP + 0.1 then "run" else "idle", V0)
		-- лёд уходит вниз и ломается пополам
		local k = t - STEP
		if k > 0 then ramp:PivotTo(B * CF(0, -0.2 - 7 * ease(k / 0.3), 0) * A(-0.25 * ease(k / 0.3), 0, 0)) end
		-- вал снега перед носом растёт, пока он едет
		local g = ease((t - FLOP) / 0.8)
		for i, p in pile do if t > FLOP then local x = (i - 5) * 2.7 p.Size = V(5.4, 3.6, 4.6) * (0.35 + 0.65 * g) * (1 - 0.05 * abs(i - 5)) p.CFrame = B * CF(x, 0.3 * g, z - 20.5 + 0.12 * x * x * 0.4) * A(0, i, 0) end end
		-- сани: взлёт с кромки, дальше уносятся
		local d = W + V0 * (t - 1.0)
		local fly = d - W - 7
		local y = if fly < -13 then 0 elseif fly < 0 then 6 * (fly + 13) / 13 elseif fly < 62 then 6 * (1 - fly / 62) + 4 * 11 * (fly / 62) * (1 - fly / 62) else 0
		party:update(dt, d, 0, y, V0, 0, "run")
		seat(rider, party, { arm = if fly > 0 and fly < 60 then { 2.8, 2.8 } else nil })
		s.d = min(d, W + 60)
	end)
elseif ARG == "bell" then
	-- Почти достал: лапа тянется к яйцу, сани вильнули, лапа хлопнула воздух, а ёлка сбросила снег ему на голову.
	local W = 2900
	stage(1, W)
	local B = on(W, 0, 0)
	TV.clearing(W - 40, W + 120, 40, 22)
	local TREE = V(25, 0, -20)
	local treeAt = B * CF(TREE + V(6, -1, 0))
	local tree = Rig.static("snow_a", 34, treeAt, nil, set)
	local yeti, an = king(B)
	local party = sledge(CREW, "sled_husky")
	local rider = man()
	party.loot = Rig.new("egg_snow", 4)
	local hat = cap()
	local SWIPE, DROP = 2.4, 3.35
	local V0 = 46
	local function sledD(t) return V0 * (t - 1.75) + (if t > SWIPE - 0.1 then 30 * (t - SWIPE + 0.1) ^ 2 else 0) end
	local function sledX(t) return 5 * ease((t - 0.8) / 0.7) - 15 * ease((t - SWIPE + 0.32) / 0.45) end
	local function bodyAt(t)
		local d = if t < SWIPE then sledD(t) - 30 - 6 * (1 - ease((t - 0.6) / 1.2)) else sledD(SWIPE) - 30 + 9 * (1 - exp(-(t - SWIPE) * 5))
		return V(5 * ease((t - 0.9) / 0.9) + 3 * ease((t - SWIPE) / 0.4), 0, -d)
	end
	yeti.a.hand = function(t)
		local at = B * CF(bodyAt(t))
		local reach = ease((t - 1.2) / 0.5) * (1 - ease((t - SWIPE - 0.35) / 0.35))
		if reach <= 0 then return nil end
		local clap = ease((t - SWIPE + 0.06) / 0.16)
		return { ArmR = { to = at * V(mix(5, 14, clap), mix(9 + 1.2 * sin(t * 13), 2.5, clap), mix(-20.5, -19, clap)), tilt = mix(0.5, -0.4, clap), w = reach } }
	end
	an.tweak = function(o, foot)
		local t = now
		local want, sad = hill(t, 1.0, 1.5, SWIPE, SWIPE + 0.15), ease((t - SWIPE - 0.25) / 0.3)
		o.neck += 0.08 * want o.head -= 0.1 * want o.tilt += 0.16 * want
		o.look += 0.45 * hill(t, SWIPE + 0.2, SWIPE + 0.4, DROP - 0.25, DROP - 0.1) * -1
		local bonk = if t > DROP then exp(-(t - DROP) * 5) else 0
		o.neck -= 0.55 * bonk + 0.1 * ease((t - DROP) / 0.3)
		o.head -= 0.1 * bonk
		o.lift -= 0.07 * bonk
		o.look += 0.0 * sad
	end
	local lump = {}
	for i = 1, 5 do local r = ({ 8, 5.4, 5.6, 5, 4.6 })[i] lump[i] = { p = MakeRec.part(V(r, r * 0.8, r), CF(0, -300, 0), Color3.fromHex(if i % 2 == 0 then "EAF3FB" else "FFFFFF"), set, nil, Enum.PartType.Ball), at = V(({ 0, 3, -3, 1, -1.5 })[i], ({ 0, 1, 0.6, 2.6, -1.8 })[i], ({ 0, -1, 1, 1.4, 0.4 })[i]) } end
	cue(SWIPE + 0.1, function() SoundRec.play("land", 0.8, 0.9) puff(B * CF(bodyAt(SWIPE)) * CF(13, 1, -20), 16, 3, 22) end)
	cue(DROP, function() SoundRec.play("smash", 1, 0.8) local h = yeti.rig:node("Head") puff(h.Position + V(0, 5, 0), 26, 3, 20) for i = 1, 9 do local r = 1 + math.random() * 1.6 chunk(CF(h.Position + V(0, 5, 0)), V(r, r, r), "F4F9FD", V((math.random() - 0.5) * 34, 6 + math.random() * 12, (math.random() - 0.5) * 34), nil, { low = B.Position.Y, ball = true }) end end)
	play(6, function(t, dt)
		yeti.stand(B * CF(bodyAt(t)), if t < SWIPE + 0.15 then "run" else "idle", V0)
		local k = t - SWIPE - 0.12
		tree:PivotTo(treeAt * A(0.07 * exp(-max(0, k) * 2.2) * sin(max(0, k) * 17), 0, 0.05 * exp(-max(0, k) * 2) * sin(max(0, k) * 13)))
		local head = yeti.rig:node("Head")
		if t > DROP - 0.5 and t < DROP then
			local u = (t - DROP + 0.5) / 0.5
			local to = head.Position + V(0, 5, 0)
			for _, q in lump do q.p.CFrame = CF((to + V(3, 26, 0)):Lerp(to, u * u) + q.at) end
		elseif t >= DROP then for _, q in lump do q.p.CFrame = CF(0, -300, 0) end end
		yeti.after = function() hat(yeti.rig:node("Head"), if now >= DROP then 1 else 0, 1 - ease((now - DROP - 0.95) / 0.2)) end
		party:update(dt, W + sledD(t), sledX(t), 0, V0, 0, "run")
		seat(rider, party, { turn = 2.2 * hill(t, 1.2, 1.5, 9, 10), twist = 0.5 })
		s.d = min(W + sledD(t), W + 90)
	end)
elseif ARG == "gate" then
	-- Почти поймал: сани проскочили, створки захлопнулись у самого носа.
	local W = 5000
	stage(1, W - 90)
	TV.update(W - 90, 0, 0)
	local B = on(W, 0, 0)
	mod("Gate").drop(2)
	local host = mod("Gate").put(2, false)
	local yeti, an = king(B)
	local party = sledge(CREW, "sled_husky")
	local rider = man()
	party.loot = Rig.new("egg_snow", 4)
	local hat = cap()
	local V0 = 50
	local PASS, SLAM, STOP = 1.3, 1.72, 21.5
	local BRAKE = 1.5
	local function body(t)
		if t < BRAKE then return STOP + 26 + V0 * (BRAKE - t) end
		local k = t - BRAKE
		return STOP + 26 * exp(-k * 3.1) - 1.6 * ease((k - 1.9) / 0.5) - 2.2 * ease((k - 2.5) / 0.7)
	end
	yeti.a.hand = function(t)
		local at = B * CF(0, 0, 0)
		local up = ease((t - 3.55) / 0.45)
		if up <= 0 then return nil end
		local slip = ease((t - 4.5) / 1.6)
		return { ArmL = { to = at * V(-8, mix(0, mix(11, 5.5, slip), up), mix(9, 5.6, up)), tilt = -1.15 * up, w = up } }
	end
	an.tweak = function(o, foot)
		local t = now
		local see, lean = hill(t, 2.5, 2.9, 3.3, 3.7), ease((t - 3.5) / 0.6)
		o.neck += 0.2 * see - 0.05 * lean
		o.head += 0.22 * see - 0.16 * lean
		o.look -= 0.3 * lean
		o.tilt += 0.1 * see
		o.lift -= 0.05 * lean
		o.chest -= 0.05 * lean
		o.jaw += 0.12 * lean
	end
	for i = 0, 8 do cue(BRAKE + i * 0.07, function() for _, x in { -11, 11 } do puff(B * CF(x, 0.6, body(now) - 13), 5, 2.8, 20) end end) end
	cue(SLAM + 0.3, function() SoundRec.play("smash", 0.6, 1.4) FxRec.shake(2) puff(B * CF(0, 1, 2), 18, 3, 20) for i = 1, 10 do chunk(B * CF((math.random() - 0.5) * 30, 26 + math.random() * 5, 3), V(1.4, 1, 1.4), "F4F9FD", V((math.random() - 0.5) * 8, 0, 4 + math.random() * 7), nil, { low = B.Position.Y, ball = true }) end end)
	cue(4.6, function() breath(yeti, 9, 2, 8) end)
	play(6.4, function(t, dt)
		local v = if t < BRAKE then V0 else 0
		yeti.stand(B * CF(0, 0, body(t)), if t < BRAKE then "run" else "idle", V0)
		yeti.body.want.brace = if t >= BRAKE and t < BRAKE + 0.95 then 1 else 0
		yeti.a.drag = t >= BRAKE and t < BRAKE + 1.0
		hat(yeti.rig:node("Head"), 1, 0)
		if t > SLAM then for _, d in host.doors do d.hinge.w, d.hinge.z, d.hinge.to = 11, 0.62, 0 end end
		mod("Gate").update(dt, W - 60, yeti.rig:node("Head").Position)
		local d = W + V0 * (t - PASS)
		party:update(dt, d, 0, 0, V0, 0, "run")
		seat(rider, party, { turn = 2.4, twist = 0.5 })
		s.d = min(d, W + 30)
	end)
elseif ARG == "home" then
	-- Бредёт домой по своей же дороге, голова висит, на голове снег.
	stage(1, PLACE - 60)
	local B = on(PLACE - 60, 0, 0)
	local yeti, an = king(B)
	local hat = cap()
	yeti.go({ { 0, 2, 26 }, { 7, -2, -44, how = "walk" } })
	an.tweak = function(o, foot)
		o.neck -= 0.36 + 0.03 * sin(now * 3.1)
		o.head -= 0.1
		o.tilt += 0.06 * sin(now * 1.55)
		o.lift -= 0.03
		o.jaw += 0.1
	end
	play(1, function() hat(yeti.rig:node("Head"), 1, 0) end, true)
	play(4.5, function(t, dt) hat(yeti.rig:node("Head"), 1, 0) if math.floor(t * 60) % 110 == 0 then breath(yeti, 6, 1.8, 7) end end)
elseif ARG == "down" then
	-- Лёг, вздохнул, накрыл последнее яйцо. А из-за сугроба смотрит тот же человечек.
	stage(1, PLACE)
	local B = lair()
	local yeti, an = king(B)
	local hat = cap()
	local two = Rig.new("egg_snow", 4.6)
	two:place(eggAt(B, -1))
	local DR = V(8, 0, -42) -- сугроб
	for _, q in { { -7, 0.4, 1.5, 11 }, { -1, 1.2, 0, 13 }, { 6, 0.6, 1.2, 12 }, { 11.5, -0.6, 2.4, 9 }, { -12, -0.8, 3, 8.5 } } do local r = q[4] MakeRec.part(V(r, r * 0.62, r * 0.8), B * CF(DR + V(q[1], q[2], q[3])) * A(0, 0.3 * q[1], 0), Color3.fromHex(if q[4] % 2 == 1 then "FFFFFF" else "EEF5FC"), set, nil, Enum.PartType.Ball) end
	local thief = man()
	local loot = Rig.new("egg_snow", 4.6)
	local LIE, COVER, SHUT, PEEK, EYE = 0.5, 1.75, 3.0, 4.1, 6.3
	yeti.a.hand = function(t)
		local low, go = ease((t - LIE) / 0.7), ease((t - COVER) / 0.8)
		return {
			ArmR = { to = B * V(9.5, 0, -11), turn = 0.45, w = low },
			ArmL = { to = B * V(mix(-8.5, -5.4, go), 3.4 * hill(t, COVER, COVER + 0.35, COVER + 0.45, COVER + 0.9) + 0.6 * go, mix(-12.5, -13.8, go)), turn = mix(-0.5, -0.9, go), tilt = -0.25 * go, w = low },
		}
	end
	an.tweak = function(o, foot)
		local t = now
		local asleep, sad, sigh = ease((t - SHUT) / 0.7), 1 - ease((t - LIE - 0.5) / 0.8), hill(t, 1.25, 1.6, 1.7, 2.3)
		o.pitch -= 0.1 * ease((t - LIE) / 0.8)
		local cuddle = hill(t, 1.8, 2.5, 90, 91)
		o.slide -= 0.05 * cuddle
		o.pitch -= 0.2 * cuddle
		o.neck += 0.14 * cuddle
		o.neck -= 0.3 * sad * 0.6 + 0.16 * asleep + 0.1 * (1 - asleep)
		o.head += 0.2 * asleep - 0.1 * (1 - asleep)
		o.chest += 0.06 * sigh
		o.lift += 0.02 * sigh
		o.look += 0.1 - 0.3 * asleep
		o.tilt -= 0.12 * ease((t - 1.8) / 0.8)
		o.jaw += 0.1
	end
	an.ease = 3.5
	local tear = MakeRec.part(V(0.8, 1.05, 0.7), CF(0, -300, 0), Color3.fromHex("8FE6FF"), set, Enum.Material.Neon, Enum.PartType.Ball)
	cue(1.75, function() breath(yeti, 12, 2.4, 11) end)
	cue(4.6, function() breath(yeti, 5, 1.6, 6) end)
	cue(PEEK + 0.05, function() puff(B * CF(DR + V(1, 4, -1)), 8, 1.6, 10) end)
	play(9, function(t, dt)
		yeti.stand(B, if t < LIE then "idle" else "sleep")
		an.awake = 1 - ease((t - SHUT) / 0.5)
		an.crouch = ease((t - LIE) / 0.8) * (0.5 + 0.5 * ease((t - SHUT) / 0.6))
		hat(yeti.rig:node("Head"), 1, 0)
		local wet = (t - 1.35) / 1.1
		tear.CFrame = if wet > 0 and wet < 1 then yeti.rig:node("Head") * CF(-2.7 - 0.5 * wet, -1.9 - 3.6 * wet * wet, -7.6 - 0.2 * wet) else CF(0, -300, 0)
		local up = ease((t - PEEK) / 0.45)
		local face = ease((t - PEEK - 1.25) / 0.3) -- повернулся к зрителю
		local at = CFrame.lookAt(B * (DR + V(1.2, 0, -7.5)), B * V(NEST.X, 0, NEST.Z)) * A(0, -1.0 * face, 0)
		local squat = 1 - 0.75 * up
		DoubleT.act(thief, at, { hip = { 1.5 * squat, 1.5 * squat }, knee = { 2.3 * squat, 2.3 * squat }, arm = { mix(0.5, 1.4, up) - 0.9 * face, mix(0.5, 1.4, up) - 0.9 * face }, fold = 0.7, lean = 0.25 + 0.1 * squat, neck = 0.25, turn = -1.7 * face, twist = -0.5 * face, splay = 0.15, hop = 0.1 * hill(t, 6.0, 6.08, 6.1, 6.2) })
		loot:place(at * CF(-4.4, 0, 1.4) * A(0, 0.4, 0.12))
		s.d = PLACE
	end)
end
return tapeOut()
