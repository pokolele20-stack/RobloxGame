--!nonstrict
-- Плитка со следом, играет свет: на каждое нажатие по снегу расходится кольцо, а к морде выскакивает светящийся след, цвет каждый раз другой.
-- Нажал, испугался, отдёрнул лапу, понюхал, нажал ещё, разошёлся и пляшет. Последний след не выскочил: наклонился посмотреть, и след щёлкнул его по носу.
-- Каждый пляшет по-своему: кошка скачет, копытный бьёт дробь, тяжёлый переминается, богомол боксирует, низкий кладёт подбородок. Выросший тычет одним пальцем издалека, парящий ловит следы пастью. Китоглав сверяет ступню со следом, как проверяющий, и кланяется.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Lanes = require(script.Parent.Lanes)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, exp, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.exp, math.clamp
local ease, hill = Kit.ease, Kit.hill
local HIGH = 0.2 -- верх плитки
local GLOW = { "84F6F6", "FFC53A", "FF7DB8", "86CF55", "8E5CF6", "FF8F30" } -- краски набора двора
local BARS = 14 -- из скольких чёрточек кольцо

-- Свет плитки: кольца и следы. Детали заводятся на нажатие и убираются, как погасли; ушёл раньше времени: убираются все.
local function lamp(k: any): any
	local o: any = { list = {}, n = 0 }
	local wave = clamp(0.8 + 0.05 * k.h, 1.1, 2.6) -- кольцо по снегу
	-- След высотой 1.7 s: ростом в половину головы зверя, не больше. Голова: сторона куба того же объёма.
	local skull = Touch.home(k, { "^[^H]", "^H[^e]" })
	local low, high = Vector3.one * 1e9, Vector3.one * -1e9
	for _, p in skull do
		low, high = V3(min(low.X, p.X), min(low.Y, p.Y), min(low.Z, p.Z)), V3(max(high.X, p.X), max(high.Y, p.Y), max(high.Z, p.Z))
	end
	local size = high - low
	local head = if #skull > 0 then (size.X * size.Y * size.Z) ^ (1 / 3) / (if k.kind == "hydra" then 1.5 else 1) else 0.2 * k.h
	local s = clamp(0.5 * head / 1.7, 0.45, 2)
	local tile = k:at(0, 0, 0)
	local function off(q: any)
		for _, p in q.parts or {} do
			p:Destroy()
		end
		q.parts = nil
	end
	local function blob(color: Color3): any
		local p = Make.part(Vector3.one, CFrame.identity, color, Rig.root, Enum.Material.Neon)
		p.CastShadow = false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	local function world(): CFrame
		return k.info.pet.act.base * k.info.spot
	end
	local function muzzle(): Vector3 -- нос сейчас, в мире
		local bone = k.rig.index.Head or k.rig.index.HeadA or k.rig.index.Body
		return k.rig.nodes[bone].world * (k:tip("nose") - k.rig.nodes[bone].home)
	end
	local function draw(q: any, p: Vector3, size: number, turn: number) -- след лицом к камере: подушечка и три пальца
		if not q.parts then
			q.parts = { blob(q.color), blob(q.color), blob(q.color), blob(q.color) }
		end
		local eye = (workspace.CurrentCamera :: Camera).CFrame.Position - p
		local cf = (if eye.Magnitude > 0.1 then CFrame.lookAt(p, p + eye) else CF(p)) * A(0, 0, turn)
		local w = max(0.01, size)
		q.parts[1].CFrame, q.parts[1].Size = cf * CF(0, -0.28 * w, 0), V3(1.3, 1, 0.45) * w
		for i = 1, 3 do
			local x = i - 2
			q.parts[i + 1].CFrame, q.parts[i + 1].Size = cf * CF(0.58 * x * w, (0.62 - 0.2 * abs(x)) * w, 0), V3(0.46, 0.62, 0.4) * w
		end
	end
	local each, leave = k.each, k.leave
	k.each = function(t: number)
		if each then
			each(t)
		end
		for _, q in o.list do
			local u = t - q.at
			if u < 0 or u > q.life then
				off(q)
				continue
			end
			local base = world()
			if q.ring then
				if not q.parts then
					q.parts = {}
					for i = 1, BARS do
						local p = Make.part(Vector3.one * 0.05, CFrame.identity, q.color, Rig.root, Enum.Material.Neon)
						p.CastShadow = false
						q.parts[i] = p
					end
				end
				local v = u / q.life
				local far = (1.2 + 2.5 * (1 - (1 - v) ^ 2.2)) * q.ring
				local wide = 0.55 * q.ring * (1 - v) + 0.05
				for i, p in q.parts do
					p.Size = V3(2 * pi * far / BARS * (1 - 0.35 * v), 0.1, wide)
					p.CFrame = base * CF(tile.X, 0.12, tile.Z) * A(0, 2 * pi * i / BARS, 0) * CF(0, 0, far)
				end
				continue
			end
			local from = base * V3(tile.X, HIGH + 0.4, tile.Z)
			local p, size, turn
			if q.nose then -- прямо в нос, отскочил и кувыркается
				local hit = q.nose
				if u < hit then
					local v = u / hit
					p, size, turn = from:Lerp(muzzle(), v * v), 0.35 + 0.65 * v, 0
				else
					q.stuck = q.stuck or muzzle()
					local v = u - hit
					p = q.stuck + base:VectorToWorldSpace(V3(1.6 * k.dir * v, 5 * v - 4 * v * v, -3.4 * v)) * s
					size, turn = (1 + 0.5 * exp(-12 * v)) * (1 - ease((u - q.life + 0.25) / 0.25)), 7 * v
				end
			else
				q.top = q.top or o.front(q.at)
				local top = base * q.top
				local v = ease(u / q.rise)
				p = from:Lerp(top, v) + V3(0, 0.12 * s * sin(6 * u), 0)
				size = ease(u / 0.14) * (1 + 0.15 * exp(-5 * u) * math.cos(16 * u)) * (0.55 + 0.45 * v)
				turn = 0.25 * sin(7 * u) * exp(-1.5 * u)
				if q.eat then -- пасть захлопнулась: след втянуло
					local e = ease((u - q.eat + 0.1) / 0.14)
					p, size = p:Lerp(muzzle(), e), size * (1 - e)
				else
					size *= 1 - ease((u - q.life + 0.25) / 0.25)
				end
			end
			draw(q, p, size * s, turn)
		end
	end
	k.leave = function()
		if leave then
			leave()
		end
		for _, q in o.list do
			off(q)
		end
	end
	local function color(): Color3
		o.n += 1
		return Color3.fromHex(GLOW[(o.n - 1) % #GLOW + 1])
	end
	function o.ring(at: number, power: number)
		table.insert(o.list, { at = at, life = 0.6, ring = wave * (0.75 + 0.35 * power), color = Color3.fromHex(GLOW[o.n % #GLOW + 1]) })
	end
	-- Где след повиснет: перед мордой стоящего зверя, на её высоте.
	function o.front(at: number): Vector3
		local place = k.path(at).at
		local nose = k:tip("nose")
		local ahead = place:Inverse() * V3(tile.X, 0, tile.Z)
		return place * V3(0.35 * k.dir * s, max(1.9 * s, nose.Y + 0.08 * k.h), min(nose.Z - 1.1 * s - 0.07 * k.h, ahead.Z))
	end
	-- Выскочил и повис. eat: через сколько его проглотят, top: где повиснет.
	function o.pop(at: number, life: number?, eat: number?, top: Vector3?)
		table.insert(o.list, { at = at, life = life or (if eat then eat + 0.1 else 0.95), rise = if eat then 0.6 * eat else 0.32, eat = eat, top = top, color = color() })
	end
	function o.nose(at: number, hit: number) -- вылетел в at, щёлкнул по носу в hit
		table.insert(o.list, { at = at, life = hit - at + 0.75, nose = hit - at, color = color() })
	end
	return o
end

local function plate(k: any): any
	local o: any = { hits = {}, lamp = lamp(k), last = -9 }
	local function sunk(t: number): number -- 0..1: на сколько вдавлена
		local s = 0
		for _, q in o.hits do
			s = max(s, if t < q.at then 0 elseif t < q.to then q.power * ease((t - q.at) / 0.05) else 0)
			if t > q.to then -- отпустили: выскочила с дрожью
				local u = t - q.to
				s += q.power * exp(-7 * u) * math.cos(24 * u)
			end
		end
		return s
	end
	local function shine(t: number): number
		local s = 0
		for _, q in o.hits do
			if not q.dull and t > q.at then
				s = max(s, ease((t - q.at) / 0.07) * (1 - ease((t - q.to - 0.25) / 0.7)) + 0.35 * exp(-6 * (t - q.at)))
			end
		end
		return s
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local s = sunk(t)
		return CFrame.identity, V3(1 + 0.05 * s, max(0.3, 1 - 0.55 * s), 1 + 0.05 * s)
	end)
	k:toy("Print", function(t: number): (CFrame, Vector3?)
		local s, g = sunk(t), shine(t)
		return CF(0, -0.09 * s + 0.05 * g, 0) * A(0, 0.1 * g * sin(9 * t), 0), Vector3.one * (1 + 0.3 * g)
	end)
	-- Нажали в at, отпустили в to. Искры сразу, ноты со следа чуть позже. dull: нажалась и не загорелась.
	-- still: светится, но след не выскочил.
	function o.hit(at: number, to: number, power: number, dull: boolean?, still: boolean?)
		table.insert(o.hits, { at = at, to = max(to, at + 0.06), power = min(1, power), dull = dull })
		k:cue(at, "peck", 0.4 + 0.4 * power)
		if dull then
			return
		end
		local p = k:at(0, HIGH + 0.2, 0)
		Touch.burst(k, at, p, "spark", math.floor(3 + 4 * power), if k.big then 1.6 else 1)
		if at - o.last > 0.3 then -- в частой дроби кольцо и след через раз
			o.last = at
			o.lamp.ring(at, power)
			if not still then
				o.lamp.pop(at + 0.02, nil, o.eat)
			end
		end
		k:cue(at + 0.03, "toss", 0.3 + 0.4 * power)
	end
	return o
end
-- Клюв у всех разный: пока голова уходит под снег, цель поднимается ровно на столько.
local function raised(k: any): { number }
	local up, seen = { k.h * (if k.s == "phoenix" then 0.16 else 0) }, nil :: number?
	local head, jaw = Touch.skin(k, nil, "^Head"), Touch.skin(k, nil, "^Jaw")
	local each = k.each
	k.each = function(t: number)
		if each then
			each(t)
		end
		if seen and t > seen then
			local y = 1e9
			for _, s in { head, jaw } do
				s.fresh()
				for _, p in s.list do
					y = min(y, p.Y)
				end
			end
			if y < 0.05 then
				up[1] = min(0.4 * k.h, up[1] + min(25 * (t - seen), 0.7) * (0.05 - y))
			end
		end
		seen = t
	end
	return up
end
local function spot(k: any, l: any?): (number) -> Vector3 -- куда ставить лапу: на свою половину плитки
	local c = k:at(0, 0, 0)
	return function(): Vector3
		return V3(c.X + (if l then 0.25 * l.side else 0), HIGH, c.Z)
	end
end
-- Отошёл назад, чтобы передние лапы были у плитки. Возвращает, когда готов.
local function back(k: any, t: number, more: number?): number
	local far = -99
	for _, l in k.legs do
		if l.front or #k.legs == 2 then
			far = max(far, -l.a.Z)
		end
	end
	local z = max(0, k:at(0, 0, 0).Z + far + (more or 0.25 * k.len))
	if k.big then -- дольше секунды не идёт
		z = min(z, 0.55 * k.body.speed)
	end
	while z > 0.3 and not Kit.free(k.info, 0, z, 0) do
		z -= 0.4
	end
	k:wait(t)
	if z < 0.35 then
		return t
	end
	if k.kind == "heavy" or k.kind == "hand" or k.big then
		return k:go(t, 0, z, 0, if k.big then 1.1 else 0.8)
	end
	return k:leap(t + 0.12, 0, z, 0, 0.7 + 0.05 * k.h, 0) + 0.08
end
local function home(k: any, t: number, up: number?): number
	local s = k:last()
	if V3(s[2], 0, s[3]).Magnitude < 0.05 and abs(s.yaw % (2 * pi)) < 0.02 then
		return t
	end
	if k.kind == "heavy" or k.kind == "hand" or k.big then
		return k:go(t, 0, 0, s.yaw - (s.yaw + pi) % (2 * pi) + pi, if k.big then 1.1 else 0.8)
	end
	return k:leap(t, 0, 0, 0, up or 0.8 + 0.05 * k.h, 0)
end
-- Одна лапа нажала: поднял, занёс, топ. held: сколько держит.
local function stomp(k: any, o: any, at: number, side: number, held: number, power: number, high: number?, dull: boolean?): any
	local l = k:front(side)
	k:press(side, at, at + held, spot(k, l), high, 0.26)
	o.hit(at, at + held, power, dull)
	return l
end

-- Сколько плясок влезет: одна длится beat. Дело короткое: пляшет меньше.
local function many(k: any, least: number, beat: number): number
	return max(1, least - math.round(2 * (k.hurry or 0)) + math.floor(k.extra / beat))
end

-- Рога, бивни и ветки торчат вперёд и вниз: нюхая, наклоняются меньше, иначе уходят в снег.
local BOWS = { grove_tortoise = 0.5, lava_babirusa = 0.4, crystal_dimetrodon = 0.6, frost_mammoth = 0.6, shroom_armadillo = 0.4 }
-- Первое нажатие: тянется, коснулся, свет! Отдёрнул лапу, держит у груди, косится; потом тянется носом и нюхает. Возвращает, когда осмелел.
local function shy(k: any, o: any, at: number, side: number): number
	local l = k:front(side)
	local where = spot(k, l)
	local calm = (if k.big then 1.08 else 1) * (1 - 0.2 * (k.hurry or 0))
	local low = if k.big and k.kind == "hand" then 0.35 else BOWS[k.s] or 1 -- рукастый голову почти не опускает: закрыл бы её собой
	local function near(now: number): Vector3
		return where(now) + V3(0, 0.3 * k.len + 0.05 * k.len * sin(14 * now), 0.05 * k.len)
	end
	local function tucked(now: number): Vector3
		return k:home(l, now) + V3(-0.1 * l.side * k.len, 0.6 * k.len + 0.03 * k.len * sin(30 * now), 0)
	end
	local toes = if k.big and (k.s == "inferno_dragon" or k.s == "crystal_dragon") then 0 else 1 -- у дракона ступня длинная: носком вниз достала бы до снега
	k:paw(l, at - 0.48, at + 0.9 * calm, { { at - 0.26, near, -0.3 }, { at - 0.1, near, -0.2 }, { at, where, 0, hit = true }, { at + 0.05, where, 0 }, { at + 0.18, tucked, -toes }, { at + 0.62 * calm, tucked, -0.9 * toes } })
	o.hit(at, at + 0.07, 0.6)
	k:pose(at - 0.5, at - 0.25, at - 0.05, at + 0.06, { neck = -0.2, slide = 0.03, ears = 0.6, tilt = 0.15 * side })
	k:pose(at + 0.04, at + 0.16, at + 0.4 * calm, at + 0.62 * calm, { slide = -0.08, neck = 0.34, chest = 0.08, ears = -1, jaw = -0.5, tail = 1, spread = 0.8, lift = -0.05, look = -0.35 * side })
	k:cue(at + 0.12, "yip", 0.5)
	local a, e = at + 0.6 * calm, at + 1.15 * calm
	k:pose(a, a + 0.2 * calm, e - 0.1, e + 0.12, { neck = -0.32 * low, pitch = -0.08 * low, slide = 0.04, tilt = 0.3 * side, ears = 0.8, tail = 0.4 })
	k:curve(a + 0.15, e, "neck", function(now: number): number -- нюхает
		return 0.05 * sin(34 * (now - a)) * hill(now, a + 0.15, a + 0.25, e - 0.08, e)
	end)
	return e
end
-- Разошёлся: n прыжков козликом, передние лапы каждый раз бьют в плитку, корпус вертится то туда, то сюда.
local function caper(k: any, o: any, t: number, n: number): number
	local d = k.dir
	local s = k:last()
	local x, z = s[2], s[3]
	local keep = k.body.sink
	local at = t
	for i = 1, n do
		k.body.sink = if i == 1 then keep else 0.12
		local side = if i % 2 == 0 then -d else d
		local yaw = if i == n then 0 else 0.42 * side
		local hit = k:leap(at, x, z, 0, 0.55 + 0.15 * (i % 3) + 0.045 * k.h, yaw)
		for _, l in k.legs do
			if l.front and (l.side == side or i == n) then
				k:paw(l, hit - 0.03, hit + 0.13, { { hit, spot(k, l), 0 }, { hit + 0.06, spot(k, l), 0 } })
			end
		end
		o.hit(hit, hit + 0.1, min(1, 0.6 + 0.1 * i))
		k:cue(hit, "thud", 0.3)
		k:pose(hit - 0.3, hit - 0.16, hit, hit + 0.16, { roll = 0.16 * side, tilt = -0.4 * side, neck = 0.16, ears = 0.9, tail = 1, jaw = -0.4 })
		at = hit + 0.02
	end
	k.body.sink = keep
	k:curve(t, at, "whip", function(now: number): number
		return sin(13 * (now - t)) * hill(now, t, t + 0.2, at - 0.1, at + 0.1)
	end)
	return at + 0.08
end
-- Тяжёлым: пляшет вперевалку, лапа за лапой, всем корпусом. high: доля ноги, на сколько поднимает.
local function sway(k: any, o: any, t: number, n: number, beat: number, high: number): number
	local d = k.dir
	for i = 1, n do
		local side = if i % 2 == 0 then d else -d
		local hit = t + beat * i
		local l = k:front(side)
		local where = spot(k, l)
		k:paw(l, hit - 0.95 * beat, hit + 0.85 * beat, { { hit - 0.35 * beat, function(now: number): Vector3
			return where(now) + V3(0, high * k.len, 0.05 * k.len)
		end, -0.5 }, { hit, where, 0, hit = true }, { hit + 0.3 * beat, where, 0 } })
		o.hit(hit, hit + 0.12, min(1, 0.6 + 0.1 * i))
		k:cue(hit, "thud", if k.big then 0.8 else 0.4)
		k:pose(hit - 0.7 * beat, hit - 0.25 * beat, hit + 0.1, hit + 0.55 * beat, { roll = (if k.kind == "hand" then 0.12 else 0.09) * -side, tilt = 0.4 * side, look = 0.2 * side, neck = 0.14, ears = 0.8, tail = 0.9, jaw = -0.4, chestY = 0.12 * side })
	end
	return t + beat * n + 0.45 * beat
end
-- Последний след: светится, а не выскакивает. Замер, наклонился посмотреть, и он щёлкнул его по носу. Отпрянул, мотает головой.
local function gotcha(k: any, o: any, t: number, side: number, press: boolean?): number
	local calm = (if k.big then 1.05 else 1) * (1 - 0.15 * (k.hurry or 0))
	local low = if k.big and k.kind == "hand" then 0.5 else BOWS[k.s] or 1
	local hit = t + 0.3 * calm
	local out = hit + 0.95 * calm
	if press ~= false then
		local l = k:front(side)
		local where = spot(k, l)
		k:paw(l, t, hit + 0.62 * calm, { { hit - 0.12, function(now: number): Vector3
			return where(now) + V3(0, 0.35 * k.len, 0)
		end, -0.4 }, { hit, where, 0, hit = true }, { hit + 0.3 * calm, where, 0 } })
	end
	if press == false and k.air then
		k:cue(hit - 0.04, "gust", 0.7)
		Touch.burst(k, hit, k:at(0, HIGH + 0.3, 0), "snow", 6, 1.5)
	end
	o.hit(hit, out, 0.8, false, true)
	k:pose(hit, hit + 0.12, hit + 0.26 * calm, hit + 0.42 * calm, { neck = 0.16, tilt = 0.45 * side, ears = 0.8 }) -- а где?
	k:pose(hit + 0.3 * calm, hit + 0.58 * calm, out + 0.06, out + 0.14, { neck = -0.34 * low, pitch = -0.12 * low, slide = 0.03, tilt = -0.25 * side, ears = 0.9, lift = -0.03, tail = 0.3 })
	if k.air then -- высматривает след под плиткой: водит головой и перебирает щупальцами
		Lanes.live(k, hit + 0.2, out + 0.1, 9, { look = 0.22, roll = 0.09, pitch = 0.05, arms = 0.5, chest = 0.05 })
	end
	o.lamp.nose(out, out + 0.1)
	k:cue(out, "toss", 0.6)
	k:cue(out + 0.1, "peck", 0.9)
	k:cue(out + 0.16, "yip", 0.8)
	local a = out + 0.1
	k:pose(a, a + 0.09, a + 0.2, a + 0.42, { neck = 0.42, chest = 0.12, slide = -0.09, shut = 1, ears = -1, jaw = -0.7, tail = 1, spread = 1.1, arms = 1 })
	k:curve(a + 0.2, a + 0.75, "look", function(now: number): number -- трясёт головой
		return 0.45 * sin(24 * (now - a)) * hill(now, a + 0.2, a + 0.3, a + 0.55, a + 0.75)
	end)
	return a + 0.5 * calm
end
-- Клюёт след n раз, начиная с at. Возвращает последний удар.
local function peck(k: any, o: any, at: number, n: number): number
	local where, up = spot(k), raised(k)
	local function goal(now: number): Vector3
		return where(now) + V3(0, up[1], 0)
	end
	for i = 0, n - 1 do
		local hit = at + 0.38 * i
		k:touch("nose", hit - 0.26, hit, hit + 0.03, hit + 0.2, goal, 1)
		k:pose(hit - 0.24, hit - 0.03, hit + 0.02, hit + 0.18, { pitch = -0.12, tail = 0.5, lift = -0.05, arms = 0.5 })
		o.hit(hit, hit + 0.05, min(1, 0.4 + 0.2 * i))
		k:cue(hit, "peck", 0.7)
		if i % 2 == 1 then -- между ударами косит глазом
			k:pose(hit + 0.05, hit + 0.12, hit + 0.16, hit + 0.28, { tilt = 0.4 * k.dir, neck = 0.1 })
		end
	end
	return at + 0.38 * (n - 1)
end
-- Богомол: отошёл на длину клешни, примерился и бьёт: левой, правой, серия всё чаще. Дунул на клешню.
local function box(k: any, o: any, t: number): number
	local d = k.dir
	local _, z = Bow.stand(k, "armR", k:at(0, HIGH, 0), 0, 0.85, 1)
	z = clamp(z, 0, 1.2 * k.h)
	while z > 0.3 and not Kit.free(k.info, 0, z, 0) do
		z -= 0.4
	end
	k:wait(t)
	local a = if z < 0.35 then t else k:go(t, 0, z, 0, 0.9)
	local n = many(k, 6, 0.4)
	local at = a + 0.5
	k:pose(a, a + 0.25, at - 0.2, at, { arms = 0.6, neck = 0.1, ears = 0.8, tail = 0.7, spread = 0.5 })
	local function jab(hit: number, side: number)
		k:touch(if side < 0 then "armL" else "armR", hit - 0.2, hit, hit + 0.04, hit + 0.2, function(): Vector3
			return k:at(0, HIGH + 0.02 * k.h, 0) + V3(0.03 * k.h * side, 0, 0)
		end, 1)
		k:pose(hit - 0.2, hit - 0.02, hit + 0.04, hit + 0.2, { chestY = 0.16 * side, roll = 0.05 * side, look = 0.12 * side, tail = 0.6, spread = 0.7 })
		k:cue(hit, "peck", 0.9)
	end
	for i = 0, n - 1 do
		local side = if i % 2 == 0 then d else -d
		jab(at, side)
		o.hit(at, at + 0.06, min(1, 0.5 + 0.12 * i))
		if i == 0 then -- вспыхнуло: отпрянул, усы врозь, пригляделся
			k:pose(at + 0.08, at + 0.22, at + 0.5, at + 0.75, { slide = -0.08, neck = 0.2, chest = 0.1, arms = 1.3, spread = 1.4, ears = -1, tail = 1 })
			k:pose(at + 0.6, at + 0.8, at + 0.95, at + 1.1, { slide = 0.02, neck = -0.1, tilt = 0.3 * d, arms = 0.4 })
			k:cue(at + 0.15, "yip", 0.5)
			at += 1.15
		else
			at += if i % 4 == 0 then 0.5 else 0.32
		end
	end
	jab(at + 0.3, d)
	return home(k, gotcha(k, o, at, d, false))
end
---------------------------------------------------------------------------
local SCENE: { [string]: (k: any, o: any, t: number) -> number } = {}
-- Кошки: тронул, отпрянул, понюхал и заскакал.
function SCENE.paw(k, o, t)
	local a = back(k, t)
	local e = shy(k, o, a + 0.42, k.dir)
	e = caper(k, o, e, many(k, 3, 0.62))
	return home(k, gotcha(k, o, e, -k.dir))
end
-- Копыта: тронул, отпрянул, понюхал и пошёл дробью, с притопом на дыбы.
function SCENE.hoof(k, o, t)
	local d = k.dir
	local a = back(k, t)
	local e = shy(k, o, a + 0.42, d)
	local n = many(k, 5, 0.27)
	for i = 1, n do
		local side = if i % 2 == 0 then d else -d
		local at = e + 0.27 * i
		local l = k:front(side)
		local where = spot(k, l)
		k:paw(l, at - 0.25, at + 0.22, { { at - 0.1, function(now: number): Vector3
			return where(now) + V3(0, 0.42 * k.len, 0.05 * k.len)
		end, -0.7 }, { at, where, 0, hit = true }, { at + 0.05, where, 0 } })
		o.hit(at, at + 0.06, 0.7)
		k:cue(at, "peck", 0.6)
		k:pose(at - 0.16, at - 0.04, at + 0.03, at + 0.16, { roll = -0.08 * side, neck = 0.12, look = 0.2 * side, ears = 0.7, tilt = 0.2 * side, tail = 0.9 })
	end
	local up = e + 0.27 * n + 0.16
	k:rear(up, up + 0.28, up + 0.58, 0.55)
	local hit = up + 0.58
	for _, q in { d, -d } do
		k:paw(k:front(q), hit - 0.02, hit + 0.24, { { hit, spot(k, k:front(q)), 0 }, { hit + 0.1, spot(k, k:front(q)), 0 } })
	end
	o.hit(hit, hit + 0.16, 1)
	k:cue(hit, "thud", 0.6)
	return home(k, gotcha(k, o, hit + 0.22, -d))
end
-- Тяжёлые: тронул, отпрянул, понюхал и пошёл вперевалку, лапа за лапой.
function SCENE.heavy(k, o, t)
	local a = back(k, t)
	local e = shy(k, o, a + 0.5, k.dir)
	e = sway(k, o, e, many(k, 3, 0.52), 0.52, 0.5)
	return home(k, gotcha(k, o, e, k.dir))
end
-- Рукастые: ткнул пальцем, отдёрнул руку, понюхал и пошёл в ладушки.
function SCENE.hand(k, o, t)
	if k.s == "prism_mantis" then -- рак-богомол боксирует: левой, правой, след вспыхивает от каждого удара
		return box(k, o, t)
	end
	local a = back(k, t)
	local e = shy(k, o, a + 0.5, k.dir)
	e = sway(k, o, e, many(k, 4, 0.44), 0.44, 0.6)
	return home(k, gotcha(k, o, e, k.dir))
end
-- Птицы: ткнула пальцем, отпрянула, взмахнув крыльями, присмотрелась и пляшет на ней, перепархивая.
function SCENE.bird(k, o, t)
	local d = k.dir
	local a = back(k, t, 0.35 * k.len)
	local e = shy(k, o, a + 0.45, d)
	k:pose(a + 0.5, a + 0.6, a + 0.8, a + 1.05, { spread = 1.3, beat = 0.9 })
	local n = many(k, 3, 0.62)
	local s = k:last()
	local keep, at = k.body.sink, e
	for i = 1, n do -- с ноги на ногу, крылья всё шире
		k.body.sink = if i == 1 then keep else 0.12
		local side = if i % 2 == 0 then -d else d
		local hit = k:leap(at, s[2], s[3], 0, 0.7 + 0.045 * k.h, if i == n then 0 else 0.5 * side)
		local l = k:front(side)
		k:paw(l, hit - 0.03, hit + 0.13, { { hit, spot(k, l), 0 }, { hit + 0.06, spot(k, l), 0 } })
		o.hit(hit, hit + 0.1, min(1, 0.6 + 0.1 * i))
		k:cue(hit, "thud", 0.25)
		k:pose(hit - 0.34, hit - 0.18, hit, hit + 0.18, { roll = 0.14 * side, tilt = -0.45 * side, neck = 0.14, spread = min(1.4, 0.7 + 0.2 * i), beat = 0.7, tail = if k.big then 0.3 else 0.9, jaw = -0.3 })
		at = hit + 0.02
	end
	k.body.sink = keep
	return home(k, gotcha(k, o, at + 0.1, -d), 1.1 + 0.06 * k.h)
end
-- Прыгуны: тронул, отпрянул, вскочил на неё и скачет, раз от разу выше. Последний раз с оборотом.
function SCENE.hop(k, o, t)
	local at = shy(k, o, back(k, t) + 0.4, k.dir)
	local keep = k.body.sink
	local n = many(k, 3, 0.66)
	local yaw = 0
	for i = 1, n do
		k.body.sink = if i == 1 then keep else 0.13
		yaw += if i == n then 2 * pi * k.dir else 0
		local land = k:leap(at, 0, 0, 0, (if i == n then 2.6 else 0.7 + 0.5 * (i % 3)) + 0.03 * k.h, yaw)
		o.hit(land, land + 0.12, 0.35 + 0.2 * min(i, 4))
		k:cue(land, "thud", 0.2 + 0.06 * min(i, 4))
		k:pose(land - 0.36, land - 0.22, land - 0.1, land + 0.1, { ears = 0.9, arms = 0.9, tail = 0.7, neck = -0.12 })
		at = land + 0.02
	end
	k.body.sink = keep
	return home(k, gotcha(k, o, back(k, at), k.dir))
end
-- Низкие: тронул, отпрянул, понюхал и лёг подбородком на свет. Следы скачут вокруг, последний щёлкнул снизу по носу.
function SCENE.low(k, o, t)
	local a = back(k, t, 0.5 * k.len)
	local c = shy(k, o, a + 0.42, k.dir)
	local down = c + 0.36
	local up = down + 1.05 - 0.3 * (k.hurry or 0) + k.extra
	Lie.flop(k, c - 0.05, down, up, up + 0.45)
	k:touch("chin", c - 0.05, down, up, up + 0.3, function(): Vector3
		return k:at(0, HIGH + 0.06, 0)
	end, 0.9)
	k:cue(down, "thud", 0.35)
	k:curve(down, up, "whip", function(now: number): number
		return 0.9 * sin(12 * (now - down)) * hill(now, down, down + 0.2, up - 0.2, up)
	end)
	k:curve(down, up, "tail", function(now: number): number
		return 0.6 * hill(now, down, down + 0.2, up - 0.2, up)
	end)
	k:curve(down + 0.1, up, "roll", function(now: number): number
		return 0.07 * sin(9 * (now - down)) * hill(now, down + 0.1, down + 0.3, up - 0.2, up)
	end)
	local n = max(1, math.round((up - down - 0.55) / 0.5))
	for i = 0, n - 1 do -- лежит подбородком на свету, следы выскакивают то слева, то справа
		o.hit(down + 0.5 * i, down + 0.5 * i + 0.3, 0.8)
	end
	k:pose(up - 0.5, up - 0.35, up - 0.1, up, { tilt = 0.3 * k.dir, ears = 0.8 }) -- а где?
	o.hit(up - 0.5, up, 0.7, false, true)
	o.lamp.nose(up, up + 0.08)
	k:cue(up + 0.08, "peck", 0.9)
	k:cue(up + 0.14, "yip", 0.8)
	k:pose(up + 0.06, up + 0.16, up + 0.35, up + 0.6, { neck = 0.4, chest = 0.1, slide = -0.06, shut = 1, ears = -1, jaw = -0.6, tail = 1 })
	k:curve(up + 0.3, up + 0.85, "look", function(now: number): number
		return 0.4 * sin(24 * (now - up)) * hill(now, up + 0.3, up + 0.4, up + 0.65, up + 0.85)
	end)
	return home(k, up + 0.7)
end
-- Парящие: клюёт след носом с лёта, каждый раз с другой стороны, последний след щёлкает по носу, взлетает винтом.
local function float(k: any, o: any, t: number): number
	local d = k.dir
	k:wait(t)
	local tent = k.kind == "tent"
	-- Наклонился на dip: где окажется самая нижняя точка морды, та и тронет след.
	local dip = if tent or k.big and (k.s == "star_anomalocaris" or k.s == "crystal_dragon" or k.s == "astral_leviathan") then 0.18 else 0.42
	local point, low, reach = "nose", 1e9, 0
	for _, name in { "nose", "chin" } do
		local p = k:tip(name)
		local y = p.Y * math.cos(dip) + p.Z * sin(dip)
		if k:has(name) and y < low then
			point, low, reach = name, y, max(0.8, -p.Z * math.cos(dip) + p.Y * sin(dip))
		end
	end
	local down = if k.big then (if k.s == "crystal_dragon" or k.s == "star_anomalocaris" then 2.6 elseif tent or k.s == "astral_leviathan" then 2 else 0.4) - Touch.keel(k, -dip) else clamp(HIGH - low, -0.35 * k.h, 2)
	local at, old = t, 0
	local n = many(k, 3, 0.62)
	for i = 0, n - 1 do
		local yaw = 2.1 * d * i / max(1, n - 1)
		local p = A(0, yaw, 0) * V3(0, 0, reach + 0.1)
		if not Kit.free(k.info, p.X, p.Z, yaw) then -- с этой стороны тесно: с прежней
			yaw, p = old, A(0, old, 0) * V3(0, 0, reach + 0.1)
		end
		old = yaw
		local hit = at + (if i == 0 then max(0.75, reach / k.body.speed + 0.35) else 0.62)
		local bow = math.sin(pi * i / 2)
		k:glide(hit, p.X, down, p.Z, yaw)
		if k.big or tent or k.s == "star_anomalocaris" or k.s == "toxic_angler" then -- мордой до снега не достать: дунул, след вспыхнул
			k:cue(hit - 0.04, "gust", 0.8)
			k:pose(hit - 0.3, hit - 0.12, hit - 0.08, hit, { chest = 0.08, neck = 0.1, jaw = -0.2 })
			k:pose(hit - 0.08, hit, hit + 0.12, hit + 0.26, { chest = -0.06, neck = -0.08, jaw = if k.s == "astral_leviathan" then -0.5 else -1 })
			Touch.burst(k, hit, k:at(0, HIGH + 0.3, 0), "snow", 9, 2)
		else
			k:touch(point, hit - 0.35, hit, hit + 0.04, hit + 0.28, spot(k), 1.4)
		end
		k:pose(hit - 0.3, hit - 0.02, hit + 0.03, hit + 0.25, { pitch = -dip, tail = if k.big then -0.2 else 0.6, beat = 0.5, roll = 0.12 * d * bow })
		o.hit(hit, hit + 0.07, min(1, 0.5 + 0.25 * i))
		local b = p * 1.12
		k:glide(hit + 0.24, b.X, max(0.8, down + 0.8), b.Z, yaw)
		at = hit + 0.2
	end
	at = gotcha(k, o, at + 0.1, d, false) - 0.1
	local yaw = 2.1 * d
	k:glide(at + 0.6, 0, 2 + 0.05 * k.h, 0, yaw + 0.7 * (2 * pi * d - yaw))
	k:pose(at + 0.05, at + 0.3, at + 0.6, at + 1, { pitch = 0.3, spread = 1.2, beat = 1, arms = 1, tail = 0.5 })
	k:cue(at + 0.2, "gust", 0.4)
	k:glide(at + 1.25, 0, 0, 0, 2 * pi * d)
	Touch.aloft(k, t + 0.1, at + 0.2)
	return at + 1.25
end
-- Парящий большой: дунул, след всплыл к морде, и он его проглотил. Ловит один за другим, последний отскочил от носа.
local function feast(k: any, o: any, t: number): number
	local d = k.dir
	k:wait(t)
	local nose = k:tip("nose")
	local tile = k:at(0, 0, 0)
	local down = clamp((if k.big then 1.5 else 0.8) - Touch.keel(k, -0.12), -0.25 * k.h, 2.5)
	local z = clamp(tile.Z - nose.Z + 0.12 * k.h, 0, 1.3 * k.h) -- плитка чуть впереди носа, её видно
	while z > 0.3 and not Kit.free(k.info, 0, z, 0) do
		z -= 0.4
	end
	local wait = 0.62 -- сколько след летит до пасти
	o.eat = wait
	local at = t + max(0.7, z / k.body.speed + 0.3)
	k:glide(at - 0.15, 0, down, z, 0)
	local n = many(k, 2, 1.15)
	for i = 0, n - 1 do
		local side = if i % 2 == 0 then d else -d
		local hit = at
		k:pose(hit - 0.4, hit - 0.14, hit - 0.1, hit, { chest = 0.1, neck = 0.12, jaw = -0.2 }) -- вдохнул
		k:pose(hit - 0.08, hit, hit + 0.1, hit + 0.22, { chest = -0.06, neck = -0.1, pitch = -0.12, jaw = if k.s == "astral_leviathan" then -0.5 else -0.8, tail = -0.2 }) -- дунул
		k:cue(hit - 0.04, "gust", 0.8)
		Touch.burst(k, hit, k:at(0, HIGH + 0.3, 0), "snow", 8, 1.6)
		o.hit(hit, hit + 0.1, min(1, 0.6 + 0.2 * i))
		local bite = hit + 0.02 + wait
		k:glide(bite - 0.3, 0, down + 0.05 * k.h, z + 0.1 * k.h, -0.12 * side)
		k:pose(hit + 0.16, bite - 0.2, bite - 0.08, bite, { neck = 0.14, jaw = -1.1, roll = 0.14 * side, tilt = 0.3 * side, ears = 0.8, beat = 0.4 }) -- раскрыл пасть
		k:glide(bite, 0, down + 0.09 * k.h, z - 0.1 * k.h, 0.1 * side) -- и цап
		k:pose(bite - 0.02, bite + 0.08, bite + 0.22, bite + 0.42, { neck = 0.2, chest = 0.1, jaw = 0, shut = 0.8, tail = 0.4 }) -- проглотил
		k:cue(bite, "peck", 0.9)
		k:glide(bite + 0.35, 0, down, z, 0)
		at = bite + 0.5
	end
	o.eat = nil
	local e = gotcha(k, o, at - 0.2, d, false)
	k:glide(e - 0.45, 0, down, z, 0)
	k:glide(e - 0.2, 0, down + 0.14 * k.h, z + 0.12 * k.h, 0.2 * d) -- отшатнулся
	k:cue(e, "gust", 0.4)
	k:glide(e + 0.9, 0, 0, 0, 0)
	Touch.aloft(k, t + 0.1, e + 0.1)
	return e + 0.9
end
-- Большой: присел поодаль, чтобы видеть эту мелочь, и тычет в неё одним когтем, осторожно. Каждый след провожает глазами.
local function claw(k: any, o: any, t: number): number
	local d = k.dir
	local a = back(k, t, (if k.kind == "hand" then 1.05 else 0.5) * k.len)
	local l = k:front(d)
	local where = spot(k, l)
	local first = a + 0.5
	local n = (if a > 1 then 0 else 1) + math.floor(k.extra / 0.8) -- далеко отходил: времени на лишний тычок нет
	local e = first + 1.7 + 0.8 * (n - 1) + 0.35
	local bow = if k.kind == "hand" then -0.12 elseif k.s == "grove_tortoise" or #k.legs > 4 then -0.05 else -0.14
	k:pose(a, a + 0.4, e, e + 0.3, { pitch = bow, lift = -0.05, tail = 0.8 })
	local e1 = shy(k, o, first, d)
	local points: { any } = {}
	local function over(now: number): Vector3
		return where(now) + V3(0, 0.22 * k.len + 0.03 * k.len * sin(11 * now), 0.04 * k.len)
	end
	for i = 0, n - 1 do
		local hit = e1 + 0.36 + 0.8 * i
		table.insert(points, { hit - 0.3, over, -0.5 })
		table.insert(points, { hit - 0.1, over, -0.6 })
		table.insert(points, { hit, where, -0.35, hit = true })
		table.insert(points, { hit + 0.06, where, -0.35 })
		table.insert(points, { hit + 0.24, over, -0.7 })
		o.hit(hit, hit + 0.1, 0.8)
		local side = if i % 2 == 0 then d else -d
		k:pose(hit - 0.3, hit - 0.08, hit, hit + 0.12, { neck = -0.14, tilt = 0.2 * side, ears = 0.5 })
		k:pose(hit + 0.06, hit + 0.26, hit + 0.42, hit + 0.62, { neck = 0.22, look = 0.3 * side, tilt = 0.35 * side, ears = 0.9, jaw = -0.5, roll = 0.05 * side }) -- проводил глазами
		if i > 0 then
			k:cue(hit + 0.2, "yip", 0.5)
		end
	end
	local out = if n == 0 then e1 else e1 + 0.36 + 0.8 * (n - 1) + 0.4
	if n > 0 then
		k:paw(l, e1 - 0.1, out + 0.1, points)
	end
	return home(k, gotcha(k, o, out, d))
end
-- Шутка: жмёт раз, жмёт два, не горит. Махнул лапой, сел, и под ним как вспыхнет.
local function stubborn(k: any, o: any, t: number): number
	local d = k.dir
	local a = back(k, t)
	stomp(k, o, a + 0.4, d, 0.12, 0.5, nil, true)
	stomp(k, o, a + 0.95, -d, 0.15, 0.7, 0.5 * k.len, true)
	k:pose(a + 1.1, a + 1.3, a + 1.45, a + 1.65, { neck = 0.2, look = 0.6 * d, ears = -0.6, tilt = 0.3 * d })
	local s = k:last()
	-- Садится задом на плитку: место тела впереди неё.
	local go = k:go(a + 1.35, 0, k:at(0, 0, 0).Z - k.foot.mid - 0.2, 0, 1.1)
	local _ = s
	local down = go + 0.32
	local up = down + 1 + min(k.extra, 1)
	Lie.rump(k, go, down, up, up + 0.4, 0.75)
	o.hit(down, up, 1)
	k:cue(down, "thud", 0.5)
	k:pose(down, down + 0.1, down + 0.35, down + 0.6, { neck = 0.3, ears = 1, jaw = -0.6, tail = 0.9, arms = 0.8 })
	k:pose(down + 0.4, down + 0.6, up, up + 0.3, { neck = -0.2, look = 0.8 * d, tilt = 0.3 * d })
	return home(k, up + 0.42)
end
-- Китоглав: навис и смотрит в упор, поднял ступню, сверил, медленно опустил. Подошло. Кланяется и щёлкает клювом, след отвечает.
local function inspector(k: any, o: any): number
	local d = k.dir
	k:look(0, "thing", 0.9)
	k:pose(0.1, 0.45, 0.9, 1.2, { neck = -0.2, tilt = 0.4 * d, spread = 0.3 })
	local a = back(k, 0.65, 0.3 * k.len)
	k:pose(a, a + 0.35, a + 0.6, a + 0.85, { pitch = -0.25, neck = -0.25, tilt = -0.4 * d, tail = 0.4 })
	-- Не успевает: меряет живее, кланяется один раз, след всё равно щёлкает его по носу.
	k.again = true
	local left = k.full - Lanes.REST - a - 0.45 - (if k.big then 2.62 else 2.95) -- после поклона: щелчок по носу, взмах, прыжок домой
	local n = if k.tight then (if left >= 4 then 2 else 1) else 2 + math.floor(k.extra / 0.62)
	local m = if k.tight then clamp((left - 0.62 * n) / 3.8, 0.68, 1) else 1
	local function measure(at: number, side: number): number -- ступня над следом, взгляд вниз, топ
		local l = k:front(side)
		local where = spot(k, l)
		local hit = at + 1.1 * m
		k:paw(l, at, hit + 0.75 * m, { { at + 0.35 * m, function(now: number): Vector3
			return where(now) + V3(0, 0.55 * k.len, 0)
		end, 0.2 }, { at + 0.85 * m, function(now: number): Vector3
			return where(now) + V3(0.12 * sin(8 * now), 0.28 * k.len, 0)
		end, 0 }, { hit, where, 0 }, { hit + 0.45 * m, where, 0 } })
		k:pose(at + 0.2 * m, at + 0.5 * m, hit, hit + 0.2, { neck = -0.26, tilt = 0.35 * side, roll = -0.06 * side })
		Lanes.live(k, at + 0.3, hit, 10, { roll = 0.06, neck = 0.1, pitch = 0.04, spread = 0.3, look = 0.12 }) -- на одной ноге покачивается, крыльями ловит равновесие
		k:pose(hit, hit + 0.12, hit + 0.35, hit + 0.6, { neck = 0.24, tilt = 0, jaw = -0.4, tail = 0.5 })
		o.hit(hit, hit + 0.5 * m, 0.8)
		return hit + 0.8 * m
	end
	local b = measure(a + 0.45, d)
	local c = measure(b, -d)
	-- Поклон с щёлканьем.
	for i = 0, n - 1 do
		local q = c + 0.62 * i
		k:pose(q, q + 0.22, q + 0.38, q + 0.6, { pitch = -0.36, neck = -0.3, spread = 0.7 + 0.2 * min(i, 3), tail = 0.6 })
		k:curve(q + 0.15, q + 0.5, "jaw", function(now: number): number
			return -0.5 * abs(sin(22 * (now - q)))
		end)
		for j = 0, 2 do
			k:cue(q + 0.18 + 0.1 * j, "peck", 0.6)
		end
		local hit = q + 0.3
		k:touch("nose", q, hit, hit + 0.06, q + 0.55, spot(k), 1.2)
		o.hit(hit, hit + 0.08, min(1, 0.5 + 0.2 * i))
	end
	local e = gotcha(k, o, c + 0.62 * n, d)
	k:pose(e, e + 0.22, e + 0.6, e + 0.9, { spread = 1.5, beat = 1, neck = 0.3, chest = 0.1, tail = 0.8 })
	k:cue(e + 0.15, "gust", 0.5)
	return home(k, e + 0.6, 1.4 + 0.06 * k.h)
end

return {
	tile = Bow.hurry(Lanes.fit(function(k: any): any
		k.straight = true
		local o = plate(k)
		local fan = k.fan and k.s == "moss_shoebill"
		local stop
		if fan then
			stop = inspector(k, o)
		else
			local t = min(if k.big then 0.15 else 0.35, k:notice(true) * 0.4)
			if k.s == "frost_mammoth" then -- смотрит на неё глазами, а не всей головой: бивни длинные
				k.looks[1][3] = 0.5
			end
			if k.air and (k.big or k.kind == "tent" or k.s == "star_anomalocaris" or k.s == "toxic_angler") then
				stop = feast(k, o, t)
			elseif k.air then
				stop = float(k, o, t)
			elseif k.big and k.kind ~= "hop" and #k.legs > 2 then
				stop = claw(k, o, t)
			elseif k.joke and (k.kind == "paw" or k.kind == "heavy" or k.kind == "hoof") then
				stop = stubborn(k, o, t)
			else
				stop = (SCENE[k.kind] or SCENE.paw)(k, o, t)
			end
		end
		Touch.guard(k)
		Lanes.finish(k, stop)
		return Bow.done(k)
	end)),
}
