--!nonstrict
-- Зефирный пуф: плюх, и пых: пуф стал блином, сахарная пудра кольцом. Пока зверь млеет, пуф набирает воздух и поднимает его. Спрыгнул: пуф вздохнул и сплющился.
-- Зверь присмотрелся к блину, а тот надулся с хлопком, пудра в морду. Выросший садится, и под ним пищит: «это не я».
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.clamp
local ease, hill = Kit.ease, Kit.hill
local TOP, RIM = 2.9, 3.4 -- высота по краю и радиус
local DEEP, FLAT = 0.6, 0.72 -- насколько сел под зверем и насколько плоский блин

-- Пуф: сплющен на долю sag высоты, раздаётся вширь. load(a, b, c, d, было, стало): вес с a по d, между b и c меняется с «было» на «стало».
local function pouf(k: any): any
	local o: any = { loads = {}, hits = {}, jumps = {}, pops = {}, c = k:at(0, 0, 0) }
	function o.sag(t: number): number
		local s = 0
		for _, q in o.loads do
			s = max(s, (q[5] + (q[6] - q[5]) * ease((t - q[2]) / max(0.01, q[3] - q[2]))) * hill(t, q[1], q[2], q[3], q[4]))
		end
		if o.sob then
			s -= 0.42 * hill(t, o.sob[1], o.sob[2], o.sob[3], o.sob[4])
		end
		for _, q in o.hits do
			s += Kit.ring(t, q[1], q[2], q[3] or 17, 6)
		end
		return clamp(s, -0.35, 0.78)
	end
	function o.high(t: number): number
		for _, q in o.jumps do
			local u, time = t - q[1], math.sqrt(8 * q[2] / Kit.G)
			if u >= 0 and u < time then
				return 4 * q[2] * (u / time) * (1 - u / time)
			end
		end
		return 0
	end
	function o.load(a: number, b: number, c: number, d: number, from: number, to: number)
		table.insert(o.loads, { a, b, c, d, from, to })
	end
	-- Пых: воздух и пудра кольцом из-под краёв.
	function o.gasp(at: number, power: number)
		k:cue(at, "voice", clamp(0.4 + 0.7 * power, 0.4, 1.3))
		Touch.burst(k, at + 0.02, o.c + V3(0, 1.2, 0), "sugar", math.floor(6 + 16 * power), 0.7 + 0.5 * power)
		if power > 0.5 then
			k:snow(at, o.c * V3(1, 0, 1), RIM, power)
		end
	end
	-- Млеет дольше секунды: повернулся поудобнее, и под ним пискнуло.
	function o.squeak(a: number, b: number)
		local n = math.floor((b - a) / 1.1)
		for i = 1, n do
			local at = a + (b - a) * i / (n + 1)
			table.insert(o.hits, { at, 0.09 })
			o.gasp(at, 0.15)
			k:pose(at - 0.1, at + 0.05, at + 0.15, at + 0.4, { neck = 0.12, ears = 0.6, tilt = -0.3 * k.dir })
		end
	end
	-- Хлоп: блин надулся сам, подпрыгнул, пудра столбом.
	function o.pop(at: number, power: number)
		table.insert(o.hits, { at, -0.42 * power, 15 })
		table.insert(o.jumps, { at + 0.03, 0.9 * power })
		k:cue(at, "voice", 1.2)
		Touch.burst(k, at + 0.02, o.c + V3(0, 1.5, 0), "sugar", 26, 1.4)
	end
	-- Пфф: сам сдулся с a за время time и лежит блином до at.
	function o.sigh(a: number, time: number, at: number)
		o.load(a, a + time, at, at + 0.07, FLAT, FLAT)
		for i = 0, 2 do
			Touch.burst(k, a + i * time / 3, o.c + V3(0, 0.7, 0), "sugar", 5, 0.8)
		end
		k:cue(a + 0.1, "voice", 0.45)
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		if o.held then
			local at, size = o.held(t)
			if at then
				return at, size
			end
		end
		local s, y = o.sag(t), o.high(t)
		return CF(0, y, 0) * A(0.1 * sin(8 * y), 0, 0.09 * sin(6 * y)), V3(1 + 0.4 * s, 1 - s, 1 + 0.4 * s)
	end)
	k.dip = function(x: number, z: number, t: number): number
		return if (V3(x, 0, z) - k.info.spot * o.c * V3(1, 0, 1)).Magnitude < 5 then TOP * o.sag(t) else 0
	end
	-- Верх пуфа сейчас, а не в покое: по нему ложатся лапы.
	local clock: number? = nil
	local before, still = k.over, k.top
	k.over = function(t: number, p: any)
		clock = t
		if before then
			before(t, p)
		end
	end
	k.sunk = true
	k.top = function(self: any, x: number, z: number): number
		local y = still(self, x, z)
		return if clock and y > 0.2 then y * (1 - o.sag(clock)) else y
	end
	return o
end
-- Стоит и лежит на пуфе с a до b: опускается и поднимается вместе с ним. В прыжке пуф его не держит, к толчку уже расправился.
local function ride(k: any, o: any, a: number, b: number)
	local before = k.over
	k.over = function(t: number, p: any)
		if before then
			before(t, p)
		end
		if t > a and t < b then
			local on = 1 - ease((t - b + 0.16) / 0.16)
			for _, s in k.stops do
				if s.how == "leap" and s[1] > a then
					local up = s[1] - math.sqrt(8 * s.high / Kit.G)
					if t > up and t < s[1] then
						return
					elseif t <= up then
						on *= 1 - ease((t - up + 0.16) / 0.16)
					end
				end
			end
			p.at += V3(0, -TOP * o.sag(t) * on, 0)
		end
	end
end
local function muzzle(k: any): Vector3
	local bone = k.rig.index.Head or k.rig.index.HeadA or k.rig.index.Body
	local p = k.rig.nodes[bone].world * (k:tip("nose") - k.rig.nodes[bone].home)
	return (k.info.pet.act.base * k.info.spot):Inverse() * p
end

-- Что было с блином дальше: зверь стоит к нему мордой с секунды t. Возвращает, когда всё.
local function surprise(k: any, o: any, t: number, flat: number): number
	local bold = k.temper == "brave" or k.temper == "naughty" or k.temper == "proud"
	k:look(t - 0.3, "thing", 1)
	k:pose(t - 0.05, t + 0.2, t + 0.45, t + 0.6, { tilt = 0.45 * k.dir, ears = 0.6, neck = -0.05 }) -- что с ним?
	local pop = t + 0.8 - 0.25 * (k.hurry or 0)
	k:pose(t + 0.4, pop - 0.1, pop - 0.02, pop + 0.06, { neck = -0.3, head = 0.08, slide = -0.03, lift = -0.03, ears = 0.4, tail = 0.3 }) -- тянется понюхать
	o.sigh(flat, 0.5, pop)
	o.pop(pop, 1)
	local done
	if bold then -- храбрый стоит, вся пудра ему в морду
		Acts.blown(k, pop + 0.02, pop + 0.55, 1)
		k:pose(pop + 0.5, pop + 0.7, pop + 0.8, pop + 1.05, { neck = 0.14, ears = 0.6, tilt = -0.3 * k.dir })
		done = pop + 0.75
	else
		done = Acts.startle(k, pop + 0.03, 0.85) + 0.2
	end
	k:look(done, "owner", 0.8)
	return done
end

---------------------------------------------------------------------------
-- Мелкий: на пуфе весь
---------------------------------------------------------------------------
type Prep = (k: any, o: any, t: number, yaw: number) -> number
local PREP: { [string]: Prep } = {}
local function over(k: any, o: any, yaw: number): (number, number)
	local p = o.c - A(0, yaw, 0) * V3(0, 0, k.foot.mid)
	return p.X, p.Z
end
function PREP.paw(k, o, t, yaw) -- месит, как тесто, и заодно поворачивается
	local x, z = over(k, o, yaw)
	local on = k:spin(t, x, z, yaw)
	k:pose(t, t + 0.2, on - 0.15, on + 0.1, { neck = -0.3, head = -0.06, shut = 0.5, tail = 0.7, ears = -0.3 })
	for i = 1, math.floor((on - t) / 0.26) do
		table.insert(o.hits, { t + i * 0.26 - 0.16, 0.07 })
		k:cue(t + i * 0.26 - 0.14, "peck", 0.4)
	end
	return on
end
function PREP.hop(k, o, t, yaw) -- батут: каждый прыжок выше
	local n = if k.full > 6.2 and not k.hurry then 3 else 2
	for i = 1, n do
		local x, z = over(k, o, yaw * i / n)
		t = k:leap(t + 0.02, x, z, k:last().y, 1.2 + 1.3 * i, yaw * i / n)
		table.insert(o.hits, { t, 0.16 + 0.05 * i })
		k:cue(t, "voice", 0.4 + 0.15 * i)
		Touch.burst(k, t, o.c + V3(0, 2, 0), "sugar", 5 + 3 * i, 0.8)
		k:pose(t - 0.4, t - 0.25, t - 0.12, t + 0.1, { ears = 0.9, arms = 0.9, tail = 0.7, pitch = 0.08 })
	end
	return t + 0.05
end
function PREP.bird(k, o, t, yaw) -- наседка: топчется, распушилась
	local x, z = over(k, o, yaw)
	local on = k:spin(t, x, z, yaw)
	k:pose(t, t + 0.15, on - 0.1, on + 0.2, { beat = 0.5, spread = 0.5, tail = 0.5, chest = 0.05 })
	k:curve(t, on, "roll", function(now: number): number
		return 0.15 * sin(2 * pi * (now - t) / 0.4) * min(1, 5 * (now - t), 5 * (on - now))
	end)
	for i = 1, math.floor((on - t) / 0.2) do
		table.insert(o.hits, { t + i * 0.2 - 0.1, 0.04 })
	end
	return on
end
function PREP.hoof(k, o, t, yaw) -- копыта вязнут: козликом на месте, раз и ещё раз
	local n = if k.hurry then 1 else 2
	for i = 1, n do
		local x, z = over(k, o, yaw * i / n)
		t = k:leap(t + 0.02, x, z, k:last().y, 1 + 0.6 * i, yaw * i / n)
		table.insert(o.hits, { t, 0.17 })
		k:cue(t, "voice", 0.6)
		k:pose(t - 0.3, t - 0.15, t - 0.1, t + 0.15, { ears = 0.7, tail = 0.6, neck = 0.1 })
	end
	return t + 0.05
end
function PREP.hand(k, o, t, yaw)
	local x, z = over(k, o, yaw)
	local on = k:spin(t, x, z, yaw)
	k:pose(t, t + 0.2, on - 0.1, on + 0.1, { neck = -0.15, arms = 0.5, tail = 0.5 })
	return on
end
function PREP.heavy(k, o, t, _) -- пуф под ним ходит ходуном: ловит равновесие
	local on = t + (if k.hurry then 0.45 else 0.75)
	k:curve(t, on + 0.1, "roll", function(now: number): number
		return 0.11 * k.dir * sin(2 * pi * (now - t) / 0.5) * hill(now, t, t + 0.1, on - 0.15, on + 0.1)
	end)
	k:pose(t, t + 0.12, on - 0.1, on + 0.1, { ears = 0.7, neck = 0.12, tail = 0.8, jaw = -0.2 })
	for i = 0, 2 do
		table.insert(o.hits, { t + 0.25 * i + 0.05, 0.08 })
	end
	return on
end
PREP.low = PREP.heavy

local function lounge(k: any): any
	local o = pouf(k)
	local c = o.c
	local gate = Kit.face(k.info.spot.Rotation:Inverse() * V3(0, 0, 1))
	if abs(sin(gate)) > 0.3 then -- лежит боком, мордой к калитке
		k.dir = if sin(gate) > 0 then 1 else -1
	end
	local dir, kind = k.dir, if PREP[k.kind] then k.kind else "paw"
	local t = min(0.6 * k:notice(true), 0.25)
	local x, z = over(k, o, 0)
	local slow = kind == "heavy" or kind == "low"
	local on
	if slow then
		on = k:climb(t, x, z, TOP, 0, 1.9)
		k:pose(t, t + 0.2, on - 0.2, on, { neck = 0.2, head = 0.1, tail = 0.4 })
		table.insert(o.hits, { t + 0.6 * (on - t), 0.08 })
	else
		on = k:leap(t, x, z, TOP, 1.5 + 0.06 * k.h, 0)
		table.insert(o.hits, { on, 0.2 })
		o.gasp(on, 0.35)
	end
	k:look(on - 0.1, "", 0)
	local yaw = if slow then 0 else 0.5 * pi * dir -- боком: спрыгнет и в прыжке довернётся к пуфу
	local wide = max(k.foot.half, k.foot.wide)
	local down = PREP[kind](k, o, on + 0.03, yaw)
	-- Плюх. Воздух выходит, пуф стал блином.
	local time = if slow then 0.5 else 0.34
	local flat = down + time
	local rest = clamp(k.long - flat - (if slow then 3.6 else 3.1), if k.hurry then 0.6 else 0.9, 2.6) -- ещё встать, спрыгнуть и удивиться
	if wide > 2.9 and not slow then -- кто шире пуфа, стоит на нём, собрав лапы
		k:tuck(on - 0.25, on, down, down + 0.2, clamp(2.6 / wide, 0.55, 1))
	end
	local wake = flat + rest
	local stand = wake + (if slow then 0.45 else 0.32)
	if kind == "hand" and k.s ~= "prism_mantis" then
		Lie.rump(k, down, flat, wake, stand, 0.6)
	elseif kind == "bird" then
		Lie.flop(k, down, flat, wake, stand, false, true)
	elseif kind == "hoof" then
		Lie.flop(k, down, flat, wake, stand, false)
	else
		Lie.flop(k, down, flat, wake, stand, kind == "low")
	end
	k.give = 1
	local hit = flat - 0.05
	o.load(hit - 0.03, hit + 0.12, wake - 0.1, stand + 0.05, DEEP, 0.3) -- сел глубоко, потом пуф набирает воздух
	table.insert(o.hits, { hit, 0.1 })
	o.gasp(hit, 1)
	k:cue(hit, "thud", 0.7)
	k:pose(down, down + 0.4 * time, flat - 0.05, flat + 0.12, { neck = 0.18, ears = 0.7, tail = 0.7, arms = 0.5 })
	k:pose(flat - 0.02, flat + 0.1, flat + 0.25, flat + 0.45, { neck = 0.12, ears = 0.8, jaw = -0.4 }) -- ого, как мягко
	-- Млеет: потягивается, перебирает лапами, хвост ходит.
	k:pose(flat + 0.3, flat + 0.6, wake - 0.2, wake + 0.05, { shut = 1, neck = -0.1, tilt = 0.35 * dir, ears = -0.4, jaw = -0.1, look = 0.3 * dir })
	k:curve(flat + 0.2, wake, "whip", function(now: number): number
		return 0.7 * sin(5.5 * (now - flat)) * hill(now, flat + 0.2, flat + 0.5, wake - 0.2, wake)
	end)
	k:curve(flat + 0.2, wake, "roll", function(now: number): number
		return 0.06 * dir * sin(3.4 * (now - flat)) * hill(now, flat + 0.2, flat + 0.5, wake - 0.2, wake)
	end)
	k:curve(flat + 0.2, wake, "chest", function(now: number): number
		return 0.06 * sin(4.4 * (now - flat)) * hill(now, flat + 0.2, flat + 0.5, wake - 0.2, wake)
	end)
	o.squeak(flat, wake)
	-- Пуф икнул: подбросило.
	table.insert(o.hits, { wake - 0.1, -0.1 })
	k:cue(wake - 0.1, "voice", 0.5)
	k:pose(wake - 0.1, wake + 0.05, wake + 0.2, stand + 0.1, { neck = 0.2, ears = 0.9, jaw = -0.2, tail = 0.5 })
	local free
	if slow then
		free = k:climb(stand, 0, 0, 0, 0, 1.7)
		ride(k, o, on, stand + 0.1)
	else
		ride(k, o, on, stand + k.body.sink)
		local clear = max(0, k.body.back - k.body.nose - 0.2)
		free = k:leap(stand, 0, if Kit.free(k.info, 0, clear, 0) then 0.5 * clear else 0, 0, 1.6 + 0.05 * k.h, 0)
		k:cue(free, "thud", 0.4)
		free += 0.5 * k.body.set
	end
	local away = if slow then stand + 0.65 * (free - stand) else stand + k.body.sink + 0.15
	k:finish(surprise(k, o, free + 0.05, away))
	return Bow.done(k)
end

-- Парящий: пикирует пузом, пуф блином, всплывает, а пуф прилип и тянется за ним? Нет: вздохнул и хлопнул под самым брюхом.
local function belly(k: any): any
	local o = pouf(k)
	local dir = k.dir
	local t = min(0.6 * k:notice(true), 0.25)
	local low = k:now("belly")
	local mid = o.c - V3(0, 0, low.Z)
	local y = max(TOP - 0.3 - low.Y, -k:room() * 0.9)
	local high = y + 1.8 + 0.12 * k.h
	local top = t + clamp(V3(mid.X, 0, mid.Z).Magnitude / (k.body.speed * 0.8), 0.55, 0.9)
	k:glide(top, mid.X, high, mid.Z, 0)
	k:pose(t, t + 0.2, top - 0.2, top, { pitch = 0.16, beat = 0.7, spread = 0.7, tail = 0.4 })
	local hit = top + 0.42
	k:glide(hit, mid.X, y, mid.Z, 0)
	k:look(top, "", 0)
	k:pose(top, hit - 0.12, hit, hit + 0.3, { spread = 1, arms = 0.9, neck = 0.14, ears = 0.6, tail = -0.3 })
	local wake = hit + clamp(k.long - hit - 3, 1, 2.6)
	o.load(hit - 0.02, hit + 0.15, wake - 0.1, wake + 0.15, DEEP, 0.3)
	table.insert(o.hits, { hit, 0.1 })
	o.gasp(hit, 1)
	k:cue(hit, "thud", 0.6)
	o.squeak(hit, wake)
	k:wait(wake)
	ride(k, o, hit - 0.03, wake + 0.2)
	k:pose(hit + 0.2, hit + 0.55, wake - 0.2, wake + 0.05, { shut = 1, neck = -0.12, tilt = 0.35 * dir, spread = -0.3, arms = -0.3, fold = 0.5, jaw = -0.1 })
	k:curve(hit + 0.1, wake, "roll", function(now: number): number
		return 0.12 * dir * sin(3.4 * (now - hit)) * hill(now, hit + 0.1, hit + 0.4, wake - 0.2, wake)
	end)
	k:curve(hit + 0.1, wake, "tail", function(now: number): number
		return 0.5 * sin(5 * (now - hit)) * hill(now, hit + 0.1, hit + 0.4, wake - 0.2, wake)
	end)
	table.insert(o.hits, { wake - 0.1, -0.1 })
	k:cue(wake - 0.1, "voice", 0.5)
	k:pose(wake - 0.05, wake + 0.12, wake + 0.3, wake + 0.6, { neck = 0.2, ears = 0.8, beat = 0.8, spread = 0.8 })
	k:glide(wake + 0.4, mid.X, y + 0.14 * k.h, mid.Z + 0.12 * k.h, 0)
	k:glide(wake + 1.1, 0, 0, 0, 0)
	k:finish(surprise(k, o, wake + 1, wake + 0.2))
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Выросший
---------------------------------------------------------------------------
-- Куда поставить место зверя, чтобы круп оказался на пуфе: точка и поворот спиной к нему.
local function chair(k: any, behind: number): (Vector3, number)
	local c = k:at(0, 0, 0) * V3(1, 0, 1)
	local f = (V3() - c).Unit
	local yaw = Kit.face(f)
	if yaw * k.dir < 0 and abs(yaw) > 2.8 then
		yaw += 2 * pi * k.dir
	end
	return c + f * behind, yaw
end
local SEAT, SITS = TOP * 0.4, 3.4
local SPIKY = { yeti_king = true } -- сзади торчит плащ из шипов: садится самой нижней точкой, а не самой дальней
-- Сел с a, под ним пых. Возвращает миг касания.
-- back: встал перед пуфом, чтобы не наступить на него, а садясь, подаётся назад.
local function sit(k: any, o: any, a: number, long: number, back: number?): (number, number)
	a += 0.1 -- последний шаг доделан
	local down = a + 0.4 + 0.008 * k.h
	local c = down + long
	if back then
		local s = k:last()
		local x, z = s[2], s[3]
		local q = V3(x, 0, z) + A(0, s.yaw, 0) * V3(0, 0, back)
		k:wait(a)
		k:glide(down, q.X, 0, q.Z)
		k:wait(c)
		k:glide(c + 0.45, x, 0, z)
	end
	Lie.perch(k, a, down, c, c + 0.45, SEAT, if SPIKY[k.s] then 1e9 else SITS)
	k.give = 1
	o.load(down - 0.14, down + 0.05, 90, 91, DEEP, DEEP)
	o.gasp(down - 0.03, 1.2)
	k:cue(down - 0.03, "thud", 1.1)
	k:pose(a, down, c, c + 0.35, { tail = 0.9, ears = 0.3 })
	k:wait(c + 0.45)
	return down, c
end
-- Сел, и под ним пискнуло. Замер. Осторожно подвинулся: пискнуло ещё. «Это не я». Встал, отошёл, а пуф ему вслед: пых.
local function cushion(k: any, p: Vector3, yaw: number, back: number?): any
	local o = pouf(k)
	local dir = k.dir
	k:look(0, "thing", 0.95)
	k:pose(0, 0.2, 0.35, 0.6, { neck = -0.1, ears = 0.5, tail = 0.4 })
	local a = k:go(0.3, p.X, p.Z, yaw, 1.3)
	k:pose(0.4, 0.7, a, a + 0.4, { tail = 0.9 })
	k:look(a - 0.45, "thing", 0.7)
	k:look(a, "", 0)
	local n = if k.hurry then 1 elseif k.full > 7.4 then 3 else 2
	local down, c = sit(k, o, a, 0.55 + 0.62 * n, back)
	k:pose(down, down + 0.08, down + 0.3, down + 0.5, { neck = 0.2, ears = 1, jaw = -0.3 }) -- это что было?
	for i = 1, n do
		local at = down + 0.62 * i
		local s = if i % 2 == 0 then -dir else dir
		k:pose(at - 0.3, at, at + 0.12, at + 0.4, { roll = 0.09 * s, look = -0.8 * s, neck = 0.1, ears = 0.5, tilt = 0.2 * s })
		table.insert(o.hits, { at, 0.07 })
		o.gasp(at, 0.3 - 0.06 * i)
	end
	k:pose(c - 0.35, c - 0.1, c + 0.3, c + 0.7, { neck = 0.32, head = 0.1, shut = 0.7, ears = -0.3 }) -- нос кверху: не я
	local s = k:last()
	local f = A(0, yaw, 0) * V3(0, 0, -1)
	local far = 1.2 + 0.05 * k.h
	local q = V3(s[2], 0, s[3]) + f * far
	local out = if Kit.free(k.info, q.X, q.Z, yaw) then k:go(c + 0.45, q.X, q.Z, yaw, 0.8) else c + 0.6
	local pop = out + 0.05
	o.loads[1][3], o.loads[1][4], o.loads[1][6] = pop, pop + 0.07, FLAT
	o.pop(pop, 1.2)
	k:pose(pop, pop + 0.08, pop + 0.3, pop + 0.6, { neck = 0.24, ears = 1, jaw = -0.5, tail = 1, lift = 0.02, flash = 0.6, spread = 0.7 })
	k:look(pop + 0.45, "thing", 0.95)
	k:finish(pop + 0.4)
	return Bow.done(k)
end
-- Сидеть нечем или негде: давит сверху тем, чем бьёт. Пуф блином, пудра в морду. Присмотрелся, а он надулся с хлопком.
local function press(k: any): any
	local o = pouf(k)
	local t = min(0.6 * k:notice(true), 0.2)
	local goal = o.c + V3(0, 0, 0.6)
	goal = V3(goal.X, TOP - 0.5, goal.Z) -- посередине ямочка
	local yaw = 0
	if k.big and k.s ~= "yeti_king" and k.s ~= "void_tarasque" then
		local far = max(abs(o.c.Z), 0.3 * k.h)
		yaw = Bow.aside(k, if k.kind == "tent" then 1.5 else 0.95, function(a: number): (number, number) -- щупальца со всех сторон: встаёт совсем сбоку
			local p = V3(o.c.X, 0, o.c.Z) + A(0, a, 0) * V3(0, 0, far)
			return p.X, p.Z
		end)
	end
	local hit = Acts.strike(k, t, goal, yaw, TOP, 0.7, if k.big and k.kind == "bird" then "paw" else nil) -- большой птице до него не нагнуться: ставит ногу
	o.load(hit - 0.01, hit + 0.12, 90, 91, DEEP, FLAT)
	o.gasp(hit, 1.2)
	k:cue(hit, "thud", 0.8)
	Acts.blown(k, hit + 0.06, hit + 0.55, 1.1)
	local look = hit + 0.75
	local n = if k.hurry or k.long - look < 3.4 then 0 else 1
	local pop = look + 0.75 + 1.05 * n
	k:look(look - 0.2, "thing", 1)
	k:pose(look - 0.1, look + 0.15, look + 0.3, look + 0.45, { tilt = 0.4 * k.dir, ears = 0.6 })
	if n > 0 then -- блин вздулся и опять опал: дразнится
		o.sob = { look + 0.45, look + 0.75, look + 0.8, look + 1.15 }
		o.gasp(look + 0.8, 0.45)
		k:cue(look + 0.48, "voice", 0.4)
		k:pose(look + 0.45, look + 0.6, look + 0.75, look + 1.05, { neck = 0.14, slide = 0.03, ears = 0.8, tail = 0.4 })
	end
	k:pose(pop - 0.4, pop - 0.1, pop - 0.02, pop + 0.06, { neck = -0.26, slide = -0.03, lift = -0.03, ears = 0.5, tilt = -0.25 * k.dir })
	o.loads[1][3], o.loads[1][4] = pop, pop + 0.07
	o.pop(pop, 1.2)
	local done = Acts.startle(k, pop + 0.03, 0.8)
	k:look(done, "owner", 0.8)
	k:finish(done + 0.2)
	return Bow.done(k)
end

-- Великану пуф с пятку: наступил, пых, а блин прилип к подошве. Поднял лапу, смотрит, трясёт раз, другой: слетел, шлёпнулся и надулся с хлопком.
local function sticky(k: any): any
	k.again = true
	local o = pouf(k)
	local t = min(0.6 * k:notice(true), 0.2)
	local goal = V3(o.c.X, 0, o.c.Z)
	local yaw = if k.s == "void_tarasque" then 0 else Bow.aside(k, 0.95, function(a: number): (number, number)
		local p = goal + A(0, a, 0) * V3(0, 0, max(abs(o.c.Z), 0.3 * k.h))
		return p.X, p.Z
	end)
	local look = A(0, yaw, 0)
	local d, len, h = k.dir, k.len, k.h
	local l = k:front(d)
	local x, z = goal.X - 0.8 * l.a.X, max(goal.Z - l.a.Z + 0.7 * len, 0.3 + goal.Z - Touch.front(k, TOP, 1.6))
	local stood = goal + look * (V3(x, 0, z) - goal)
	local ready = Acts.walk(k, t, stood.X, stood.Z, 1, 0.8, yaw)
	local calm = 1 - 0.36 * (k.hurry or 0) -- торопится: и к пуфу, и на разглядывание меньше
	local hit = ready + 0.45 * calm
	local up = hit + 0.28 * calm
	local eye = up + 0.33 * calm
	local shake = eye + 0.4 * calm
	local off = shake + 0.58 * calm
	local time = 0.44
	local land = off + time
	local pop = land + clamp(k.long - land - 2.7, 0.3 - 0.36 * (k.hurry or 0), 0.9)
	-- Где подошва: над пуфом, вниз, прилипла, вверх к глазам, трясёт.
	local function hold(now: number): Vector3
		return k:home(l, now) + look * V3(d * 0.12 * len, 0.62 * len, -0.75 * len)
	end
	local function shaken(now: number): Vector3
		local w = hill(now, shake - 0.05, shake + 0.08, off - 0.05, off + 0.1)
		return hold(now) + look * V3(0.26 * len * w * sin(24 * (now - shake)), 0.1 * len * w * sin(24 * (now - shake) + 1), 0)
	end
	k:paw(l, ready - 0.05, off + 0.5, { { hit - 0.18, goal + look * V3(0, TOP + 0.45 * len, 0.1 * len), -0.2 }, { hit, goal + V3(0, TOP - 0.3, 0), 0, hit = true }, { hit + 0.12, goal + V3(0, 0.9, 0), 0 }, { up, goal + V3(0, 0.9, 0), 0 }, { eye, hold, -0.9 }, { shake, shaken, -0.9 }, { off, shaken, -0.9 }, { off + 0.1, hold, -0.7 } })
	k:pose(hit - 0.4, hit - 0.14, hit - 0.08, hit + 0.02, { pitch = 0.07, neck = 0.14, ears = -0.4 })
	k:pose(hit - 0.04, hit + 0.06, up - 0.1, up + 0.1, { pitch = -0.05, neck = -0.1, lift = -0.03, tail = 0.5, ears = 0.4 })
	o.load(hit - 0.01, hit + 0.12, 90, 91, FLAT, FLAT)
	o.gasp(hit + 0.02, 1.3)
	k:cue(hit, "thud", 1)
	k:pose(up, eye, shake - 0.1, shake + 0.1, { neck = -0.12, look = -0.35 * d, tilt = 0.4 * d, ears = 0.7, jaw = -0.25 }) -- это что на лапе?
	k:curve(shake - 0.05, off + 0.2, "roll", function(now: number): number
		return 0.05 * sin(24 * (now - shake) + 0.6) * hill(now, shake - 0.05, shake + 0.1, off, off + 0.2)
	end)
	k:pose(shake - 0.05, shake + 0.1, off, off + 0.25, { ears = -0.7, shut = 0.8, neck = 0.1, tail = 0.8 })
	k:cue(shake + 0.05, "peck", 0.6)
	k:cue(shake + 0.33 * calm, "peck", 0.6)
	-- Блин: на снегу, на подошве, в полёте.
	local foot = if l.bones[3] ~= "" then l.bones[3] else l.bones[2]
	local home = k.rig.nodes[k.rig.index[foot]].home
	local sole = V3(0, -home.Y, if home.Z > l.a.Z - 0.5 * l.toe then -0.4 * l.toe else 0)
	local hang = CF(0, -TOP * (1 - FLAT) + 0.15, 0) -- под подошвой
	local thin = V3(1 + 0.4 * FLAT, 1 - FLAT, 1 + 0.4 * FLAT)
	local gone: CFrame? = nil
	o.held = function(now: number): (CFrame?, Vector3?)
		if now <= up - 0.02 or now >= land then
			return nil, nil
		elseif now < off then
			local w = ease((now - up + 0.02) / 0.12)
			local bone = Touch.bone(k, foot)
			local at = CFrame.identity:Lerp(bone * CF(sole) * k.thing.Rotation * hang, w)
			gone = at
			return CF(at.Position / thin) * at.Rotation, thin
		elseif gone then
			local at = Touch.arc(gone :: CFrame, CFrame.identity, time, (now - off) / time, 1)
			return CF(at.Position / thin) * at.Rotation, thin
		end
		return nil, nil
	end
	k:cue(land, "thud", 0.5)
	o.gasp(land, 0.35)
	k:look(off + 0.1, "thing", 1)
	k:pose(land, land + 0.15, pop - 0.1, pop + 0.05, { neck = -0.2, ears = 0.5, tilt = -0.25 * d, slide = -0.02 })
	o.loads[1][3], o.loads[1][4] = pop, pop + 0.07
	o.pop(pop, 1.3)
	k:pose(pop, pop + 0.08, pop + 0.3, pop + 0.6, { neck = 0.24, ears = 1, jaw = -0.5, tail = 1, flash = 0.6, spread = 0.7, slide = 0.05 })
	k:look(pop + 0.5, "owner", 0.8)
	k:finish(pop + 0.25 - 0.3 * (k.hurry or 0))
	return Bow.done(k)
end

-- Троим выросшим пуф становится шапкой: стебель хвоста, корона, макушка видны из-за тела с любой стороны. at: где сидит дно пуфа, в осях кости.
local HAT = {
	candy_kraken = { bone = "Crown", at = V3(0, 4.7, 0.2) },
	frost_mammoth = { bone = "Head", at = V3(0, 8.4, -1.1) },
	candy_baku = { bone = "Tail3", at = V3(-0.2, 5.9, -1.6) },
} :: { [string]: { bone: string, at: Vector3 } }

-- Поворот пуфа по его верху: вокруг себя он круглый.
local function lean(up: Vector3): CFrame
	return CFrame.fromRotationBetweenVectors(Vector3.yAxis, up)
end

-- Прихлопнул, пуф прилип, подкинул, и пуф сел на него самого. Кракен косится на свою вторую корону и стряхивает. Мамонт замер, кланяется, и пуф съезжает по хоботу.
-- Баку пуф потерял: ищет слева, справа, а он пищит на завитке хвоста; хвост кидает его через спину на место.
local function hat(k: any): any
	k.again = true
	local o = pouf(k)
	local own = HAT[k.s]
	local d, h = k.dir, k.h
	local tent, baku, mammoth = k.kind == "tent", k.s == "candy_baku", k.s == "frost_mammoth"
	local tool = if tent then (if d > 0 then "tentAR" else "tentAL") else "trunk"
	local goal = V3(o.c.X, 0, o.c.Z)
	local t = min(0.6 * k:notice(true), 0.2)
	local function spot(a: number): (number, number)
		return Acts.stand(k, tool, V3(goal.X, TOP - 0.5, goal.Z), a, TOP, 0.84)
	end
	local yaw = if baku then Bow.aside(k, 0.9, spot, 1.9) else 0
	d = k.dir
	local x, z = spot(yaw)
	local look = A(0, yaw, 0)
	local ready = Acts.walk(k, t, x, z, 1, 0.8, yaw)
	local calm = 1 - 0.38 * (k.hurry or 0)
	local hit = ready + 0.45 * calm
	local up = hit + 0.24
	local toss = up + 0.45 * calm
	local fly = if baku then 0.62 else 0.46
	local on = toss + fly
	local off = on + (if baku then 1.6 else 1.3) * (1 - 0.18 * (k.hurry or 0))
	local fall = if mammoth then 0.8 else if baku then 0.66 else 0.52
	local land = off + fall
	-- Хобот или щупальце: над пуфом, вниз, прилип, вверх сбоку, кинул.
	local tip = k:tip(tool)
	local function high(now: number): Vector3
		local w = ease((now - toss + 0.16) / 0.2)
		return k.path(now).at * V3(d * (0.55 - 0.2 * w) * h, (0.8 + 0.22 * w) * h, if tent then -0.1 * h else tip.Z + 0.12 * h)
	end
	k:touch(tool, ready - 0.1, hit, toss + 0.04, toss + 0.5, function(now: number): Vector3
		local up1 = goal + look * V3(0, TOP + 0.25 * h, 0.05 * h)
		local down1 = goal + V3(0, TOP * (1 - o.sag(now)) - 0.4, 0)
		return up1:Lerp(down1, ease((now - hit + 0.18) / 0.18)):Lerp(high(now), ease((now - up) / (toss - up - 0.08)))
	end, 1.4)
	k:pose(hit - 0.4, hit - 0.14, hit - 0.08, hit + 0.02, { pitch = 0.07, neck = 0.14, ears = -0.4 })
	k:pose(hit - 0.04, hit + 0.06, up - 0.06, up + 0.14, { pitch = -0.05, neck = -0.1, lift = -0.03, tail = 0.4, ears = 0.4 })
	o.load(hit - 0.01, hit + 0.1, up, up + 0.3, 0.55, 0.55)
	o.gasp(hit + 0.02, 0.9)
	k:cue(hit, "thud", 0.8)
	k:pose(up, up + 0.2, toss - 0.1, toss + 0.1, { neck = 0.1, tilt = 0.3 * d, ears = 0.7, jaw = -0.2, chestY = -0.2 * d })
	k:pose(toss - 0.14, toss, toss + 0.08, toss + 0.35, { lift = 0.02, neck = 0.2, ears = -0.5 }) -- оп!
	k:cue(toss, "gust", 0.8)
	-- Сел: пискнул, просел.
	o.load(on - 0.02, on + 0.07, on + 0.12, on + 0.4, 0.5, 0.5)
	o.gasp(on, 0.45)
	k:cue(on, "thud", 0.45)
	if baku then
		k:pose(on - 0.02, on + 0.08, on + 0.16, on + 0.45, { tail = -0.35, lift = -0.02 }) -- хвост просел под ним
		k:look(up + 0.1, "", 0)
		-- Ищет: слева, справа.
		local mid = (on + off) / 2
		k:pose(on - 0.1, on + 0.25, mid - 0.2, mid + 0.02, { look = -0.75 * d, neck = -0.22, ears = 0.8, tilt = -0.15 * d })
		k:pose(mid - 0.12, mid + 0.18, off - 0.35, off - 0.12, { look = 0.75 * d, neck = -0.22, ears = 0.8, tilt = 0.15 * d })
		k:curve(on + 0.3, off - 0.2, "whip", function(now: number): number -- а он на хвосте, и хвост виляет
			return 0.22 * sin(9 * (now - on)) * hill(now, on + 0.3, on + 0.5, off - 0.4, off - 0.2)
		end)
		k:cue(mid, "voice", 0.5)
		k:pose(off - 0.34, off - 0.12, off - 0.08, off + 0.02, { tail = -0.5, slide = 0.01 }) -- замах
		k:pose(off - 0.06, off + 0.06, off + 0.16, off + 0.5, { tail = 0.9, lift = 0.015, neck = 0.1, ears = -0.6 })
	else
		k:look(on - 0.1, "", 0)
		k:pose(on - 0.02, on + 0.07, on + 0.14, on + 0.36, { neck = -0.12, lift = -0.03, shut = 0.9, ears = -0.7 }) -- ой
		k:pose(on + 0.2, on + 0.42, off - 0.3, off - 0.12, { neck = 0.16, look = 0.3 * d, ears = 0.6, jaw = -0.2, shut = 0 }) -- косится вверх
		k:curve(on + 0.2, off - 0.1, "tilt", function(now: number): number -- держит равновесие
			return 0.13 * sin(7.5 * (now - on)) * hill(now, on + 0.2, on + 0.4, off - 0.3, off - 0.1)
		end)
		local pip = on + 0.55 * (off - on)
		table.insert(o.hits, { pip, 0.16 })
		o.gasp(pip, 0.25)
		if mammoth then
			k:pose(off - 0.2, off + 0.1, off + 0.42, off + 0.8, { neck = -0.34, pitch = -0.06, ears = 0.7, shut = 0.4 }) -- поклон, и он поехал
			k:touch("trunk", off - 0.16, off + 0.22, land, land + 0.5, function(now: number): Vector3
				return goal + look * V3(0, 0.9 + 2.4 * ease((land - now) / 0.4), 0.8 + 0.8 * RIM * ease((now - land + 0.25) / 0.2))
			end, 1.2)
		else
			k:curve(off - 0.34, off + 0.2, "roll", function(now: number): number
				return 0.075 * sin(26 * (now - off)) * hill(now, off - 0.34, off - 0.22, off - 0.02, off + 0.2)
			end)
			k:pose(off - 0.1, off + 0.03, off + 0.1, off + 0.4, { neck = -0.2, pitch = -0.05, shut = 0.8, tail = 0.5 })
			k:cue(off - 0.3, "peck", 0.6)
		end
	end
	k:cue(off, if mammoth then "wood" else "gust", 0.6)
	-- Где он сам.
	local foot = k.touches[1]
	local gone: CFrame? = nil
	local pin = CF(foot.tip)
	local function hand(): CFrame
		local at = Touch.bone(k, foot.bone) * pin
		return CF(at.Position - V3(0, TOP - 0.5, 0))
	end
	local function head(): CFrame
		local bone = Touch.bone(k, own.bone)
		return CF((bone * CF(own.at)).Position) * lean(bone.UpVector)
	end
	local slope = { { "Head", V3(0, 4.6, -5.4), V3(0, 0.8, -0.6) }, { "Trunk1", V3(0, 0.6, -2.6), V3(0, 0.35, -0.94) }, { "Trunk3", V3(0, 0, -1.9), V3(0, 0.35, -0.94) } }
	local function rail(u: number): CFrame -- по лбу и хоботу
		local list = { head() }
		for _, q in slope do
			local bone = Touch.bone(k, q[1] :: string)
			table.insert(list, CF((bone * CF(q[2] :: Vector3)).Position) * lean(bone:VectorToWorldSpace((q[3] :: Vector3).Unit)))
		end
		table.insert(list, CFrame.identity)
		local n = clamp(u, 0, 0.999) * (#list - 1)
		local i = math.floor(n) + 1
		local w = n - i + 1
		local a, b = list[max(1, i - 1)].Position, list[min(#list, i + 2)].Position
		local p, q = list[i].Position, list[i + 1].Position
		local at = 0.5 * (2 * p + (q - a) * w + (2 * a - 5 * p + 4 * q - b) * w * w + (3 * p - a - 3 * q + b) * w * w * w)
		return CF(at) * list[i].Rotation:Lerp(list[i + 1].Rotation, w)
	end
	o.held = function(now: number): (CFrame?, Vector3?)
		if now <= up - 0.02 or now >= land then
			return nil, nil
		end
		local at
		if now < toss then
			at = CFrame.identity:Lerp(hand(), ease((now - up + 0.02) / 0.12))
			gone = at
		elseif now < on then
			at = Touch.arc(gone or hand(), head(), fly, (now - toss) / fly, if baku then -1 else 1)
		elseif now < off then
			at = head()
			gone = at
		elseif mammoth then
			local u = (now - off) / fall
			at = rail(u * (0.45 + 0.55 * u))
		else
			at = Touch.arc(gone or head(), CFrame.identity, fall, (now - off) / fall, 1)
		end
		local s = o.sag(now)
		local size = V3(1 + 0.4 * s, 1 - s, 1 + 0.4 * s)
		return CF(at.Position / size) * at.Rotation, size
	end
	-- Дома: пфф, и сам себя взбил.
	o.load(land - 0.01, land + 0.07, land + 0.14, land + 0.4, 0.45, 0.45)
	o.gasp(land, 0.7)
	k:cue(land, "thud", 0.5)
	k:look(land - 0.2, "thing", 0.9)
	k:pose(land, land + 0.12, land + 0.35, land + 0.6, { neck = 0.22, ears = 1, jaw = -0.4, tail = 0.7 })
	k:look(land + 0.4, "owner", 0.9)
	k:finish(land + (if baku then 0.2 else 0.35) - 0.35 * (k.hurry or 0))
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Любимец
---------------------------------------------------------------------------
-- Король йети: почесал бороду, прицелился задом, сел, а пуфа нет. Озирается. Встал: блин! Взял двумя пальцами, виновато надул ртом, как шарик, поставил на место и похлопал.
local function king(k: any): any
	local dir, h = k.dir, k.h
	local p, yaw = chair(k, k.body.back * 1.15)
	local sits = Kit.free(k.info, p.X, p.Z, yaw) and not k.big and not k.tight -- времени мало: сразу к пуфу, без присесть
	k.again = sits
	local o = pouf(k)
	-- Где стоит с пуфом в руках: вполоборота к калитке, чтобы видно было и морду, и пуф. С той стороны, что ближе.
	local far = (if k.big then 0.58 else 0.79) * h
	local gate = Kit.face(k.info.spot.Rotation:Inverse() * V3(0, 0, 1))
	local frame, turned, best
	local from = if sits then p else V3()
	for _, w in { 1, -1, 1.3, -1.3, 1.6, -1.6, 2, -2, 2.4, -2.4, 2.8, -2.8, 0.85, -0.85 } do
		if abs(w) < 1 and not k.tight then -- почти спиной к калитке встаёт, только если до другого места не успеть
			break
		end
		local q = V3(o.c.X, 0, o.c.Z) + A(0, gate + w, 0) * V3(0, 0, far)
		local cost = (q - from).Magnitude + 0.35 * h * abs(w)
		local near = (q - from).Magnitude < 1.9 * k.body.speed and q.Magnitude < 1.7 * k.body.speed -- туда и домой успеет дойти
		if near and (not best or cost < best) and Kit.free(k.info, q.X, q.Z, gate + w) then
			frame, turned, best = CF(q) * A(0, gate + w, 0), gate + w, cost
		end
	end
	if not frame then -- тесно: со своего места
		frame, turned, far = CF(o.c.X, 0, min(0, o.c.Z + far)), 0, min(-o.c.Z, far)
	end
	k.straight = true
	k:look(0, "thing", 0.95)
	k:pose(0, 0.2, 0.35, 0.6, { neck = -0.14, tilt = 0.25 * dir, ears = 0.4 })
	local ready, was = 0.15, 0
	if sits then
		was = yaw
		local a = k:go(0.15, p.X, p.Z, yaw, 1.45)
		k:look(a - 0.45, "thing", 0.7)
		k:look(a, "", 0)
		local down, c = sit(k, o, a, if (k.hurry or 0) >= 1 then 0.8 else 1.2, 0.43 * k.body.back)
		k:snow(down, p, 4, 1.4)
		k:pose(down, down + 0.1, down + 0.2, down + 0.4, { neck = -0.16, lift = -0.02, jaw = -0.4 })
		k:pose(down + 0.25, down + 0.5, down + 0.65, down + 0.85, { look = 0.9 * dir, neck = 0.1, tilt = 0.3 * dir }) -- а где?
		k:pose(down + 0.65, down + 0.9, c - 0.1, c + 0.15, { look = -0.9 * dir, neck = 0.1, tilt = -0.3 * dir })
		table.insert(o.hits, { down + 0.95, 0.09 })
		o.gasp(down + 0.95, 0.25) -- пискнуло под ним: а, вот он
		k:cue(c + 0.3, "yip", 0.5)
		ready = c + 0.35
	end
	turned = was - (was - turned + pi) % (2 * pi) + pi -- короткой дорогой
	local up = k:go(ready, frame.X, frame.Z, turned, 1.45)
	if not sits then -- выросшему пуф с пуговицу: нажал пальцем, а он пых
		local hit = up + 0.5
		local s = if dir > 0 then 1 else -1
		k:swing(if s > 0 then "armR" else "armL", k:front(s), up - 0.15, hit + 0.75, { { hit - 0.16, function(): Vector3
			return frame * V3(0.05 * h * s, 0.3 * h, -far + 0.03 * h)
		end }, { hit, function(): Vector3
			return frame * V3(0, TOP + 0.1, -far)
		end, hit = true }, { hit + 0.12, function(): Vector3
			return frame * V3(0, TOP * (1 - FLAT) + 0.1, -far)
		end }, { hit + 0.4, function(): Vector3
			return frame * V3(0.08 * h * s, 0.22 * h, -far + 0.05 * h)
		end } })
		k:pose(hit - 0.3, hit - 0.05, hit + 0.1, hit + 0.35, { pitch = -0.16, lift = -0.04, neck = 0.05, tilt = 0.2 * dir })
		o.load(hit, hit + 0.12, 90, 91, FLAT, FLAT)
		o.gasp(hit + 0.02, 1.2)
		k:cue(hit, "thud", 0.5)
		k:pose(hit + 0.08, hit + 0.2, hit + 0.4, hit + 0.6, { neck = 0.16, jaw = -0.5, flash = 0.5 }) -- ой
		k:look(hit + 0.45, "owner", 0.8) -- никто не видел?
		up = hit + 0.95
	end
	k:look(up - 0.2, "thing", 1)
	k:look(up + 0.3, "", 0)
	local grab, lift = up + 0.36, up + 0.86
	local puffs = if (k.hurry or 0) >= 1 then 2 else 3
	local full = lift + 0.1 + puffs * 0.46
	local set = full + 0.42
	local function size(t: number): number -- сколько в нём воздуха: блин, потом полный
		local s = 1 - FLAT
		for i = 1, puffs do
			s += FLAT / puffs * ease((t - lift - 0.1 - 0.46 * (i - 1) - 0.18) / 0.2)
		end
		return s
	end
	-- Где дно пуфа в осях зверя: со снега к губам. w: поднят, дном к морде.
	local function hold(t: number): (Vector3, number)
		local w = ease((t - grab) / (lift - grab)) * (1 - ease((t - full - 0.02) / (set - full - 0.02)))
		return V3(0, 0, -far):Lerp(V3(0, 0.44 * h, -0.8 * h), w) + V3(0, 0, -1.5 * sin(pi * w)), w
	end
	o.loads[1][3], o.loads[1][4], o.loads[1][6] = grab, grab + 0.02, FLAT
	k:cue(grab, "peck", 0.5)
	k:cue(up - 0.1, "yip", 0.4) -- нашёл
	local back = k.thing:Inverse()
	local yawed = k.thing.Rotation
	o.held = function(t: number): (CFrame?, Vector3?)
		if t <= grab or t >= set then
			return nil, nil
		end
		local at, w = hold(t)
		local s = size(t)
		local fat = V3(1 + 0.4 * (1 - s), s, 1 + 0.4 * (1 - s))
		local world = back * frame * CF(at) * A(-1.4 * w + 0.05 * w * sin(9 * t), 0, 0) * frame.Rotation:Inverse() * yawed
		return CF(world.Position / fat) * world.Rotation, fat
	end
	local arm = if dir > 0 then "armR" else "armL"
	for _, name in { "armL", "armR" } do
		local s = if name == "armR" then 1 else -1
		local function rim(t: number): Vector3
			local at, w = hold(t)
			local r = 3.1 * (1 + 0.4 * (1 - size(t)))
			return frame * (at + V3(s * r, 0.4 + 0.3 * w, 0.6 - 0.8 * w))
		end
		k:swing(name, k:front(s), up - 0.05, set + (if name == arm then 0.2 else 0.4), { { grab, rim }, { set, rim } })
	end
	k:pose(up - 0.1, grab - 0.02, grab + 0.05, lift, { pitch = if k.big then -0.12 else -0.24, lift = -0.06, neck = 0.1, hinge = -1 }) -- наклонился
	k:pose(grab, lift, full, set, { pitch = 0.16, hinge = -1 })
	for i = 1, puffs do -- набрал воздуха, дунул
		local at = lift + 0.1 + 0.46 * (i - 1)
		k:pose(at - 0.14, at + 0.08, at + 0.14, at + 0.22, { neck = 0.12, chest = 0.1, jaw = -0.45, ears = 0.3 })
		k:pose(at + 0.14, at + 0.22, at + 0.34, at + 0.44, { neck = -0.12, chest = -0.05, jaw = -0.12, shut = 1 })
		k:cue(at + 0.2, "voice", 0.5 + 0.2 * i)
	end
	k:pose(full, set - 0.05, set + 0.05, set + 0.4, { pitch = -0.24, lift = -0.06, neck = 0.1, hinge = -1 })
	table.insert(o.hits, { set, 0.12 })
	k:cue(set, "thud", 0.5)
	local floor = V3(o.c.X, 0, o.c.Z)
	-- Похлопал: всё целое.
	local palm = k:front(if dir > 0 then 1 else -1)
	local first = set + 0.62
	local function pat(high: number): (number) -> Vector3
		return function(t: number): Vector3
			return floor + frame.Rotation * V3(dir * 0.8, 0, 0.8) + V3(0, TOP * (1 - o.sag(t)) + 0.1 + high * h, 0)
		end
	end
	k:swing(arm, palm, set + 0.2, first + 0.75, { { first - 0.12, pat(0.22) }, { first, pat(0), hit = true }, { first + 0.18, pat(0.16) }, { first + 0.34, pat(0), hit = true }, { first + 0.5, pat(0.12) } })
	for i = 0, 1 do
		local at = first + 0.34 * i
		table.insert(o.hits, { at, 0.09 })
		o.gasp(at, 0.15)
	end
	k:look(first + 0.3, "owner", 0.95)
	k:pose(first + 0.3, first + 0.5, first + 0.75, first + 1.05, { tilt = 0.3 * dir, neck = 0.12, shut = 0.6, ears = -0.4 }) -- никто не видел?
	k:finish(first + (if k.tight then 0.36 else 0.5))
	return Bow.done(k)
end

return {
	puff = Bow.hurry(function(k: any): any
		k.hint = { cue = "voice", power = 0.4, at = k:at(0, TOP, 0), kind = "sugar", count = 6, move = function(u: number): (CFrame, Vector3?) -- вздохнул сам: пых
			local s = sin(15 * u) * (1 - u) ^ 2
			return CFrame.identity, V3(1 + 0.08 * s, 1 - 0.17 * s, 1 + 0.08 * s)
		end }
		k.more = function(a: number, z: number) -- пудра в шерсти
			Acts.shed(k, a, z, "sugar", 6)
		end
		k:early(0.2)
		if k.fan then
			local scene = king(k)
			if scene then
				return scene
			end
		end
		if k.big and HAT[k.s] and not k.tight then
			return hat(k)
		end
		if k.air then
			return if k.kind == "fly" and not k.big and k.body.w < 7 and k.h < 13 and TOP - 0.3 - k:now("belly").Y > -k:room() * 0.9 then belly(k) else press(k)
		end
		if not k.big and max(k.foot.half, 0.8 * k.foot.wide) < 4.4 and k.h < 17 then
			return lounge(k)
		end
		if k.kind ~= "bird" and k.s ~= "prism_mantis" then
			local _, behind, _, under = Touch.perch(k, SEAT, if SPIKY[k.s] then 1e9 else SITS)
			local front = if SPIKY[k.s] then max(under, k.foot.back + 3.1) else behind - 1.2 -- шипастый встаёт перед пуфом, а садясь, подаётся назад
			local p, yaw = chair(k, front)
			local turn = pi / k.body.whirl * 1.25 / 1.3 + 0.25 + pi * max(0.34, 0.8 / k.body.whirl)
			if turn + 4.2 < 1.12 * k.full and Kit.free(k.info, p.X, p.Z, yaw) and Kit.free(k.info, p.X * 0.5, p.Z * 0.5, yaw * 0.5) then
				return cushion(k, p, yaw, if SPIKY[k.s] then front - under else nil)
			end
		end
		return if k.big and #k.legs >= 4 and not k.tight then sticky(k) else press(k) -- прилип, но не успеет вернуться: просто надавил
	end),
}
