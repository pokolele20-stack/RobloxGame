--!strict
-- Труба-чулок: вязаная, тянется, раздувается и пружинит. Мелкий пролетает насквозь и обратно, чулок глотает его бугром. Кто не влез, кричит внутрь и получает эхо в морду или тянет за край, пока не вырвется.
-- Сбоку скачут верхом или топают по ней, как по мехам. Выросшему чулок налезает на нос хоботом. Баку заползает спать и вылетает от чиха.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Points = require(script.Parent.Points)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp
local ease, hill = Kit.ease, Kit.hill
local MID, END, TOP, SIDE = 2.66, 6.2, 5.1, 2.8
local FITS = { frost_jerboa = true, ember_tarsier = true, leaf_pangolin = true, shroom_armadillo = true, candy_glaucus = true }

-- Рёбра вязки: где по длине и какого цвета. Где внутри зверь, там ребро вспухает шаром, концы и колёса своего размера.
local RIBS = { { -5.4, "E84855" }, { -3.6, "32C1AB" }, { -1.8, "FFF0D3" }, { 0, "2FB6A6" }, { 1.8, "FFF0D3" }, { 3.6, "32C1AB" }, { 5.4, "E84855" } }
local function ribs(k: any, swell: (number, number) -> number) -- swell(t, z): насколько вспухло, 0 ничего, 1 на треть
	local parts: { Part } = {}
	local function drop()
		for _, p in parts do
			p:Destroy()
		end
		table.clear(parts)
	end
	local before, leave = k.each, k.leave
	k.each = function(t: number)
		if before then
			before(t)
		end
		local base: CFrame? = nil
		for i, q in RIBS do
			local f = swell(t, q[1] :: number)
			if f > 0.03 and not parts[1] then
				for n, r in RIBS do
					local p = Make.part(Vector3.one, CFrame.identity, Color3.fromHex(r[2] :: string), Rig.root)
					Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere
					parts[n] = p
				end
			end
			local p = parts[i]
			if p then
				base = base or k.info.pet.act.base * k.info.spot * k.thing
				local high = 2.25 + 1.05 * f
				p.Size = if f > 0.03 then V3(2 * (2.5 + 1.05 * f), 2 * high, 4.6) else V3(0.02, 0.02, 0.02)
				p.CFrame = (base :: CFrame) * CF(0, max(MID, high + 0.3), q[1] :: number)
			end
		end
	end
	k.leave = function()
		if leave then
			leave()
		end
		drop()
	end
end

-- Насколько поднять каждое ребро, чтобы оно накрыло всё, что под ним: макушку, хвост, когти. Растёт сразу, опадает мягко.
local function under(k: any): (number, number) -> number
	local skin = Touch.skin(k)
	local now: { [number]: number } = {}
	local last = -9
	local inside = false
	local function fits(p: Vector3, z: number, f: number): boolean
		local high = 2.25 + 1.05 * f
		local q = V3(p.X / (2.5 + 1.05 * f), (p.Y - max(MID, high + 0.3)) / high, (p.Z - z) / 2.3)
		return q:Dot(q) < 0.97
	end
	return function(t: number, z: number): number
		if t ~= last then
			local fade = exp(-9 * clamp(t - last, 0, 0.05))
			last = t
			skin.fresh()
			local want: { [number]: number } = {}
			inside = false
			for _, v in skin.list do
				local p = k.thing:PointToObjectSpace(v)
				if abs(p.Z) < 6.2 and p.Y > 0.45 then
					inside = true
					for _, q in RIBS do
						local at = q[1] :: number
						if abs(p.Z - at) < 0.95 then
							local f = want[at] or 0.45
							while f < 2 and not fits(p, at, f) do
								f += 0.1
							end
							want[at] = f
						end
					end
				end
			end
			for i, q in RIBS do
				local at = q[1] :: number
				local a, b = RIBS[i - 1], RIBS[i + 1]
				local side = 0.4 * max(if a then want[a[1] :: number] or 0 else 0, if b then want[b[1] :: number] or 0 else 0)
				now[at] = max(want[at] or 0, side, (now[at] or 0) * fade)
			end
		end
		return if inside or (now[z] or 0) > 0.05 then now[z] or 0 else 0
	end
end

local function sock(k: any): any
	local own = k.thing
	local p = own:Inverse() * Vector3.zero -- откуда пришёл, оси вещи
	local e = if p.Z > 0 then 1 else -1
	local o: any = { c = k:at(0, 0, 0), body = Acts.thing(k, "Body"), e = e, at = p, out = own:VectorToWorldSpace(V3(0, 0, e)), fats = {}, pulls = {}, flares = {} }
	o.yaw = Kit.face(-o.out) -- мордой в устье
	o.mouth = k:at(0, MID, e * END)
	k.floor = function(): number -- внутри и на языке снег тот же
		return 0
	end
	-- Раздулась с a по d, на пике от b до c.
	function o.fat(a: number, b: number, c: number, d: number, amp: number)
		table.insert(o.fats, { a, b, c, d, amp })
	end
	-- Тянут за край в сторону dir (оси вещи): f(t) на сколько studs, в rel отпустили, пружинит.
	function o.pull(dir: Vector3, rel: number, f: (number) -> number)
		table.insert(o.pulls, { dir, rel, f, f(rel) })
	end
	-- Кольцо у устья дрогнуло.
	function o.flare(at: number, amp: number)
		table.insert(o.flares, { at, amp })
	end
	function o.puff(at: number, side: number, power: number, kind: string?)
		Touch.burst(k, at, k:at(0, MID, side * (END + 0.4)), kind or "fluff", math.floor(6 + 8 * power), 1 + 0.4 * power)
		o.flare(at, 0.16 * power)
	end
	table.insert(o.body.layers, function(t: number): (CFrame, Vector3)
		local f, move, size = 0, Vector3.zero, Vector3.one
		for _, q in o.fats do
			f += q[5] * hill(t, q[1], q[2], q[3], q[4]) + (if t > q[4] then 0.3 * q[5] * sin(20 * (t - q[4])) * exp(-5 * (t - q[4])) else 0)
		end
		for _, q in o.pulls do
			local d, rel = q[1], q[2]
			local s = if t < rel then q[3](t) else q[4] * cos(17 * (t - rel)) * exp(-3.6 * (t - rel))
			local long = if abs(d.Z) > 0.5 then 2 * END elseif abs(d.X) > 0.5 then 2 * SIDE else TOP
			local grow = V3(abs(d.X), abs(d.Y), abs(d.Z)) * (s / long)
			size *= V3(1, 1, 1) + grow - (Vector3.one - V3(abs(d.X), abs(d.Y), abs(d.Z))) * (0.3 * s / long)
			move += V3(d.X, 0, d.Z) * (s / 2) -- дальний край на месте
		end
		size *= V3(1 + f, 1 + f, 1 + 0.12 * f)
		return CF(move / size), size
	end)
	k:toy("Head", function(t: number): (CFrame, Vector3?)
		local s = 0
		for _, q in o.flares do
			if t > q[1] then
				s += q[2] * cos(24 * (t - q[1])) * exp(-5 * (t - q[1])) * ease((t - q[1]) / 0.04)
			end
		end
		return CFrame.identity, V3(1 + s, 1 + s, 1 - 0.5 * s)
	end)
	return o
end

-- К устью: где встать, чтобы до него оставалось gap.
local function door(k: any, o: any, gap: number): Vector3
	return (o.mouth + o.out * (k.body.nose + gap)) * V3(1, 0, 1)
end

-- Насквозь и обратно. Чулок узкий: пригнулся, вильнул, нырнул; внутри он едет бугром, вылетел с хлопком, заглянул назад и ещё раз.
local function dash(k: any): any?
	local o = sock(k)
	local h, d = k.h, k.dir
	local b = k.body
	local near = door(k, o, 0.9)
	local far = k:at(0, 0, -o.e * (END + max(b.tail, b.back) + 1)) * V3(1, 0, 1)
	if not Acts.open(k, near, near, o.yaw) or not Acts.open(k, far, far, o.yaw) or not Acts.open(k, far, far, o.yaw + pi) then
		return nil
	end
	local aside = abs(o.at.X) > 4
	if aside and 2.6 + (near.Magnitude + far.Magnitude) / (0.5 * b.speed) + (far - near).Magnitude / max(b.run, 13) > k.full + 0.8 then
		return nil -- обойти и вернуться не успеет
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, near.X, near.Z, 1.2, 0.8, o.yaw)
	-- Заглянул, присел, задом виль-виль.
	k:pose(ready - 0.1, ready + 0.15, ready + 0.35, ready + 0.5, { lift = -0.09, neck = -0.12, tail = 0.7, ears = -0.5, slide = 0.05 })
	k:curve(ready, ready + 0.45, "shift", function(now: number): number
		return 0.035 * sin(26 * (now - ready)) * hill(now, ready, ready + 0.08, ready + 0.36, ready + 0.45)
	end)
	k:look(ready, "", 0)
	local rush = max(b.run, 13)
	local inside: { { number } } = {}
	local cover = under(k)
	ribs(k, function(now: number, z: number): number -- бугор едет вместе с ним
		for _, q in inside do
			if now > q[1] - 0.3 and now < q[2] + 0.6 then
				return cover(now, z)
			end
		end
		return 0
	end)
	-- Пробежка от a к z мордой yaw. Возвращает секунду, когда целиком снаружи.
	local function run(from: number, a: Vector3, z: Vector3, yaw: number, side: number): number
		local time = (z - a).Magnitude / rush + 0.1
		k:wait(from)
		table.insert(k.stops, { from + time, z.X, z.Z, y = 0, yaw = yaw, how = if k.air then "fly" else "run" })
		local long = (z - a).Magnitude
		local into = from + time * (0.9 / long)
		local out = from + time * (1 - 1 / long)
		k:pose(into - 0.15, into + 0.05, out, out + 0.14, { lift = -0.22, neck = -0.34, head = 0.16, ears = -1.6, fold = 1, spread = -0.5, arms = -0.3, beat = -0.3 })
		table.insert(inside, { into, out })
		o.fat(into - 0.05, into + 0.12, out - 0.1, out + 0.04, 0.05)
		o.flare(into, -0.12)
		o.puff(out - 0.12, side, 1)
		Touch.sound(k, into, "whoosh", 1.25, 0.4)
		Touch.sound(k, out - 0.1, "tunnel", 1.2, 0.5)
		k:snow(out - 0.05, k:at(0, 0.1, side * (END + 0.6)), 1.4, 0.5)
		k:pose(out, out + 0.14, out + 0.26, out + 0.45, { neck = 0.22, ears = 0.9, tail = 0.8, arms = 1, spread = 1, jaw = -0.4, flash = 0.4 })
		return from + time
	end
	local function turn(at: number, p: Vector3, yaw: number): number
		if k.air then
			k:glide(at + 0.5, p.X, 0.5, p.Z, yaw)
			k:glide(at + 0.75, p.X, 0, p.Z, yaw)
			return at + 0.7
		end
		local down = k:leap(at, p.X, p.Z, 0, if k.kind == "hop" then 1.8 else 1.1, yaw)
		k:cue(down, "thud", 0.35)
		return down
	end
	k:raw(function(now: number, out: { [string]: Vector3 }) -- хвост тянется следом, а не торчит вверх
		for _, q in inside do
			if now > q[1] - 0.3 and now < q[2] + 0.35 then
				out.Tail = V3(0.8 * hill(now, q[1] - 0.3, q[1] - 0.05, q[2] + 0.1, q[2] + 0.35), 0, 0)
			end
		end
	end)
	local first = run(ready + 0.45, near, far, o.yaw, -o.e)
	local back = turn(first, far, o.yaw + pi * d)
	-- Шерсть дыбом от вязки: встряхнулся, сунул нос назад: ещё!
	k:pose(back, back + 0.1, back + 0.25, back + 0.4, { neck = -0.14, tilt = 0.3 * d, ears = 0.7, tail = 0.6 })
	if aside then -- пришёл сбоку: домой ему отсюда снаружи не дальше, чем обратно
		k:finish(back + 0.45)
		return Bow.done(k)
	end
	local again = run(back + 0.32, far, near, o.yaw + pi * d, o.e)
	local home = turn(again, near, o.yaw + 2 * pi * d)
	k:look(home, "thing", 0.9)
	o.fat(home + 0.1, home + 0.25, home + 0.3, home + 0.5, 0.1) -- чулок отрыгнул пушинку
	o.puff(home + 0.25, o.e, 0.4)
	k:pose(home + 0.2, home + 0.35, home + 0.6, home + 0.8, { neck = 0.2, ears = 0.9, tilt = -0.3 * d })
	k:finish(home + 0.6)
	return Bow.done(k)
end

-- Крикнул внутрь. Чулок надулся криком, тишина, и эхо вернулось громче.
-- afar: подойти некуда, кричит с места.
local function echo(k: any, afar: boolean?): any?
	local o = sock(k)
	local h, d = k.h, k.dir
	local tool = if k:has("trunk") then "trunk" else "nose"
	local goal = o.mouth + V3(0, clamp(k:tip(tool).Y - MID, -0.6, 0.9), 0) + o.out * 0.2
	local x, z = Acts.stand(k, tool, goal, o.yaw, 9, 0.9)
	if afar then
		x, z, o.yaw = 0, 0, 0
	elseif not Acts.near(k, x, z, 2.6) or not Acts.open(k, V3(x, 0, z), V3(x, 0, z), o.yaw) then
		return nil
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, x, z, 1, 0.9, o.yaw)
	local blow = k.kind == "heavy" -- у тяжёлых дыхания хватит надуть его шаром
	-- Один крик и ответ. n: какой по счёту. Возвращает, когда опомнился.
	local function shout(from: number, n: number): number
		local cry = from + 0.62
		local off = cry + (if blow then 0.95 else 0.55)
		k:look(from, "", 0)
		if not afar then
			k:touch(tool, from - 0.35, from + 0.05, off - 0.1, off + 0.2, function(now: number): Vector3
			local wind = hill(now, from + 0.05, cry - 0.15, cry - 0.08, cry + 0.05) -- замах: голова назад и вверх
			return goal + o.out * (0.2 * h * wind) + V3(0, 0.12 * h * wind, 0)
			end, 0.85)
		end
		k:pose(from, cry - 0.15, cry - 0.08, cry + 0.05, { pitch = 0.12, chest = 0.14, slide = 0.07, ears = 0.5, shut = 0.6, tail = 0.5 })
		k:pose(cry - 0.05, cry + 0.08, off - 0.1, off + 0.15, { jaw = -0.95, chest = -0.08, slide = -0.05, pitch = -0.08, ears = -0.9, shut = 0.8, tail = -0.3 })
		k:curve(cry, off, "tilt", function(now: number): number
			return 0.06 * sin(36 * now) * hill(now, cry, cry + 0.08, off - 0.1, off)
		end)
		k:cue(cry, if blow then "trumpet" else "howl", 0.8)
		o.flare(cry, 0.16)
		local boom = off + (if blow then 0.28 else 0.55)
		o.fat(cry, off, if blow then boom else off + 0.05, if blow then boom + 0.2 else boom - 0.1, if blow then 0.42 elseif n == 2 then 0.3 else 0.2)
		if not blow then -- тишина: ухо к трубе
			k:pose(off + 0.05, off + 0.25, boom - 0.05, boom + 0.05, { tilt = 0.45 * d, ears = 0.9, neck = 0.08 })
		end
		-- Эхо: устье хлопнуло, пух и снег в морду.
		local power = (if blow then 1.4 else 1) + 0.4 * (n - 1)
		o.fat(boom - 0.12, boom, boom + 0.05, boom + 0.25, 0.22 * power)
		o.puff(boom, o.e, power)
		Touch.burst(k, boom + 0.03, o.mouth + o.out * 0.6, "snow", 8, 1.2)
		k:cue(boom, "gust", power)
		Touch.sound(k, boom, "tunnel", 0.6, 0.7)
		o.body.lean(boom, -o.out, 0.05, 16, 4)
		local stop
		if k.air or k.kind == "bird" or k.kind == "tent" or k.temper == "shy" then
			stop = Acts.startle(k, boom + 0.05, power)
		else
			stop = Acts.recoil(k, boom + 0.05, (if blow then 3 else 2.2) * (if n == 2 then 1.5 else 1))
		end
		Acts.blown(k, boom, boom + 0.5, power)
		return stop + 0.15
	end
	local calm = shout(ready, 1)
	if k.long - calm > 3 and not blow then -- кто там? Ещё раз, во всю глотку
		k:pose(calm, calm + 0.2, calm + 0.45, calm + 0.7, { neck = -0.1, tilt = -0.36 * d, ears = 0.8, lift = -0.03 })
		local from = Acts.walk(k, calm + 0.4, x, z, 1, 0.6, o.yaw)
		local boom = from + 0.55
		k:look(from, "", 0)
		if not afar then
			k:touch(tool, from - 0.35, from + 0.05, boom, boom + 0.12, goal + o.out * (0.12 * h), 0.85)
		end
		k:pose(from, boom - 0.12, boom - 0.02, boom + 0.03, { pitch = 0.12, chest = 0.16, slide = 0.07, ears = 0.5, jaw = -0.35, tail = 0.5 }) -- набрал воздуха
		o.fat(boom - 0.16, boom, boom + 0.06, boom + 0.3, 0.3) -- и тут труба крикнула сама
		o.puff(boom, o.e, 1.6)
		Touch.burst(k, boom + 0.03, o.mouth + o.out * 0.6, "snow", 10, 1.4)
		k:cue(boom, "gust", 1.2)
		Touch.sound(k, boom, "tunnel", 0.5, 0.9)
		o.body.lean(boom, -o.out, 0.07, 16, 4)
		k:look(boom + 0.1, "thing", 0.9)
		local down = Acts.startle(k, boom + 0.04, 1.3)
		k:cue(down, "thud", 0.6)
		k:pose(down - 0.03, down + 0.12, down + 0.4, down + 0.65, { pitch = if k.air then 0.06 else 0.3, hinge = if k.air then 0 else -1, lift = if k.air then 0 else -0.14, B = if #k.legs >= 4 then { 0, -0.35, 0 } else nil, neck = 0.05, ears = 1, flash = 0.7, jaw = -0.25 }) -- сел
		k:pose(down + 0.35, down + 0.5, down + 0.6, down + 0.8, { ears = -0.9, tilt = -0.2 * d })
		calm = down + 0.35
	elseif k.joke or k.long - calm > 1.4 then -- вдогонку тихонько ещё раз: «...ау»
		local late = calm + 0.45
		k:pose(calm, calm + 0.2, late, late + 0.1, { neck = -0.1, tilt = -0.36 * d, ears = 0.8 })
		o.fat(late - 0.08, late, late + 0.03, late + 0.2, 0.12)
		o.puff(late, o.e, 0.4)
		Touch.sound(k, late, "tunnel", 1.1, 0.35)
		k:pose(late + 0.05, late + 0.12, late + 0.3, late + 0.5, { neck = 0.26, ears = 1, flash = 0.5, lift = 0.03 })
		calm = late + 0.35
	end
	k:finish(calm + 0.2)
	return Bow.done(k)
end

-- Ухватил край и тянет. Три рывка, чулок длиннее и длиннее, вырвался, щёлкнул назад. Сел.
local function tug(k: any, side: boolean?): any?
	local o = sock(k)
	local h, d = k.h, k.dir
	local tool = if k.kind == "tent" then (if d > 0 then "tentAR" else "tentAL") elseif k:has("trunk") then "trunk" elseif k.s == "star_anomalocaris" then "armL" else "nose"
	local dir, goal, yaw = V3(0, 0, o.e), nil :: any, o.yaw
	local tall = k:now(tool).Y > 3.4
	if side then
		local s = if o.at.X > 0 then 1 else -1
		dir = V3(s, 0, 0)
		goal = k:at(s * (if tall then 2.3 else 2.75), if tall then 4.4 else 3, clamp(o.at.Z, -3, 3))
		yaw = Kit.face(-(k.thing:VectorToWorldSpace(dir)))
	else
		goal = o.mouth + (if tall then V3(0, 2, 0) else k.thing:VectorToWorldSpace(V3(2.4 * d * o.e, 0, 0)))
	end
	local out = k.thing:VectorToWorldSpace(dir)
	local x, z = Acts.stand(k, tool, goal, yaw, 9, 0.85)
	local most = Acts.room(k, x, z, yaw, clamp(2.6 + 0.2 * h, 3.4, 6))
	if most < 1.2 or not Acts.near(k, x, z, 2.8) or not Acts.open(k, V3(x, 0, z), V3(x, 0, z), yaw) then
		return nil
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, x, z, 1, 0.9, yaw)
	local bite = ready + 0.35
	k:look(ready, "", 0)
	k:pose(ready - 0.05, ready + 0.15, bite - 0.12, bite, { jaw = -0.6, neck = 0.08, ears = 0.5 })
	k:cue(bite, "chomp", 0.6)
	o.flare(bite, 0.08)
	local gap = 0.46 + 0.008 * h
	local function pull(now: number): number
		local s = 0
		for i, q in { 0.34, 0.33, 0.33 } do
			s += q * ease((now - bite - 0.12 - gap * (i - 1)) / (0.55 * gap))
		end
		return most * s
	end
	local rel = bite + 0.12 + 3 * gap + 0.12
	k:touch(tool, ready - 0.3, bite, rel, rel + 0.12, function(now: number): Vector3
		return goal + out * pull(now)
	end, 0.9)
	-- Ноги упёрлись и отступают на каждом рывке.
	for i = 1, 3 do
		local a = bite + 0.12 + gap * (i - 1)
		local p = V3(x, 0, z) + out * pull(a + 0.6 * gap)
		if k.air then
			k:wait(a)
			k:glide(a + 0.6 * gap, p.X, 0, p.Z, yaw)
		else
			k:wait(a)
			table.insert(k.stops, { a + 0.95 * gap, p.X, p.Z, y = 0, yaw = yaw })
		end
		k:pose(a - 0.05, a + 0.3 * gap, a + 0.5 * gap, a + gap, { slide = 0.07, lift = -0.05, pitch = 0.07, ears = -0.8, shut = 0.5, roll = 0.05 * (if i % 2 == 0 then d else -d), tail = 0.7, beat = 0.7, spread = 0.6 })
		Touch.sound(k, a, "creak", 1 + 0.15 * i, 0.5)
	end
	k:curve(rel - 0.35, rel, "roll", function(now: number): number -- дрожит на пределе
		return 0.03 * sin(44 * now) * ease((now - rel + 0.35) / 0.2)
	end)
	o.pull(dir, rel, pull)
	Touch.sound(k, rel, "tunnel", 0.85, 0.9)
	o.flare(rel + 0.05, 0.3)
	o.body.hop(rel + 0.08, 0.5)
	Touch.burst(k, rel, goal + out * most, "fluff", 10, 1.3)
	-- Вырвалось: сам полетел назад и сел.
	local fall = Acts.startle(k, rel + 0.03, 1, clamp(0.12 * h, 0.8, 2))
	k:pose(fall - 0.02, fall + 0.1, fall + 0.45, fall + 0.75, { pitch = 0.14, hinge = -1, lift = -0.05, neck = 0.1, ears = 0.7, flash = 0.6, jaw = -0.3 })
	k:cue(fall, "thud", 0.7)
	k:finish(fall + 0.6)
	return Bow.done(k)
end

-- Верхом: чулок под пузом проседает и подбрасывает всё выше, как бычок. Сбросил.
local function ride(k: any): any?
	local o = sock(k)
	local h, d = k.h, k.dir
	local along = Kit.face(k.thing:VectorToWorldSpace(V3(0, 0, if o.at.X * d > 0 then 1 else -1)))
	along = (along + pi) % (2 * pi) - pi
	local look = A(0, along, 0)
	local p = o.c * V3(1, 0, 1) - look * V3(0, 0, k.foot.mid)
	local t = k:notice(true)
	local z = Acts.edge(k, 1) - 0.6 + max(0, k.body.nose - 1)
	local s = k:last()
	if z < s[3] - 0.5 then
		t = Acts.walk(k, t, 0, max(z, o.c.Z + SIDE + k.body.nose), 1, 0.6, 0)
	end
	k:pose(t - 0.1, t + 0.12, t + 0.2, t + 0.4, { lift = -0.08, neck = 0.1, ears = 0.6, tail = 0.6 })
	t += 0.18
	local wide = min(1, 1.9 / max(0.5, k.foot.wide))
	k:tuck(t, t + k.body.sink, 999, 1000, wide)
	k.floor = function(px: number, pz: number): number
		local q = k.thing:Inverse() * (k.info.spot:Inverse() * V3(px, 0, pz))
		return if abs(q.X) < 2.6 and abs(q.Z) < 6.4 then TOP else 0
	end
	local on = k:leap(t, p.X, p.Z, TOP, 1.6 + 0.08 * h, along)
	local list = { 1, 1.7 }
	if k.full - on > 3.4 then
		table.insert(list, 2.4)
	end
	table.insert(list, if k.joke then 5 else 3.2)
	local last = k:bounce(list, 0.9, 0)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local q = k:sag(now) / TOP
		return CFrame.identity, V3(1 + 0.7 * q, 1 - q, 1 + 0.25 * q)
	end)
	for i, q in k.hops do
		k:cue(q.at, "thud", 0.4)
		Touch.sound(k, q.at + 0.05, "tunnel", 0.7 + 0.12 * i, 0.5)
		o.puff(q.at + 0.04, o.e, 0.5)
		o.puff(q.at + 0.06, -o.e, 0.5)
		if i < #k.hops then
			local a, time = q.at + q.press, 2 * q.up / Kit.G
			local side = if i % 2 == 0 then d else -d
			o.body.lean(a, k.thing:VectorToWorldSpace(V3(side, 0, 0)), 0.1 + 0.03 * i, 13, 3.5) -- взбрыкнул
			k:pose(a, a + time * 0.4, a + time * 0.6, a + time + 0.1, { roll = 0.14 * side, pitch = if i % 2 == 0 then 0.1 else -0.08, ears = 0.9, tail = 0.8, arms = 1, spread = 1, jaw = -0.4, whip = 0.6 * side })
		end
	end
	k:look(on + 0.2, "", 0)
	-- Сбросил на свою сторону: мордой от трубы, на ходу довернулся.
	local sign = if sin(along) > 0 then 1 else -1
	local last2 = along + (if Kit.free(k.info, 0, 0, pi) then sign else -sign) * pi / 2
	local spot = V3(0, 0, max(o.c.Z + SIDE + k.foot.r + 1, 0)) - A(0, last2, 0) * V3(0, 0, k.foot.mid)
	local down = k:leap(last + 0.1, spot.X, spot.Z, 0, 1.6 + 0.05 * h, last2)
	k.closes[1][3], k.closes[1][4] = down - 0.3, down
	k:cue(down, "thud", 0.6)
	k:pose(down - 0.05, down + 0.1, down + 0.25, down + 0.5, { lift = -0.06, neck = 0.16, ears = 0.7 })
	k:finish(down + 0.35)
	return Bow.done(k)
end

-- Мехи: придавил сбоку, из обоих концов дунуло. Отпустил, чулок подскочил ему навстречу.
local function squash(k: any): any?
	local o = sock(k)
	local h, d = k.h, k.dir
	local s = if o.at.X > 0 then 1 else -1
	local dir = k.thing:VectorToWorldSpace(V3(s, 0, 0))
	local yaw = Kit.face(-dir)
	local way = if k.big and (k.kind == "paw" or k.kind == "heavy" or k.s == "yeti_king") and #k.legs >= 2 and not k:has("trunk") then "paw" elseif k.kind == "hoof" or k.kind == "heavy" and not k:has("trunk") and not k.big then "ram" else nil
	local zed = clamp(o.at.Z, -2.5, 2.5)
	local goal = k:at(s * (if way == "paw" then 1.6 else 2.6), if way == "paw" then TOP - 0.3 elseif k.big then 4.3 else 3.2, zed)
	if not Acts.near(k, goal.X, goal.Z + 0.6 * k.body.nose, 3.6) then
		return nil
	end
	local t = k:notice(true)
	local function wind(at: number, power: number)
		o.puff(at + 0.05, 1, power)
		o.puff(at + 0.05, -1, power)
		for i = -1, 1, 2 do
			Touch.burst(k, at + 0.05, k:at(0, MID, i * (END + 0.8)), "snow", math.floor(8 * power), 1.3)
			k:snow(at + 0.08, k:at(0, 0.1, i * (END + 1.2)), 1.6, 0.6 * power)
		end
		k:cue(at, "gust", power)
		k:cue(at, "thud", 0.6)
		Touch.sound(k, at, "steam", 0.7, 0.5)
	end
	local on, how = Acts.strike(k, t, goal, yaw, 9, 0.8, way)
	wind(on, 1.1)
	local rise = on + (if how == "paw" then 0.12 else 0.1)
	o.body.press(on, rise, if how == "ram" or how == "dash" then 0.14 else 0.3, 0.06)
	o.body.lean(on, -dir, 0.12, 12, 3.4)
	o.pull(V3(s, 0, 0), on, function(now: number): number -- бок вмялся
		return -2.2 * ease((now - on + 0.05) / 0.05)
	end)
	k:look(on + 0.15, "thing", 0.9)
	-- Распрямилась и поддала: отскок.
	o.body.hop(on + 0.22, if k.big then 1 else 0.7)
	Touch.sound(k, on + 0.22, "tunnel", 0.8, 0.7)
	local stop = if how == "ram" or how == "dash" then Acts.recoil(k, on + 0.1, 2) else Acts.startle(k, on + 0.26, 0.8)
	k:pose(stop, stop + 0.2, stop + 0.4, stop + 0.6, { tilt = 0.32 * d, ears = 0.7, neck = -0.06 })
	if k.long - stop > 2.7 then -- понравилось: ещё раз, уже нарочно
		local again = (Acts.strike(k, stop + 0.4, goal, yaw, 9, 1, way))
		wind(again, 1.4)
		o.body.press(again, again + 0.12, 0.34, 0.06)
		o.body.lean(again, -dir, 0.14, 12, 3.4)
		o.body.hop(again + 0.24, 1.1)
		Touch.sound(k, again + 0.22, "tunnel", 0.7, 0.8)
		stop = again + 0.55
	end
	k:finish(stop + 0.4)
	return Bow.done(k)
end

-- Выросший сунул нос, а чулок налез и не отпускает: висит хоботом. Помотал, чихнул, выстрелил им обратно.
local function snout(k: any): any?
	local o = sock(k)
	local h, d = k.h, k.dir
	local goal = o.mouth - o.out * 0.9
	local x, z = Acts.stand(k, "nose", goal, o.yaw, 9, 0.9)
	if not Acts.near(k, x, z, 3) or not Acts.open(k, V3(x, 0, z), V3(x, 0, z), o.yaw) then
		return nil
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, x, z, 1, 0.9, o.yaw)
	local on = ready + 0.45
	k:look(ready, "", 0)
	k:touch("nose", ready - 0.35, on, on + 0.05, on + 0.35, goal, 0.9)
	k:cue(on, "peck", 0.6)
	o.flare(on, 0.2)
	-- Надет: устье на кончике морды, труба висит и отстаёт от головы.
	local point = (Points :: any)[k.s].nose
	local tip = V3(point[2], point[3], point[4]) * k.rig.scale
	local long = k.long - 1.5
	local shot = max(on + 2.5, long)
	local swing, drop, before = Vector3.zero, Vector3.zero, nil :: number?

	local base = CF(V3(0, MID, o.e * (END - 0.6)))
	local held: any = nil
	local back = 0.62
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		if now < on or now > shot + back then
			return CFrame.identity, Vector3.one
		end
		local bone = Touch.bone(k, point[1])
		local mouth = (bone * CF(tip)).Position
		-- Куда висит: вниз и от морды; конец догоняет с опозданием.
		local ahead = bone.LookVector * V3(1, 0, 1)
		ahead = if ahead.Magnitude > 0.05 then ahead.Unit else V3(0, 0, -o.e)


		local low = clamp((mouth.Y - 1.2) / 12, -0.2, 0.92)
		local want = (ahead * math.sqrt(1 - low * low) - V3(0, low, 0))
		local dt = if before then clamp(now - before, 0, 0.05) else 0
		if before and now < before then
			swing, drop = want, Vector3.zero
		end
		before = now
		if swing.Magnitude < 0.1 then
			swing = V3(0, 0, -o.e)
		end
		drop += ((want - swing) * 90 - drop * 7) * dt
		swing += drop * dt
		if swing.Y * 12.4 + mouth.Y < 2.2 then -- конец лежит на снегу
			swing = V3(swing.X, (2.2 - mouth.Y) / 12.4, swing.Z)
		end
		local face = CFrame.lookAt(mouth, mouth + swing.Unit) -- -z вдоль трубы от морды
		local turn = if o.e > 0 then face else face * A(0, pi, 0)
		local at = turn * base:Inverse()
		local w = ease((now - on) / 0.35)
		if now > shot then -- летит домой кувырком
			held = held or at
			local u = (now - shot) / back
			at = Touch.arc(held, CFrame.identity, back, u, 0) * A(0, 0, 2 * pi * u * d)
			w = 1
			if u > 0.98 then
				at = CFrame.identity
			end
		else
			held = nil
		end


		return CFrame.identity:Lerp(at, w), Vector3.one
	end)
	local up = on + 0.2
	k:pose(up, up + 0.4, up + 0.55, up + 0.8, { neck = 0.42, head = 0.12, pitch = 0.07, ears = 0.8, flash = 0.6 })
	k:pose(up + 0.6, up + 0.9, shot - 0.9, shot - 0.6, { neck = 0.26, head = 0.05, ears = 0.3 })
	k:cue(up + 0.1, "sneeze", 0.4)
	-- Скосил глаза: это что? Мотает, труба хлещет по сторонам.
	local a, b = up + 0.85, max(up + 1.5, shot - 0.85)
	k:curve(a, b, "look", function(now: number): number
		return 0.5 * sin(8.5 * (now - a)) * hill(now, a, a + 0.15, b - 0.2, b)
	end)
	k:curve(a, b, "roll", function(now: number): number
		return 0.06 * sin(8.5 * (now - a) - 0.6) * hill(now, a, a + 0.15, b - 0.2, b)
	end)
	for q = a, b - 0.3, 0.37 do
		k:cue(q, "gust", 0.4)
	end
	local hit = Acts.sneeze(k, shot - 0.85, 1.2)
	o.fat(shot - 0.4, shot - 0.05, shot, shot + 0.2, 0.3)
	Touch.burst(k, hit, Acts.on(k, "nose"), "fluff", 14, 1.6)
	Touch.sound(k, hit, "tunnel", 0.6, 0.9)
	k:cue(hit + back, "thud", 0.8)
	o.body.press(hit + back, hit + back + 0.06, 0.22, 0.05)
	o.puff(hit + back + 0.05, 1, 0.7)
	o.puff(hit + back + 0.05, -1, 0.7)
	k:snow(hit + back, V3(o.c.X, 0.1, o.c.Z), 3, 0.8)
	k:look(hit + 0.35, "thing", 0.95)
	k:pose(hit + 0.4, hit + 0.6, hit + 0.8, hit + 1, { tilt = 0.3 * d, ears = 0.7, neck = 0.1 })
	k:finish(hit + 0.85)
	local scene = Bow.done(k)
	scene.worn = { Body = true, Head = true, a = on - 0.1, b = hit + back }
	return scene
end

-- Баку забирается спать. Снаружи зад и хвост, чулок дышит вместе с ним. Нитка щекочет нос, чих, и сон вылетел задом.
local function nap(k: any): any?
	local o = sock(k)
	local h, d = k.h, k.dir
	local near = door(k, o, 0.4)
	local s = k:last()
	if not Acts.near(k, near.X, near.Z, 7) or not Acts.open(k, near, near, o.yaw) then -- пришёл сбоку: обойти, поспать и вернуться не успеет
		return nil
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, near.X, near.Z, 1, 0.9, o.yaw)
	k:look(ready, "", 0)
	-- Влез по плечи, упёрся, буксует, протиснулся.
	local deep = (o.mouth - o.out * (0.1 - k.foot.back)) * V3(1, 0, 1) -- задние у самого края
	local half = near:Lerp(deep, 0.5)
	k:pose(ready - 0.2, ready + 0.2, ready + 2.1, ready + 2.5, { neck = -0.12, lift = -0.06, ears = -1, tail = 0.5 })
	local stuck = k:go(ready + 0.15, half.X, half.Z, o.yaw, 1.3)
	o.fat(ready + 0.35, stuck, stuck + 0.1, stuck + 0.4, 0.2)
	Touch.sound(k, stuck, "creak", 0.9, 0.6)
	k:curve(stuck - 0.1, stuck + 0.65, "roll", function(now: number): number
		return 0.09 * sin(17 * (now - stuck)) * hill(now, stuck - 0.1, stuck, stuck + 0.5, stuck + 0.65)
	end)
	k:curve(stuck - 0.1, stuck + 0.65, "whip", function(now: number): number
		return 0.8 * sin(17 * (now - stuck) - 0.7) * hill(now, stuck - 0.1, stuck, stuck + 0.5, stuck + 0.65)
	end)
	local inside = k:go(stuck + 0.55, deep.X, deep.Z, o.yaw, 1.5)
	o.puff(inside - 0.1, -o.e, 0.8)
	-- Спит: чулок поднимается и опускается, на выдохе из дальнего конца облачко.
	local wake = clamp(k.long - 3, inside + 1.9, inside + 3)
	local hit = wake + 0.85
	k:lie(inside, inside + 0.4, hit - 0.15, hit)
	k:pose(inside, inside + 0.4, hit - 0.2, hit, { lift = k:low(), pitch = -0.03, B = { 0, -0.5, 0 }, tail = -0.5, shut = 1, ears = -1 })
	local cover = under(k)
	local function breath(now: number): number -- 1 вдохнул, 0 выдохнул
		return 0.5 + 0.5 * sin(2 * pi * (now - inside) / 1.15 - 1.2)
	end
	ribs(k, function(now: number, z: number): number -- над ним вязка ходит вверх и вниз, на выдохе шаром раздувается дальний конец
		if now < ready or now > hit + 0.7 then
			return 0
		end
		local w = hill(now, stuck + 0.6, inside, hit - 0.1, hit)
		local far = ease((0.5 - z * o.e) / 4)
		local all = 1.9 * hill(now, hit - 0.35, hit - 0.06, hit + 0.04, hit + 0.22)
		return max(cover(now, z) * (1 + 0.45 * w * (breath(now) - 0.5)), 1.5 * w * far * (1 - breath(now)), all)
	end)
	k:curve(inside + 0.3, wake, "pitch", function(now: number): number -- бока ходят, зад поднимается и оседает
		return 0.06 * (breath(now) - 0.5) * hill(now, inside + 0.3, inside + 0.7, wake - 0.2, wake)
	end)
	k:curve(inside + 0.3, wake, "tail", function(now: number): number
		return 0.8 * breath(now) * hill(now, inside + 0.3, inside + 0.7, wake - 0.2, wake)
	end)
	for i = 0, 3 do
		local q = inside + 0.55 + 1.15 * i
		if q < wake - 0.2 then
			Touch.sound(k, q, "snore", 1, 0.6)
			Touch.burst(k, q + 0.3, k:at(0, MID, -o.e * (END + 0.4)), "mist", 4, 1)
		end
	end
	k:curve(inside + 0.4, wake, "whip", function(now: number): number -- и во сне метёт хвостом
		return 0.6 * sin(2 * pi * (now - inside) / 1.15) * hill(now, inside + 0.4, inside + 0.7, wake - 0.2, wake)
	end)
	-- Щекотно: хвост дёрнулся, зад дрожит.
	k:curve(wake, hit, "whip", function(now: number): number
		return 1.1 * sin(24 * (now - wake)) * ease((now - wake) / 0.6)
	end)
	k:curve(wake + 0.2, hit, "roll", function(now: number): number
		return 0.05 * sin(38 * now) * ease((now - wake - 0.2) / 0.5)
	end)
	k:cue(hit, "sneeze", 1.4)
	Touch.sound(k, hit, "tunnel", 0.55, 1)
	o.puff(hit, o.e, 1.6)
	o.puff(hit, -o.e, 1.6)
	Touch.burst(k, hit, k:at(0, MID, -o.e * (END + 0.6)), "snow", 14, 1.6)
	o.pull(V3(0, 0, -o.e), hit, function(now: number): number
		return 2.6 * ease((now - hit + 0.08) / 0.08)
	end)
	o.body.hop(hit + 0.1, 0.9)
	-- Вылетел задом, лапы врозь, плюхнулся.
	local clear = near + o.out * Acts.room(k, near.X, near.Z, o.yaw, 1.5)
	local down = k:leap(hit - k.body.sink, clear.X, clear.Z, 0, 1.8, o.yaw)
	k:pose(hit, hit + 0.12, down - 0.1, down + 0.1, { pitch = 0.2, neck = 0.3, ears = 1, flash = 1, jaw = -0.5, tail = 0.8, F = { 0, -0.5, 0 }, B = { 0, 0.4, 0 } })
	k:cue(down, "thud", 1.1)
	k:snow(down, clear + V3(0, 0.1, 0), 2.4, 1)
	-- Сидит, моргает, чулок звенит.
	k:look(down + 0.1, "thing", 0.9)
	k:pose(down, down + 0.12, down + 0.5, down + 0.8, { neck = 0.12, ears = 0.8, flash = 0.6, tilt = 0.2 * d })
	k:finish(down + 0.55)
	_ = s
	return Bow.done(k)
end

return {
	tunnel = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 6.6, 0), "snow", 6, function(s: number, node: string): (CFrame?, Vector3?) -- ком снега на спину трубе
			return nil, if node == "Body" then V3(1 + 0.03 * s, 1 - 0.05 * s, 1) else nil
		end, true)
		local kind = k.kind
		local p = k.thing:Inverse() * Vector3.zero
		local front = abs(p.Z) > abs(p.X) -- пришёл к концу
		local flip = k:dice(5) < 0.5
		if k.fan and not k.big then
			return nap(k) or echo(k) or squash(k)
		elseif FITS[k.s] and not k.big then
			return dash(k) or ride(k)
		end
		local side
		if k.big then
			side = if k.air or kind == "tent" or kind == "bird" then function(q: any): any
				return tug(q, true)
			end else squash
			if front and kind == "tent" then
				return tug(k) or side(k) or echo(k, true)
			end
			if front and not k:has("trunk") and kind ~= "tent" and k.s ~= "prism_mantis" and k.s ~= "yeti_king" then
				return snout(k) or side(k) or echo(k, true)
			end
			return if front then echo(k) or side(k) or echo(k, true) else side(k) or squash(k) or echo(k, true)
		end
		side = if kind == "paw" or kind == "low" then ride elseif kind == "hoof" or kind == "heavy" or kind == "hand" then squash else function(q: any): any
			return tug(q, true)
		end
		if front or abs(p.Z) > 5 then
			if kind == "tent" or (kind == "paw" or kind == "bird" or kind == "low") and flip then
				return tug(k) or echo(k) or side(k)
			end
			return echo(k) or tug(k) or side(k) or echo(k, true)
		end
		return side(k) or echo(k) or echo(k, true)
	end),
}
