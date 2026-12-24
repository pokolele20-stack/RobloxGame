-- «5 problems, 1 run»: один заезд без склеек, пять бед подряд (docs/tiktok10.md, 08). ARG: a (до волка), b (дальше): один и тот же заезд, поделён, чтобы запись влезла в облако.
--PLAY
local GateT, ActKit, GiantsT, StrikeT = mod("Gate"), mod("Act"), mod("Giants"), require(Shared.Strike)
local TrackS = require(Shared.Track)
local W = 5000
local D0, V0 = 3800, 115
local WALL, WALRUS, RAMP, MOLE = 4050, 4430, 4740, 5330
local HOLE = { RAMP + 18, 90 }
local WOLF = 5780 -- куда встал волк
local spots = { { id = 1, zone = 1, d = WALRUS, dice = { 0.2, 0.3, 0.5, 0.5, 0.5 } }, { id = 2, zone = 2, d = MOLE, dice = { 0.2, 0.2, 0.5, 0.5, 0.5 } } }
TrackS.giantsOf = function() return spots end
TrackS.chunk = function(_, index)
	local out = {}
	local function add(kind, d, move) if math.floor(d / TrackS.CHUNK) == index then table.insert(out, { id = 9000 + d, kind = kind, d = d, x = 0, y = 0, r = 27, h = if kind == "gap" then 4 else 99, move = move, phase = 0 }) end end
	add("ramp", RAMP) add("gap", HOLE[1], HOLE[2])
	return out
end
stage(1, D0)
GateT.drop(2)
do local old = GateT.put GateT.put = function(i) return old(i, false) end end -- дорога, достроившись, закрыла бы ворота
GateT.put(2)
GiantsT.clear()
local party = sledge("lava_babirusa:normal:30", "sled_start")
local me = man()
local yeti = actor("yeti_king", 26, CF())
local wolf = actor("storm_wolf", 26, CF())
local list = {} for i, p in party.pets do list[i] = { p = p, act = ActKit.new(p.rig.anim) } end
local function arc(d, at, half, tall) local u = (d - at + half) / (2 * half) return if u > 0 and u < 1 then tall * 4 * u * (1 - u) else 0 end
-- 1. стена
local wall = {}
for i = -2, 2 do table.insert(wall, Rig.static(if i % 2 == 0 then "snow_o1" else "snow_o2", 9.5, on(WALL, i * 11, -0.3) * A(0, i * 1.3, 0), nil, set)) end
local function when(d) return (d - D0) / V0 end
local ICE = { "7FD3F7", "F4F9FD", "2E63D8" }
cue(when(WALL) + 46 / V0, function()
	SoundRec.play("smash", 0.7, 1)
	for k, m in wall do local at = m:GetPivot() m:PivotTo(CF(0, -300, 0)) puff(at * CF(0, 4, 0), 9, 3.4, 24) for i = 1, 6 do local r = 0.8 + math.random() * 2 chunk(CF(at.Position) * CF((math.random() - 0.5) * 9, 1 + math.random() * 6, 0), V(r, r, r), ICE[i % 3 + 1], on(WALL, 0, 0):VectorToWorldSpace(V((math.random() - 0.5) * 40, 10 + math.random() * 26, -40 * (0.6 + math.random() * 0.8))), nil, { low = at.Position.Y }) end end
end)
-- дорога по секундам
local STOP1 = 17.9 -- с этой секунды тормозит
local function dAt(t) if t < STOP1 then return D0 + V0 * t end local k = min(1, (t - STOP1) / 2.1) return D0 + V0 * STOP1 + V0 * 2.1 * (k - k * k / 2) end
local function xAt(t)
	return -14 * hill(t, when(WALRUS) - 0.95, when(WALRUS) - 0.3, when(WALRUS) + 0.5, when(WALRUS) + 1.2)
		+ 9 * hill(t, when(MOLE) - 0.6, when(MOLE) - 0.2, when(MOLE) + 0.14, when(MOLE) + 0.4)
		- 9 * hill(t, when(MOLE) + 0.14, when(MOLE) + 0.4, when(MOLE) + 0.56, when(MOLE) + 0.82)
		+ 9 * hill(t, when(MOLE) + 0.56, when(MOLE) + 0.82, when(MOLE) + 1.1, when(MOLE) + 1.6)
end
local LAND = RAMP + 176
local function yAt(d)
	local fly = d - RAMP - 7
	local jump = if fly < -13 then 0 elseif fly < 0 then 6 * (fly + 13) / 13 elseif d < LAND then (function() local u = fly / (LAND - RAMP - 7) return 6 * (1 - u) + 4 * 13 * u * (1 - u) end)() else 0
	return jump + arc(d, WALL, 34, 14)
end
local EDGE = RAMP - 26 -- тут йети упёрся в обрыв
local function yetiAt(t) local free = D0 + V0 * t - 46 local stop = when(EDGE + 46) - 0.35 if t < stop then return free end return (D0 + V0 * stop - 46) + 40 * (1 - exp(-(t - stop) * 2.9)) end
local JUMP, PASS = when(WOLF) - 0.62, 0.95 -- прыжок волка навстречу
local SPRING = JUMP - 1.15 -- выскочил сбоку
cue(SPRING + 0.5, function() SoundRec.play("smash", 0.6, 1) FxRec.shake(2) puff(on(WOLF, 0, 1), 26, 4, 28) end)
cue(JUMP + PASS, function() FxRec.shake(2) puff(on(WOLF - 88, 0, 1), 30, 4.4, 30) end)
for i = 1, 8 do cue(JUMP + PASS + i * 0.07, function() puff(on(WOLF - 88 - i * 5, 0, 1), 6, 3.6, 18) end) end
cue(when(LAND), function() FxRec.shake(1.6) puff(on(LAND, 0, 0.6), 22, 3.6, 26) end)
-- 6. тень: йети перепрыгнул всё и падает сзади. Он летит по лучу солнца к саням, поэтому тень всё время лежит на них.
local SHADE, DROP, END = 22.0, 23.75, 25.6
local SUN = V(sin(0.15) * cos(0.95), sin(0.95), cos(0.15) * cos(0.95)) -- та же сторона солнца в five.mjs
local REST = dAt(30)
cue(DROP, function() FxRec.shake(3) SoundRec.play("smash", 0.5, 1.6) puff(on(REST - 36, 0, 1), 44, 5, 46) for i = 1, 24 do local r = 0.7 + math.random() * 1.8 chunk(on(REST - 36, (math.random() - 0.5) * 34, 1), V(r, r * 0.6, r), if i % 3 == 0 then "8A5A34" else "6DBB3C", V((math.random() - 0.5) * 60, 24 + math.random() * 34, (math.random() - 0.5) * 50), nil, { low = on(REST - 36, 0, 0).Position.Y }) end end)
local live, liveOf
s.stats.cruise = V0
local CUT = 12.0
local function each(t, dt)
	local d = dAt(t)
	local x, y = xAt(t), yAt(d)
	local v = (dAt(t + 0.01) - d) / 0.01
	party:update(dt, d, x, y, v, (xAt(t + 0.02) - x) / 0.02, if v > 12 then "run" else "idle")
	local rest = t > STOP1 + 2.2
	for i, q in list do q.p.mood = if rest then "idle" else nil q.p.speed = if rest then 0 else nil q.act.want.sit = if rest and t < 22.6 then 1 else 0 q.act.want.look = if t > 22.6 and t < DROP + 0.2 then 1 else 0 q.act.want.brace = if t > DROP then 1 else 0 end
	-- человечек
	local fly = if y > 0.5 then min(1, y / 8) else 0
	local under = hill(t, JUMP + 0.05, JUMP + 0.25, JUMP + 0.6, JUMP + 0.95)
	local back = hill(t, 0, 0.01, 0.9, 1.2)
	local breathe = hill(t, 19.7, 20.2, 20.4, 20.9)
	local wipeBrow = hill(t, 20.7, 21.1, 21.6, 22.0)
	local up = hill(t, 22.7, 23.1, 23.8, 24.0)
	local down = hill(t, 22.2, 22.45, 22.7, 23.0)
	seat(me, party, {
		turn = 2.3 * back - 0.6 * hill(t, when(WALRUS) - 0.7, when(WALRUS) - 0.3, when(WALRUS) + 0.3, when(WALRUS) + 0.6) + 2.4 * hill(t, JUMP + 0.6, JUMP + 0.95, 18.9, 19.3) + 2.3 * ease((t - DROP - 0.35) / 0.3) + 0.5 * down,
		twist = 0.45 * back, lean = 0.18 + 0.2 * fly - 1.0 * under - 0.25 * breathe, neck = 0.7 * up - 0.45 * down + 0.2 * breathe - 0.1 * under,
		arm = { mix(mix(1.2, 2.8, fly), 2.7, under), mix(mix(mix(1.2, 2.8, fly), 2.7, under), 2.35, wipeBrow) }, fold = mix(0.3, 1.5, wipeBrow),
	})
	-- йети
	local yd = yetiAt(t)
	local halt = t > when(EDGE + 46) - 0.35
	if t > SHADE - 0.8 then
		local k = (t - SHADE + 0.8) / (DROP - 0.22 - SHADE + 0.8)
		local ray = on(REST - 2, 0, 2).Position + on(REST, 0, 0):VectorToWorldSpace(SUN) * mix(210, 52, clamp(k, 0, 1))
		local w = ease((t - DROP + 0.22) / 0.22)
		w = clamp((t - DROP + 0.22) / 0.22, 0, 1) ^ 1.5
		local land = on(REST - 36, 0, 0)
		yeti.stand(CF(ray:Lerp(land.Position, w)) * land.Rotation, if t < DROP then "air" elseif t < DROP + 0.55 then "idle" else "roar", 0)
		yeti.body.want.brace = hill(t, DROP - 0.05, DROP + 0.05, DROP + 0.4, DROP + 0.7)
	else yeti.stand(on(yd, x * 0.5 * (if d < RAMP then 1 else 0), 0), if halt then "idle" else "run", if halt then 0 else V0)
	yeti.body.want.brace = if halt and t < when(EDGE + 46) + 0.9 then 1 else 0 end
	-- волк
	if t < SPRING then wolf.stand(CF(0, -300, 0), "idle", 0)
	elseif t < SPRING + 0.5 then
		local u = (t - SPRING) / 0.5
		local a, b = on(WOLF + 26, 64, 0).Position, on(WOLF, 0, 0).Position
		wolf.stand(CF(a:Lerp(b, u) + V(0, 4 * 17 * u * (1 - u), 0)) * on(WOLF, 0, 0).Rotation * A(0, pi - 1.1 * (1 - u), 0), "air", 60)
	elseif t < JUMP then wolf.stand(on(WOLF, 0, 0) * A(0, pi, 0), "roar", 0) wolf.body.want.brace = ease((t - JUMP + 0.3) / 0.2)
	elseif t < JUMP + PASS then
		wolf.body.want.brace = 0
		local u = (t - JUMP) / PASS
		wolf.stand(on(WOLF - 88 * u, 0, 4 * 21 * u * (1 - u)) * A(0, pi, 0) * A(0.45 * (1 - 2 * u), 0, 0), "air", 80)
	else
		local k = t - JUMP - PASS
		wolf.stand(on(WOLF - 88 - 34 * (1 - exp(-k * 3)), 0, 0) * A(0, pi + 2.6 * ease((k - 0.5) / 0.9), 0), if k < 0.7 then "trip" else "idle", 0)
		wolf.body.want.sit = if k > 0.8 then 1 else 0 wolf.body.want.no = if k > 0.9 and k < 2 then 1 else 0
	end
	-- великаны считают удар сами: им нужны сани и встреча
	s.d, s.x, s.y, s.v, s.t = d, x, y, max(1, v), t
	WS.CurrentCamera.CFrame = on(d, 0, 12)
	TV.update(d, t, dt)
	s.zone = if d < W then 1 else 2
	s.giantNext = 1
	for _, spot in spots do if liveOf ~= spot.id and d > spot.d - V0 * StrikeT.WARN and d < spot.d then live, liveOf = StrikeT.new(spot, V0), spot.id s.giant = live elseif live and liveOf == spot.id and s.giant then live.t += dt if live.t > live.last then s.giant = nil end end end
	GiantsT.update(dt, s)
	GateT.update(dt, d, me.root.Position + V(0, 2, 0))
end
play(if ARG == "a" then CUT else CUT - 1.5, each, ARG == "b")
if ARG == "b" then play(END - CUT + 1.5, each) end -- внахлёст: пыль и осколки к склейке уже летят
return tapeOut()
