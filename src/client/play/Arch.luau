--!nonstrict
-- Арка-ладошки: две мохнатые руки над дорожкой. Прыгает под ними, шлёпают по макушке на лету; кто не прыгун, того гладят и чешут за ушами;
-- выросшему протягивают ладони, и он бьёт «дай пять»; пришёл сбоку, толкнул столб, и на голову съехал снег.
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp, sqrt, floor = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp, math.sqrt, math.floor
local ease, hill = Kit.ease, Kit.hill
local PIN = V3(3.183, 14.521, -0.016) -- шарнир узла руки (правая, у левой x с минусом)
local ELBOW = V3(4.75, 13.2, 0) -- рука гнётся тут: середина шва, где кончается столб
local PALM = V3(0.45, 15.2, 0) -- середина ладони в покое
local STAR = V3(0, 15.61, -0.016) -- звезда между ладонями
local WRIST = V3(2.45, 14.7, -0.05) -- тонкое место между рукавом и кистью
local SLEEVE = { Color3.fromRGB(196, 212, 236), Color3.fromRGB(77, 134, 230) } -- вязка рукавов
local HALF, POST = 4.5, 6.7 -- просвет от оси, столб снаружи

-- Деталь на место одним переносом со всеми (Rig.flush), и только если она сдвинулась: запись в каждую по отдельности дорога.
local function put(p: any, was: { [any]: any }, size: Vector3, at: CFrame)
	local w = was[p]
	if not w then
		w = {}
		was[p] = w
	end
	if w[1] ~= size then
		p.Size, w[1] = size, size
	end
	if w[2] ~= at then
		w[2] = at
		table.insert(Rig.moveParts, p)
		table.insert(Rig.moveFrames, at)
	end
end
-- Макушка сейчас, в осях вещи: с наклоном, а не как в покое.
local function skull(k: any): { any }
	if k.s == "frost_narwhal" then -- «макушка» у него кончик рога, гладят лоб за рогом
		return { "Head", V3(0, 2.2, -1) * k.rig.scale }
	end
	return Touch.crown(k)
end
local function crownOf(k: any): (number) -> Vector3
	local crown = skull(k)
	return function(): Vector3
		return (Touch.bone(k, crown[1]) * CF(crown[2])).Position
	end
end
local function arch(k: any): any
	local own = k.thing
	local p = own:PointToObjectSpace(Vector3.zero)
	local flank = abs(p.X) - 6 > abs(p.Z) - 1.5
	local e = if flank then (if p.X > 0 then 1 else -1) else (if p.Z > 0 then 1 else -1)
	local out = own:VectorToWorldSpace(if flank then V3(e, 0, 0) else V3(0, 0, e))
	local side = own:VectorToWorldSpace(V3(1, 0, 0))
	local o: any = { c = k:at(0, 0, 0), e = e, lane = if flank then 0 else clamp(0.5 * p.X, -2.8, 2.8), flank = flank, out = out, side = side, yaw = Kit.face(-out), own = own, kicks = { {}, {} }, holds = { {}, {} }, arm = {}, gives = {} }
	k.floor = k.flat
	o.body = Acts.thing(k, "Body")
	local skin = Touch.skin(k)
	-- Верх зверя в столбике вокруг точки (оси вещи).
	function o.top(x: number, z: number, r: number): number
		skin.fresh()
		local y = 0
		for _, v in skin.list do
			local q = own:PointToObjectSpace(v)
			if q.Y > y and abs(q.X - x) < r and abs(q.Z - z) < r then
				y = q.Y
			end
		end
		return y
	end
	-- Рука i (1 правая, 2 левая) тянется ладонью к точке f(t) в осях вещи: с a, там к b, держит до c, дома к d.
	function o.reach(i: number, a: number, b: number, c: number, d: number, f: (number) -> Vector3)
		table.insert(o.holds[i], { a, b, c, d, f })
	end
	-- Руку отбросило: v куда и насколько.
	function o.kick(i: number, at: number, v: Vector3)
		table.insert(o.kicks[i], { at, v })
	end
	-- Хлопнули друг о дружку в at.
	function o.clap(at: number, power: number)
		for i, s in { 1, -1 } do
			o.reach(i, at - 0.3, at - 0.09, at - 0.08, at, function(): Vector3
				return V3(s * (1.4 + 2 * power), 15.6, 0)
			end)
			o.kick(i, at, V3(s * 0.5 * power, 0, 0))
		end
		Touch.sound(k, at, "voice", 1.2 - 0.2 * power, 0.5 + 0.4 * power)
		k:cue(at, "peck", 0.3 + 0.3 * power)
		Touch.burst(k, at, o.c + V3(0, 15.5, 0), "spark", math.round(4 + 6 * power), 1)
	end
	-- Звезда всегда у кого-то: в пальцах руки i (1, 2) или у зверя на макушке ("head"). С at её держит who.
	function o.give(at: number, who: any)
		table.insert(o.gives, { at, who })
	end
	local crown = crownOf(k)
	local bone = skull(k)[1]
	local small = clamp(0.09 * k.h, 0.55, 1.25)
	local function star(who: any): (CFrame, number)
		if who == "head" then
			local turn = Touch.bone(k, bone).Rotation
			return CF(crown() + turn * V3(0, 1.7 * small, 0)) * turn, small
		end
		local arm = o.arm[who]
		return CF(arm.base + arm.turn * ((STAR - ELBOW * V3(if who == 1 then 1 else -1, 1, 1)) * arm.size)) * arm.turn, 1
	end
	for i, s in { 1, -1 } do
		local flip = V3(s, 1, 1)
		local pin, elbow, palm = PIN * flip, ELBOW * flip, PALM * flip
		local v0 = palm - elbow
		k:toy("Hand" .. i, function(t: number): (CFrame, Vector3?)
			local turn, size, base = CFrame.identity, 1, elbow
			local push = Vector3.zero
			for _, q in o.kicks[i] do
				local u = t - q[1]
				if u > 0 then
					push += q[2] * (sin(14 * u) * exp(-3.6 * u))
				end
			end
			for _, q in o.holds[i] do
				local w = hill(t, q[1], q[2], q[3], q[4])
				if w > 0 then
					local v = q[5](t) - elbow
					local axis = v0:Cross(v)
					local r = if axis.Magnitude > 1e-3 then CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(v0.Unit:Dot(v.Unit), -1, 1))) else CFrame.identity
					turn = turn:Lerp(r, w)
					local need = clamp(v.Magnitude / v0.Magnitude, 0.82, 1.3) -- ладонь растёт чуть-чуть, дальше тянется рукав
					size += (need - size) * w
					base = base:Lerp(elbow + v.Unit * clamp(v.Magnitude - need * v0.Magnitude, -0.9, 6), w)
				end
			end
			if push.Magnitude > 1e-3 then
				local v = turn * v0
				local axis = v:Cross(v + push)
				if axis.Magnitude > 1e-3 then
					turn = CFrame.fromAxisAngle(axis.Unit, min(0.6, push.Magnitude / v.Magnitude)) * turn
				end
			end
			o.arm[i] = { base = base, turn = turn, size = size }
			return CF(base + turn * ((pin - elbow) * size) - pin) * turn, if abs(size - 1) > 1e-4 then V3(size, size, size) else nil
		end)
	end
	k:toy("Glow", function(t: number): (CFrame, Vector3?)
		local now: any, was: any, at = 2, 2, -9
		for _, q in o.gives do
			if t >= q[1] and q[1] >= at then
				now, was, at = q[2], now, q[1]
			end
		end
		local cf, size = star(now)
		if now ~= was and t < at + 0.2 then
			local u = ease((t - at) / 0.2)
			local cf0, size0 = star(was)
			cf, size = cf0:Lerp(cf, u), size0 + (size - size0) * u
		end
		return CF(cf.Position - STAR) * cf.Rotation, if abs(size - 1) > 1e-4 then V3(size, size, size) else nil
	end)
	-- Рукав: рёбра вязки на локте и дальше, пока рука согнута или вытянута. Шва и дыры не видно.
	local ribs: { { Part } } = { {}, {} }
	local places = {}
	local before, leave = k.each, k.leave
	k.each = function(t: number)
		if before then
			before(t)
		end
		local body, wide = o.body.state(t)
		local own = k.info.pet.act.base * k.info.spot * k.thing * body
		for i, s in { 1, -1 } do
			local arm = o.arm[i]
			local elbow = ELBOW * V3(s, 1, 1)
			local bent = arm and (arm.turn.LookVector:Dot(Vector3.zAxis) > -0.999 or arm.turn.UpVector.Y < 0.999 or (arm.base - elbow).Magnitude > 0.05)
			if bent and not ribs[i][1] then
				for n = 1, 9 do
					ribs[i][n] = Make.part(Vector3.one, CFrame.identity, SLEEVE[i], Rig.root)
					Instance.new("SpecialMesh", ribs[i][n]).MeshType = Enum.MeshType.Sphere
				end
			end
			if not arm then
				continue
			end
			local far = arm.base - elbow
			if far:Dot(arm.turn * (PIN * V3(s, 1, 1) - elbow)) < 0 then -- рука короче: ушла в рукав, тянуть нечего
				far = Vector3.zero
			end
			local n0 = math.ceil(far.Magnitude / 0.75) + 1
			for n, p in ribs[i] do
				if bent and n == 9 then
					local r = 0.95 * arm.size
					put(p, places, V3(1.5 * r, 2 * r, 2 * r), own * CF((arm.base + arm.turn * ((WRIST - ELBOW) * V3(s, 1, 1) * arm.size)) * wide) * arm.turn)
				elseif bent and n <= min(n0, 8) then
					local at = elbow + far * (if n0 > 1 then (n - 1) / (n0 - 1) else 0)
					local r = 1.12 + max(0, arm.size - 1) * 0.9 * (n / n0)
					local ball = n == 1
					put(p, places, V3(2 * r, if ball then 2 * r else 1.5, 2 * r), own * CF(at * wide) * (if far.Magnitude > 0.05 then CFrame.lookAt(Vector3.zero, far) * CFrame.Angles(pi / 2, 0, 0) else CFrame.identity))
				else
					put(p, places, V3(0.02, 0.02, 0.02), own * CF(elbow))
				end
			end
		end
	end
	k.leave = function()
		if leave then
			leave()
		end
		for _, list in ribs do
			for _, p in list do
				p:Destroy()
			end
			table.clear(list)
		end
	end
	return o
end
-- Есть ли на макушке что-то выше неё: рога, шипы, корона. Звезде там не сидеть.
local function horned(k: any): boolean
	if k.s == "frost_narwhal" then
		return true
	end
	local crown = Touch.crown(k)
	local top = k.rig.nodes[k.rig.index[crown[1]]].home + crown[2]
	for _, q in Touch.home(k, { "Body", "Chest", "Leg", "Tail", "Wing", "Arm", "Fin", "Tent", "Back", "Hips" }) do
		if q.Y > top.Y + 0.07 * k.h + 0.3 and abs(q.X) < 2.5 * k.rig.scale and abs(q.Z - top.Z) < 0.25 * k.h then
			return true
		end
	end
	return false
end
-- Снег с рук на голову.
local function shower(k: any, o: any, at: number, where: Vector3, count: number)
	for i = 0, 2 do
		Touch.burst(k, at + 0.08 * i, where + V3(1.2 * (i - 1), 0, 0), "snow", count, 1.2)
	end
	k:cue(at + 0.1, "toss", 0.5)
	Touch.sound(k, at + 0.25, "thud", 1, 0.6)
end

-- Под руками насквозь и обратно: на лету обе ладони хлопают по макушке.
local function through(k: any, o: any, t: number, times: number): number?
	local b, d, f = k.body, k.dir, k.foot
	local fly = k.air
	local brow = -(if k:has("brow") then k:tip("brow") else k:tip("nose")).Z
	local near = (o.c + o.out * (b.nose + 1.5)) * V3(1, 0, 1)
	local far = (o.c - o.out * (max(b.back, 0.6 * b.tail) + 1.5)) * V3(1, 0, 1)
	if b.w > HALF - 0.5 or near.Magnitude / b.speed > 1.25 or not Acts.open(k, near, far, o.yaw) or not Acts.open(k, far, far, o.yaw + pi) then
		return nil
	end
	local long = (far - near).Magnitude
	k:look(0, "thing", 0.9)
	k:pose(0.02, 0.25, 0.5, 0.8, { neck = 0.16, ears = 0.5, tail = 0.4 })
	local ready = Acts.walk(k, t, near.X, near.Z, 1.4, 0.7, o.yaw) -- проход посередине, а место зверя у столба: сразу туда
	local function pass(from: number, a: Vector3, z: Vector3, yaw: number, dir: Vector3, first: boolean, n: number): number
		k:look(from - 0.1, "", 0)
		local along = if first then (b.nose + 1.5 - brow) / long else ((a - o.c):Dot(-dir) - brow) / long -- где макушка под руками
		along = clamp(along, 0.12, 0.6)
		local want = clamp(10.4 - b.tall, 1.5, 6.5) -- чтобы макушка пришла под ладони
		local go, down, hit
		if fly then
			go, down = from, from + long / max(0.8 * b.run, 13) + 0.2
			k:wait(from)
			local m = a:Lerp(z, max(0.3, along))
			hit = go + (down - go) * max(0.3, along)
			k:glide(hit, m.X, want, m.Z, yaw)
			k:glide(down, z.X, 0.3 * k.h, z.Z, yaw)
			k:raw(function(now: number, own: { [string]: Vector3 })
				if now > hit and now < down then
					own.Body = V3(0, 0, Acts.lap(d * ease((now - hit) / (down - hit) / 0.94)))
				end
			end)
			k:pose(go - 0.1, go + 0.12, down - 0.2, down, { fold = 0.5, spread = -0.2, ears = -0.8, tail = -0.2 })
		else
			local high = clamp(want / max(0.55, 1 - (1 - 2 * along) ^ 2), 1.8, 6.6) -- выше отрыв быстрее 40: для опоздавшего зрителя это рывок
			down = k:leap(from, z.X, z.Z, 0, high, yaw)
			go = down - sqrt(8 * high / Kit.G)
			hit = go + (down - go) * along
			k:pose(go, go + 0.14, down - 0.2, down - 0.05, { neck = 0.18, head = 0.1, ears = -0.8, tail = 0.45, arms = 1, fold = 0.9, spread = -0.3, F = if #k.legs >= 4 then { 0.25, -0.55, -0.6 } else nil, B = { 0.3, 0.55, 0.7 } })
			k:cue(down, "thud", clamp(0.02 * b.mass + 0.35, 0.35, 0.9))
			k:snow(down, z + V3(0, 0.1, 0), 1.6, 0.5)
		end
		local sweep = o.own:VectorToObjectSpace(dir).Z
		for i, s in { 1, -1 } do
			local late = hit + (if i == 1 then 0 else 0.05)
			local held
			o.reach(i, late - 0.34, late, late + 0.1, late + 0.55, function(now: number): Vector3
				local z1 = sweep * clamp((now - late) * 16, -1.5, 2)
				local y = o.top(s * 1.1, z1, 1.5)
				if y > 5 then
					held = y
				end
				return V3(s * (1.1 + 0.6 * clamp((late - now) / 0.2, 0, 1)), max(held or 10, 6) + 0.15 + 5 * clamp((late - now) / 0.25, 0, 1) ^ 2, z1)
			end)
			o.kick(i, late + 0.1, V3(0, 1.5, sweep * 2))
		end
		k:cue(hit, "peck", 0.8)
		Touch.sound(k, hit, "voice", 1.1 + 0.12 * n, 0.9)
		Touch.burst(k, hit, function(): Vector3
			return o.c + V3(0, 10.5, 0)
		end, "spark", 10, 1.2)
		shower(k, o, hit + 0.25, o.c + V3(0, 12, 0), 3)
		k:pose(hit - 0.02, hit + 0.05, hit + 0.12, hit + 0.35, { ears = 0.9, jaw = -0.4, neck = -0.1 })
		return down
	end
	k:pose(ready - 0.05, ready + 0.12, ready + 0.28, ready + 0.42, { lift = -0.08, neck = 0.12, ears = -0.4, tail = 0.6, slide = 0.04 })
	k:curve(ready, ready + 0.36, "shift", function(now: number): number
		return 0.03 * sin(26 * (now - ready)) * hill(now, ready, ready + 0.08, ready + 0.26, ready + 0.36)
	end)
	local now = ready + 0.36
	for i = 1, times do
		local there = i % 2 == 1
		now = pass(now, if there then near else far, if there then far else near, if there then o.yaw else o.yaw + pi * d, if there then -o.out else o.out, there, i)
		if i < times then
			local yaw = if there then o.yaw + pi * d else o.yaw
			local at = if there then far else near
			k:pose(now - 0.02, now + 0.1, now + 0.2, now + 0.42, { lift = -0.06, neck = 0.16, ears = 0.8, jaw = -0.35 })
			if fly then
				k:glide(now + 0.45, at.X, 0.3 * k.h, at.Z, yaw)
				k:glide(now + 0.62, at.X, 0.25 * k.h, at.Z, yaw)
				now += 0.66
			else
				local back = k:leap(now + 0.12, at.X, at.Z, 0, 1 + 0.03 * k.h, yaw)
				k:cue(back, "thud", 0.35)
				now = back + 0.06
			end
		end
	end
	return now
end

-- Хлопают сами себе, пока зверь идёт домой: понравилось.
local function applause(o: any, from: number, to: number)
	local n = max(1, floor((to - from) / 0.4))
	for i = 1, n do
		o.clap(from + 0.4 * i, 0.4 + 0.6 * (i % 2))
	end
end

-- Ладонь i шлёпает по голове в at. head(t): где голова в осях вещи.
local function stroke(k: any, o: any, head: (number) -> Vector3, i: number, at: number, early: number)
	local s = if i == 1 then 1 else -1
	o.reach(i, at - early, at, at + 0.1, at + 0.42, function(now: number): Vector3
		local q = head(now)
		local y = o.top(q.X + s * 0.6, q.Z, 1.1)
		return V3(q.X + s * 0.5, max(y, q.Y - 0.5) + 0.12 + 2.6 * clamp((at - now) / 0.26, 0, 1) ^ 2, q.Z)
	end)
	k:cue(at, "tok", 0.5)
	k:pose(at - 0.02, at + 0.07, at + 0.1, at + 0.32, { neck = -0.16, lift = -0.025, ears = -0.5, shut = 0.6, tilt = 0.12 * s })
	Touch.burst(k, at, function(now: number): Vector3
		return k.thing * head(now)
	end, "snow", 2, 0.8)
end
-- Чешут за ушами с двух сторон с a по z.
local function scratch(k: any, o: any, head: (number) -> Vector3, a: number, z: number, only: number?)
	local h = k.h
	local half = clamp(0.1 * h, 0.7, 2.4)
	for i, s in { 1, -1 } do
		if only and only ~= i then
			continue
		end
		o.reach(i, a - 0.4, a, z, z + 0.35, function(now: number): Vector3
			local q = head(now)
			local rub = 24 * now + (if i == 1 then 0 else 2)
			return V3(q.X + s * (half + 0.12 * sin(rub)), q.Y - 0.05 * h + 0.35 * cos(rub), q.Z + 0.1 * h * o.e + 0.3 * sin(rub))
		end)
	end
	Touch.sound(k, a, "voice", 0.7, 0.6)
	k:pose(a, a + 0.3, z - 0.1, z + 0.2, { shut = 1, jaw = -0.4, ears = -0.9, neck = -0.1, lift = -0.05, tail = 0.9, tilt = 0.18 * k.dir })
	k:curve(a, z + 0.2, "roll", function(now: number): number
		return 0.05 * sin(5.2 * (now - a)) * hill(now, a, a + 0.3, z - 0.1, z + 0.2)
	end)
	k:curve(a, z + 0.2, "neck", function(now: number): number
		return 0.05 * sin(24 * now) * hill(now, a, a + 0.3, z - 0.1, z + 0.2)
	end)
end
-- Снежный ком с ладони: лежит на ней с at, в drop соскользнул, в on накрыл голову, в out голова вынырнула (на макушке шапка), в off шапку смахнули.
local function lump(k: any, at: number, drop: number, on: number, out: number, off: number, size: number, hand: (number) -> Vector3, away: Vector3)
	local balls: { Part } = {}
	local places = {}
	local crown = skull(k)
	local bone = k.rig.index[crown[1]]
	local gone: Vector3? = nil
	local function drops()
		for _, p in balls do
			p:Destroy()
		end
		table.clear(balls)
	end
	local before, leave = k.each, k.leave
	k.each = function(t: number)
		if before then
			before(t)
		end
		if t < at or t > off + 0.8 then
			drops()
			return
		end
		if #balls == 0 then
			for i = 1, 4 do
				table.insert(balls, Make.part(Vector3.one, CFrame.identity, Color3.fromHex(if i == 1 then "FFFFFF" else "EEF6FF"), Rig.root))
				Instance.new("SpecialMesh", balls[i]).MeshType = Enum.MeshType.Sphere
			end
		end
		local base = k.info.pet.act.base * k.info.spot
		local head = k.rig.nodes[bone].world * (crown[2] :: Vector3)
		local r, place = size * ease((t - at) / 0.35), Vector3.zero
		if t < drop then
			place = base * (hand(t) + V3(0, size * 0.8, 0))
		elseif t < on then
			local u = (t - drop) / (on - drop)
			local a, b = base * (hand(drop) + V3(0, size * 0.8, 0)), head + V3(0, size * 0.1, 0)
			place = V3(a.X + (b.X - a.X) * u, a.Y + (b.Y - a.Y) * u * u, a.Z + (b.Z - a.Z) * u)
		else
			local melt = ease((t - out) / 0.12)
			r = size * (1 + 0.18 * exp(-9 * (t - on)) * sin(22 * (t - on))) * (1 - 0.5 * melt)
			place = head + V3(0, size * (0.1 + 0.32 * melt), 0)
			if t > off then
				gone = gone or place
				local u = t - off
				local fly = base:VectorToWorldSpace(away)
				place = (gone :: Vector3) + fly * (9 * u) + V3(0, 6 * u - 0.5 * Kit.G * u * u, 0)
				r *= clamp(1 - u / 0.7, 0.05, 1)
			end
		end
		for i, p in balls do -- один большой и три комка по бокам: ком, а не мяч
			local a = 2.1 * i
			put(p, places, Vector3.one * (2 * r * (if i == 1 then 1 else 0.62)), CF(place + (if i == 1 then Vector3.zero else V3(cos(a), 0.25 * sin(3 * a), sin(a)) * (0.55 * r))))
		end
	end
	k.leave = function()
		if leave then
			leave()
		end
		drops()
	end
end

-- Гладят по голове по очереди, потом чешут за ушами с двух сторон. Зверь тает: глаза закрыл, голову подставил, лапа стучит.
local function pat(k: any): any?
	local o = arch(k)
	local h, d = k.h, k.dir
	local tool = if k:has("brow") then "brow" else "nose"
	local tip = k:tip(tool)
	local horn = if k.s == "frost_narwhal" then (if k.big then 6 else 4) else 0 -- гладят лоб, а не кончик рога
	local p = o.c + o.side * (0.5 * o.lane) + o.out * (1.2 - tip.Z - horn) -- не к самой середине: руки дотянутся, а идти вдвое ближе
	if not Acts.near(k, p.X, p.Z, if horn > 0 then 2.2 else 2.7) or not Acts.open(k, p, p, o.yaw) or p.Magnitude / k.body.speed > 1.5 then
		return nil
	end
	k:look(0, "thing", 0.9)
	k:pose(0.05, 0.3, 0.5, 0.8, { neck = 0.14, ears = 0.5, tail = 0.4 })
	local ready = Acts.walk(k, 0.1, p.X, p.Z, 1.6, 0.6, o.yaw)
	k:look(ready - 0.2, "", 0)
	local head = crownOf(k)
	local first = max(0.75, ready + 0.1)
	local beat, n = 0.4, 4
	local lead = if d > 0 then 1 else 2
	local one: number? = nil
	if horned(k) then -- на рога и корону звезду не положишь: одна рука её держит, другая гладит
		one = if o.lane > 0 or o.lane == 0 and d > 0 then 1 else 2
		beat = 0.52
		o.give(0, 3 - one :: number)
	else -- кладут звезду на макушку: сидит как корона, в конце забирают
		o.give(0, lead)
		o.give(first - 0.02, "head")
	end
	for i = 1, n do
		local at = first + beat * (i - 1)
		stroke(k, o, head, one or if (i % 2 == 1) == (d > 0) then 1 else 2, at, if i == 1 then 0.45 else 0.3)
		Touch.sound(k, at, "voice", 0.9 + 0.08 * i, 0.6)
	end
	-- За ушами.
	local a = first + beat * n + 0.05
	local z = max(a + 1.1, k.full - 1.35)
	scratch(k, o, head, a, z, one)
	if not one then
		o.give(z - 0.05, lead)
	end
	local leg = k.legs[#k.legs]
	if leg and not k.air and #k.legs >= 4 then -- задняя лапа чешет воздух
		local pts, q = {}, a + 0.35
		while q < z - 0.25 do
			local up = #pts % 2 == 0
			table.insert(pts, { q, function(now: number): Vector3
				return k:home(leg, now) + V3(0, if up then 0.16 * k.len else 0, 0)
			end, 0 })
			q += 0.11
		end
		if #pts > 2 then
			k:paw(leg, a + 0.2, z - 0.1, pts)
			for i = 0, floor((z - a - 0.7) / 0.44) do
				k:cue(a + 0.5 + 0.44 * i, "tok", 0.3)
			end
		end
	end
	applause(o, z + 0.4, k.full + 0.1)
	k:pose(z + 0.1, z + 0.25, z + 0.4, z + 0.7, { neck = 0.2, ears = 0.8, jaw = -0.4, tail = 0.7 })
	k:finish(z + 0.4)
	return Bow.done(k)
end

-- Выросшему ладони выдвигают вперёд: «дай пять» по очереди правой и левой, на последнем руки отбросило, трясут пальцами.
local function ten(k: any): any?
	local o = arch(k)
	local h, d = k.h, k.dir
	local y = clamp(0.6 * h, 7.5, 13.5)
	local by = o.c + o.side * o.lane + o.out * (0.8 * k.body.nose + 3)
	if not Acts.near(k, by.X, by.Z, 3.4) or by.Magnitude / k.body.speed > 1.4 then
		return nil
	end
	local how: string? = if #k.legs > 0 and not k.air and not k:has("trunk") and k.kind ~= "heavy" then "paw" else nil
	k:look(0, "thing", 0.9)
	local on = 0.05
	local back = by.Magnitude / (k.body.speed * 0.6) * 1.25 -- дорога домой
	local n, step = 3, 1.3
	local trick = how == "paw" and k.full - back > 4.4 -- руки хитрят: убирают ладонь, и лапа бьёт воздух
	if trick then
		n = if k.s == "yeti_king" then 3 else 2
	end
	local miss = 0
	-- «Дай пять» в подставленную ладонь; dodge: ладонь убрали под самым носом.
	local function five(from: number, s: number, power: number, dodge: boolean?, first: boolean?): number
		k.dir = s
		-- Ладонь подставляют под ту лапу, которой он бьёт: сам стоит на месте и не ходит туда-сюда.
		local wide = if how == "paw" then abs(k:front(s).a.X) * 0.8 else 0.7
		local reach = clamp(wide, 0.6, 3.6)
		k.beside = if how == "paw" and wide > reach then (reach - wide) / h else nil -- широкий йети бьёт чуть внутрь
		local x = o.own:VectorToObjectSpace(CFrame.Angles(0, o.yaw, 0) * V3(s * reach, 0, 0)).X
		local i1 = if x > 0 then 1 else 2
		local palm = V3(o.lane + x, y, o.e * 3)
		local at = (Acts.strike(k, from, k.thing * palm, o.yaw, 13, power, how))
		k.beside = nil
		-- Бьёт не одним хоботом или носом: четвероногий привстаёт на задних, летучий налетает снизу.
		local s2 = k:last()
		if k.air then
			k:glide(max(s2[1] + 0.1, at - 0.36), s2[2], s2.y - min(0.08 * h, 0.35 * k:room(), 0.4), s2[3])
			k:glide(at, s2[2], s2.y + min(0.08 * h, 0.5) * (0.5 + 0.5 * power), s2[3])
			k:glide(at + 0.22, s2[2], s2.y, s2[3])
		elseif how == nil and #k.legs >= 4 then
			k:rear(at - 0.45, at - 0.08, at + 0.3, 0.16 + 0.2 * power)
		end
		o.give(if first then 0.05 else at - 0.76, 3 - i1)
		if dodge then
			o.reach(i1, at - 0.75, at - 0.45, at - 0.17, at - 0.03, function(): Vector3
				return palm
			end)
			k:cue(at, "gust", 0.6)
			return at
		end
		if first then -- «ну, давай!»: манит
			o.reach(i1, 0.15, 0.45, at - 0.3, at - 0.1, function(now: number): Vector3
				return palm + V3(0, 0.7 * sin(17 * now), o.e * 0.5 * cos(17 * now))
			end)
			k:cue(0.35, "tok", 0.4)
		end
		o.reach(i1, at - 0.6, at - 0.25, at + 0.05, at + 0.6, function(now: number): Vector3
			return palm - V3(0, 0, o.e * 0.9 * clamp((at - now) / 0.12, 0, 1))
		end)
		o.kick(i1, at + 0.02, V3(0, 1, -o.e * (1.2 + 2.2 * power)))
		k:cue(at, "peck", 0.5 + 0.4 * power)
		Touch.sound(k, at, "voice", 1.25 - 0.3 * power, 0.5 + 0.5 * power)
		Touch.burst(k, at, k.thing * palm, "spark", math.round(4 + 8 * power), 1.2)
		shower(k, o, at + 0.15, o.c + V3(0, 13, 0) + o.out, math.round(1 + 3 * power))
		o.body.lean(at, -o.out, 0.045 * power, 9, 3)
		return at
	end
	for i = 1, n do
		if i > 1 and not trick and on + step + max(0.8, back) > k.full + (if i == 2 then 0.8 else 0) then
			break
		end
		local dodge = trick and i == n
		local at = five(on, if i % 2 == 1 then d else -d, min(if k.s == "void_tarasque" then 0.7 else 1, if trick then 0.25 + 0.4 * i else 0.3 + 0.25 * i), dodge, i == 1)
		if dodge then
			miss = at
			break
		end
		step = if i == 1 then 1.05 else at + 0.22 - on
		on = at + 0.22
	end
	local s = k.dir
	k.dir, k.beside = d, nil
	if miss > 0 then
		local yeti = k.s == "yeti_king"
		local head = crownOf(k)
		-- Лапа ушла в пустоту, корпус за ней.
		local save = miss + 0.34
		k:look(miss - 0.05, "", 0)
		k:pose(miss - 0.04, miss + 0.2, save + 0.08, save + 0.5, { pitch = if yeti then -0.2 else -0.12, slide = -0.05, neck = -0.2, head = 0.15, roll = -0.1 * s, ears = 1, jaw = -0.5, flash = 0.6, tail = 0.9, arms = 0.8 })
		Touch.sound(k, miss + 0.12, "voice", 1.35, 0.7)
		local soft
		if yeti then -- поймали за плечи, поставили ровно
			for i, q in { 1, -1 } do
				o.reach(i, miss + 0.02, save, save + 0.65, save + 1.05, function(now: number): Vector3
					local c = o.own:PointToObjectSpace(k.path(now).at.Position)
					local x, z = c.X + q * min(0.6 * k.body.w, 4.2), c.Z - o.e * 0.6 * k.body.nose
					return V3(x, o.top(x, z, 1.3) + 0.1, z)
				end)
			end
			k:cue(save, "thud", 0.6)
			Touch.sound(k, save, "thud", 1.1, 0.7)
			k:pose(save + 0.12, save + 0.45, save + 0.55, save + 0.85, { pitch = 0.07, slide = 0.03, neck = 0.08, ears = -0.6 })
			soft = save + 0.95
		else -- обиделся: отвернулся, глаза щёлкой
			k:pose(save + 0.12, save + 0.4, save + 0.8, save + 1.2, { look = -0.55 * s, chestY = -0.12 * s, neck = 0.22, head = -0.1, shut = 0.6, ears = -1, tail = -0.4, jaw = 0.1 })
			soft = save + 0.85
		end
		local one: number? = nil
		local lead = if d > 0 then 1 else 2
		if horned(k) then
			one = if o.lane > 0 or o.lane == 0 and d > 0 then 1 else 2
			o.give(soft - 0.4, 3 - one :: number)
		else
			o.give(soft - 0.4, lead)
			o.give(soft - 0.02, "head")
		end
		for i = 0, 2 do
			stroke(k, o, head, one or if (i % 2 == 0) == (d > 0) then 1 else 2, soft + 0.38 * i, 0.38)
			Touch.sound(k, soft + 0.38 * i, "voice", 0.85 + 0.06 * i, 0.5)
		end
		local a = soft + 0.38 * 3 + 0.05
		local z = k.full - 0.35 - max(0.8, back)
		if z - a > 2.2 then -- времени вдоволь (главная сцена йети): почесали, и честное «дай пять» на прощание
			scratch(k, o, head, a, a + 0.8, one)
			if not one then
				o.give(a + 0.75, lead)
			end
			five(a + 1, d, 1)
			a = z
		elseif z - a > 0.7 then
			scratch(k, o, head, a, z, one)
			a = z
			if not one then
				o.give(z - 0.05, lead)
			end
		elseif not one then
			o.give(a - 0.1, lead)
		end
		applause(o, a + 0.4, k.full + 0.1)
		k:finish(a + 0.1)
		return Bow.done(k)
	end
	-- Обе руки трясут ладонями: ух, силён! Потом хлопают.
	for i, s in { 1, -1 } do
		o.reach(i, on, on + 0.25, on + 0.75, on + 1.05, function(now: number): Vector3
			return V3(s * (2.6 + 0.6 * sin(30 * now)), 14.6 + 0.4 * cos(30 * now), o.e * 1.2)
		end)
	end
	k:pose(on, on + 0.2, on + 0.5, on + 0.8, { neck = 0.24, chest = 0.12, ears = 0.6, tail = 0.7, jaw = -0.5, spread = 0.8, tilt = 0.12 * d })
	applause(o, on + 1.15, k.full + 0.1)
	k:finish(max(on + 0.45, k.full - 0.35 - max(0.8, back)))
	return Bow.done(k)
end

-- Сбоку: толкает столб, руки наверху хлопают всё громче, на третий раз с них съезжает снег прямо на голову.
local function knock(k: any, far: boolean?): any?
	local o = arch(k)
	local h = k.h
	local by = o.c + o.out * (POST + 0.9 * k.body.nose)
	local loud = far or false
	if not loud and not Acts.near(k, by.X, by.Z, 3) then
		if not k.big then
			return nil
		end
		loud = true
	end
	local reach = POST - 0.15
	local goal = if o.flank then o.c + o.out * reach + V3(0, clamp(0.55 * h, 2.2, 9), 0) else o.c + o.side * ((if o.side.X * k.dir > 0 then 1 else -1) * 5.7) + o.out * 1.05 + V3(0, clamp(0.55 * h, 2.2, 9), 0)
	local foot = k.big and #k.legs > 0 and not k.air and not k:has("trunk")
	local on = Acts.trio(k, goal, o.yaw, 13, if foot then "paw" else nil, loud, function(i: number, at: number, power: number)
		k:cue(at, "peck", 0.3 + 0.4 * power)
		Touch.sound(k, at, "thud", 1.2 - 0.3 * power, 0.4 + 0.4 * power)
		o.body.lean(at, -o.out, 0.035 + 0.05 * power, 11, 3)
		for j, q in { 1, -1 } do -- арка вздрогнула, пальцы сжались
			o.reach(j, at, at + 0.07, at + 0.16 + 0.12 * power, at + 0.5, function(now: number): Vector3
				return V3(q * (2.1 + 0.15 * sin(50 * now)), 14 - 0.5 * power, 0)
			end)
			o.kick(j, at + 0.2, V3(q * 0.4, 0.6, 0) * power)
		end
		Touch.sound(k, at + 0.08, "voice", 1.4 - 0.25 * power, 0.4 + 0.3 * power)
		Touch.burst(k, at, goal, "snow", math.round(2 + 5 * power), 1)
	end, foot)
	local s = k:last()
	local crown = V3(s[2], k:tip("nose").Y + 0.25 * h, s[3]) - o.out * (0.7 * k.body.nose)
	k:look(on + 0.1, "", 0)
	k:pose(on + 0.08, on + 0.26, on + 0.5, on + 0.62, { neck = 0.3, head = 0.2, ears = 0.6, tilt = 0.15 * k.dir }) -- что там наверху?
	-- Ближняя рука выносит над головой ком и роняет.
	local own = o.own:PointToObjectSpace(crown)
	local near = if own.X > 0 then 1 else 2
	local sign = if near == 1 then 1 else -1
	local size = clamp(0.2 * h, 1.15, 3)
	o.give(0, 3 - near) -- звезду держит дальняя рука
	local over = V3(clamp(own.X, -10, 10), max(13.6, own.Y + 2.6 + size), clamp(own.Z, -6, 6))
	local drop = on + 0.4
	local fall = drop + max(0.2, sqrt(2 * (over.Y - own.Y) / Kit.G))
	o.reach(near, on - 0.05, on + 0.3, drop + 0.05, drop + 0.4, function(now: number): Vector3
		return over + V3(0, -1.2 * ease((now - drop) / 0.12), 0)
	end)
	local out = fall + 0.42
	local wipe = out + 0.55
	lump(k, on, drop, fall, out, wipe, size, function(): Vector3
		return k.thing * over
	end, o.side * sign)
	local live = crownOf(k)
	o.reach(near, wipe - 0.45, wipe - 0.08, wipe + 0.12, wipe + 0.5, function(now: number): Vector3
		local q = live(now) + V3(0, 0.35 * size, 0)
		local back = V3(sign * ELBOW.X, ELBOW.Y, 0) - q -- смахивает кончиками пальцев, а не накрывает ладонью
		return q + back.Unit * min(2.6, 0.4 * back.Magnitude) - V3(0, 0, clamp((now - wipe) * 14, -1, 2) * o.e)
	end)
	Touch.burst(k, fall, crown, "snow", 8, 1.4)
	Touch.burst(k, out, crown, "snow", 8, 1.2)
	Touch.burst(k, wipe, crown, "snow", 5, 1)
	k:cue(fall, "toss", 0.6)
	Touch.sound(k, fall, "thud", 0.8, 1)
	k:snow(fall + 0.05, V3(crown.X, 0.1, crown.Z), 2, 0.8)
	k:pose(fall - 0.02, fall + 0.08, out - 0.1, out + 0.08, { neck = if k.air then -0.2 else -0.35, lift = if k.air then 0 else -0.08, ears = -1, shut = 1, tail = -0.4 }) -- плюх
	local shake = out - 0.08 -- вынырнул и отряхивается
	if k.air and s.y < 0.4 then -- отряхивается на весу: хвост и крылья не гребут снег
		k:wait(fall + 0.1)
		k:glide(out + 0.1, s[2], 0.4 + (if k.s == "frost_narwhal" then 0.28 else 0.12) * h, s[3], o.yaw)
	end
	local at = k:last()
	local way = V3(at[2], 0, at[3]).Magnitude / (k.body.speed * 0.6) * 1.25 -- домой успевает до конца дела
	local calm = max(shake + 0.8, k.full - max(0.95, way + 0.25))
	k:curve(shake, calm, "roll", function(now: number): number
		return 0.13 * sin(27 * (now - shake)) * hill(now, shake, shake + 0.12, calm - 0.35, calm)
	end)
	k:curve(shake, calm, "chestY", function(now: number): number
		return 0.12 * sin(27 * (now - shake) + 1) * hill(now, shake, shake + 0.12, calm - 0.35, calm)
	end)
	k:pose(shake, shake + 0.1, calm - 0.2, calm, { ears = 0.9, shut = 0.8, spread = 0.8, arms = 0.5, tail = 0.8 })
	for i = 0, 2 do
		Touch.burst(k, shake + 0.12 * i, crown, "snow", 5, 1)
	end
	applause(o, wipe + 0.5, min(calm + 0.5, k.full))
	k:finish(calm - 0.1)
	return Bow.done(k)
end

-- Далеко или долго идти: ладошки сами отбивают такт, а зверь пляшет, где стоит.
local function party(k: any): any
	local o = arch(k)
	k:look(0, "thing", 0.9)
	local a, beat = 0.35, 0.46
	local z = a + beat * 2 * floor((k.full - 0.9 - a) / (2 * beat))
	local q, i = a, 1
	while q < z + 0.05 do
		o.clap(q, if i % 4 == 1 then 1 else 0.45)
		q += beat
		i += 1
	end
	k:pose(0.05, 0.2, 0.35, 0.5, { neck = 0.18, ears = 0.7, tail = 0.4 })
	local stop = Acts.dance(k, a + beat, z, beat)
	k:finish(max(stop, z) - 0.1)
	return Bow.done(k)
end

return {
	arch = Bow.hurry(function(k: any): any
		Acts.call(k, V3(1.5, 17.8, 0), "snow", 6, function(s: number, node: string): (CFrame?, Vector3?) -- ком снега на пальцы
			return if node == "Body" then A(0.012 * s, 0, 0) else nil, nil
		end, true)
		Acts.aloft(k)
		local o = arch(k)
		if o.flank then
			k.again = k.s == "yeti_king"
			return knock(k, k.big and k.s == "void_tarasque" or k.again and k.tight) or party(k) -- йети к столбу и обратно не успевает: топает с места
		end
		local kind = k.kind
		local crown = k.body.tall
		if not k.big and kind ~= "heavy" and kind ~= "tent" and k.s ~= "yeti_king" then
			local stop = through(k, o, 0.1, 2)
			if stop then
				applause(o, stop + 0.1, k.full + 0.1)
				k:finish(stop)
				return Bow.done(k)
			end
		end
		if crown < 12.6 then
			local scene = pat(k)
			if scene then
				return scene
			end
		end
		if k.big and k.s == "void_tarasque" then -- такой туше бежать к столбу незачем: топнул, и арка подскочила
			return knock(k, true)
		end
		return ten(k) or knock(k) or party(k)
	end),
}
