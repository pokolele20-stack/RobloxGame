-- «The stars went out»: страшная сказка (docs/tiktok10.md, 10). ARG: quiet, rise, under, chase, calm. Звёзды и глаза рисует last.mjs.
--PLAY
local ActKit = mod("Act")
local W = 67000
local REACH = 150
if ARG == "calm" then stage(1, 2600) W = 2600 else stage(8, W) end
do local old = World.update World.update = function(...) old(...) Lighting.ClockTime = 12 end end -- звёзды игры не нужны, в ролике свои
local party = sledge("spirit_stag:normal:30", "sled_start")
local me = man()
local list = {} for i, p in party.pets do list[i] = { p = p, act = ActKit.new(p.rig.anim) } end
-- Фонарь на шесте у спинки саней: качается, как маятник, от хода и от толчков.
local pole, arm = MakeRec.part(V(0.5, 11, 0.5), CF(0, -300, 0), Color3.fromHex("6B4326"), set), MakeRec.part(V(0.45, 0.45, 4), CF(0, -300, 0), Color3.fromHex("6B4326"), set)
local bulb, cap, ring = MakeRec.part(V(1.5, 1.9, 1.5), CF(0, -300, 0), Color3.fromHex("FFC45A"), set, Enum.Material.Neon), MakeRec.part(V(2, 0.4, 2), CF(0, -300, 0), Color3.fromHex("3A2B4A"), set), MakeRec.part(V(0.25, 1.6, 0.25), CF(0, -300, 0), Color3.fromHex("3A2B4A"), set)
local low = MakeRec.part(V(2, 0.4, 2), CF(0, -300, 0), Color3.fromHex("3A2B4A"), set)
local sw, sv, sw2, sv2 = 0.1, 0, 0, 0
local function kick(p) sv += p sv2 -= 0.7 * p end
local function lantern(dt)
	sv += (-26 * sw - 1.1 * sv) * dt sw += sv * dt sv2 += (-26 * sw2 - 1.1 * sv2) * dt sw2 += sv2 * dt
	local at = party:seatFrame() * CF(-3.4, 0, 3)
	pole.CFrame = at * CF(0, 5.5, 0) arm.CFrame = at * CF(0, 10.8, -1.7)
	local hang = at * CF(0, 10.7, -3.4) * A(sw2, 0, sw)
	ring.CFrame = hang * CF(0, -0.8, 0) cap.CFrame = hang * CF(0, -1.7, 0) bulb.CFrame = hang * CF(0, -2.85, 0) low.CFrame = hang * CF(0, -4, 0)
end
local function ride(t, dt, d, x, y, v, side, o)
	party:update(dt, d, x, y, v, side, if v > 8 then "run" else "idle")
	for _, q in list do q.p.mood = if v < 3 then "idle" else nil q.p.speed = if v < 3 then 0 else nil end
	seat(me, party, o)
	lantern(dt)
	s.d, s.x, s.y, s.v, s.t = d, x, y, max(1, v), t
	WS.CurrentCamera.CFrame = on(d, 0, 12)
	TV.update(d, t, dt)
	TV.fill(d - 300, d + 900) -- без провалов на дороге
end
local function crumbs(d, n, up) for i = 1, n do local r = 0.4 + math.random() * 0.9 local x, z = (math.random() - 0.5) * 34, (math.random() - 0.3) * 50 chunk(on(d + z, x, 0.6), V(r, r, r), if i % 3 == 0 then "FF6BF2" elseif i % 3 == 1 then "4B4F9E" else "6A5FC0", V(0, up * (0.6 + math.random() * 0.7), 0), nil, { low = on(d + z, x, 0).Position.Y, life = 2.5 }) end end
local function quake(at, k, d) cue(at, function() FxRec.shake(1.6 * k) kick((if math.random() < 0.5 then 1 else -1) * 3.4 * k) crumbs(d(at), 14, 16 * k) SoundRec.play("land", 0.3, k) end) end
local function beast(B) local b = actor("void_tarasque", REACH, B) b.a.onFoot = nil return b end

if ARG == "quiet" then
	local V0 = 46
	local function dAt(t) if t < 7.2 then return W + V0 * t end local k = min(1, (t - 7.2) / 3) return W + V0 * 7.2 + V0 * 3 * (k - k * k / 2) end
	for i, T in { 10.6, 11.9, 13.1 } do quake(T, 0.5 + 0.25 * i, dAt) end
	play(14.4, function(t, dt)
		local d = dAt(t) local v = (dAt(t + 0.01) - d) / 0.01
		local back, hum = hill(t, 0.35, 0.8, 1.9, 2.4), hill(t, 2.6, 3.0, 5.6, 5.9)
		local up = hill(t, 6.0, 6.35, 9.6, 10.2)
		local duck = hill(t, 10.6, 10.75, 14, 15)
		local look = 0.9 * hill(t, 11.1, 11.4, 11.8, 12.1) - 0.9 * hill(t, 12.2, 12.5, 12.9, 13.2)
		ride(t, dt, d, 0, 0.25 * abs(hill(t, 10.6, 10.65, 10.7, 10.9)) + 0.4 * hill(t, 11.9, 11.95, 12, 12.2) + 0.6 * hill(t, 13.1, 13.15, 13.2, 13.5), v, 0, {
			turn = 2.4 * back + look, twist = 0.5 * back, lean = 0.1 - 0.35 * hum + 0.3 * duck, neck = 0.25 * hum * sin(t * 5) * 0.4 + 0.6 * up - 0.1 * duck,
			arm = { mix(mix(1.2, 2.75, hum), 1.7, duck), mix(mix(1.2, 2.75, hum), 1.7, duck) }, fold = mix(mix(0.3, 1.9, hum), 1.7, duck), splay = 0.35 * hum,
		})
		for _, q in list do q.act.want.brace = 0.9 * ease((t - 6.9) / 0.3) q.act.want.look = hill(t, 6.6, 6.9, 9, 9.4) end
	end)
elseif ARG == "rise" then
	-- Две планеты над дорогой моргнули. Из темноты выходит морда, рычит, сани пятятся.
	local B = on(W + 250, 0, 0) * A(0, pi, 0)
	local b = beast(B)
	-- 0–2.2 чёрная громада поднимается и закрывает звёзды, 2.4–4.8 «планеты» моргают, дальше морда выходит на свет
	for i = 0, 2 do cue(0.35 + i * 0.6, function() FxRec.shake(1.4) kick(if i % 2 == 0 then 3 else -3) crumbs(W, 12, 18) end) end
	cue(6.9, function() FxRec.shake(3) kick(5) crumbs(W, 24, 28) end)
	play(9, function(t, dt)
		ride(t, dt, W - 5 * ease((t - 5.2) / 0.6), 0, 0.3 * hill(t, 0.35, 0.4, 0.45, 0.6) + 0.3 * hill(t, 0.95, 1.0, 1.05, 1.2) + 0.3 * hill(t, 1.55, 1.6, 1.65, 1.8), 0, 0, {
			lean = -0.45 * hill(t, 5.1, 5.35, 8.6, 9), neck = 0.2 + 0.4 * ease(t / 2), arm = { 1.5, 1.5 }, fold = 1.8 })
		for _, q in list do q.act.want.brace = 1 q.act.want.look = 1 end
		local k = ease((t - 4.7) / 2)
		b.stand(on(W + 250 - 48 * k, 0, -105 * (1 - ease(t / 2.2))) * A(0, pi, 0), if t > 6.7 then "roar" else "idle", if t > 4.7 and t < 6.6 then 20 else 0)
		b.body.want.bow = 0.5 * k
	end)
elseif ARG == "under" then
	-- Рывок между лап: зверь шагает навстречу, лапы опускаются то слева, то справа.
	local V0 = 128
	local START = W - 90
	local b = beast(CF())
	b.a.onFoot = nil
	cue(0.25, function() FxRec.shake(1) for i = 1, 3 do puff(party:seatFrame() * CF(0, 0, 6), 14, 4, 30) end end)
	for i = 0, 7 do cue(0.5 + i * 0.42, function() FxRec.shake(1.8) kick(if i % 2 == 0 then 3 else -3) crumbs(s.d + 30, 12, 26) local side = if i % 2 == 0 then 1 else -1 puff(on(s.d + 34, side * 40, 1), 24, 5, 34, { color = Color3.fromHex("6A5FC0") }) SoundRec.play("land", 0.3, 1) end) end
	play(4.6, function(t, dt)
		local d = START + V0 * max(0, t - 0.2) - V0 * 0.35 * (1 - exp(-max(0, t - 0.2) / 0.35))
		local x = 11 * hill(t, 0.8, 1.15, 1.35, 1.7) - 12 * hill(t, 1.5, 1.85, 2.05, 2.4) + 8 * hill(t, 2.3, 2.6, 2.8, 3.1)
		ride(t, dt, d, x, 0, V0, 0, { lean = 0.55, neck = 0.25 * hill(t, 0.9, 1.2, 2.2, 2.5), arm = { 1.5, 1.5 }, turn = 2.3 * hill(t, 2.9, 3.2, 4.4, 4.6) })
		b.stand(on(W + 205 - 34 * t, 0, 0) * A(0, pi, 0), "run", 60)
	end)
elseif ARG == "chase" then
	-- Ворота света. Зверь развернулся и достаёт, но проём ему мал.
	local V0, GO = 128, 3.1
	local PORT = W + V0 * GO + 20
	local b = beast(CF())
	local disc = MakeRec.part(V(1.2, 44, 44), CF(0, -300, 0), Color3.fromHex("FFF6D8"), set, Enum.Material.Neon, Enum.PartType.Cylinder)
	local halo = {} for i = 1, 20 do halo[i] = MakeRec.part(V(8.4, 3.4, 3), CF(0, -300, 0), Color3.fromHex(if i % 2 == 0 then "FFD45A" else "FFFFFF"), set, Enum.Material.Neon) end
	for i = 0, 8 do cue(0.1 + i * 0.4, function() FxRec.shake(1.6) kick(if i % 2 == 0 then 3 else -3) crumbs(s.d + 10, 8, 24) SoundRec.play("land", 0.3, 1) end) end
	play(4.2, function(t, dt)
		local d = W + V0 * t
		ride(t, dt, d, 6 * sin(t * 2.4), 0, V0, 14 * cos(t * 2.4), { lean = 0.5, turn = 2.3 * hill(t, 0.2, 0.5, 1.0, 1.3), arm = { 1.5, 1.5 } })
		local grow = 1 + 0.05 * sin(t * 9)
		disc.CFrame = on(PORT, 0, 19) * A(0, pi / 2, 0) disc.Size = V(1.2, 42 * grow, 42 * grow)
		for i, p in halo do local a = (i / 20) * 2 * pi + t * 0.8 p.CFrame = on(PORT, 0, 19) * A(0, 0, a) * CF(0, 24.5, 0) end
		b.stand(on(min(W - 190 + (V0 + 12) * t, PORT - 150), 0, 0), if t > GO + 0.3 then "roar" else "run", V0)
	end)
elseif ARG == "calm" then
	-- Дома: снег, тишина. Ворота за спиной схлопнулись в искру.
	local V0 = 60
	local function dAt(t) local k = min(1, t / 3) return W + V0 * 3 * (k - k * k / 2) end
	local halo = {} for i = 1, 20 do halo[i] = MakeRec.part(V(8.4, 3.4, 3), CF(0, -300, 0), Color3.fromHex(if i % 2 == 0 then "FFD45A" else "FFFFFF"), set, Enum.Material.Neon) end
	local disc = MakeRec.part(V(1.2, 44, 44), CF(0, -300, 0), Color3.fromHex("FFF6D8"), set, Enum.Material.Neon, Enum.PartType.Cylinder)
	cue(1.35, function() FxRec.burst(on(W - 8, 0, 19), 30, { color = Color3.fromHex("FFE9A0"), color2 = Color3.fromHex("FFFFFF"), size = 1.4, life = 0.9, speed = 30, gravity = 10 }) end)
	play(11.5, function(t, dt)
		local d = dAt(t) local v = (dAt(t + 0.01) - d) / 0.01
		local close = max(0.001, 1 - ease((t - 0.7) / 0.6))
		disc.CFrame = if close > 0.01 then on(W - 8, 0, 19) * A(0, pi / 2, 0) else CF(0, -300, 0) disc.Size = V(1.2, 42 * close, 42 * close)
		for i, p in halo do local a = (i / 20) * 2 * pi + t * (0.8 + 4 * (1 - close)) p.CFrame = if close > 0.01 then on(W - 8, 0, 19) * A(0, 0, a) * CF(0, 24.5 * close, 0) else CF(0, -300, 0) p.Size = V(8.4 * close, 3.4 * close, 3) end
		local sighs, back = hill(t, 3.2, 3.7, 4.0, 4.6), hill(t, 0.5, 0.9, 2.2, 2.7)
		local up, scared = ease((t - 4.9) / 0.6), ease((t - 9.0) / 0.12)
		ride(t, dt, d, 0, 0, v, 0, { turn = 2.4 * back, twist = 0.5 * back, lean = 0.1 + 0.25 * sighs - 0.5 * up + 0.35 * scared, neck = -0.25 * sighs + 0.75 * up, arm = { mix(mix(1.2, 2.75, up), 1.6, scared), mix(mix(1.2, 2.75, up), 1.6, scared) }, fold = mix(mix(0.3, 1.9, up), 1.4, scared), splay = 0.35 * up * (1 - scared) })
		for _, q in list do q.act.want.sit = if t > 3.6 and t < 8.9 then 1 else 0 q.act.want.brace = if t > 9 then 1 else 0 q.act.want.look = if t > 9 then 1 else 0 end
	end)
end
return tapeOut()
