--!nonstrict
-- Костёр. Пламя живое: ложится под ветром, тянется к лапам, подпрыгивает от топота, гаснет и вспыхивает снова. Кто с ним как: SCENE.
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp, abs, floor = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp, math.abs, math.floor
local ease, hill = Kit.ease, Kit.hill
local ROOT = V3(0, 0.6, 0)
local HIGH = 6.6 -- пламя над корнем
local WIDE = 2.1 -- пламя от середины вбок
local CLEAR = 1 -- насколько морда всегда дальше от огня, чем вплотную

type Life = { wind: { { number } }?, burst: { { number } }?, out: { number }?, hide: { number }?, lean: ((number) -> (Vector3, number))?, from: number }
-- Пламя с секунды from. wind { с, по, сила }: дуют от зверя, минус: тянет к нему; burst { секунда, сила }: подпрыгнуло; out { погасло, вспыхнуло }; hide { с, по }: вместо него пляшет другое пламя; lean(t): наклон (оси сцены) и рост.
-- Возвращает, где сейчас верхушка.
local function alive(k: any, b: any, o: Life): (number, number?) -> Vector3
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local function flame(t: number): (CFrame, Vector3, number)
		local tall, v = 0.05 * sin(t * 9) + 0.04 * sin(t * 15.3), V3(0.05 * sin(t * 6.1), 0, 0.05 * cos(t * 7.3))
		local start = ease((t - o.from) / 0.3)
		tall *= start
		v *= start
		for _, q in o.wind or {} do
			local u = hill(t, q[1], q[1] + 0.14, q[2], q[2] + 0.25)
			v += away * (1.15 * q[3] * u + (if q[3] > 0 then 0.08 * u * sin(t * 40) else 0))
			tall -= 0.28 * abs(q[3]) * u
			if t > q[2] and q[3] > 0 then -- выпрямилось и встало выше прежнего
				local s = t - q[2]
				tall += 0.75 * q[3] * exp(-3 * s) * sin(min(pi, s * 7))
			end
		end
		for _, q in o.burst or {} do
			local u = t - q[1]
			if u > 0 then
				tall += q[2] * exp(-2.6 * u) * min(1, u * 12) * (1 + 0.15 * sin(u * 30))
			end
		end
		if o.lean then
			local w, up = o.lean(t)
			v += w
			tall += up
		end
		local size = 1
		if o.out then
			if t > o.out[2] then
				local u = t - o.out[2]
				size = min(1, u * 9) * (1 + 0.3 * exp(-5 * u) * sin(u * 18))
			else
				size = 1 - ease((t - o.out[1]) / 0.16)
			end
		end
		if o.hide then
			size *= 1 - ease((t - o.hide[1]) / 0.3) + ease((t - o.hide[2] + 0.1) / 0.12)
		end
		size = max(size, 0.03)
		local far = min(v.Magnitude, 1.25)
		local at = CFrame.identity
		if far > 0.001 then
			local d = k.thing:VectorToObjectSpace(v.Unit)
			at = CFrame.fromAxisAngle(V3(d.Z, 0, -d.X), far)
		end
		local fat = 1 - 0.22 * clamp(tall, -1, 1.2)
		return at, V3(size * fat, size * (1 + max(if tall > 0 then 0.72 * tall else tall, -0.6)), size * fat), tall
	end
	flame = b:once(flame)
	k:toy("Flame", function(t: number): (CFrame, Vector3?)
		if t < o.from then
			return CFrame.identity, nil
		end
		local at, size = flame(t)
		return at, size
	end)
	local d = k.thing:VectorToObjectSpace(away)
	local far = math.atan2(d.X, d.Z)
	for i, q in { { far + 1.1, 1.15, 0.62, 0.85 }, { far - 1.1, 0.95, 0.5, 1.2 } } do -- ещё два языка, оба с дальней от морды стороны: угол, от середины, толщина, как тянется вверх
		b:twin("Flame", "GlowFire", function(t: number): (CFrame?, Vector3?)
			if t < o.from then
				return nil, nil
			end
			local at, size, up = flame(t)
			local grow = ease((t - o.from) / 0.35)
			local out = V3(sin(q[1]), 0, cos(q[1]))
			local own = 0.62 + 0.13 * sin(t * (7.5 + i) + 2 * i) + q[4] * max(0, up) * (1 + 0.2 * sin(t * (11 - 2 * i) + i))
			local w = q[3] * size.X * grow
			local lean = 0.16 / (1 + 1.6 * max(0, up)) -- высокий стоит прямее
			return at * CF(out * q[2] * size.X * grow) * A(lean * out.Z + 0.5 * lean * sin(t * 6 + 3 * i), 2.4 * i, -lean * out.X + 0.5 * lean * cos(t * 5.3 + i)), V3(w, max(0.03, min(size.Y, 1) * own * grow), w)
		end)
	end
	for _, q in o.burst or {} do
		b:burst(q[1] + 0.03, k.thing * V3(0, 3, 0), floor(8 + 14 * q[2]), "spark", { speed = 16 + 12 * q[2], spread = 40, life = 1 })
	end
	if o.out then -- дым, потом снова вспыхнуло
		b:spray(o.out[1] + 0.05, o.out[2] - 0.1, 0.12, k.thing * V3(0, 1.4, 0), 3, "steam", { color = Color3.fromHex("B9BEC9"), color2 = Color3.fromHex("8D93A3"), size = 1.4, speed = 7 })
		b:burst(o.out[2], k.thing * V3(0, 2, 0), 18, "spark", { speed = 18, spread = 50 })
	end
	b:light(13, "FFD58C", function(t: number): (Vector3?, number?, number?) -- отсвет на снегу дышит вместе с пламенем
		local s = hill(t, o.from, o.from + 0.4, k.long - 0.6, k.long)
		if s < 0.02 or o.out and t > o.out[1] and t < o.out[2] or o.hide and t > o.hide[1] + 0.15 and t < o.hide[2] then
			return nil
		end
		local _, size = flame(t)
		return k.thing.Position, (0.6 + 0.4 * s) * (1 + 0.03 * sin(t * 11)) * clamp(0.8 + 0.2 * size.Y, 0.8, 1.35), min(1, s * (0.3 + 0.35 * size.Y))
	end)
	return function(t: number, share: number?): Vector3
		local at, size = flame(max(t, o.from))
		return k.thing * (ROOT + at * V3(0, HIGH * size.Y * (share or 1), 0))
	end
end

-- Кого гладят у огня, тот опускает голову. Кто достал бы ею до пламени, стоит ещё дальше. ! у выросшего.
local BOW: { [string]: number } = { ["grove_tortoise!"] = 2.6, ["frost_mammoth!"] = 2.6, toxic_hydra = 0.8, ["snow_markhor!"] = 0.7, ["sand_moloch!"] = 0.6 }
-- Подошёл к огню насколько можно. neck: как высоко держит голову.
local function safe(k: any, neck: number?, gap: number?): number -- где стоять, чтобы до огня остался stud с запасом
	local far = (gap or 0.5) + CLEAR + (BOW[if k.big then k.s .. "!" else k.s] or 0)
	return max(Craft.room(k, 0, neck or 0.1, far), k:at(0, 0, 0).Z + WIDE + far + 0.03 * k.h - k:tip("nose").Z) -- высокая морда тоже не над огнём: он взлетает и клонится
end
local function near(k: any, t: number, neck: number?, gap: number?): number
	local z = safe(k, neck, gap)
	if k.air then
		k:wait(t)
		k:glide(t + 0.5 + 0.008 * k.h, 0, 0, z)
		return k:last()[1]
	end
	return Craft.walk(k, t, z)
end
local SMOKE = { color = Color3.fromHex("8A8F9C"), color2 = Color3.fromHex("5F6470"), speed = 5, size = 0.9 }

local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки и прыгуны: протянул лапу погреть. Хорошо... Ай! Затряс лапой, подул на неё и сунул в снег: пшшш.
function SCENE.paw(k, b)
	local t = 0.7 * Craft.notice(k)
	local go = near(k, t, 0.15, if k.kind == "hop" then 1.3 else 0.7)
	local hop = k.kind == "hop"
	local s = k.dir
	local c = k:at(0, 0, 0)
	local h = go + 0.45
	local hot = h + 0.75
	local cool = hot + 1.35
	alive(k, b, { from = h, burst = { { hot, 0.55 } }, lean = function(now: number): (Vector3, number)
		return V3(0, 0, 0.24) * hill(now, h, h + 0.4, hot, hot + 0.3), 0
	end })
	k:cue(h, "gust", 0.25)
	local l = k:front(s)
	local z = k:last()[3]
	local reach = V3(0.5 * l.a.X, 0.62 * k.len + 0.6, max(c.Z + 4.2, z + l.a.Z - 0.75 * k.len))
	local function shake(now: number): Vector3 -- трясёт у груди
		return k:home(l, now) + V3(0.12 * k.len * s * sin((now - hot) * 30), 0.75 * k.len, -0.2 * k.len + 0.1 * k.len * cos((now - hot) * 30))
	end
	local function blowing(now: number): Vector3
		return k:home(l, now) + V3(0, 0.85 * k.len, -0.15 * k.len)
	end
	local dip = V3(l.a.X + 0.1 * k.len * s, 0, 0)
	if hop then -- у прыгуна лапки сверху
		local arm = if s > 0 then "armR" else "armL"
		local own = Craft.here(k) * k:tip("nose")
		k:touch(arm, h - 0.35, h, hot, hot + 0.12, V3(0.3 * own.X + 0.08 * k.h * s, own.Y - 0.12 * k.h, max(c.Z + 2.7, own.Z - 0.1 * k.h)), 1.4)
		k:touch(arm, hot + 0.08, hot + 0.2, cool - 0.1, cool + 0.3, function(now: number): Vector3
			return Craft.at(k, now) * (k:tip("nose") + V3(0.12 * k.h * s + 0.04 * k.h * sin(now * 32) * hill(now, hot, hot + 0.1, hot + 0.6, hot + 0.75), -0.13 * k.h, -0.1 * k.h))
		end, 1.4)
		k:leap(hot + 0.02, 0, z + 0.14 * k.h, 0, 0.8 + 0.04 * k.h)
	else
		k:paw(l, h - 0.4, cool + 0.75, { { h, reach, 0.6 }, { hot, reach, 0.6 }, { hot + 0.14, shake, -0.2 }, { hot + 0.7, shake, -0.2 }, { hot + 0.85, blowing, 0.2 }, { cool - 0.1, blowing, 0.2 }, { cool + 0.12, function(now: number): Vector3
			return k:home(l, now) + dip - V3(l.a.X, 0, 0)
		end, 0, hit = true }, { cool + 0.5, function(now: number): Vector3
			return k:home(l, now) + dip - V3(l.a.X, 0, 0)
		end, 0 } })
	end
	k:look(h, "", 0)
	k:pose(h - 0.1, h + 0.25, hot - 0.05, hot + 0.05, { shut = 0.9, neck = 0.06, tilt = 0.14 * s, tail = 0.25, ears = 0.2 }) -- блаженство
	k:pose(hot, hot + 0.08, hot + 0.4, hot + 0.75, { neck = 0.24, jaw = -0.5, ears = -0.9, slide = 0.06, tail = -0.4 })
	k:cue(hot, "yip", 1)
	b:burst(hot, reach, 8, "spark", { speed = 9 })
	k:pose(hot + 0.65, hot + 0.85, cool - 0.12, cool + 0.05, { neck = -0.2, tilt = -0.16 * s, look = -0.1 * s, jaw = -0.15 }) -- дует на лапу
	b:spray(hot + 0.85, cool - 0.15, 0.1, function()
		return b:bite()
	end, 2, "steam", { size = 0.6, speed = 6 })
	k:cue(cool + 0.12, "sneeze", 0.35)
	b:spray(cool + 0.12, cool + 0.6, 0.1, function(now: number): Vector3
		return if hop then b:tip(if s > 0 then "armR" else "armL") else k:home(l, now)
	end, 4, "steam", { speed = 6 })
	k:pose(cool + 0.05, cool + 0.25, cool + 0.5, cool + 0.8, { neck = -0.12, shut = 0.9, lift = -0.03, ears = 0.3 })
	Ways.joy(k, cool + 0.65, cool + 1.2)
	return Ways.shed(k, b, cool + 0.8)
end
SCENE.hop = SCENE.paw

-- Копытные: на дыбы, копытами оземь, и пламя подпрыгивает. Со второго раза выше него самого, искра села на рог.
function SCENE.hoof(k, b)
	local t = 0.7 * Craft.notice(k)
	local go = near(k, t, 0.2, 1.3)
	local one = go + 0.72
	local two = one + 1.15
	local sit = two + 0.75
	local off = sit + 0.8
	alive(k, b, { from = one, burst = { { one + 0.04, 0.6 }, { two + 0.04, 1.35 } } })
	local z = k:last()[3]
	for i, h in { one, two } do
		k:rear(h - 0.68, h - 0.24, h, if i == 1 then 0.3 else 0.42)
		k:cue(h, "thud", 1.5)
		k:cue(h + 0.05, "gust", if i == 1 then 0.4 else 0.8)
		k:snow(h, V3(0, 0, z + k:front(1).a.Z), 0.14 * k.h, 0.8)
		k:pose(h, h + 0.09, h + 0.15, h + 0.45, { neck = 0.06, lift = -0.03, ears = -0.4 })
	end
	k:look(one, "", 0)
	k:pose(two + 0.1, two + 0.35, sit - 0.1, sit, { neck = 0.24, ears = 0.6, slide = 0.03 }) -- глядит вверх
	local tip = if k:has("hornR") then "hornR" else "brow"
	b:put("ball", clamp(0.09 * k.h, 0.8, 1.6), "FF9A2E", function(now: number): (any, any)
		if now < two + 0.1 or now > off + 0.12 then
			return nil, nil
		elseif now < sit then
			return b:fly(k.thing * V3(0, 5, 0), function()
				return b:tip(tip)
			end, two + 0.1, sit, 2.5, now), nil
		end
		return b:tip(tip), 1 + 0.18 * sin(now * 21)
	end, 0, true)
	b:spray(sit, off, 0.16, function()
		return b:tip(tip)
	end, 2, "steam", SMOKE)
	k:pose(sit, sit + 0.15, off - 0.25, off - 0.1, { tilt = 0.32 * k.dir, look = -0.2 * k.dir, neck = 0.08, ears = 0.5 }) -- скосил глаз на рог
	k:pose(off - 0.3, off - 0.06, off + 0.2, off + 0.45, { neck = 0.3, head = 0.34, jaw = -0.35, tilt = 0.2 * k.dir }) -- фух вверх
	k:cue(off, "gust", 0.6)
	b:spray(off - 0.02, off + 0.25, 0.07, function()
		return CFrame.lookAt(b:bite(), b:tip(tip)) * A(-pi / 2, 0, 0)
	end, 5, "steam", { speed = 16 + 0.5 * k.h, spread = 14, gravity = 0, size = 0.8 })
	b:burst(off + 0.1, function()
		return b:tip(tip)
	end, 12, "spark", { speed = 11, spread = 100 })
	return Ways.shed(k, b, off + 0.3)
end

-- Тяжёлые: дунул, пламя легло. Встало вдвое выше и пыхнуло в морду: чёрный нос, чих сажей.
function SCENE.heavy(k, b)
	local t = 0.6 * Craft.notice(k)
	local go = near(k, t, 0.1, 2.9)
	local h = go + 0.72
	local z = h + 0.62
	local puff = z + 0.32 -- пыхнуло в ответ
	local sneeze = puff + 1.35
	local top = alive(k, b, { from = h - 0.02, wind = { { h, z, 1 }, { puff - 0.05, puff + 0.2, -0.5 } }, burst = { { puff - 0.1, 0.6 } } })
	Ways.blow(k, b, h, function(now: number): Vector3
		return top(now, 0.4)
	end)
	k:cue(z + 0.1, "gust", 0.8)
	k:look(h - 0.4, "", 0)
	k:pose(z, z + 0.15, puff - 0.05, puff + 0.05, { neck = 0.08, ears = 0.6 })
	b:burst(puff, function(now: number)
		return top(now, 0.9)
	end, 20, "spark", { speed = 15, spread = 100 })
	k:cue(puff, "yip", 0.8)
	Ways.start(k, puff, 1.5)
	k:pose(puff + 0.02, puff + 0.12, sneeze - 0.5, sneeze - 0.3, { shut = 1 })
	if #k.legs <= 4 and not k.air then
		Craft.aside(k, puff + 0.1, 1.6, 0.2)
	end
	local r = clamp(0.1 * k.h, 0.9, 2)
	b:put("ball", r, "2A2A33", function(now: number): (any, any) -- нос в саже
		return if now > puff + 0.05 and now < sneeze then b:tip("nose") else nil, nil
	end)
	b:spray(puff + 0.2, sneeze - 0.1, 0.15, function()
		return b:tip("nose")
	end, 2, "steam", SMOKE)
	k:look(puff + 0.6, "owner", 0.8)
	k:pose(puff + 0.65, puff + 0.85, sneeze - 0.35, sneeze - 0.15, { neck = 0.05, tilt = 0.22 * k.dir, ears = -0.5 })
	k:look(sneeze - 0.45, "", 0)
	k:pose(sneeze - 0.4, sneeze - 0.1, sneeze - 0.05, sneeze + 0.04, { neck = 0.26, head = 0.14, jaw = -0.3 })
	k:pose(sneeze - 0.02, sneeze + 0.07, sneeze + 0.14, sneeze + 0.5, { neck = -0.16, shut = 1, ears = -0.8, lift = -0.03 })
	k:cue(sneeze, "sneeze", 1.2)
	b:burst(sneeze, function()
		return b:tip("nose")
	end, 18, "steam", { color = Color3.fromHex("4A4A55"), color2 = Color3.fromHex("8A8F9C"), speed = 13, spread = 70, size = 1.2 })
	Ways.joy(k, sneeze + 0.5, sneeze + 1.2)
	return Ways.shed(k, b, sneeze + 0.6)
end

-- Низкие греют зад: повернулся к огню хвостом, млеет, хвост задымился. Ой! Хлоп хвостом в снег: пшшш.
function SCENE.low(k, b)
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local z = max(c.Z + 3 + k.body.back, 0.1 * k.h)
	local hop = k.s == "shroom_armadillo" and not k.big -- короткие лапы под круглым телом в быстром развороте волочатся: подскоком
	local go = if hop then k:leap(t, 0, z, 0, 1 + 0.06 * k.h, pi * 0.96 * k.dir) + 0.1 else k:spin(t, 0, z, pi * 0.96 * k.dir)
	local h = go + 0.1
	local hot = h + 1.15
	local plop = hot + 0.62
	alive(k, b, { from = h, burst = { { hot, 0.5 } }, lean = function(now: number): (Vector3, number)
		return V3(0, 0, 0.35) * hill(now, h, h + 0.4, hot, hot + 0.3), 0.1 * hill(now, h, h + 0.4, hot, hot + 0.3)
	end })
	k:cue(h, "gust", 0.25)
	k:look(h - 0.2, "", 0)
	k:pose(h, h + 0.3, hot - 0.1, hot, { shut = 0.9, neck = 0.12, tail = 0.3, lift = -0.03 })
	k:curve(h, hot, "shift", function(now: number): number -- вертит задом
		return 0.045 * sin((now - h) * 9) * hill(now, h, h + 0.25, hot - 0.2, hot)
	end)
	local function tail(): Vector3
		return b:tip("tail")
	end
	b:spray(hot - 0.45, plop, 0.09, tail, 2, "steam", SMOKE)
	b:put("ball", clamp(0.13 * k.h, 0.7, 1.3), "FF8A2A", function(now: number): (any, any) -- уголёк на хвосте
		return if now > hot - 0.2 and now < plop then tail() else nil, 1 + 0.2 * sin(now * 25)
	end, 0, true)
	k:cue(hot, "yip", 1)
	k:pose(hot, hot + 0.08, hot + 0.3, hot + 0.5, { neck = 0.26, jaw = -0.6, ears = -0.8, look = 0.35 * k.dir })
	local far = z + 0.35 * k.h
	local land = k:leap(hot + 0.08, 0, far, 0, 1 + 0.08 * k.h, pi * 0.96 * k.dir)
	plop = max(plop, land)
	k:pose(plop - 0.12, plop + 0.04, plop + 0.75, plop + 1.05, { tail = -1.1, lift = -0.05, pitch = 0.08, hinge = -1, shut = 0.8 })
	k:cue(plop, "thud", 0.7)
	k:cue(plop + 0.05, "sneeze", 0.4)
	b:spray(plop, plop + 0.7, 0.08, function(now: number): Vector3
		return tail() * V3(1, 0.3, 1)
	end, 5, "steam", { speed = 8, spread = 50 })
	b:burst(plop, function()
		return tail() * V3(1, 0.2, 1)
	end, 12, "snow")
	if hop then
		k:wait(plop + 0.85)
		k:leap(plop + 0.85, 0, 0, 0, 1 + 0.06 * k.h, 0)
	end
	return Ways.shed(k, b, plop + 0.95)
end

-- Рукастые жарят зефир на когте: загорелся! Задул и съел.
function SCENE.hand(k, b)
	local t = 0.6 * Craft.notice(k)
	local go = near(k, t, 0.05, 2)
	local yeti = k.s == "yeti_king"
	k.aslant = yeti
	local s = k.dir
	local side = if s > 0 then "armR" else "armL"
	local c = k:at(0, 0, 0)
	local h = go + 0.5
	local lit = h + 0.95
	local puff = lit + 1.0
	local z = puff + 0.65
	alive(k, b, { from = h - 0.2, burst = { { lit, 0.5 } }, lean = function(now: number): (Vector3, number)
		return V3(0.12 * s, 0, 0.3) * hill(now, h, h + 0.3, lit, lit + 0.3), 0
	end })
	k:cue(h - 0.2, "gust", 0.25)
	local own = Craft.here(k) * k:tip("nose")
	local r = clamp(0.13 * k.h, 1.1, 2.6)
	local over = V3(0.06 * k.h * s, 4.2 + 0.2 * k.h, max(c.Z + 2.6 + (if yeti then 0.12 else 0.06) * k.h, own.Z - 0.22 * k.h))
	local high = V3(0.1 * k.h * s, own.Y + 0.02 * k.h, own.Z - 0.17 * k.h)
	local wrist = if yeti then k:front(s).bones[#k:front(s).bones] else nil
	local function claw(): Vector3
		return (if wrist then b:bone(wrist) + V3(0, 0.06 * k.h, -0.08 * k.h) else b:tip(side)) + V3(0, 0.3 * r, 0)
	end
	Craft.hold(k, side, go, h - 0.05, z, z + 0.45, function(now: number): Vector3
		local p = over + V3(0, 0.12 * sin(now * 5), 0)
		p = p:Lerp(high, ease((now - lit - 0.05) / 0.3))
		return p:Lerp(b:bite(), ease((now - z + 0.32) / 0.28))
	end, 1.6)
	for _, q in { { h - 0.45, h + 0.45, "FFFFFF" }, { h + 0.45, lit, "F3D9A4" }, { lit, puff, "FF9430" }, { puff, z + 0.04, "8A5A33" } } do -- белый, румяный, горит, готов
		b:put("ball", r, q[3], function(now: number): (any, any)
			return if now >= q[1] and now < q[2] then claw() else nil, if q[3] == "FF9430" then 1.25 + 0.15 * sin(now * 31) else min(1, ease((now - h + 0.45) / 0.15) + 0.05)
		end, nil, q[3] == "FF9430")
	end
	b:spray(lit, puff, 0.12, claw, 3, "spark", { speed = 7, spread = 25 })
	k:look(h - 0.3, "", 0)
	k:pose(h - 0.1, h + 0.2, lit - 0.1, lit, { neck = -0.06, tilt = 0.12 * s, ears = 0.3 })
	k:pose(lit, lit + 0.1, lit + 0.35, lit + 0.6, { neck = 0.2, jaw = -0.5, ears = -0.8, slide = 0.04 })
	k:cue(lit, "yip", 0.9)
	k:pose(puff - 0.35, puff - 0.1, puff - 0.05, puff + 0.03, { neck = 0.14, chest = 0.04 })
	k:pose(puff - 0.04, puff + 0.06, puff + 0.2, puff + 0.36, { neck = -0.08, jaw = -0.25 })
	k:cue(puff, "gust", 0.7)
	b:burst(puff, claw, 10, "steam", SMOKE)
	k:pose(z - 0.3, z - 0.1, z - 0.02, z + 0.08, { jaw = -0.7 })
	k:cue(z, "chomp", 1.1)
	b:burst(z, function()
		return b:bite()
	end, 6, "food", { speed = 7 })
	return Ways.fed(k, b, z + 0.1, 3)
end

-- Птицы раздувают крыльями: взмах, ещё, и на третий пламя так полыхнуло, что хохолок назад.
function SCENE.bird(k, b)
	local t = 0.7 * Craft.notice(k)
	local go = near(k, t, 0.1, 0.8)
	local h = { go + 0.45, go + 0.95, go + 1.45 }
	local boom = h[3] + 0.12
	alive(k, b, { from = h[1], wind = { { h[1], h[1] + 0.16, 0.35 }, { h[2], h[2] + 0.16, 0.5 }, { h[3], h[3] + 0.12, 0.6 } }, burst = { { h[1] + 0.15, 0.25 }, { h[2] + 0.15, 0.5 }, { boom, 1.5 } } })
	k:look(go, "", 0)
	for i, q in h do
		k:pose(q - 0.34, q - 0.1, q - 0.07, q + 0.02, { spread = 1, beat = 0.85, neck = 0.1, pitch = 0.05, lift = 0.02 })
		k:pose(q - 0.05, q + 0.05, q + 0.09, q + 0.2, { spread = 1, beat = -0.55, neck = -0.08, lift = -0.03 })
		k:cue(q, "gust", 0.4 + 0.25 * i)
	end
	k:cue(boom + 0.05, "yip", 0.9)
	Ways.start(k, boom + 0.03, 2)
	k:pose(boom + 0.05, boom + 0.2, boom + 0.5, boom + 0.9, { spread = 1, beat = 0.6, jaw = -0.6 })
	Craft.aside(k, boom + 0.08, 2, 0.3)
	local calm = boom + 1
	k:pose(calm, calm + 0.25, calm + 0.6, calm + 0.85, { neck = -0.1, tilt = 0.35 * k.dir, ears = 0.6 }) -- это я?
	k:look(calm + 0.05, "owner", 0.9)
	Ways.joy(k, calm + 0.7, calm + 1.4)
	return Ways.shed(k, b, calm + 0.85)
end
-- Огненные ему родня: феникс расправился, и пламя выросло; поклонился, и оно поклонилось.
local function kin(k: any, b: any): any
	local t = 0.7 * Craft.notice(k)
	local go = near(k, t, 0.1, 4.3)
	local up, bow = go + 0.5, go + 1.75
	local last = bow + 1.15
	alive(k, b, { from = up - 0.3, burst = { { last, 0.9 } }, lean = function(now: number): (Vector3, number)
		return V3(0, 0, 0.7) * hill(now, bow + 0.15, bow + 0.5, bow + 0.8, last), 0.9 * hill(now, up - 0.05, up + 0.3, up + 0.6, up + 0.95) - 0.1 * hill(now, bow, bow + 0.4, bow + 0.8, last)
	end })
	k:look(go, "", 0)
	k:pose(up - 0.35, up, up + 0.55, up + 0.9, { spread = 1, beat = 0.85, neck = 0.28, chest = 0.06, tail = 0.5, lift = 0.02 })
	k:cue(up - 0.3, "gust", 0.6)
	k:cue(up, "yip", 0.9)
	k:pose(bow - 0.25, bow + 0.15, bow + 0.7, bow + 1, { neck = -0.42, head = -0.1, pitch = -0.1, hinge = -1, lift = -0.05, spread = 0.6, beat = -0.2, tail = 0.4, shut = 0.8 })
	Craft.step(k, bow - 0.2, k.dir, 0.25, 0.1)
	k:cue(last, "gust", 0.7)
	k:pose(last - 0.05, last + 0.15, last + 0.4, last + 0.7, { spread = 1, beat = 0.7, neck = 0.2, tail = 0.3 })
	Ways.joy(k, last + 0.4, last + 1.1)
	return Ways.shed(k, b, last + 0.65)
end

-- Парящих поднял тёплый воздух: всплыл над огнём, качается, жмурится. Снизу полыхнуло, и его подбросило кувырком.
function SCENE.fly(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local z = max(0.35 * c.Z, c.Z + 1.5 + 0.12 * k.h)
	local y = max(0, 8.6 - k:now("belly").Y)
	local up = t + 1.15 + 0.01 * k.h
	local pop = up + 1.35
	local roll = pop + 0.95 + 0.004 * k.h
	local back = safe(k, 0, 0.8)
	alive(k, b, { from = up - 0.5, burst = { { pop, 0.65 } } })
	k:wait(t)
	k:glide(t + 0.45 * (up - t), 0, 0.75 * y, max(back, 0))
	k:glide(up, 0, y, z)
	k:glide(up + 0.45, 0, y + 0.05 * k.h, z)
	k:glide(up + 0.9, 0, y - 0.02 * k.h, z)
	k:glide(pop, 0, y + 0.02 * k.h, z)
	k:glide(pop + 0.6, 0, max(y + 0.12 * k.h + 1, Craft.clear(k) + 1.5), 0.5 * z)
	k:glide(roll + 0.75 + 0.04 * y, 0, 0, max(back, 0))
	k:look(up - 0.3, "", 0)
	k:cue(up - 0.5, "gust", 0.3)
	k:pose(up - 0.3, up, pop - 0.1, pop, { shut = 0.9, spread = 1, neck = 0.06, tail = 0.3, fold = 0.2 })
	k:curve(up - 0.2, pop, "roll", function(now: number): number
		return 0.13 * sin((now - up) * 5.5) * hill(now, up - 0.2, up + 0.2, pop - 0.3, pop)
	end)
	b:spray(up - 0.4, pop, 0.2, V3(c.X, 7.4, c.Z), 2, "steam", { speed = 6, size = 0.9 })
	k:cue(pop, "toss", 1)
	k:cue(pop + 0.03, "yip", 0.9)
	k:pose(pop, pop + 0.1, pop + 0.4, roll + 0.2, { neck = 0.2, jaw = -0.5, spread = 1, ears = -0.6, tail = 0.4 })
	if k.s ~= "crystal_dragon" then
		Craft.roll(k, pop + 0.05, roll, k.dir)
	end
	return Ways.shed(k, b, roll + 0.8)
end

-- Щупальца: плюнул водой, костёр пшикнул и погас. Стыдно... а он как вспыхнет!
function SCENE.tent(k, b)
	local t = 0.7 * Craft.notice(k)
	local go = near(k, t, 0.1, 1)
	local h = go + 0.45
	local c = k:at(0, 0, 0)
	local hit = b:jet(h, h + 0.42, function()
		return b:bite()
	end, V3(c.X, 2.4, c.Z), 1.2, 1)
	local back = hit + 1.75
	alive(k, b, { from = hit, out = { hit + 0.05, back } })
	k:look(h - 0.3, "", 0)
	k:pose(h - 0.45, h - 0.1, h - 0.04, h + 0.03, { neck = 0.14, lift = 0.02, shut = 0.6, spread = 0.5 })
	k:pose(h - 0.04, h + 0.05, h + 0.42, h + 0.65, { neck = -0.08, jaw = -0.5, spread = 1 })
	k:cue(h, "spout", 1)
	k:cue(hit, "gust", 0.6)
	k:cue(hit + 0.05, "sneeze", 0.4)
	b:burst(hit + 0.05, V3(c.X, 2, c.Z), 22, "steam", { size = 2, speed = 10, spread = 70 })
	k:look(hit + 0.45, "owner", 0.95)
	k:pose(hit + 0.35, hit + 0.65, back - 0.25, back - 0.05, { neck = -0.14, tilt = 0.25 * k.dir, arms = 0.7, spread = -0.3, lift = -0.03 }) -- это не я
	k:look(back - 0.1, "", 0)
	k:cue(back, "gust", 0.9)
	k:cue(back + 0.04, "yip", 0.8)
	Ways.start(k, back + 0.02, 1.8)
	k:pose(back, back + 0.12, back + 0.5, back + 0.9, { spread = 1, jaw = -0.5 })
	Craft.aside(k, back + 0.08, 2, 0.2)
	Ways.joy(k, back + 0.75, back + 1.4)
	return Ways.shed(k, b, back + 0.9)
end

-- Выросшие щупальца греются вполоборота: одно, другое... Ой, припекло! Подул на кончик.
local function toast(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	k.straight = true
	local c = k:at(0, 0, 0)
	local s = k.dir
	local z = safe(k, 0, 1.4 + 0.07 * k.h)
	local go = t + 0.75
	k:wait(t)
	k:glide(t + 0.35, 0, 0, z)
	k:glide(go, 0, 0, z, 0.35 * s)
	local one, two = go + 0.55, go + 1.3
	local hot = two + 0.5
	local puff = hot + 0.75
	alive(k, b, { from = one - 0.2, burst = { { hot, 0.7 } }, lean = function(now: number): (Vector3, number)
		return V3(0.35 * s * (hill(now, two - 0.3, two, hot, hot + 0.2) - hill(now, one - 0.3, one, two - 0.4, two - 0.1)), 0, 0.3) * hill(now, one - 0.2, one, hot, hot + 0.3), 0
	end })
	k:wait(hot + 0.05)
	k:glide(hot + 0.6, 0, 0, z + 0.16 * k.h, 0.35 * s) -- отпрянул
	local function warm(side: number): (number) -> Vector3
		return function(now: number): Vector3
			return V3(4.6 * side, 6.6 + 0.35 * sin(now * 6 + side), c.Z + (if k.s == "candy_kraken" then 4.4 else 6.1))
		end
	end
	local a, d = if s > 0 then "tentAL" else "tentAR", if s > 0 then "tentAR" else "tentAL"
	k:touch(a, one - 0.5, one, two + 0.1, two + 0.5, warm(-s), 1.4)
	k:touch(d, two - 0.55, two, hot, hot + 0.12, warm(s), 1.4)
	k:touch(d, hot + 0.08, hot + 0.35, puff + 0.55, puff + 1, function(now: number): Vector3 -- припекло: к губам
		return Craft.at(k, now) * (k:tip("nose") + V3(0.13 * k.h * s + 0.03 * k.h * sin(now * 32) * hill(now, hot + 0.3, hot + 0.35, puff - 0.3, puff - 0.1), 0.04 * k.h, -0.2 * k.h))
	end, 1.5)
	k:look(one - 0.3, "", 0)
	k:pose(one - 0.1, one + 0.2, hot - 0.05, hot + 0.05, { shut = 0.9, spread = 0.3 })
	k:pose(one - 0.3, one, two - 0.3, two, { roll = 0.05 * s, tilt = 0.12 * s })
	k:pose(two - 0.3, two, hot, hot + 0.1, { roll = -0.05 * s, tilt = -0.12 * s })
	k:cue(hot, "yip", 1)
	b:burst(hot, warm(s), 14, "spark", { speed = 11 })
	k:cue(one - 0.25, "gust", 0.25)
	k:cue(two - 0.35, "gust", 0.25)
	Ways.start(k, hot, 1.4)
	b:spray(hot + 0.1, puff + 0.1, 0.1, function()
		return b:tip(d)
	end, 2, "steam", SMOKE)
	k:pose(puff - 0.3, puff - 0.06, puff, puff + 0.06, { neck = 0.12, shut = 0.5 })
	k:pose(puff - 0.02, puff + 0.08, puff + 0.5, puff + 0.75, { neck = -0.08, jaw = -0.35, tilt = 0.1 * s })
	k:cue(puff, "gust", 0.6)
	b:spray(puff, puff + 0.5, 0.08, function()
		return CFrame.lookAt(b:bite(), b:tip(d)) * A(-pi / 2, 0, 0)
	end, 4, "steam", { speed = 14, spread = 14, gravity = 0, size = 1 })
	Ways.joy(k, puff + 0.7, puff + 1.3)
	return Ways.shed(k, b, puff + 0.8)
end

-- Выросший задул костёр, как свечку на торте. Горд. За его гордостью пламя пых! и он сам вздрогнул.
local function candle(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local stomp = k.kind == "hoof" or k.kind == "hop" -- эти гасят топотом: снег накрыл огонь
	local go = near(k, t, 0.1, if k.s == "toxic_angler" then 4 elseif k.air then 1.8 else 1.4)
	local h = go + 0.85
	if stomp then
		h = if k.kind == "hop" then k:leap(go, 0, k:last()[3], 0, 1.6 + 0.1 * k.h) else go + 0.75
	end
	local off = h + (if stomp then 0.12 else 0.32)
	local proud = off + 0.45
	local back = proud + 1.1
	local top = alive(k, b, { from = if stomp then h else go + 0.1, out = { off, back }, wind = if stomp then nil else { { go + 0.25, h - 0.12, -0.3 }, { h, h + 0.6, 0.9 } } })
	if stomp then
		if k.kind == "hoof" then
			k:rear(go + 0.05, h - 0.24, h, 0.34)
		end
		k:cue(h, "thud", 1.8)
		k:cue(h + 0.02, "gust", 0.6)
		k:pose(h, h + 0.08, h + 0.14, h + 0.45, { lift = -0.04, neck = -0.1, ears = -0.4 })
		k:snow(h, V3(0, 0, k:last()[3] + (if #k.legs > 0 then k:front(1).a.Z else 0)), 0.16 * k.h, 1)
		local c = k:at(0, 0, 0)
		b:burst(h + 0.03, V3(0, 1, c.Z + 4), 26, "snow", { speed = 22, spread = 60, size = 1.8 })
	else
		k:cue(go + 0.1, "gust", 0.4)
		k:pose(go, h - 0.18, h - 0.1, h + 0.04, { neck = 0.16, head = 0.08, chest = 0.08, jaw = -0.5, spread = 0.7, beat = 0.4 }) -- тянет воздух, пламя к нему
		Ways.blow(k, b, h, function(now: number): Vector3
			return top(min(now, off), 0.5)
		end)
		if k:has("trunk") then
			Craft.show(k, "trunk", h - 0.6, h - 0.1, h + 0.5, h + 0.95, function(now: number): Vector3
				return Craft.at(k, now) * V3(0, 0.55 * k.h, k:tip("nose").Z - 0.12 * k.h)
			end, 1.3)
		end
	end
	k:look(proud, "owner", 0.95)
	k:pose(proud, proud + 0.3, back - 0.05, back + 0.05, { neck = 0.24, chest = 0.06, tail = 0.4, ears = 0.4, spread = 0.7 })
	k:cue(back, "gust", 1)
	k:look(back + 0.05, "", 0)
	Ways.start(k, back + 0.04, 2)
	k:pose(back + 0.03, back + 0.14, back + 0.4, back + 0.8, { jaw = -0.6, spread = 1, beat = 0.5 })
	k:cue(back + 0.05, "yip", 1)
	Craft.aside(k, back + 0.1, 1.8, 0.2)
	Ways.joy(k, back + 0.85, back + 1.5)
	return Ways.shed(k, b, back + 0.95)
end
-- Кристальный дракон дохнул, и пламя стало его цвета: вытянулось змейкой. Он сделал петлю, змейка повторила. Пых, и снова рыжее.
local SERPENT = { "58E8DC", "62D6E8", "78BDF0", "8FA4F4", "A78DF4", "BC7EF2", "CF76EE", "DE7BEA" }
local function serpent(k: any, b: any): any
	local t = 0.4 * Craft.notice(k)
	local R = 0.2 * k.h + 1.5 -- петля дракона
	local z0 = max(Craft.room(k, 0, 0, 0.8), 0) + 0.55 * R
	local y0 = 0.05 * k.h
	local h = t + 0.75
	local loop = h + 1.05
	local round = 1.2 + 0.025 * k.h
	local lag = 0.38
	local back = loop + lag + round + 0.35
	local top = alive(k, b, { from = h - 0.3, burst = { { back, 1 } }, wind = { { h, h + 0.35, 0.5 } }, hide = { h + 0.12, back } })
	k:wait(t)
	k:glide(h - 0.2, 0, y0, z0)
	k:glide(loop, 0, y0, z0)
	k:glide(loop + round, 0, y0, z0)
	k:glide(back + 0.6, 0, 0, z0)
	k:look(t, "", 0)
	Ways.blow(k, b, h, function(now: number): Vector3
		return top(min(now, h + 0.1), 0.4)
	end)
	k:pose(h - 0.05, h + 0.08, h + 0.5, h + 0.75, { jaw = -0.6, spread = 1 })
	for i, c in { "7FF0E6", "C98BF5" } do -- дыхание его цвета
		b:spray(h + 0.03 * i, h + 0.5, 0.07, function(now: number)
			return CFrame.lookAt(b:bite(), k.thing * V3(0, 3.2, 0)) * A(-pi / 2, 0, 0)
		end, 4, "spark", { speed = 26, spread = 9, size = 1.5, gravity = 0, color = Color3.fromHex(c), color2 = Color3.fromHex(c) })
	end
	local was = k.over
	k.over = function(now: number, p: any) -- петля носом вверх
		if was then
			was(now, p)
		end
		if now > loop and now < loop + round then
			local c = CF(0, k:now("belly").Y + y0 + R, 0)
			p.at = CF(0, 0.33 * k.h * hill(now, loop, loop + 0.32 * round, loop + 0.68 * round, loop + round), 0) * p.at * c * A(2 * pi * ease((now - loop) / round), 0, 0) * c:Inverse()
		end
	end
	k:cue(h - 0.3, "gust", 0.25)
	k:cue(loop, "gust", 0.8)
	k:cue(loop + 0.1, "yip", 0.7)
	k:pose(loop - 0.3, loop - 0.08, loop, loop + 0.2, { neck = -0.12, spread = 0.5, lift = -0.02 }) -- присел перед прыжком
	k:pose(loop, loop + 0.2, loop + round - 0.2, loop + round + 0.1, { neck = 0.2, spread = 1, tail = 0.3, ears = -0.5 })
	-- змейка: корень в костре, голова впереди, тело тянется по её следу
	local r = clamp(0.09 * k.h + 1.4, 2.4, 4.4)
	local root, tall = k.thing * V3(0, 0.7, 0), 5 + r
	local side, long = V3(0, 0, 1), tall + 2.2 * pi * r
	local n = 14
	local function head(now: number): number
		local up = tall * (0.15 + 0.85 * ease((now - h - 0.15) / 0.55))
		return (up + (long - tall) * ease((now - loop - lag) / round)) * (1 - 0.8 * ease((now - back + 0.3) / 0.3))
	end
	local function point(now: number, s: number): Vector3
		local p
		if s < tall then
			p = V3(0, s, 0)
		else
			local a = (s - tall) / r
			p = V3(0, tall + r * sin(a), 0) + side * r * (1 - cos(a)) + V3(k.dir * 0.12 * r * a, 0, 0)
		end
		local free = min(1, s / 4)
		return root + p + V3(0.55 * sin(now * 5 - s * 0.75), 0, 0.4 * cos(now * 4.3 - s * 0.6)) * free
	end
	for i = 1, n do
		b:put("round", 1, SERPENT[1 + floor((i - 1) * #SERPENT / n)], function(now: number): (any, any)
			if now < h + 0.12 or now > back then
				return nil, nil
			end
			local s = head(now)
			local p, q = point(now, s * (i - 1) / n), point(now, s * i / n)
			local v = i / n
			local w = (1.7 * (1 - v) ^ 2 + 0.75 + 0.65 * hill(v, 0.72, 0.88, 0.92, 1.12)) * (1 + 0.08 * sin(now * 17 + i * 1.9)) * ease((now - h - 0.12) / 0.25) * (0.7 + 0.12 * r)
			return CFrame.lookAt((p + q) / 2, q) * A(-pi / 2, 0, 0), V3(w, (q - p).Magnitude * 1.12 + 0.12 * w, w)
		end, 0, true)
	end
	b:put("ball", 1.05 + 0.2 * r, "F0A8F5", function(now: number): (any, any)
		if now < h + 0.2 or now > back then
			return nil, nil
		end
		return point(now, head(now)), ease((now - h - 0.2) / 0.3)
	end, 0, true)
	b:light(13, "C9A6F7", function(now: number): (Vector3?, number?, number?)
		if now < h + 0.15 or now > back then
			return nil
		end
		return k.thing.Position, 1 + 0.03 * sin(now * 11), 0.8
	end)
	b:spray(h + 0.5, back - 0.3, 0.2, function(now: number): Vector3
		return point(now, head(now))
	end, 2, "spark", { color = Color3.fromHex("E3A6F7"), color2 = Color3.fromHex("7FF0E6"), speed = 5, gravity = 0 })
	k:cue(loop + lag, "gust", 0.6)
	k:pose(loop + round + 0.1, loop + round + 0.35, back - 0.05, back, { tilt = 0.3 * k.dir, ears = 0.6, neck = 0.08 }) -- любуется ученицей
	k:cue(back, "toss", 0.9)
	k:cue(back + 0.05, "yip", 1)
	k:pose(back, back + 0.1, back + 0.45, back + 0.8, { neck = 0.2, jaw = -0.5, spread = 1, tail = 0.4 })
	Ways.joy(k, back + 0.5, back + 1.2)
	return Ways.shed(k, b, back + 0.65)
end

-- Гидра дует по очереди: первая голова еле-еле, вторая сильнее, третья задула совсем. Две смотрят на третью. Та виновато дышит на угли, и огонь возвращается.
local function trio(k: any, b: any): any
	local t = 0.4 * Craft.notice(k)
	local go = near(k, t, 0.12, 1)
	local one, two = if k.dir > 0 then "BL" else "BR", if k.dir > 0 then "BR" else "BL"
	local quick = if (k.hurry or 0) > 0.6 then 0.8 else 1
	local list = { { go + 0.5, one, 0.3, 0.3 }, { go + 0.5 + 0.72 * quick, two, 0.75, 0.38 }, { go + 0.5 + 1.62 * quick, "A", 1.2, 0.5 } }
	local big = list[3][1]
	local off = big + 0.32
	local sorry = off + 1.15 * quick
	local back = sorry + 0.95
	local winds, turn = {}, { BL = -1, BR = 1 }
	for _, q in list do
		table.insert(winds, { q[1] + 0.05, q[1] + q[4], q[3] })
	end
	local top = alive(k, b, { from = go + 0.2, wind = winds, out = { off, back }, burst = { { back + 0.05, 0.7 } } })
	k:look(t, "", 0)
	k:raw(function(now: number, out: { [string]: Vector3 })
		local function add(name: string, x: number, y: number, z: number)
			out[name] = (out[name] or V3(0, 0, 0)) + V3(x, y, z)
		end
		for i, q in list do -- набрала, дунула
			local name = q[2] :: any
			local wind = hill(now, q[1] - 0.45, q[1] - 0.14, q[1] - 0.08, q[1] + 0.06)
			local puff = hill(now, q[1] - 0.05, q[1] + 0.1, q[1] + q[4], q[1] + q[4] + 0.35)
			local p = 0.45 + 0.28 * i
			local side = turn[name] or 0
			add("Neck" .. name, p * (0.22 * wind - 0.12 * puff), side * 0.22 * puff, 0)
			add("Neck" .. name .. "2", p * (0.26 * wind - 0.14 * puff), side * 0.2 * puff, 0)
			add("Head" .. name, p * (0.16 * wind) - 0.12 * puff, side * 0.28 * puff, 0)
			add("Jaw" .. name, -0.1 * wind - (0.18 + 0.12 * i) * puff, 0, 0)
		end
		local stare = hill(now, off + 0.2, off + 0.55, back - 0.1, back + 0.2) -- две смотрят на третью
		local jump = hill(now, back, back + 0.1, back + 0.25, back + 0.7)
		for name, side in turn do
			local late = if name == one then 0.12 else 0
			local u = hill(now, off + 0.2 + late, off + 0.5 + late, back - 0.1, back + 0.2)
			add("Head" .. name, 0.22 * u + 0.2 * jump, side * 0.95 * u, side * -0.22 * u)
			add("Neck" .. name .. "2", -0.06 * u + 0.16 * jump, side * -0.1 * u, 0)
			add("Jaw" .. name, -0.35 * jump, 0, 0)
		end
		local s = turn[one]
		local shy = hill(now, off + 0.5, off + 0.75, sorry - 0.25, sorry) -- третья: на одну, на другую, голову в плечи
		add("HeadA", -0.18 * shy, s * -0.55 * shy * cos(ease((now - off - 0.75) / (sorry - off - 0.95)) * pi), 0)
		add("NeckA", 0.12 * shy, 0, 0)
		add("NeckA2", -0.2 * shy * stare, 0, 0)
	end)
	for i, q in list do
		local from = if q[2] == "A" then "nose" else "nose" .. q[2] :: any
		k:cue(q[1], "gust", 0.35 + 0.35 * i)
		b:spray(q[1], q[1] + q[4], 0.075, function(now: number)
			return CFrame.lookAt(b:tip(from), top(min(now, off - 0.05), 0.45)) * A(-pi / 2, 0, 0)
		end, 1 + 2 * i, "steam", { speed = 12 + 6 * i + 0.3 * k.h, spread = 12, gravity = 0, size = 0.5 + 0.25 * i + 0.012 * k.h })
	end
	k:cue(go + 0.2, "gust", 0.25)
	k:pose(big - 0.5, big - 0.12, big - 0.08, big + 0.04, { neck = 0.16, chest = 0.05, lift = 0.012, slide = 0.04 })
	k:pose(big - 0.04, big + 0.1, big + 0.5, big + 0.8, { neck = -0.1, slide = -0.05, tail = 0.3 })
	k:pose(sorry - 0.2, sorry + 0.15, back - 0.05, back + 0.1, { neck = -0.16, head = -0.04, jaw = -0.25, ears = -0.4 }) -- тихонько дышит на угли
	k:cue(sorry + 0.1, "gust", 0.35)
	k:cue(sorry + 0.5, "gust", 0.5)
	for _, a in { sorry + 0.1, sorry + 0.5 } do
		b:spray(a, a + 0.24, 0.08, function(): CFrame
			return CFrame.lookAt(b:tip("nose"), k.thing * V3(0, 1, 0)) * A(-pi / 2, 0, 0)
		end, 2, "steam", { speed = 9 + 0.2 * k.h, spread = 10, gravity = 0, size = 0.7 })
	end
	for i = 0, 3 do -- угли: тлеют, от дыхания разгораются
		b:put("ball", 1 - 0.1 * i, if i % 2 == 0 then "FF6A2A" else "FFB03B", function(now: number): (any, any)
			if now < off + 0.1 or now > back + 0.05 then
				return nil, nil
			end
			local glow = hill(now, sorry + 0.1, sorry + 0.3, sorry + 0.35, sorry + 0.5) + 1.5 * ease((now - sorry - 0.5) / 0.35)
			return k.thing * V3(1.25 * sin(i * 1.7), 1.7 + 0.2 * i + 0.15 * glow, 1.25 * cos(i * 1.7)), (0.75 + 0.12 * sin(now * 7 + i * 2)) * (1 + 0.55 * glow) * ease((now - off - 0.1) / 0.2)
		end, 0, true)
	end
	b:spray(sorry + 0.25, back - 0.05, 0.12, k.thing * V3(0, 1.2, 0), 2, "spark", { speed = 7, spread = 60 })
	k:cue(back, "toss", 0.9)
	k:cue(back + 0.08, "yip", 1)
	Ways.start(k, back + 0.04, 1)
	k:look(back + 0.45, "owner", 0.8)
	k:pose(back + 0.35, back + 0.6, back + 1, back + 1.3, { neck = 0.14, tail = 0.4, ears = 0.4 })
	Ways.joy(k, back + 0.5, back + 1.2)
	return Ways.shed(k, b, back + 0.7)
end

-- Кому задувать не к лицу: дохнул огнём сам, и костёр вырос до неба.
local function breath(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local go = near(k, t, 0.1, 0.9)
	local h = go + 0.8
	local z = h + 0.75
	local top = alive(k, b, { from = h - 0.05, wind = { { h, h + 0.3, 0.45 } }, burst = { { h + 0.2, 0.9 }, { h + 0.55, 1.2 } } })
	Ways.blow(k, b, h, function(now: number): Vector3
		return top(now, 0.3)
	end)
	k:pose(h - 0.05, h + 0.08, z - 0.05, z + 0.2, { jaw = -0.7, spread = 1, beat = 0.6 })
	b:spray(h, z, 0.05, function(now: number)
		return CFrame.lookAt(b:bite(), top(now, 0.3)) * A(-pi / 2, 0, 0)
	end, 6, "spark", { speed = 24, spread = 14, size = 1.3, gravity = 0 })
	k:cue(h, "roar", 1)
	k:look(h - 0.3, "", 0)
	k:look(z + 0.2, "owner", 0.9)
	k:pose(z + 0.1, z + 0.45, z + 1.2, z + 1.5, { neck = 0.26, chest = 0.06, spread = 1, beat = 0.8, tail = 0.5 })
	k:cue(z + 0.4, "yip", 0.8)
	Ways.joy(k, z + 1.2, z + 1.9)
	return Ways.shed(k, b, z + 1.4)
end

-- Волк воет у костра: на каждую ноту пламя тянется за голосом всё выше, на третью встаёт выше ёлки. Потом лёг у тепла и жмурится.
local function howl(k: any, b: any): any
	local t = Craft.notice(k)
	k.aslant = true
	local go = near(k, t, 0.3, if k.big then 4 else 2.6) -- лежит с головой на лапах: ей нужно место перед огнём
	k.again = true
	local brief = k.tight == true -- времени мало: взял ноту и сразу главную, без средней
	local note = if brief then { go + 0.6, go + 1.75 } else { go + 0.6, go + 1.75, go + 2.95 }
	local long = if brief then { 0.7, 1.25 } else { 0.7, 0.8, 1.25 }
	local rise = if brief then { 0.45, 1.6 } else { 0.45, 0.8, 1.6 }
	local rest = note[#note] + long[#long] + 0.6
	alive(k, b, { from = note[1], burst = {}, lean = function(now: number): (Vector3, number)
		local up = 0
		for i, q in note do
			up += rise[i] * hill(now, q, q + 0.35, q + long[i], q + long[i] + 0.35) * (1 + 0.06 * sin(now * 27))
		end
		return V3(0.12 * sin(now * 8) * min(1, up), 0, 0), up
	end })
	k:look(go, "", 0)
	for i, q in note do
		k:pose(q - 0.4, q - 0.12, q - 0.08, q + 0.1, { neck = -0.14, lift = -0.02 })
		k:pose(q - 0.1, q + 0.2, q + long[i], q + long[i] + 0.35, { neck = 0.34 + 0.05 * i, head = 0.3, jaw = -0.55, ears = -0.7, shut = 0.9, chest = 0.05, tail = 0.2 })
		k:cue(q, "howl", 0.7 + 0.2 * i)
		b:spray(q + 0.2, q + long[i], 0.12, V3(0, 5 + 2 * i, k:at(0, 0, 0).Z), 3, "spark", { speed = 14, spread = 30, gravity = -4, life = 1.2 })
	end
	local up = max(rest + 1, k.long - (if brief then 2.4 else 1.7))
	local right = k.info.spot.RightVector.Z
	local seen = if abs(right) < 0.2 then k.dir elseif right > 0 then -1 else 1 -- вбок к калитке: морду видно
	k:lie(rest, rest + 0.6, up, up + 0.9)
	k:pose(rest, rest + 0.6, up, up + 0.9, { lift = k:low(), neck = -0.85, head = 0.4, look = 0.22 * seen, tilt = 0.08 * seen })
	k:pose(rest + 0.7, rest + 1, up - 0.2, up, { shut = 0.75, ears = 0.2 }) -- голова на лапах, щурится на огонь
	k:look(rest - 0.1, "", 0)
	for _, l in k.legs do -- встаёт на своих лапах, не переставляя их
		local function home(now: number): Vector3
			return k:home(l, now)
		end
		k:paw(l, up - 0.3, up + 1, { { up - 0.02, home, 0 }, { up + 0.85, home, 0 } })
	end
	return Ways.shed(k, b, up + 0.95)
end

-- Шутка: уголёк сел на макушку, дымится. Чем это пахнет? Принюхался слева, справа... и дошло.
local function smell(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local go = near(k, t, 0.15, 1.7)
	local h = go + 0.35
	local sit = h + 0.75
	local oh = sit + 1.7
	alive(k, b, { from = h, burst = { { h, 0.5 } } })
	k:cue(h, "gust", 0.4)
	local function crown(): Vector3
		return b:tip("brow") + V3(0, 0.02 * k.h, 0)
	end
	b:put("ball", clamp(0.1 * k.h, 0.7, 1.4), "FF8A2A", function(now: number): (any, any)
		if now < h or now > oh + 0.3 then
			return nil, nil
		elseif now < sit then
			return b:fly(k.thing * V3(0, 5, 0), crown, h, sit, 2.5, now), nil
		end
		return crown(), 1 + 0.2 * sin(now * 19)
	end, 0, true)
	b:spray(sit, oh + 0.3, 0.1, crown, 3, "steam", SMOKE)
	k:look(h, "", 0)
	k:pose(sit + 0.1, sit + 0.35, sit + 0.65, sit + 0.85, { look = 0.5 * k.dir, neck = 0.12, head = 0.12, ears = 0.4 })
	k:pose(sit + 0.8, sit + 1.05, sit + 1.35, sit + 1.55, { look = -0.5 * k.dir, neck = 0.12, head = 0.12, ears = 0.4 })
	k:cue(sit + 0.4, "sneeze", 0.2)
	k:cue(sit + 1.1, "sneeze", 0.2)
	Ways.start(k, oh, 1.8)
	k:cue(oh, "yip", 1)
	Craft.wring(k, oh + 0.15, oh + 0.95, 1.2)
	b:burst(oh + 0.3, crown, 14, "spark", { speed = 11, spread = 100 })
	b:burst(oh + 0.35, crown, 12, "steam")
	return Ways.shed(k, b, oh + 0.85)
end

return {
	fire = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "storm_wolf" then
			return howl(k, b)
		elseif k.s == "phoenix" or k.s == "inferno_dragon" then
			return if k.big then breath(k, b) else kin(k, b)
		elseif k.s == "crystal_dragon" then
			return serpent(k, b)
		elseif k.s == "toxic_hydra" then
			return trio(k, b)
		elseif k.big then
			return if k.kind == "tent" then toast(k, b) else candle(k, b)
		elseif k.joke then
			return smell(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
