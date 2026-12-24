-- «Wrong time to be closed»: догонялки кончились у закрытых ворот (docs/tiktok10.md, 03). ARG: shut, wait, train, open, after.
--PLAY
local GateT, ActKit, WorldT = mod("Gate"), mod("Act"), mod("World")
local W = 5000 -- ворота леса
local CREW, SLED = if ARG == "shut" then "frost_jerboa:normal:8" else "frost_jerboa:normal:26", "sled_start" -- к концу подрос
local function clock(h) local old = WorldT.update WorldT.update = function(dt) old(dt) Lighting.ClockTime = h end end
local function doors(host, to, w, z) for _, d in host.doors do d.hinge.w, d.hinge.z, d.hinge.to = w or 26, z or 0.13, to end end
-- Звери упряжки с позами сцены: упёрлись, сели, оглянулись.
local function acts(party) local list = {} for i, p in party.pets do list[i] = { p = p, act = ActKit.new(p.rig.anim) } end return list end
local function cap()
	local list = {}
	for _, q in { { 0, 4.2, -2.8, 7.4 }, { 2.7, 3.9, -3.4, 5 }, { -2.8, 3.8, -3.2, 5.4 }, { 0.4, 6.2, -1.8, 5 }, { -0.6, 3.9, -5, 4 } } do
		table.insert(list, { p = MakeRec.part(V(q[4], q[4] * 0.72, q[4]), CF(0, -300, 0), Color3.fromHex(if #list % 2 == 0 then "FFFFFF" else "EAF3FB"), set, nil, Enum.PartType.Ball), at = V(q[1], q[2], q[3]) })
	end
	return function(head, k) for _, q in list do q.p.CFrame = if k > 0 then head * CF(q.at - V(0, (1 - k) * 3, 0)) else CF(0, -300, 0) end end
end
-- Надписи замка из брусков: «10000» на пластине и полоса скорости на доске. Надписи игры лежат на экранах, лента их не пишет.
local SEG = { ["0"] = { { 0, 1, 1, 0 }, { 0, -1, 1, 0 }, { 1, 0.5, 0, 1 }, { -1, 0.5, 0, 1 }, { 1, -0.5, 0, 1 }, { -1, -0.5, 0, 1 } }, ["1"] = { { 0, 0.5, 0, 1 }, { 0, -0.5, 0, 1 } } }
local function sign(share)
	local list = {}
	for i, c in { "1", "0", "0", "0", "0" } do
		for _, q in SEG[c] do
			local x = -(i - 3) * 1.86 + (if i == 1 then -0.35 else 0)
			table.insert(list, { p = MakeRec.part(if q[3] == 1 then V(1.42, 0.38, 0.12) else V(0.38, 1.56, 0.12), CF(), Color3.fromHex("FFE23D"), set, Enum.Material.Neon), at = CF(x - q[1] * 0.52, q[2] * 1.3, -0.12) })
		end
	end
	local bar = MakeRec.part(V(14.6 * share, 2, 0.12), CF(), Color3.fromHex(if share > 0.6 then "5BE34A" else "FF7A3D"), set, Enum.Material.Neon)
	return function(lock)
		local off = lock.broke or lock.loose
		local face, low = lock.rig:node("HalfL") * CF(3.6, 13.4 - 14.65, -3.2), lock.rig:node("Board") * CF(0, 18.6 - 22.9, -1.15)
		for _, q in list do q.p.CFrame = if off then CF(0, -300, 0) else face * q.at end
		bar.CFrame = if off then CF(0, -300, 0) else low * CF(7.3 * (1 - share), 0, -0.12)
	end
end
local function breath(yeti, n, size, speed) puff(yeti.rig:node("Head") * CF(0, -3.4, -7.4) * A(-pi / 2 - 0.3, 0, 0), n, size, speed, { spread = 16, gravity = 0, life = 1.3 }) end
if ARG == "shut" then
	stage(1, W - 260)
	TV.fill(W - 700, W + 400) TV.update(W - 90, 0, 0)
	GateT.drop(2)
	local host = GateT.put(2, true)
	local yeti = actor("yeti_king", 26, on(W - 60, 0, 0))
	local an = yeti.rig.anim
	local party = sledge(CREW, SLED)
	local me = man()
	local list = acts(party)
	local V0, BR, TOUCH = 88, 1.7, 1.05
	local stop = W - 2.4 - party.length
	local back = stop - 50 -- отсюда тормозит
	local FAR = 33 -- где встал йети за санями
	local lock
	local text = sign(0.3)
	cue(BR, function() SoundRec.play("land", 0.7) FxRec.shake(1.2) end)
	for i = 0, 8 do cue(BR + i * 0.09, function() puff(on(stop - 40 + i * 4.6, 3, 0.6), 6, 3.4, 26) end) end
	for i = 0, 10 do cue(BR + 0.55 + i * 0.08, function() for _, x in { -11, 11 } do puff(on(yeti.d + 12, x, 0.6), 4, 3, 20) end end) end
	cue(BR + TOUCH, function() host:bump(2.3) FxRec.shake(2.4) SoundRec.play("crash", 0.75, 0.9) puff(on(W - 2, 0, 5), 16, 3.6, 20) for _, q in list do ActKit.hit(q.act) end end)
	cue(BR + TOUCH + 0.25, function() host:play("watch") end)
	cue(3.6, function() lock = GateT.lock(host, false) lock:show(3000, 10000, 0.3) host.peek = true end)
	cue(4.15, function() host.peek = false host:play("no") SoundRec.play("roar", 1.35, 0.5) end)
	cue(6.7, function() host:play("watch") end)
	cue(10.9, function() breath(yeti, 9, 2.2, 8) puff(on(stop - FAR - 8, 0, 0.6), 16, 3.4, 16) FxRec.shake(1) end)
	an.tweak = function(o, foot)
		local t = now
		local up = hill(t, 7.9, 8.3, 9.0, 9.3) -- на оленя: ты чего закрылся
		local down = ease((t - 3.3) / 0.6)
		local tilt = hill(t, 9.4, 9.7, 10.2, 10.5)
		o.neck += 0.3 * up - 0.1 * down * (1 - up)
		o.head += 0.34 * up - 0.12 * down * (1 - up)
		o.tilt += 0.2 * tilt
		o.jaw -= 0.35 * hill(t, 3.6, 4.0, 20, 21)
	end
	play(13, function(t, dt)
		local k = t - BR
		local d
		if k < 0 then d = back + V0 * k elseif k < TOUCH then local u = k / TOUCH d = mix(back, stop, 1 - (1 - u) ^ 1.76) else d = stop + 0.9 * exp(-(k - TOUCH) * 9) * sin(min((k - TOUCH) * 16, pi)) - 3.2 * ease((k - TOUCH - 0.1) / 0.55) end
		local yaw = if k < 0 then 0 else 0.95 * ease(k / (TOUCH * 0.62)) - 0.5 * ease((k - TOUCH * 0.62) / (TOUCH * 0.5))
		if k > TOUCH then yaw += 0.09 * exp(-(k - TOUCH) * 3.4) * sin((k - TOUCH) * 13) end
		party.yaw = -yaw
		party.bank = if k < 0 then 0 else 0.2 * ease(k / 0.35) * (1 - ease((k - TOUCH * 0.75) / 0.3))
		local settled = k > TOUCH
		party:update(dt, d, 3 * (1 - ease(k / 1.2)), 0, if settled then 0 elseif k < 0 then V0 else V0 * (1 - k / TOUCH), 0, if settled then "idle" else "run")
		for i, q in list do
			local w = q.act.want
			w.brace = if k > 0 and k < TOUCH + 0.12 then 1 else 0
			w.no = if k > TOUCH + 0.22 and k < TOUCH + 0.9 then 1 else 0
			w.sit = if k > TOUCH + 1.2 then 1 else 0
			w.look = if (t > 7.2 and t < 8.4) or t > 9.2 then 1 else 0
			q.p.mood = if k < 0 then nil else "idle" q.p.speed = if k < 0 then nil else 0
		end
		-- йети: бежит, упирается всеми лапами, замирает
		local yd = if k < 0.5 then stop - FAR - 30 - V0 * (0.5 - k) * 0.92 else stop - FAR - 30 * exp(-(k - 0.5) * 2.9)
		yeti.d = yd
		yeti.stand(on(yd, 0, 0), if k < 0.5 then "run" else "idle", if k < 0.5 then V0 else 0)
		yeti.body.want.brace = if k > 0.5 and k < 1.7 then 1 else 0
		yeti.a.drag = k > 0.5 and k < 1.6
		yeti.body.want.sit = if t > 10.6 then 1 else 0
		GateT.update(dt, d, if t > 7.7 and t < 9.8 then yeti.rig:node("Head").Position else me.root.Position + V(0, 2, 0))
		if lock then lock:step(dt) text(lock) end
		-- игрок: оглядывается на бегу; у ворот смотрит вверх на оленя, медленно назад на йети, машет ему
		local look = keyed({ { 0, 2.2 }, { 1.0, 2.2 }, { 1.4, 0 }, { 6.9, 0 }, { 7.6, 2.5 }, { 8.5, 2.5 }, { 8.8, 0.7 }, { 9.2, 2.5 }, { 11.6, 2.5 }, { 12.1, 1.2 }, { 14, 1.2 } }, t)
		local up = hill(t, 3.0, 3.4, 6.8, 7.2) + 0.7 * hill(t, 8.6, 8.8, 9, 9.2)
		local wave = hill(t, 9.4, 9.7, 10.5, 10.8)
		local slam = if settled then exp(-(k - TOUCH) * 5) else 0
		seat(me, party, { turn = look, twist = look * 0.24, neck = 0.45 * up, lean = 0.12 + 0.5 * slam - 0.25 * hill(k, 0, 0.2, 0.8, 1.05), arm = { 1.2, mix(1.2, 2.35, wave) }, fold = mix(0.3, 0.8 + 0.4 * sin(t * 13), wave) })
		s.d = d
	end)
elseif ARG == "wait" then
	-- Ночь у ворот. Йети сидит и ждёт, на голове сугроб, олень спит.
	stage(1, W - 90)
	TV.update(W - 90, 0, 0)
	clock(22)
	GateT.drop(2)
	local host = GateT.put(2, true)
	local lock = GateT.lock(host, true) lock:show(3000, 10000, 1)
	local text = sign(0.3)
	local yeti = actor("yeti_king", 26, on(W - 48, 0, 0))
	local hat = cap()
	yeti.a.hand = function(t) -- барабанит пальцами: лапа приподнимается и шлёпает
		local w = hill(t, 1.2, 1.4, 3.4, 3.7)
		local tap = abs(sin((t - 1.2) * 8))
		return if w > 0 then { ArmR = { to = yeti.at * V(6.5, 0.3 + 1.7 * tap, -9), tilt = -0.2 * tap, w = w } } else nil
	end
	yeti.rig.anim.tweak = function(o) local t = now o.neck += 0.06 * sin(t * 1.4) + 0.24 * hill(t, 3.6, 4, 5, 5.4) o.jaw -= 0.4 * (1 - hill(t, 3.7, 4.1, 4.8, 5.2)) o.head += 0.2 * hill(t, 3.6, 4, 5, 5.4) end
	play(0.8, function(t, dt) yeti.stand(on(W - 48, 0, 0), "idle", 0) yeti.body.want.sit = 1 GateT.update(dt, W - 48, nil) lock:step(dt) text(lock) end, true)
	cue(5, function() breath(yeti, 10, 2.4, 8) end)
	play(6, function(t, dt)
		yeti.stand(on(W - 48, 0, 0), "idle", 0) yeti.body.want.sit = 1
		yeti.body.want.look = 0.6 * hill(t, 2.0, 2.3, 2.9, 3.2)
		hat(yeti.rig:node("Head"), 1)
		GateT.update(dt, W - 48, nil) lock:step(dt) text(lock)
		s.d = W - 48
	end)
elseif ARG == "open" then
	-- Та же дорога. Йети дремлет у обочины, сани пролетают мимо, замок лопается у самого носа, створки закрываются перед йети.
	stage(1, W - 260)
	TV.fill(W - 700, W + 500) TV.update(W - 90, 0, 0)
	GateT.drop(2)
	local host = GateT.put(2, true)
	local lock = GateT.lock(host, true) lock:show(10000, 10000, 1)
	local text = sign(1)
	local yeti = actor("yeti_king", 26, on(W - 120, -13, 0))
	local an = yeti.rig.anim
	local hat = cap()
	local party = sledge(CREW, SLED)
	local me = man()
	local V1 = 118
	local AT, CR = W - 128, 2.95 -- где дремал; когда раскололся замок
	local function sledAt(t) return W - 26 - party.length * 0 + V1 * (t - CR) end
	local PASS = CR + 26 / V1 -- сани под аркой
	local WAKE = CR - (W - 26 - AT) / V1 + 0.12
	local STOP = 22
	local SLAM = PASS + 0.95
	cue(CR, function() lock:crack() host:play("glad") doors(host, 1.6) SoundRec.play("smash", 1.1, 1) FxRec.shake(1.6) FxRec.burst(on(W - 5, 0, 16), 26, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FFFFFF"), size = 1.6, life = 0.9, speed = 40, gravity = 40 }) end)
	cue(SLAM - 0.12, function() doors(host, 0, 15, 0.6) end)
	cue(SLAM + 0.1, function() SoundRec.play("crash", 0.6, 1.2) FxRec.shake(3) host:bump(1.6) puff(on(W - 4, 0, 6), 24, 4, 26) end)
	cue(SLAM + 1.5, function() host:play("no") end)
	cue(SLAM + 0.75, function() puff(on(W - 26, 0, 1), 18, 4, 18) end)
	for i, dx in { 0, 0.05, 0.1 } do cue(WAKE + 0.05 + dx, function() for j = 1, 4 do chunk(yeti.rig:node("Head") * CF((math.random() - 0.5) * 6, 5, -3), V(1.8, 1.4, 1.8), "FFFFFF", V((math.random() - 0.5) * 26, 16, (math.random() - 0.5) * 20), nil, { ball = true, low = on(AT, 0, 0).Position.Y }) end end) end
	an.tweak = function(o)
		local t = now
		local nap = 1 - ease((t - WAKE) / 0.15)
		o.neck -= 0.3 * nap o.head -= 0.2 * nap o.blink = nap > 0.5 or o.blink
		local flat = hill(t, SLAM + 0.02, SLAM + 0.08, SLAM + 0.5, SLAM + 0.9)
		o.neck += 0.35 * flat o.head += 0.3 * flat o.lift -= 0.05 * flat
		local up = ease((t - SLAM - 1.3) / 0.4)
		o.neck += 0.25 * up o.head += 0.3 * up
		o.jaw -= 0.4 * ease((t - SLAM - 1) / 0.3)
	end
	play(7, function(t, dt)
		local d = sledAt(t)
		if d < W + 380 then
			party:update(dt, d, 7 * (1 - ease((d - AT) / 70)), 0, V1, 0, "run")
			local near = hill(t, WAKE - 0.5, WAKE - 0.3, WAKE + 0.5, WAKE + 0.8)
			seat(me, party, { turn = 1.5 * near + 2.4 * ease((t - PASS - 0.25) / 0.3), twist = 0.4 * ease((t - PASS - 0.25) / 0.3), lean = 0.3, arm = { 1.2, mix(1.2, 2.6 + 0.3 * sin(t * 14), ease((t - PASS - 0.4) / 0.2)) } })
		end
		-- йети
		local k = t - WAKE - 0.18
		local tEnd = SLAM + 0.02
		local yd, x
		if k < 0 then yd, x = AT, -13 elseif t < tEnd then local u = (t - WAKE - 0.18) / (tEnd - WAKE - 0.18) yd = mix(AT, W - STOP, 0.35 * u * u + 0.65 * u ^ 1.25) x = -13 * (1 - ease(u * 1.4))
		else local q = t - tEnd yd = W - STOP - 5 * (1 - exp(-q * 5)) - 5 * ease((q - 0.5) / 0.6) x = 0 end
		local v = if k > 0 and t < tEnd then (W - STOP - AT) / (tEnd - WAKE - 0.18) * 1.1 else 0
		yeti.stand(on(yd, x, 0), if v > 0 then "run" elseif t > tEnd and t < tEnd + 0.35 then "trip" else "idle", v)
		yeti.body.want.sit = if t < WAKE or t > SLAM + 0.55 then 1 else 0
		hat(yeti.rig:node("Head"), if t < WAKE + 0.05 then 1 else 0)
		GateT.update(dt, W - 60, if t < PASS then on(d, 0, 4).Position else yeti.rig:node("Head").Position)
		lock:step(dt) text(lock)
		s.d = min(d, W + 60)
	end)
elseif ARG == "train" then
	-- Лагерь: игрок и тушканчик бегут на своих дорожках.
	local PlotsT = require(Shared.Plots)
	Hud.init() Windows.init() Camp.build()
	local pets, t = team({ "frost_jerboa:normal:26" })
	State.set(state({ settings = SEEN, speed = 9000, rate = 90, coins = 3e3, pets = pets, team = t, best = 3000, tread = 2, runs = 30, hatched = 2 }))
	World.zone(1)
	set = Instance.new("Folder") set.Parent = Rig.root
	local me1 = man()
	local spot = PlotsT.mill(1) * CF(0, PlotsT.BELT, 0)
	print("дорожка", spot)
	root.CFrame = spot * CF(0, 3, 0)
	for _ = 1, 40 do frame(1 / 30, true) end
	me.attrs.Training, me.attrs.Rate = true, 90
	local ph, spill = 0, 0
	for i = 1, 60 + 5 * HZ do
		local t = max(0, (i - 60) / HZ)
		ph += (1.5 + 1.1 * ease(t / 4)) / HZ -- разгоняется
		local p = DoubleT.run(ph)
		p.run = true p.neck = p.neck - 0.05
		DoubleT.act(me1, spot, p)
		root.CFrame = CF(0, -300, 0)
		if i > 60 and i % 14 == 0 then FxRec.burst(spot * CF((math.random() - 0.5) * 2, 4.6, 0.6), 1, { color = Color3.fromHex("8FE3FF"), size = 0.5, life = 0.5, speed = 9, gravity = 40, spread = 50 }) end
		frame(1 / HZ, true)
		if i > 60 then snap() end
		if i % 20 == 0 then task.wait() end
	end
elseif ARG == "after" then
	-- Вечер в лесу. Доехал, выдохнул, потянулся. В темноте загорелись два глаза.
	local P = W + 900
	stage(2, P)
	TV.clearing(P - 60, P + 60, 60, 46)
	clock(19.2)
	local party = sledge(CREW, SLED)
	local me = man()
	local list = acts(party)
	local wolf = actor("storm_wolf", 26, on(P - 60, -30, 0))
	local EYES, LEAP = 4.6, 7.0
	local lair = on(P - 40, 36, -1) * A(0, 0.72, 0)
	local lamps = {}
	for _, x in { -1, 1 } do table.insert(lamps, { x = x, p = MakeRec.part(V(2.6, 2.2, 0.8), CF(0, -300, 0), Color3.fromHex("FFD21F"), set, Enum.Material.Neon, Enum.PartType.Ball) }) end
	for _, q in { { "pine_a", -62, 38, 0 }, { "pine_b", -26, 45, 1 }, { "pine_a", -76, 52, 2 }, { "pine_b", -48, 60, 2 }, { "pine_a", -8, 58, 3 }, { "pine_c", -92, 42, 0 }, { "pine_a", -36, 74, 1 } } do Rig.static(q[1], nil, on(P + q[2], q[3], -2.4) * A(0, q[4], 0), nil, set) end
	play(10, function(t, dt)
		local d = P - 40 * (1 - ease(t / 1.6)) ^ 1.3
		party:update(dt, d, 0, 0, if t < 1.5 then 40 * (1 - t / 1.5) else 0, 0, if t < 1.3 then "run" else "idle")
		for i, q in list do q.act.want.sit = if t > 2 and t < 5.3 then 1 else 0 q.act.want.look = if t > 5.0 + i * 0.1 then 1 else 0 q.act.want.brace = if t > 5.6 then 0.4 else 0 end
		local sigh = hill(t, 1.5, 1.9, 2.1, 2.7) - 0.8 * hill(t, 2.2, 2.7, 3.0, 3.4) -- вдох, выдох
		local yawn = hill(t, 3.2, 3.6, 5.0, 5.5)
		local turn = keyed({ { 0, 2.4 }, { 0.6, 2.4 }, { 1.2, 0 }, { 5.3, 0 }, { 6.0, -1.75 }, { 20, -1.75 } }, t)
		local stiff = hill(t, 6.1, 6.2, 20, 21)
		seat(me, party, { turn = turn, twist = turn * 0.25, lean = 0.1 - 0.22 * sigh - 0.12 * yawn, neck = 0.25 * sigh + 0.3 * yawn - 0.1 * stiff, arm = { mix(1.2, 2.95, yawn), mix(1.2, 2.95, yawn) }, wide = { 0.35 * yawn, 0.35 * yawn }, fold = 0.3 + 0.6 * hill(t, 3.0, 3.3, 3.5, 3.9) })
		-- глаза: щель, круглые, моргнули, двинулись
		local open = if t < EYES then 0 else min(1, (t - EYES) / 0.12) * (1 - hill(t, 5.7, 5.77, 5.82, 5.9))
		local jump = clamp((t - LEAP) / 0.62, 0, 1)
		if t < LEAP then
			for _, q in lamps do q.p.CFrame = if open > 0.05 then lair * CF(q.x * 2.7, 12 + 0.5 * ease((t - 6) / 0.6), -4) * A(0, 0, q.x * 0.35) else CF(0, -300, 0) q.p.Size = V(2.7, 2.2 * max(0.05, open), 0.8) end
			wolf.stand(CF(0, -200, 0), "idle", 0)
		else
			for _, q in lamps do q.p.CFrame = CF(0, -300, 0) end
			local a, b = lair * V(0, 2, 0), on(P - 4, 5, 1).Position
			local pos = a:Lerp(b, jump) + V(0, 5 * 4 * jump * (1 - jump) * 0.5, 0)
			wolf.stand(CFrame.lookAt(pos, V(b.X, pos.Y, b.Z) + (b - a).Unit * 5) * A(0.35 * (1 - jump * 1.6), 0, 0), "grab", 90)
		end
		s.d = P
	end)
end
return tapeOut()
