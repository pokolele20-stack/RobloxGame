--!nonstrict
-- Горка-язык: забрался, съехал по ледяному языку, каждый на своём. Язык под ним гнётся, а когда съехали, щёлкает кончиком вверх.
-- Кто не помещается, жмёт сверху на макушку: язык выскакивает и кидает снегом.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Ride = require(script.Parent.Ride)
local Acts = require(script.Parent.Acts)
local Tops = require(script.Parent.Parent.Tops)
local V3, A = Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, exp = math.pi, math.min, math.max, math.abs, math.sin, math.exp
local clamp = math.clamp
local ease, hill = Kit.ease, Kit.hill
local TOP, FAR = 5.5, 8.4 -- высота площадки и где язык кончается (оси вещи, вперёд -z)

-- Язык: качается вокруг корня. weight(t): насколько прижат, flips: миги, когда щёлкнул вверх.
local function tongue(k: any, press: (number) -> number, flips: { { number } })
	local function angle(t: number): number
		local a = -press(t)
		for _, q in flips do
			local u = t - q[1]
			if u > 0 then
				a += q[2] * exp(-3.4 * u) * sin(15 * u) * 1.25
			end
		end
		return max(a, -0.07)
	end
	k:toy("Tongue", function(t: number): (CFrame, Vector3?)
		return A(angle(t), 0, 0), nil
	end)
	k.dip = function(x: number, z: number, t: number): number -- опора едет вниз вместе с языком
		local p = k.into * V3(x, 0, z)
		return if p.Z < -0.6 and abs(p.X) < 1.9 then max(0, -angle(t)) * -p.Z else 0
	end
end

-- Чем едет. a, b: поехал и встал, land: съехал на снег.
type Pose = (k: any, a: number, b: number, land: number) -> ()
local RIDE: { [string]: Pose } = {}
-- Сидит с b до c: зад на опоре, задние торчат вперёд. front: что делают передние. Ступни едут по снегу вперёд ровно настолько, насколько опускается таз, и так же возвращаются под него.
local function sit(k: any, a: number, b: number, c: number, d: number, pitch: number, front: { number })
	k:lie(a, b, c, d)
	k:pose(a, b, c, d, k:bed(if k.kind == "heavy" then pitch * 0.68 else pitch, -1))
	k:pose(a, b, c - 0.1, c + 0.2, { F = front })
	k:pose(a, a + 0.25 * (b - a), a + 0.4 * (b - a), b, { B = { 0.2, 0, 0 } })
	k:pose(a, a + 0.6 * (b - a), c, d, { B = { 0.03, -0.92, 0 } }) -- ноги впереди раньше, чем сел: иначе прошли бы под снегом
	k:pose(b - 0.1, b + 0.12, c - 0.2, c, { B = { 0.03, 0, 0.5 } }) -- носки вверх
end
function RIDE.belly(k, a, b, _) -- на пузе: грудь и таз на льду, передние вперёд, задние пятками вверх, хвост флагом
	local down = 0.32
	k:lie(a - down, a + 0.04, b + 0.24, b + 0.56)
	k:pose(a - down, a + 0.04, b + 0.24, b + 0.56, k:bed())
	k:pose(a - 0.6 * down, a + 0.1, b + 0.24, b + 0.56, { F = { 0.06, -0.95, 0.2 }, B = { 0.16, 1.05, -2.7 } })
	k:pose(a - 0.6 * down - 0.03, a - 0.3 * down, a, a + 0.12, { F = { 0.09, 0, 0 } }) -- передние отрываются разом с задними, а не едут по льду под падающей грудью
	k:pose(a - down, a + 0.04, b - 0.1, b + 0.3, { neck = 0.22, ears = -0.9, tail = 0.8 })
	k:move("shake", b + 0.42, 0.8, 0.9) -- встал и стряхнул снег с пуза
	k:curve(a, b, "roll", function(t: number): number
		return 0.07 * sin(11 * (t - a)) * hill(t, a, a + 0.2, b - 0.3, b)
	end)
end
function RIDE.rump(k, a, b, _) -- сел: зад на льду, передние упёрты перед собой, задние торчат вперёд
	sit(k, a - 0.3, a + 0.05, b + 0.45, b + 0.8, 0.68, { 0.03, -0.72, 0.1 })
	k:pose(a - 0.3, a + 0.05, b - 0.1, b + 0.2, { neck = -0.1, ears = -0.8, jaw = -0.5, tail = 0.3 })
	k:pose(b - 0.1, b + 0.08, b + 0.4, b + 0.6, { neck = 0.2, ears = 0.9, jaw = -0.25, tilt = 0.3 * k.dir }) -- приехал: сидит в снегу и не понимает
	k:curve(a, b, "roll", function(t: number): number
		return 0.08 * sin(9 * (t - a)) * hill(t, a, a + 0.2, b - 0.3, b)
	end)
end
function RIDE.surf(k, a, b, _) -- стоя, присел, руки в стороны
	k:pose(a - 0.12, a + 0.15, b - 0.05, b + 0.35, { lift = -0.26 * k.len / k.h, pitch = -0.08, neck = 0.12, arms = 1, spread = 0.9, tail = 0.5, ears = 0.7 })
	k:curve(a, b, "roll", function(t: number): number
		return 0.13 * sin(8 * (t - a) + 0.6 * k.dir) * hill(t, a, a + 0.25, b - 0.25, b)
	end)
	k:curve(a, b, "tilt", function(t: number): number
		return -0.16 * sin(8 * (t - a) - 0.5) * hill(t, a, a + 0.25, b - 0.25, b)
	end)
end
function RIDE.ski(k, a, b, land) -- птица: крылья назад, шея вперёд, на снегу распахнулась и тормозит
	k:pose(a - 0.12, a + 0.15, land - 0.05, land + 0.15, { lift = -0.2 * k.len / k.h, pitch = -0.12, neck = -0.24, head = 0.16, fold = 0.6, tail = 0.3, ears = -0.6 })
	k:pose(land - 0.05, land + 0.14, b - 0.05, b + 0.3, { pitch = 0.16, neck = 0.16, spread = 1, beat = 0.55, tail = 0.8, jaw = -0.3 })
end
local WAY: { [string]: string } = { paw = "belly", hoof = "rump", heavy = "rump", low = "belly", hop = "surf", hand = "surf", bird = "ski" }
local OWN: { [string]: string } = { sun_lion = "rump", celestial_qilin = "surf", inferno_dragon = "surf", grove_tortoise = "belly", frost_mammoth = "belly", walrus_pup = "belly", nebula_quetzal = "ski" }

-- Наверх: спереди бегом по языку, сзади по ступеням, сбоку и мелким прыжком. Возвращает, когда стоит на площадке мордой к языку.
local function up(k: any, t: number, fit: number, yaw: number): number
	local mid = k.foot.mid
	local home = k.thing:Inverse() * V3(0, 0, 0) -- где стоит он в осях вещи
	local goal = k:at(0, 0, k.start)
	local s = k:last()
	local d = goal - V3(0, 0, 0)
	local face = Kit.face(d)
	local turn = (yaw - face + pi) % (2 * pi) - pi
	if abs(turn) > 3 then
		turn = k.dir * pi
	end
	local wait = k:at(0, 0, max(k.start, 2.5)) -- пока не довернулся к языку, стоит посередине: ни одна лапа не за краем
	local function spot(w: number): (number, number)
		local p = goal:Lerp(wait, min(1, abs(face + turn - w) / 0.5)) - A(0, w, 0) * V3(0, 0, mid)
		return p.X, p.Z
	end
	k:tuck(t + 0.1, t + 0.5, 900, 901, fit)
	k.narrow = fit
	local on
	local light = k.kind == "hop" or k.kind == "bird" or k.kind == "hand" or k.two
	if abs(home.X) < 3 and not light then -- лезет: спереди по льду, сзади по ступеням
		local x, z = spot(face)
		on = k:climb(t, x, z, TOP, face, if home.Z < 0 then 2 else 2.2)
		k:pose(t, t + 0.2, on - 0.25, on, { neck = 0.35, head = 0.1, ears = -0.3, tail = 0.4, lift = -0.03 })
	else
		local x, z = spot(face)
		local high = 1.4 + 0.05 * k.h
		while high < 6.5 do -- дуга выше края
			local clear = true
			for u = 0.1, 0.9, 0.05 do
				local p = V3(s[2], 0, s[3]):Lerp(V3(x, 0, z), u) + A(0, face, 0) * V3(0, 0, mid)
				clear = clear and TOP * u + 4 * high * u * (1 - u) > k:top(p.X, p.Z) + 0.35
			end
			if clear then
				break
			end
			high += 0.3
		end
		local w = face + math.clamp(turn, -0.8, 0.8) -- в прыжке доворачивает к языку, остальное уже наверху
		x, z = spot(w)
		on = k:leap(t, x, z, TOP, high, w)
		k:cue(on, "thud", 0.45)
	end
	if abs(turn) > 0.05 then
		local x, z = spot(face + turn)
		on = k:spin(on + (if light then 0.1 else 0), x, z, face + turn)
	end
	return on
end

local function rider(k: any, fit: number): any
	local yaw = Kit.face(k:at(0, 0, -1) - k:at(0, 0, 0))
	local king = k.fan
	local t = if king then 0.2 else k:notice(true) * 0.7
	if king then
		k:look(0, "thing", 0.95)
	end
	local on = up(k, t, fit, yaw)
	yaw = k:last().yaw
	k:look(on - 0.2, "", 0)
	local go
	if king then -- он тут царь: грудь вперёд, топнул дважды
		k:look(on - 0.1, "owner", 0.8)
		k:pose(on - 0.3, on - 0.05, on + 0.6, on + 0.8, { chest = 0.1, neck = 0.3, head = -0.1, tail = 0.5, ears = 0.4 })
		k:rear(on - 0.25, on + 0.05, on + 0.24, 0.42) -- привстал и топнул двумя
		k:cue(on + 0.24, "tok", 1)
		local l = k:front(k.dir)
		local hit = on + 0.58
		k:paw(l, hit - 0.26, hit + 0.02, { { hit - 0.1, function(now: number): Vector3
			return k:home(l, now) + V3(0, TOP + 0.5 * k.len, 0)
		end, -0.6 }, { hit, function(now: number): Vector3
			return k:home(l, now) + V3(0, TOP, 0)
		end, 0, hit = true } })
		k:cue(hit, "tok", 0.7)
		k:look(on + 0.6, "", 0)
		go = on + 0.72
	else -- глянул вниз, поёрзал
		k:pose(on - 0.05, on + 0.14, on + 0.22, on + 0.42, { neck = -0.2, head = 0.1, lift = -0.04, slide = 0.03, ears = 0.4, tail = 0.4 })
		go = on + 0.32 - 0.17 * (k.hurry or 0)
	end
	-- Дорога: по языку прямо, на снегу заносит в сторону своего места.
	local home = k.thing:Inverse() * V3(0, 0, 0)
	local from = k:at(0, 0, k.start)
	local straight = k.start + FAR + 0.4 * k.foot.half
	local side = if abs(home.X) > 3 then math.sign(home.X) elseif home.Z > 0 then k.dir else 0
	local way, long
	local far = min(7, 0.55 * (k.body.nose + k.body.back)) -- по снегу ещё корпус
	if k.hurry and side ~= 0 then -- домой кругом горки: далеко не уезжает
		far = 1.2
	end
	for _, q in { { side * (if k.hurry then 1.5 else 0.9), far }, { 0, far }, { side * 1.5, 3 }, { side * 0.9, 2.6 }, { 0, 3 }, { -side * 1.2, 2.6 }, { 0, 1.5 } } do
		way, long = Ride.arc(from, yaw, straight + (if q[1] == 0 then q[2] else max(0.6, q[2] - 2.6)), 2.2 + 0.12 * k.h, -q[1])
		local x, z, w = way(long)
		local p = V3(x, 0, z) + A(0, w, 0) * V3(0, 0, -k.foot.mid)
		if Kit.free(k.info, p.X, p.Z, w) then
			break
		end
	end
	local pose = OWN[k.s] or WAY[k.kind] or "belly"
	local spin = if k.joke then 2 * pi * k.dir else 0 -- шутка: закрутило
	local r = Ride.run(k, go, { way = function(s: number): (number, number, number)
		local x, z, w = way(s)
		return x, z, w + spin * ease((s - 2) / (long - 3))
	end, long = long, push = 6, hold = straight, most = 13 + 0.15 * k.h, tilt = if spin ~= 0 then 0.6 else 1 })
	local land = r.when(k.start + FAR - k.foot.half)
	if king then -- едет стоя, морда всё ещё гордая, копыта разъезжаются. На снегу встаёт по колено
		k:pose(go - 0.1, go + 0.12, r.t - 0.1, r.t + 0.3, { neck = 0.3, chest = 0.08, head = -0.06, shut = 1, tail = 0.6, F = { 0, -0.28, 0 }, B = { 0, 0.24, 0 }, lift = -0.05 })
		k:pose(r.t - 0.15, r.t + 0.05, r.t + 0.75, r.t + 1.1, { lift = -0.1, neck = 0.2 })
	else
		RIDE[pose](k, go, r.t, land)
	end
	k:pose(go + 0.1, go + 0.3, land, land + 0.3, { jaw = if king then 0 else -0.4 })
	k:cue(go + 0.05, "skid", 0.7)
	k:cue(land, "skid", 0.5)
	-- Вес бежит по языку, кончик под ним ниже. Съехал: язык щёлкнул вверх и стряхнул снег.
	local off = r.when(k.start + FAR + 0.6 * k.foot.half)
	local heavy = 0.012 + 0.0025 * k.h
	tongue(k, function(now: number): number
		return heavy * hill(now, go + 0.1, land, off - 0.02, off + 0.06)
	end, { { off, 0.1 + 0.004 * k.h } })
	for i = 0, 2 do -- снег из-под груди, пока тормозит
		local x, z = way(min(long, straight + 1 + i * 1.3))
		k:snow(r.when(min(long - 0.1, straight + 1 + i * 1.3)), V3(x, 0, z), 0.6 + 0.12 * k.h, 0.9 - 0.2 * i)
	end
	k.closes[1][3], k.closes[1][4] = land, land + 0.3
	local slim = min(fit, 1.1 / k.foot.wide) -- язык уже площадки: на нём ноги ещё ближе
	k:tuck(go - 0.25, go + 0.05, land, land + 0.3, 1 + slim - fit)
	local done = r.t
	if king then
		k:look(done + 0.1, "owner", 0.4)
		k:pose(done, done + 0.2, done + 0.5, done + 0.8, { look = 0.5 * k.dir, neck = 0.1, ears = 0.3 }) -- смотрит в сторону: так и задумано
		done += 0.45
	else
		done += 0.12
	end
	-- Домой обходит горку, если место сбоку или сзади.
	if side ~= 0 then
		local s = k:last()
		local w = max(k.body.w + 0.4, 1.5)
		local list = {}
		if abs(home.X) <= 3 then
			list = { k:at(side * (5.25 + w), 0, -5), k:at(side * (5.25 + w), 0, 8) }
		else -- место сбоку: угол горки не срезает
			local c, g = k.thing:Inverse() * V3(s[2], 0, s[3]), max(w, 0.6 * k.foot.half + 1)
			for u = 0.1, 0.9, 0.1 do
				local p = c:Lerp(home, u)
				if abs(p.X) < 5.05 + g and p.Z > -8 - g then
					list = { k:at(side * (5.05 + g), 0, max(c.Z, -8 - g)) } -- самый угол, не дальше
					break
				end
			end
		end
		local p, at = V3(s[2], 0, s[3]), done
		local bounce = (k.hurry or 0) >= 1 and k.kind ~= "heavy" and k.kind ~= "low"
		local function hop(q: Vector3, w: number)
			local was = k:last().yaw
			at = k:leap(at, q.X, q.Z, 0, 1.2 + 0.05 * k.h, was + (w - was + pi) % (2 * pi) - pi)
		end
		for _, q in list do
			if bounce and (q - p).Magnitude > 3 then -- времени мало: домой вприпрыжку
				hop(q, Kit.face(q - p))
				p = q
				continue
			end
			at = k:go(at, q.X, q.Z, Kit.face(q - p), 1.7 + 0.5 * (k.hurry or 0))
			p = q
		end
		if bounce and p.Magnitude > 4 then
			local n = math.ceil(p.Magnitude / (4 + 1.2 * k.h))
			for i = 1, n - 1 do
				hop(p * (1 - i / n), Kit.face(-p))
			end
			hop(Vector3.zero, ((Kit.face(-p) + pi) % (2 * pi) - pi) * 0.35)
		end
		done = at
	end
	k:finish(done, k.long - 0.8)
	return Bow.done(k)
end

-- Парящий: взлетел над макушкой, лёг брюхом на язык, соскользнул и взмыл.
local function glider(k: any): any
	local yaw = Kit.face(k:at(0, 0, -1) - k:at(0, 0, 0))
	yaw = if abs(yaw) > 3 then pi * k.dir else yaw
	local belly = k:now("belly")
	local wide = min(k.body.w, 3)
	local function over(z: number): number -- на какой высоте лететь над точкой вещи, чтобы брюхо шло по льду, а бока не чертили по краям
		local top = 0
		for x = -wide * 0.6, wide * 0.6, wide * 0.3 do
			for d = -0.18, 0.18, 0.09 do
				local p = k:at(x, 0, z + d * k.h)
				top = max(top, k:top(p.X, p.Z))
			end
		end
		return top
	end
	local t = k:notice(true) * 0.7
	local a = k:at(0, 0, 4)
	local long = if k.s == "crystal_dragon" then 0.27 * k.h else 0 -- тело волной вдвое длиннее горки: круп и голова идут выше, языка касается только грудь
	local top = over(3) - belly.Y + 0.5 + long
	k:wait(t)
	local rise = t + 0.9
	k:glide(t + 0.45, a.X * 0.3, max(0, top) * (if long > 0 then 0.9 else 0.6), a.Z * 0.3, yaw * 0.3)
	k:glide(rise, a.X, max(0, top) + 0.8, a.Z, yaw)
	k:pose(t, t + 0.3, rise - 0.2, rise, { pitch = 0.22, beat = 0.6, spread = 0.7 })
	-- Вниз.
	local last = rise
	local list = { 1.5, -1.2, -3, -5, -7, -9 }
	local step = 0.17
	local low = -99
	for i, z in list do
		local p = k:at(0, 0, z - belly.Z * 0)
		local y = max(-k:room() * 0.7, over(z) - belly.Y + 0.12 + long, low - (if long > 0 then 0.3 else 0.9)) -- с кончика языка сходит плавно, а не падает на снег
		low = y
		last = rise + 0.1 + i * step
		k:glide(last, p.X, y, p.Z, yaw)
	end
	local go, land = rise, last
	k:pose(go - 0.1, go + 0.25, go + 0.1 + 3.2 * step, land - 0.12, { pitch = if long > 0 then -0.15 else -0.42 }) -- к низу выравнивается, челюсть не пашет снег
	k:pose(go - 0.1, go + 0.25, land - 0.2, land + 0.05, { fold = 0.5, tail = 0.4, ears = -0.6, jaw = -0.3 })
	-- Взмыл, на верхушке довернул и домой.
	local side = if (k.thing:Inverse() * V3()).X < 0 then -1 else 1
	local p = k:at(side * 1.5, 0, -11.5)
	local w = yaw - side * 0.7
	if not Kit.free(k.info, p.X, p.Z, w) then
		p, w = k:at(0, 0, -9.6), yaw
	end
	local peak = land + 0.5
	k:glide(peak, p.X, max(low, 0) + 2.2 + 0.1 * k.h, p.Z, w)
	k:pose(land - 0.05, land + 0.2, peak - 0.1, peak + 0.3, { pitch = 0.42 * min(1, 5 / k.body.back), beat = 0.8, spread = 1, tail = -0.3 })
	k:pose(land + 0.1, peak - 0.1, peak + 0.1, peak + 0.5, { roll = 0.35 * side })
	tongue(k, function(now: number): number
		return 0.03 * hill(now, go + 0.2, land - 0.2, land - 0.02, land + 0.06)
	end, { { land, 0.13 } })
	k:cue(go + 0.15, "skid", 0.5)
	k:cue(land, "gust", 0.6)
	k:snow(land, k:at(0, 0, -8.6), 1.4, 0.9)
	local back = peak + max(0.8, p.Magnitude / (k.body.speed * 0.8))
	local half = p * 0.45 + k:at(side * (7 + k.body.w), 0, -3) * 0.35 * (if abs(k:at(0, 0, 0).X) > 0.1 or true then 0 else 1)
	local high = 1.2
	for u = 0.1, 0.9, 0.1 do -- дорога домой над горкой: выше макушки
		local q = if u < 0.5 then p:Lerp(half, u * 2) else half:Lerp(V3(), u * 2 - 1)
		local look = A(0, w * (if u < 0.5 then 1 - 1.2 * u else 0.8 - 0.8 * u), 0)
		for _, d in { k.body.back * 0.85, k.body.back * 0.5, 0, -k.body.nose * 0.6 } do -- и круп, и задние лапы, и морда
			local s = q + look * V3(0, 0, d)
			high = max(high, k:top(s.X, s.Z) + 1.2)
		end
	end
	k:glide((peak + back) / 2, half.X, high, half.Z, w * 0.4)
	k:glide(back, 0, 0, 0, 0)
	k:pose(rise - 0.1, rise + 0.2, back - 0.5, back, { B = { 0.9, 0.3, 0 } }) -- задние лапы поджаты: свисая, они проходили сквозь горку
	k:finish(back - 0.35)
	return Bow.done(k)
end

-- Не влез. Нажал на макушку: горка просела, язык выскочил. Удивился. Нажал всем весом: язык хлестнул и кинул снег.
local function giant(k: any): any
	local t = k:notice(true) * 0.8
	local how = if k.s == "phoenix" then "dash" else Acts.way(k) -- феникс с размаху: клюя сверху, протыкал горку хохлом
	local c = k:at(0, 0, 0)
	local edge = Acts.edge(k, 3)
	local spot = V3(0, 0, edge - 0.6)
	spot = V3(0, k:top(spot.X, spot.Z), spot.Z)
	local hits: { { number } } = {}
	local function sag(now: number): number
		local s = 0
		for _, q in hits do
			local u = now - q[1]
			if u > 0 then
				s += q[2] * hill(u, 0, 0.08, 0.12, 0.3) - q[2] * 0.4 * exp(-6 * max(0, u - 0.2)) * sin(24 * max(0, u - 0.2))
			end
		end
		return s
	end
	local sits = #k.legs >= 4 and k.s ~= "celestial_qilin" -- цилинь на облачках не садится. четвероногий садится на зад, остальные отскакивают
	local hit = t
	local probe = not sits and (k.hurry or 0) < 1 -- времени в обрез: бьёт сразу, иначе домой не успеть
	if probe then -- потрогал
		hit = Acts.strike(k, t, spot, 0, 5.5, 0.5, how)
		table.insert(hits, { hit, 0.05 })
		k:cue(hit, "thud", 0.6)
		k:pose(hit + 0.15, hit + 0.32, hit + 0.6, hit + 0.9, { neck = 0.24, ears = 0.9, jaw = -0.35, tilt = 0.3 * k.dir, pitch = 0.04, tail = 0.4 })
		hit += 0.62
	end
	local two = Acts.strike(k, hit, spot, 0, 5.5, 1.1, how)
	sits = sits and ((k.hurry or 0) < 1 or two < k.full - 3.4) -- шёл через весь двор: отпрянул и домой, рассиживаться некогда
	table.insert(hits, { two, 0.11 })
	k:cue(two, "thud", 1)
	k:snow(two + 0.1, k:at(0, 1, -8), 1.6, 1.5)
	local free
	if sits then -- язык выстрелил, он отпрянул и плюхнулся задом в снег: сидит, передние в воздухе, смотрит на горку
		local wait = if how == "paw" then 0.3 else 0
		local a, b = two + 0.08 + wait, two + 0.5 + wait
		local horn = k:has("trunk")
		local up = b + (if horn then 1.25 else 0.95)
		up += clamp(k.long - 0.95 - (up + 0.45), 0, 1.3) -- лишнее время досиживает: стоять ему нечего
		local s = k:last()
		local paws = max(1.5, edge + 0.4 + 0.5 * k.len - min(k.foot.front, k.foot.toe) - s[3]) -- вытянутые передние не должны лечь в горку
		local back = Acts.room(k, s[2], s[3], s.yaw, paws)
		k:skid(a, b - a, s[2], s[3] + back, s.yaw)
		sit(k, a, b, up + 0.05, up + 0.45, if horn then 0.85 else 0.62, { if horn then 0.3 else 0.46, -0.45, -0.5 })
		k:pose(a, a + 0.2, b - 0.1, b + 0.05, { neck = 0.2, head = -0.1 })
		k:pose(a - 0.05, a + 0.12, a + 0.2, b + 0.1, { F = { 0.4, 0.2, 0 } }) -- лапу сперва вверх и к себе: горка ещё перед ней
		k:pose(b - 0.02, b + 0.08, b + 0.12, b + 0.35, { neck = -0.22, chest = -0.08, lift = -0.012, ears = -0.6, tail = 0.4 }) -- клюнул носом от удара
		if horn then
			Acts.trumpet(k, b + 0.42, b) -- сел и затрубил от обиды
		else
			k:pose(b + 0.2, b + 0.4, b + 0.9, b + 1.15, { tilt = 0.35 * k.dir, ears = 0.8, jaw = -0.35 })
		end
		if up - b > 1.45 then -- посидел, тряхнул головой, глянул на горку ещё раз
			k:look(b + 1.05, "thing", 0.9)
			local from, till = b + 0.95, up - 0.05
			local beats = max(2, math.round((till - from) / 0.32))
			local step = (till - from) / beats
			for i = 0, beats - 1 do -- перебирает лапами в воздухе: вставать или нет
				local one = from + i * step
				local paw = if (i % 2 == 0) == (k.dir > 0) then "FL" else "FR"
				k:pose(one, one + 0.4 * step, one + 0.6 * step, one + 1.2 * step, { [paw] = { 0.17, 0.12, -0.3 }, roll = (if paw == "FL" then -0.05 else 0.05), tilt = (if paw == "FL" then 0.12 else -0.12), tail = 0.25 })
			end
			k:pose(from, from + 0.2, from + 0.35, from + 0.7, { neck = -0.22, head = 0.1, ears = 0.5 }) -- вытянул шею к горке
			k:look(up - 0.1, "owner", 0.8)
			k:curve(from, till, "pitch", function(now: number): number -- раскачивается на заду
				return 0.075 * sin(2 * pi * (now - from) / 0.64) * min(1, (now - from) * 5, (till - now) * 5)
			end)
		end
		k:curve(b, up, "roll", function(now: number): number
			return 0.09 * exp(-3 * (now - b)) * sin(11 * (now - b)) * k.dir
		end)
		k:cue(b, "thud", 1.8)
		k:snow(b, V3(s[2], 0, s[3] + back) + V3(0, 0, k:tip("rump").Z * 0.6), 0.32 * k.h, 1.6)
		k:look(b + 0.45, "owner", 0.8)
		free = up + 0.45
		k:wait(free)
	else
		k:snow(two, V3(c.X, 0, c.Z), 6, 1.4)
		free = Acts.startle(k, two + 0.1, 0.8) + 0.35
	end
	if k.s == "phoenix" then -- шлейф длиннее его самого: на отскоке держит его над снегом
		k:pose(two - 0.1, two + 0.25, free + 2, free + 2.4, { tail = -0.6 })
	end
	tongue(k, function(): number
		return 0
	end, if not probe then { { two, 0.3 } } else { { hit - 0.62, 0.09 }, { two, 0.3 } })
	k:toy("Body", function(now: number): (CFrame, Vector3?)
		local s = sag(now)
		return CFrame.identity, V3(1 + 0.6 * s, 1 - s, 1 + 0.6 * s)
	end)
	k:finish(free)
	return Bow.done(k)
end

return {
	slide = Bow.hurry(function(k: any): any
		k.hint = { cue = "voice", power = 0.35, at = k:at(0, 1.9, -5.4), kind = "snow", count = 6, clump = true, move = function(u: number): (CFrame, Vector3?) -- ком снега на язык: язык дрогнул
			return A(0.03 * sin(17 * u) * (1 - u) ^ 2, 0, 0), nil
		end }
		k.more = function(a: number, z: number) -- снег набился в шерсть
			Acts.shed(k, a, z, "crumb", 7)
		end
		k:early(0.25) -- долго не присматривается: лишнее время уходит в дело и на дорогу домой
		if k.air then
			return glider(k)
		end
		k.slope = function(x: number, z: number): number -- тело держит ровно, пока ноги на площадке
			local p = k.into * V3(x, 0, z)
			if abs(p.X) < 3.4 and p.Z > -0.6 and p.Z < 6.4 then
				return TOP
			end
			local y = Tops.at(k.info.thing.id, if abs(p.X) < 3 then 0 else p.X, p.Z)
			if abs(p.X) < 3 and p.Z < -7.2 and p.Z > -11 then -- с кончика языка слетает плавно, а не проваливается ступенькой
				y = max(min(y, 0.75), 0.75 * (1 - ease((-7.2 - p.Z) / 3.8)))
			end
			return y
		end
		local fit = min(1, 1.45 / k.foot.wide, min(2.6, (5.7 - max(0, k.foot.front - k.foot.toe)) / 2) / k.foot.half) -- длинные пальцы тоже на площадке
		k.start = math.clamp(k.foot.half * fit + max(0.5, k.foot.front - k.foot.toe - 0.2), 0.9, max(2.6, 5.7 - k.foot.half * fit)) -- где стоит на площадке перед языком: пальцы не свисают
		if #k.legs > 0 and fit >= 0.54 and k.h < 15 and k.body.w < 4.2 then
			return rider(k, fit)
		end
		return giant(k)
	end),
}
