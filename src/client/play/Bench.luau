--!nonstrict
-- Мохнатая скамейка: повернулся, сел задом на сиденье, и подлокотники-лапы его обняли. Подошёл сбоку или сзади: положил голову, лапа чешет за ухом, задняя нога сама молотит снег.
-- Выросший с любой стороны поворачивается, пятится и садится: скамейка сплющилась, лапы машут по бокам, а он доволен. Встал, она вскочила и отряхнулась. Феникс садится на спинку, и лапы держат его за ноги, чтобы не улетел. Цилинь сперва кланяется и садится осторожно, кладёт голову на подлокотник и засыпает.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Lanes = require(script.Parent.Lanes)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, exp, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.exp, math.clamp
local hill = Kit.hill
local SEAT, BACK, BIG = 1.5, 4, 0.6 -- сиденье, верх спинки, смятая под большим

local function sofa(k: any): any
	local o: any = { body = Acts.thing(k, "Body"), hugs = {}, pats = {}, waves = {}, flat = {}, pulls = {}, strokes = {} }
	table.insert(o.body.layers, function(t: number): (CFrame, Vector3)
		local s = 0
		for _, q in o.flat do -- смята, потом вскакивает
			s += q[4] * (hill(t, q[1], q[2], q[3], q[3] + 0.12) + 0.5 * Kit.ring(t, q[3] + 0.12, -1, 17, 5))
		end
		local up = 0
		for _, q in o.pulls do -- тянется вверх за рвущимся
			up += 0.13 * hill(t, q[1], q[2], q[3], q[4])
		end
		return CFrame.identity, V3(1 + 0.12 * s - 0.4 * up, 1 - s + up, 1 + 0.12 * s - 0.4 * up)
	end)
	for i, side in { 1, -1 } do -- Arm1 справа по оси вещи, Arm2 слева
		k:toy("Arm" .. i, function(t: number): (CFrame, Vector3?)
			local hug, up, out, sink, grow = 0, 0, 0, 0, 0
			for _, q in o.hugs do -- обняла: лапа заходит внутрь и похлопывает
				local w = q[5] * hill(t, q[1], q[2], q[3], q[4])
				hug += w * (0.85 + 0.12 * sin(8 * (t - q[2]) + i))
			end
			for _, q in o.pats do -- чешет: { с, по, какая, вверх, внутрь }
				if q[3] == 0 or q[3] == side then
					local w = hill(t, q[1], q[1] + 0.3, q[2] - 0.25, q[2])
					up += w * (q[4] + 0.28 * sin(17 * (t - q[1])))
					hug += w * q[5]
				end
			end
			for _, q in o.strokes do -- гладит спящего: { с, накрыла, с какой секунды просто лежит, убрала, какая, вверх, наружу, рост }
				if q[5] == side then
					local w = hill(t, q[1], q[1] + 0.45, q[4] - 0.35, q[4])
					local pet = hill(t, q[2], q[2] + 0.3, q[3] - 0.3, q[3])
					up += w * (q[6] + 0.32 * pet * sin(4.6 * (t - q[2])) + 0.04 * sin(2.6 * t))
					out += w * (q[7] - 0.12 * pet * math.cos(4.6 * (t - q[2])))
					grow += w * q[8]
				end
			end
			for _, q in o.waves do -- машут из-под севшего
				local w = hill(t, q[1], q[1] + 0.12, q[2] - 0.2, q[2])
				out += w * (0.5 + 0.35 * sin(15 * (t - q[1]) + i * 1.5))
				up += w * 0.6
				grow += w * (q[3] or 0)
			end
			for _, q in o.flat do
				sink += q[4] * hill(t, q[1], q[2], q[3], q[3] + 0.12)
			end
			return CF(0, -1.9 * sink, 0) * A(0, side * (hug - out), 0) * A(up, 0, 0), Vector3.one * (1 + grow)
		end)
	end
	function o.squash(a: number, c: number, amp: number) -- сели в a, встали в c
		table.insert(o.flat, { a - 0.03, a + 0.07, c, amp })
		k:cue(a, "thud", 0.4 + amp)
		Touch.burst(k, a, k:at(0, SEAT, -0.8), "fluff", math.floor(5 + 14 * amp), 1 + amp)
	end
	return o
end
-- Куда ставить место зверя, чтобы круп оказался на сиденье: точка и поворот мордой от спинки.
local function seat(k: any, behind: number): (Vector3, number)
	local f = k.thing.LookVector
	local yaw = Kit.face(f)
	local p = k:at(0, 0, 0) + f * (behind + (if k.big then -1 else 0.35))
	if yaw * k.dir < 0 and abs(yaw) > 2.8 then
		yaw += 2 * pi * k.dir
	end
	return V3(p.X, 0, p.Z), yaw
end
-- Большой задними лапами на скамейку не лезет: место перед ней, а садясь, подастся назад. f: куда смотрит сидя.
local function before(k: any, p: Vector3, yaw: number, f: Vector3): (Vector3?, number) -- второе: сколько не хватило
	if not k.big or k.air then
		return nil, 0
	end
	local c = k:at(0, 0, 0)
	local edge = 3.2 + 3.1 * abs(f:Dot(k.thing.RightVector))
	local off = max(0, edge + k.foot.back - (p - V3(c.X, 0, c.Z)):Dot(f))
	local want = off
	while off > 0 and not Kit.free(k.info, p.X + f.X * off, p.Z + f.Z * off, yaw) do
		off = max(0, off - 0.5)
	end
	return if off > 0 then p + f * off else nil, want - off
end
-- Прыжок большого с разворотом: тем выше, чем больше повернуть.
local function crouch(k: any, t: number) -- в приседе хвосты и хобот не упираются в снег: иначе они поднимают зверя с лап
	k:pose(t, t + 0.2, t + k.body.sink, t + k.body.sink + 0.25, if k.s == "frost_mammoth" then { lift = 0.12, neck = 0.45, head = 0.3 } else { lift = if k.s == "prism_mantis" then 0.16 else 0.1, neck = 0.1, tail = -0.8 })
end
-- Большой приземляется: пока гасит удар, шерсть и колени не достают до снега, иначе они поднимают его с лап.
local function shaggy(k: any, on: number)
	if k.big then
		local set = k.body.set
		local many = #k.legs > 4 -- тараск: колени уходили под снег ещё в полёте, поднимается заранее и встаёт ровно, без крена разворота
		if many then
			k:pose(on - 0.45, on - 0.12, on, on + 0.15, { roll = -0.3 * k.dir })
		end
		k:pose(on - (if many then 0.2 else 0), on + (if many then 0 else 0.35 * set), on + 0.45 * set, on + 0.85 * set, if many then { lift = 0.2, pitch = 0.2 } else { lift = if k.s == "frost_mammoth" then 0.12 else 0.1 })
	end
end
local function flip(turn: number): number
	return 1.4 + 0.9 * abs(turn)
end
-- Сколько большому переступать и поворачиваться до этого места.
local function takes(k: any, far: number, turn: number, rate: number): number
	return max(0.6, far / (k.body.speed * 0.62 * rate) * 1.25, abs(turn) / (k.body.whirl * rate) * 1.25)
end
-- Куда сесть большому (behind: где у сидящего низ), подойдя с любой стороны: от скамейки мордой туда, откуда пришёл, а тесно, так вбок. Возвращает место сидя, поворот, место стоя и темп; nil: дела не хватит или негде.
local function throne(k: any, behind: number, t: number): (Vector3?, number, Vector3, number)
	local c = k:at(0, 0, 0) * V3(1, 0, 1)
	local home = -c.Unit
	-- Лучше шагом, чем прыжком, и просторно, чем впритык: впритык брюхо ложится на скамейку и поднимает его с лап.
	local best, cost: any = nil, 1e9
	for i, turn in { 0, 0.5, -0.5, 1, -1, 1.5, -1.5 } do
		local f = A(0, turn, 0) * home
		for _, d in { k.dir, -k.dir } do
			local yaw = Kit.face(f)
			if yaw * d < 0 then
				if abs(yaw) < 2 then
					continue
				end
				yaw += 2 * pi * d
			end
			local p = c + f * behind
			local far, lack = before(k, p, yaw, f)
			local q = far or p
			local pace = 0 -- шагом не успеть: развернётся прыжком
			for _, rate in if k.kind == "bird" or k.kind == "hop" then {} else { 1, 0.85 } do
				if t + 2 * takes(k, q.Magnitude, yaw, rate) + 2.05 + 0.01 * k.h <= k.full - Lanes.REST then
					pace = rate
				end
			end
			local own = 0.1 * i + 0.3 * abs(yaw) + 4 * lack + (if pace == 0 then 2 else 0)
			if own < cost and Kit.free(k.info, p.X, p.Z, yaw) and Kit.free(k.info, q.X * 0.5, q.Z * 0.5, yaw * 0.5) then
				best, cost = { p, yaw, q, pace }, own
			end
		end
	end
	if best then
		return best[1], best[2], best[3], best[4]
	end
	return nil, 0, c, 1
end
-- Повернулся спиной и сел. Возвращает, когда сел.
local function turn(k: any, t: number, p: Vector3, yaw: number, pace: number?): number
	k:pose(t, t + 0.25, t + 0.7, t + 1, { neck = 0.08, tail = 0.9, ears = 0.3 })
	local rate = (if k.big then 0.85 else 1.1) * (1 + (if k.big then 0.1 else 0.4) * (k.hurry or 0))
	if k.air then
		k:wait(t)
		local on = t + max(0.9, 0.3 * abs(yaw))
		k:glide(on, p.X, 1.2, p.Z, yaw)
		return on
	elseif pace ~= 0 and (k.kind == "bird" or k.kind == "hop") then -- лёгким проще перепорхнуть, повернувшись на снегу
		local s = k:spin(t, 0, 0, yaw)
		return k:leap(s, p.X, p.Z, 0, 0.6 + 0.04 * k.h, yaw)
	end
	if k.big then -- большому перебирать ногами дольше: k:go в спешке ускорил бы шаг
		if pace == 0 then
			k:cue(t + 0.1, "yip", 0.5)
			crouch(k, t)
			local on = k:leap(t, p.X, p.Z, 0, flip(yaw), yaw)
			shaggy(k, on)
			k:cue(on, "thud", 1.2)
			k:snow(on, V3(p.X, 0, p.Z), 1.2 + 0.08 * k.h, 1)
			return on + k.body.set
		end
		k:wait(t)
		local s = k:last()
		local time = takes(k, p.Magnitude, yaw, pace or rate)
		table.insert(k.stops, { s[1] + time, p.X, p.Z, y = 0, yaw = yaw })
		return s[1] + time
	end
	return k:go(t, p.X, p.Z, yaw, rate)
end
local function home(k: any, t: number, pace: number?): number
	local s = k:last()
	local to = 2 * pi * math.round(s.yaw / (2 * pi))
	if abs(s.yaw) > 0.1 and abs(s.yaw) <= pi + 0.1 then
		to = if s.yaw * k.dir > 0 and abs(s.yaw) > 2.8 then 2 * pi * k.dir else 0
	end
	if k.air then
		k:wait(t)
		local on = max(t, s[1]) + max(0.9, 0.3 * abs(to - s.yaw))
		k:glide(on, 0, 0, 0, to)
		return on
	end
	k:wait(t)
	s = k:last()
	local rate = (if k.big then 0.85 else 1.1) * (1 + (if k.big then 0.1 else 0.4) * (k.hurry or 0))
	if pace == 0 then
		crouch(k, t)
		local on = k:leap(t, 0, 0, 0, flip(to - s.yaw), to)
		shaggy(k, on)
		k:cue(on, "thud", 1)
		k:snow(on, Vector3.zero, 1 + 0.08 * k.h, 0.9)
		return on + k.body.set -- сперва гасит приземление, потом поворачивается: иначе его дёргает
	end
	rate = pace or rate
	local far = V3(s[2], 0, s[3]).Magnitude
	local time = max(0.4, far / (k.body.speed * 0.62 * rate) * 1.25, abs(to - s.yaw) / (k.body.whirl * rate) * 1.25)
	table.insert(k.stops, { s[1] + time, 0, 0, y = 0, yaw = to })
	return s[1] + time
end
-- Уселся: сидит с a до c, скамейка обнимает.
local function sit(k: any, o: any, a: number, long: number, to: Vector3?): (number, number)
	local slow = k.big and k.s == "grove_tortoise" -- панцирь тяжёлый: опускается дольше и дугой, иначе плюхается рывком
	local down = a + 0.35 + 0.01 * k.h + (if slow then 0.3 else 0)
	local c = down + long
	local squash = if k.big then 0.8 else clamp(0.02 * k.h, 0.1, 0.3)
	local high = if k.big then BIG else SEAT * (1 - squash)
	if k.air then
		local s = k:last()
		local y = high - k:tip("belly").Y
		k:glide(down, s[2], y, s[3], s.yaw)
		k:wait(c)
		k:pose(a, down, c, c + 0.3, { pitch = 0.12, neck = 0.06, beat = 0.15, arms = -0.5, tail = 0.5 })
	else
		local up = c + (if k.big then 0.55 else 0.4)
		Lie.perch(k, a, down, c, up, high, if k.big then 1e9 else 1.6)
		if k.s == "prism_mantis" then -- его ноги сами до опоры не гнутся: разводит их и поднимает, иначе кончики уходят в снег
			k:raw(function(now: number, own: { [string]: Vector3 })
				local w = hill(now, a, down - 0.1, c, up)
				own.Spine1 = (own.Spine1 or Vector3.zero) + V3(-0.45 * w, 0, 0) -- хвост начинается ниже сиденья: подбирает его
				for name, much in { LegB = 1.2, LegC = 1.8 } do
					own[name .. "L1"] = V3(0, 0, -much * w)
					own[name .. "R1"] = V3(0, 0, much * w)
				end
			end)
		end
		if k.big then -- садится и встаёт дугой: длинным задним ногам нужно место, иначе колени и ступни уходят под снег
			local before = k.over
			k.over = function(t: number, p: any)
				if before then
					before(t, p)
				end
				local w = hill(t, a, down, c, up)
				p.at += V3(0, 4 * w * (1 - w) * (if t >= c then 0.1 elseif #k.legs > 4 then 0.09 elseif slow then 0.12 else 0.03) * k.h, 0)
			end
			if k.s == "spirit_stag" then -- зритель вошёл, когда олень уже сидит: опору под бёдрами Touch находит не сразу, до тех пор олень поднят заранее, иначе его подбрасывает
				local each, over, since = k.each, k.over, nil :: number?
				k.each = function(t: number)
					since = since or t
					if each then
						each(t)
					end
				end
				k.over = function(t: number, p: any)
					over(t, p)
					if (since or t) > a then
						p.at += V3(0, 0.12 * k.h * min(1, 3 * hill(t, a, down, c, up)) * (1 - Kit.ease(clamp((t - (since or t)) / 0.5, 0, 1))), 0)
					end
				end
			end
		end
		k:pose(a, down, c, up - 0.05, { tail = if k.big then -0.8 else 0.9, ears = 0.3, spread = if k.big then 1.3 else 0 })
		if to then
			local s = k:last()
			k:wait(a)
			table.insert(k.stops, { down, to.X, to.Z, y = 0, yaw = s.yaw }) -- пятится плавно: юз трогался бы рывком
			k:wait(c)
			table.insert(k.stops, { up, s[2], s[3], y = 0, yaw = s.yaw })
		end
		k:wait(up)
	end
	o.squash(down, c + 0.1, squash)
	return down, c
end

-- Спереди: сел, обняли, млеет.
local function rest(k: any, o: any, t: number, p: Vector3, yaw: number): number
	local d = k.dir
	local out = if k.s == "storm_wolf" then p + A(0, yaw, 0) * V3(0, 0, -1.4) else p -- у волка таз далеко сзади: встаёт ближе к зрителю и пятится, садясь, иначе задние лапы заходят на сиденье и подбрасывают его
	local a = turn(k, t, out, yaw)
	local down, c = sit(k, o, a, 1.5 + k.extra, if out ~= p then p else nil)
	table.insert(o.hugs, { down + 0.1, down + 0.4, c - 0.1, c + 0.2, if k.kind == "bird" or k.kind == "hop" or k.kind == "low" then 1 else 0.6 })
	k:pose(down, down + 0.12, down + 0.3, down + 0.5, { neck = 0.22, ears = 0.9, jaw = -0.3, arms = 0.5 }) -- ой, обняли
	k:pose(down + 0.4, down + 0.75, c - 0.35, c - 0.05, { neck = 0.12, tilt = 0.4 * d, shut = 1, ears = -0.3, jaw = -0.12 }) -- растаял
	k:curve(down + 0.4, c, "roll", function(now: number): number
		return 0.09 * d * sin(3.6 * (now - down)) * hill(now, down + 0.4, down + 0.7, c - 0.3, c)
	end)
	k:curve(down + 0.4, c, "whip", function(now: number): number
		return 0.7 * sin(5 * (now - down)) * hill(now, down + 0.4, down + 0.7, c - 0.3, c)
	end)
	Lanes.live(k, down + 0.05, c, 8, { chest = 0.1, neck = 0.12, look = 0.2, arms = 0.35, tilt = 0.12 })
	k:cue(down + 0.7, "yip", 0.4)
	k:pose(c - 0.1, c + 0.15, c + 0.35, c + 0.7, { neck = 0.24, chest = 0.08, ears = 0.6, arms = 0.4 })
	return home(k, c + 0.4)
end
-- Шутка: подлокотник щекочет. Терпит, терпит, хохочет и вылетает.
local function tickle(k: any, o: any, t: number, p: Vector3, yaw: number): number
	local d = k.dir
	local a = turn(k, t, p, yaw)
	local down, c = sit(k, o, a, 1.45 + min(k.extra, 1.2))
	table.insert(o.pats, { down + 0.3, c, 0, 0.2, 0.6 })
	k:pose(down + 0.25, down + 0.4, down + 0.6, down + 0.75, { neck = 0.2, ears = 0.8, look = 0.6 * d, jaw = 0 })
	k:pose(down + 0.65, down + 0.85, c, c + 0.2, { neck = 0.3, jaw = -0.8, shut = 1, ears = -0.5, arms = 1, tail = 1 })
	k:curve(down + 0.65, c, "roll", function(now: number): number
		return 0.16 * sin(19 * (now - down)) * hill(now, down + 0.65, down + 0.85, c - 0.05, c)
	end)
	k:curve(down + 0.65, c, "tilt", function(now: number): number
		return 0.3 * sin(19 * (now - down) + 1) * hill(now, down + 0.65, down + 0.85, c - 0.05, c)
	end)
	for q = down + 0.7, c - 0.1, 0.28 do
		k:cue(q, "yip", 0.6)
	end
	return home(k, c + 0.4)
end
-- Большой: попятился, сел, и скамейки нет. Лапы машут по бокам, он оглянулся на одну, на другую и разомлел. Встал, она вскочила и отряхнулась.
local function crush(k: any, o: any, t: number, p: Vector3, yaw: number, q: Vector3, pace: number): number
	local d = k.dir
	local a = turn(k, t, q, yaw, pace)
	local one = if pace == 0 then k.body.sink + k.body.set + math.sqrt(8 * flip(yaw) / Kit.G) else takes(k, q.Magnitude, yaw, pace)
	k:pose(a - 0.3, a - 0.05, a + 0.1, a + 0.35, { look = 0.8 * d, neck = 0.12, ears = 0.5 }) -- оглянулся, куда садится
	local down, c = sit(k, o, a, max(0.8, k.full - Lanes.REST - 0.95 - 0.01 * k.h - one - a), p)
	table.insert(o.waves, { down + 0.05, c + 0.1, clamp(0.1 * k.info.body.w, 0.7, 1.8) }) -- из-под широкого лапы тянутся дальше
	k:cue(down, "thud", 1.4)
	k:snow(down, p * 0.6 + k:at(0, 0, 0) * 0.4, 1.6 + 0.1 * k.h, 1.2)
	k:pose(down, down + 0.1, down + 0.2, down + 0.4, { neck = -0.2, lift = -0.02, ears = -0.6, jaw = -0.4 })
	local mid = down + 0.45 + 0.12 * (c - down)
	k:pose(down + 0.2, down + 0.42, mid, mid + 0.25, { look = 0.9 * d, neck = 0.12, tilt = 0.3 * d, ears = 0.7 }) -- кто там машет?
	k:cue(down + 0.45, "yip", 0.5)
	k:pose(mid + 0.05, mid + 0.35, c - 0.25, c, { neck = 0.16, tilt = -0.3 * d, shut = 1, ears = -0.4, jaw = -0.25, arms = 0.5 }) -- хорошо!
	k:curve(mid, c, "tilt", function(now: number): number -- качает головой: корпус на скамейке лежит плотно
		return 0.3 * sin(4.2 * (now - mid)) * hill(now, mid, mid + 0.4, c - 0.3, c)
	end)
	k:curve(mid, c, "whip", function(now: number): number
		return 0.6 * sin(6 * (now - mid)) * hill(now, mid, mid + 0.3, c - 0.2, c)
	end)
	local up = c + 0.25
	k:cue(up, "gust", 0.6)
	Touch.burst(k, up, k:at(0, 2.5, 0), "fluff", 18, 2)
	o.body.lean(up + 0.1, k.thing.RightVector, 0.2, 24, 3)
	k:pose(c, c + 0.2, c + 0.35, c + 0.7, { neck = 0.25, ears = 1 })
	return home(k, c + 0.55, pace)
end
-- Феникс: взлетел на спинку, а лапы скамейки схватили его за ноги. Рвётся в небо, она тянется за ним; сдался, сложил крылья, сел. Отпустили.
local function roost(k: any, o: any, t: number): number
	local d = k.dir
	local f = k.thing.LookVector
	local yaw = Kit.face(f)
	if abs(yaw) > pi / 2 then
		yaw = Kit.face(-f)
	end
	local top = k:at(0, BACK, 0.55)
	local p = V3(top.X, 0, top.Z) - A(0, yaw, 0) * V3(0, 0, k.foot.mid)
	k:pose(t, t + 0.2, t + 0.35, t + 0.5, { lift = -0.06, neck = 0.1, spread = 0.8, tail = 0.5 })
	local on = k:leap(t + 0.3, p.X, p.Z, BACK - 0.15, 1.4 + 0.07 * k.h, yaw)
	k:cue(on, "thud", 0.5)
	o.body.press(on, on + 0.1, if k.big then 0.12 else 0.06, 0.05)
	Touch.burst(k, on, top, "fluff", 8, 1.2)
	local tries = 2 + math.floor(k.extra / 0.95)
	local first = on + 0.5
	local calm = first + 0.95 * tries
	local off = calm + 0.75
	table.insert(o.pats, { on + 0.1, off, 0, 1.75, 0.75 })
	k:pose(on, on + 0.15, on + 0.3, on + 0.5, { neck = -0.25, tilt = 0.4 * d, ears = 0.8, spread = 0.4 }) -- кто меня держит?
	for i = 0, tries - 1 do
		local a = first + 0.95 * i
		k:cue(a + 0.1, "gust", 0.6)
		k:pose(a, a + 0.3, a + 0.55, a + 0.85, { lift = if k.big then 0 else 0.13, spread = 1.5, neck = 0.35, chest = 0.12, tail = 0.8, jaw = -0.5, slide = 0.03 })
		k:curve(a, a + 0.75, "beat", function(now: number): number
			return 1.1 * sin(17 * (now - a)) * hill(now, a, a + 0.12, a + 0.55, a + 0.75)
		end)
		table.insert(o.pulls, { a, a + 0.32, a + 0.5, a + 0.8 })
		o.body.lean(a + 0.62, k.thing.RightVector * (if i % 2 == 0 then d else -d), 0.03, 20, 5)
	end
	k:cue(calm + 0.1, "yip", 0.6)
	k:pose(calm, calm + 0.25, off - 0.1, off + 0.1, { lift = -0.07, neck = -0.05, shut = 1, tilt = 0.35 * d, ears = -0.4, spread = 0.1, tail = 0.3 }) -- ладно, посижу
	k:cue(off + 0.05, "toss", 0.5)
	local back = k:leap(off + 0.02, 0, 0, 0, 1.6 + 0.07 * k.h, 0)
	k:pose(off, off + 0.2, back - 0.1, back + 0.3, { spread = 1.3, beat = 0.8, neck = 0.2 })
	o.body.lean(off + 0.1, k.thing.LookVector, 0.12, 20, 4)
	return back + 0.1
end
-- Сбоку и сзади: голова на подлокотник или на спинку, лапа скамейки чешет, задняя нога молотит снег.
local function nuzzle(k: any, o: any, t: number, side: number): number
	local d = k.dir
	local goal = if side == 0 then k:at(2.7 * d, BACK - 0.2, 0.3) else k:at(3.9 * side, 2.95, -0.2)
	local dir = V3(-goal.X, 0, goal.Z * 0) -- морда по прямой к вещи
	local _ = dir
	local point = if k:has("trunk") then "trunk" elseif k.s == "spirit_stag" then "nose" else "chin" -- у оленя подбородок над самой шеей: до скамейки шея складывалась рывком
	local tip = k:tip(point)
	if k.legs[1] and not k.air then -- выше, чем встав на задние, не достать: трётся о спинку или о бок
		local most = tip.Y + (if k.kind == "low" then 0.24 * k.h else 0.38 * max(2, k.foot.back - tip.Z)) -- низкие на задние не встают: трутся щекой
		if goal.Y > most then
			goal = if side == 0 then k:at(2.7 * d, most, 2) else k:at(4.5 * side, most, 0.2)
		end
	end
	local low = tip.Y + 0.25 * k.h < goal.Y -- невысокому до спинки не достать: встаёт на задние
	local a = t
	local yaw = Kit.face(goal * V3(1, 0, 1))
	yaw = Kit.free(k.info, 0, 0, yaw) and yaw or 0
	local gx, gz = k:stand(point, goal, yaw, 0.96)
	local far = V3(gx, 0, gz).Magnitude
	local s = min(1, (if k.air then 12 else 6) / max(0.1, far))
	local function clear(): boolean -- передние лапы на снегу, а не на скамейке
		for _, l in k.legs do
			local q = V3(gx * s, 0, gz * s) + A(0, yaw, 0) * V3(l.a.X, 0, l.a.Z - (if k.big then 0.4 else 0.25) * k.len)
			if not k.air and l.front and k:top(q.X, q.Z) > 0.4 then
				return false
			end
		end
		return true
	end
	while s > 0 and not (Kit.free(k.info, gx * s, gz * s, yaw) and clear()) do -- сколько пускает двор
		s = if s > 0.06 then s - 0.06 else 0
	end
	gx, gz = gx * s, gz * s
	k:wait(t)
	if k.air then
		a = t + 0.7
		k:glide(a, gx, max(0, goal.Y - tip.Y), gz, yaw)
	else
		a = k:go(t, gx, gz, yaw, 0.9)
	end
	if k.big then -- голова тяжелее скамейки: бух, она сплющилась и машет лапами. Поднял, осмотрел с одного бока, и ещё раз
		local first = a + 0.45 + 0.03 * k.h
		local left = k.full - Lanes.REST - 0.9 - first -- на всё дело: стоять после него нечего
		local n = max(2, math.floor(left / 1.8))
		local each = clamp(left / n, 1.7, 2.3)
		local down, bow, push = -0.05, -0.06, 0
		local horns, chin, low = 0.22, 0.05, 0
		if k.s == "yeti_king" then -- рога шире головы: качнёт сильно, и рог в снегу
			horns, chin, low = 0.05, 0.5, 0.35
		end
		if far * (1 - s) > 9 then -- двор не дал подойти: тянется всем телом
			down, bow, push = -0.12, -0.24, 0.08
		end
		local wind = #k.legs > 4 or k.air or k.s == "phoenix" or k.s == "inferno_dragon" or k.s == "magma_therizino" or k.s == "prism_mantis" -- парящему до земли не нагнуться: дует, скамейка жмурится и машет лапами
		for i = 0, n - 1 do
			local s = if i % 2 == 0 then d else -d
			local hit = first + each * i
			local up = hit + 0.55 * each
			if wind then
				k:cue(hit - 0.03, "gust", 1)
				k:pose(hit - 0.6, hit - 0.2, hit - 0.12, hit, { chest = 0.12, neck = 0.16, jaw = -0.2, slide = 0.03, tail = 0.4 })
				k:pose(hit - 0.1, hit + 0.04, up - 0.2, up + 0.1, { chest = -0.08, neck = -0.12, jaw = -0.8, ears = 0.7, tail = 0.2 })
				for q = 0, 3 do
					Touch.burst(k, hit + 0.13 * q, goal * 0.8 + V3(0, 0.4, 0), "snow", 6, 2)
				end
				o.squash(hit, up, 0.25)
				table.insert(o.waves, { hit + 0.05, up + 0.05 })
				o.body.lean(hit, goal * V3(1, 0, 1), 0.12, 14, 3)
				k:pose(up + 0.05, up + 0.25, up + 0.4, up + 0.6, { neck = 0.2, look = 0.5 * s, tilt = 0.5 * s, ears = 0.8, roll = 0.08 * s })
				k:cue(up + 0.1, "yip", 0.5)
				if not k.air then -- вдохнул, откинувшись, и выдохнул всем корпусом
					local g = if #k.legs > 4 then 0 elseif k.s == "prism_mantis" then 0.4 else 1
					k:pose(hit - 0.75, hit - 0.25, hit - 0.15, hit, { pitch = 0.16 * g, neck = 0.2 * g, slide = -0.04 * g, spread = 0.3 })
					k:pose(hit - 0.12, hit + 0.06, up - 0.25, up + 0.15, { pitch = -0.16 * g, neck = -0.24 * g, lift = -0.03 * g, slide = 0.04 * g, spread = 0.5 })
				end
				if k.air then -- набрал воздуху, отплывая вверх, и нырнул к ней с выдохом; самого отдало назад
					local q = k:last()
					local x, z, y = gx, gz, max(0, goal.Y - tip.Y)
					local back = 1 + 0.4 * k.h / max(1, V3(gx - goal.X, 0, gz - goal.Z).Magnitude)
					k:glide(max(q[1] + 0.2, hit - 0.35), goal.X + (x - goal.X) * back, y + 0.28 * k.h, goal.Z + (z - goal.Z) * back, yaw)
					k:glide(hit + 0.05, x, y, z, yaw)
					k:glide(up, goal.X + (x - goal.X) * back, y + 0.05 * k.h, goal.Z + (z - goal.Z) * back, yaw)
				end
				continue
			end
			-- Давит подбородком всё сильнее: три рывка, под каждым скамейка скрипнула и просела; между ними вдох, и плечи поднимаются.
			local gap = (up - hit - 0.24) / 3
			local function force(now: number): number
				local p = 0
				for j = 0, 2 do
					local u = now - hit - 0.2 - gap * j
					p += (Kit.ease(u / 0.08) + Kit.ring(u, 0.04, 0.35, 24, 9)) / 3
				end
				return p
			end
			local across = A(0, yaw, 0) * V3(0.075 * k.h, 0, 0) -- и ёрзает подбородком поперёк, с каждым рывком в другую сторону
			local function rub(now: number): number
				local x = 0
				for j = 0, 2 do
					x += (if j == 0 then 1 else 2) * (if j % 2 == 0 then s else -s) * Kit.ease((now - hit - 0.2 - gap * j) / (0.55 * gap))
				end
				return x * hill(now, hit, hit + 0.1, up - 0.1, up + 0.1)
			end
			local function breath(now: number): number -- вдохнул к рывку, выдохнул с ним
				local u = (now - hit - 0.2) / gap % 1
				return (if u < 0.3 then 1 - Kit.ease(u / 0.3) else Kit.ease((u - 0.3) / 0.7)) * hill(now, hit + 0.1, hit + 0.2, up - 0.12, up)
			end
			k:touch(point, hit - 0.55, hit - 0, up, up + 0.55, function(now: number): Vector3
				local p = V3(goal.X, goal.Y * (1 - 0.3 * hill(now, hit - 0.03, hit + 0.1, up, up + 0.12)) + chin + (if k.s == "yeti_king" then 0.08 elseif k.s == "celestial_qilin" then 0.03 else 0.04) * k.h * (1 - force(now)), goal.Z)
				return p + across * rub(now)
			end, 0.9)
			o.squash(hit, up, 0.15)
			for j = 0, 2 do
				local q = hit + 0.2 + gap * j
				table.insert(o.flat, { q, q + 0.07, up, 0.1 })
				o.body.lean(q, across.Unit * (if j % 2 == 0 then s else -s), 0.06, 16, 5)
				k:cue(q, "creak", 0.35 + 0.15 * j)
			end
			k:curve(hit + 0.1, up, "chest", function(now: number): number
				return 0.3 * breath(now)
			end)
			k:curve(hit, up + 0.1, "chestY", function(now: number): number -- налегает то одним плечом, то другим
				return -0.16 * rub(now)
			end)
			k:curve(hit + 0.1, up, "lift", function(now: number): number
				return 0.02 * breath(now) - 0.01 * force(now) * hill(now, hit, hit + 0.1, up - 0.12, up)
			end)
			k:curve(hit + 0.1, up, "roll", function(now: number): number
				return 0.02 * s * sin(pi * (now - hit - 0.1) / gap) * hill(now, hit + 0.1, hit + 0.25, up - 0.15, up)
			end)
			if k.s == "yeti_king" then -- косится на неё из-под брови и постукивает пальцами по снегу
				k:curve(hit + 0.2, up, "look", function(now: number): number
					return 0.12 * sin(5 * (now - hit - 0.2)) * hill(now, hit + 0.2, hit + 0.4, up - 0.15, up)
				end)
				k:raw(function(now: number, own: { [string]: Vector3 })
					local w = hill(now, hit + 0.15, hit + 0.25, up - 0.1, up)
					if w > 0 then
						for j, finger in { "D", "C", "B", "A" } do
							local tap = max(0, sin(13 * (now - hit) - 0.8 * j)) * w
							own["Fingers" .. finger .. "L"] = V3(-0.55 * tap, 0, 0)
							own["Fingers" .. finger .. "R"] = V3(-0.55 * tap, 0, 0)
						end
						local l, r = V3((if s > 0 then -0.85 else 0.35) * w, 0, 0), V3((if s > 0 then 0.35 else -0.85) * w, 0, 0) -- один глаз прищурил
						own.LidL, own.LidR, own.BrowL, own.BrowR = l, r, l, r
					end
				end)
				for q = hit + 0.3, up - 0.15, 2 * pi / 13 do
					k:cue(q, "thud", 0.15)
				end
			end
			table.insert(o.waves, { hit + 0.05, up + 0.05 })
			k:cue(hit, "thud", 1)
			k:snow(hit, V3(goal.X, 0, goal.Z), 1.2 + 0.05 * k.h, 0.8)
			k:pose(hit - 0.5, hit - 0.25, hit - 0.15, hit, { neck = 0.3, tail = 0.6 })
			k:pose(hit, hit + 0.1, up - 0.1, up + 0.15, { lift = down, pitch = bow, slide = push, neck = low, shut = if k.s == "yeti_king" then 0 else 1, ears = -0.6, tail = 1 })
			k:curve(hit + 0.1, up, "tilt", function(now: number): number
				return horns * sin(9 * (now - hit)) * hill(now, hit + 0.1, hit + 0.3, up - 0.15, up)
			end)
			k:curve(hit + 0.1, up, "whip", function(now: number): number
				return sin(9 * (now - hit)) * hill(now, hit + 0.1, hit + 0.3, up - 0.15, up)
			end)
			k:pose(up + 0.05, up + 0.25, up + 0.4, up + 0.6, { neck = 0.2, look = 0.5 * s, tilt = 0.5 * s, ears = 0.8, roll = 0.08 * s })
			k:cue(up + 0.1, "yip", 0.5)
		end
		return home(k, first + each * n - 0.25)
	end
	local on = a + 0.4 + (if k.big then 0.03 * k.h else 0) -- большой голове дальше ехать
	local c = on + 1.6 + k.extra
	if low and not k.air then
		local lift = clamp((goal.Y - tip.Y) / max(2, k.foot.back - tip.Z), 0.1, 0.7)
		k:pose(a, on, c, c + 0.35, { pitch = lift, hinge = -1 })
		for _, l in k.legs do
			if l.front and #k.legs > 2 then
				local function lean(now: number): Vector3
					local p = k:home(l, now)
					return V3(p.X, min(goal.Y - 0.5, (k.foot.back - l.a.Z) * sin(lift) + 0.2 * k.len), p.Z - 0.1 * k.len)
				end
				k:paw(l, a, c + 0.35, { { on, lean, -0.6 }, { c, lean, -0.6 } })
			end
		end
	end
	k:touch(point, a, on, c, c + 0.35, goal + V3(0, 0.05, 0), 0.9)
	o.body.press(on, c + 0.1, if k.big then 0.16 else 0.07, 0.15)
	k:cue(on, "thud", 0.3)
	Lanes.live(k, on - 0.12, on + 0.7, 9, { chest = 0.1, roll = 0.05, slide = 0.03, chestY = 0.12, whip = 0.6 }) -- пристраивается щекой
	local from, to = on + 0.25, c + 0.05
	table.insert(o.pats, { from, to, if side == 0 then d else side, if side == 0 then 1.9 else 1.35, if side == 0 then 0.55 else 0.25 })
	k:pose(on, on + 0.35, c - 0.15, c + 0.2, { shut = 1, ears = -0.5, jaw = -0.25, tail = 0.8, tilt = 0.18 * d })
	k:curve(from, to, "tilt", function(now: number): number
		return 0.2 * sin(11 * (now - from)) * hill(now, from, from + 0.3, to - 0.25, to)
	end)
	k:curve(from, to, "slide", function(now: number): number -- трётся всем телом
		return 0.035 * sin(5.5 * (now - from)) * hill(now, from, from + 0.3, to - 0.25, to)
	end)
	k:curve(from, to, "whip", function(now: number): number
		return 0.9 * sin(9 * (now - from)) * hill(now, from, from + 0.3, to - 0.25, to)
	end)
	local leg
	for _, l in k.legs do
		if not l.front and l.side == -d and #k.legs > 2 then
			leg = l
		end
	end
	if leg then -- чешут за ухом: нога сама
		local s, e = from + 0.35, to - 0.15
		local function thump(now: number): Vector3
			return k:home(leg, now) + V3(0.2 * leg.side * k.len, 0.75 * k.len * max(0, sin(17 * (now - s))), -0.2 * k.len)
		end
		k:paw(leg, s, e + 0.2, { { s + 0.08, thump, -0.3 }, { e, thump, -0.3 } })
		for q = s + 2 * pi / 17, e, 2 * pi / 17 do
			k:cue(q, "thud", 0.25)
			Touch.burst(k, q, function(now: number): Vector3
				return k:home(leg, now) + V3(0.12 * leg.side * k.len, 0.2, -0.15 * k.len)
			end, "snow", 7, 1.5)
		end
		k:curve(s, e, "roll", function(now: number): number
			return (0.07 + 0.03 * sin(17 * (now - s))) * d * hill(now, s, s + 0.2, e - 0.2, e)
		end)
	elseif k.kind == "bird" then
		k:curve(from, to, "beat", function(now: number): number
			return 0.5 * abs(sin(10 * (now - from))) * hill(now, from, from + 0.3, to - 0.25, to)
		end)
	end
	k:cue(from + 0.5, "yip", 0.4)
	k:pose(c, c + 0.25, c + 0.45, c + 0.75, { neck = 0.2, ears = 0.6, tail = 0.8 })
	return home(k, c + 0.35)
end
local BOW = 0.85 -- сколько длится первый поклон
-- Цилинь: поклон, осторожно сел, голова на лапу скамейки, задремал. Уходя, поправил её носом.
local function qilin(k: any, o: any, p: Vector3, yaw: number, q: Vector3, pace: number): number
	local d = k.dir
	k:look(0, "thing", 0.8)
	k:pose(0.1, 0.4, 0.62, 0.9, { pitch = -0.2, neck = -0.22, tail = 0.4, ears = 0.4 })
	k.again = true -- не успевает домой: поклоны короче, сон тот же
	local bow = if k.tight then 0.45 else BOW
	local a = turn(k, bow, q, yaw, pace)
	local back = if pace == 0 then k.body.sink + k.body.set + math.sqrt(8 * flip(yaw) / Kit.G) else takes(k, q.Magnitude, yaw, pace)
	k:pose(a - 0.1, a + 0.15, a + 0.3, a + 0.6, { look = 0.8 * d, neck = 0.1, ears = 0.5 }) -- оглянулся: не придавлю?
	local down, c = sit(k, o, a + 0.25, max(1.4, k.full - Lanes.REST - a - 0.6 - 0.01 * k.h - 0.55 - back - (if k.tight then 0.3 else 0.7)), p) -- спит, сколько есть времени
	table.insert(o.hugs, { down + 0.3, down + 0.7, c - 0.2, c + 0.15, 0.6 })
	k:pose(down + 0.15, down + 0.75, c - 0.4, c, { look = 0.6 * d, neck = -0.75, head = -0.3, tilt = 0.4 * d, shut = 1, ears = -0.5 }) -- голова на грудь
	Touch.wrap(k, down + 0.1, down + 0.8, c - 0.5, c, d) -- хвост вокруг себя, кончиком к носу
	k:curve(down + 0.6, c - 0.3, "chest", function(now: number): number
		return 0.09 * sin(3.4 * (now - down)) * hill(now, down + 0.6, down + 1, c - 0.6, c - 0.3)
	end)
	for q = down + 0.8, c - 0.4, 0.7 do
		Touch.burst(k, q, k:at(-3.5 * d, 3.2, -1), "note", 2, 1)
	end
	k:pose(c - 0.35, c - 0.1, c + 0.2, c + 0.6, { neck = 0.26, ears = 0.7, chest = 0.08 })
	local e = home(k, c + 0.55, pace)
	k:pose(e, e + 0.3, e + 0.42, e + 0.7, { pitch = -0.16, neck = -0.22, ears = 0.5, slide = 0.02 })
	return e + (if k.tight then 0.3 else 0.7)
end
-- Мелкий цилинь: поклонился, лёг к скамейке боком и свернулся, хвост к носу. Она погладила его лапой и накрыла, качается с ним в такт. Проснулся, поднял голову, поблагодарил носом.
local function beside(k: any, o: any): number?
	local c = k:at(0, 0, 0) * V3(1, 0, 1)
	local u = -c.Unit
	local f, r = k.thing.LookVector, k.thing.RightVector
	local off = 4.9 * abs(u:Dot(r)) + 1.7 * abs(u:Dot(f)) + k.foot.wide + 2 -- облачкам под копытами не наступить на её лапу
	local spot = c + u * off
	local yaw: number? = nil
	for _, d in { k.dir, -k.dir } do
		if not yaw and Kit.free(k.info, spot.X, spot.Z, d * pi / 2) then
			yaw = d * pi / 2
		end
	end
	if not yaw then
		return nil
	end
	local turn = yaw :: number
	local d = if turn > 0 then 1 else -1 -- скамейка у него справа при d > 0
	local arm = if u:Dot(r) >= 0 then 1 else -1
	k:look(0, "thing", 0.8)
	k:pose(0.1, 0.4, 0.62, 0.9, { pitch = -0.2, neck = -0.22, tail = 0.4, ears = 0.4 })
	-- Идёт не спеша, а если дело короткое, живее: выспаться важнее.
	local far = spot.Magnitude
	local side = abs((A(0, turn / 2, 0):VectorToObjectSpace(spot / far)).X)
	local rate, sleep, wait = 0.54, 0, 0
	for _, r in { 0.54, 0.7, 0.85, 1 } do
		rate, wait = r, max(0.4, far / (k.body.speed * 0.62 * r * 1.15) * 1.25, pi / 2 / (k.body.whirl * r * 1.15) * 1.25)
		sleep = k.full - Lanes.REST - 1.1 - wait - 0.75 - 0.6 - BOW - max(0.3, far * (1 + 0.9 * side) / (k.body.speed * 0.62 * r) * 1.25, pi / 2 / (k.body.whirl * r) * 1.25)
		if sleep >= 2 then
			break
		end
	end
	local a = k:go(BOW, spot.X, spot.Z, turn, rate)
	local down = a + 0.6
	local up = max(k.full - Lanes.REST - 1.1 - wait, down + 2.2)
	local wake = up - 0.75
	k:look(a - 0.3, "", 0)
	Touch.lay(k, a, down, up, up + 0.5, function(): Vector3 -- облачка из-под копыт не убрать, он ложится на них: передние вперёд, задние под себя
		return Vector3.zero
	end, function(l: any, now: number): Vector3?
		local out, along = if l.front then 0.2 else 0.6, if l.front then -0.8 else -0.7
		local q = k.path(now).at * V3(l.a.X + out * l.side * k.len, 0, l.a.Z + along * k.len)
		return V3(q.X, k:top(q.X, q.Z) + 0.3, q.Z)
	end, nil, nil, 2.7)
	local side = Touch.wrap(k, a + 0.2, down + 0.6, wake + 0.1, up + 0.3, d) or d
	k:cue(down - 0.05, "thud", 0.4)
	k:snow(down - 0.05, spot, 0.8, 0.5)
	k:pose(a, a + 0.2, a + 0.4, a + 0.7, { look = -0.7 * d, neck = 0.1, ears = 0.6 }) -- глянул на скамейку: можно?
	k:pose(down, down + 0.6, wake, wake + 0.35, { neck = -0.3, look = 1.1 * side, tilt = 0.2 * side, shut = 1, ears = -0.5 })
	local on = down + 0.35
	local calm = min(on + 3.2, wake - 0.8)
	-- Лапа растёт сбоку и смотрит вперёд: до лежащего сбоку отводит её в сторону, до лежащего за спинкой заводит назад, перед сиденьем просто тянет.
	local reach = if u:Dot(f) < -0.7 then { 0.9, 2.0, 0.5 } elseif u:Dot(f) > 0.7 then { 0.6, 0, 0.8 } else { 0.7, 0.7, 0.3 }
	table.insert(o.strokes, { on - 0.35, on, calm, up + 0.1, arm, reach[1], reach[2], reach[3] })
	k:curve(down + 0.5, wake, "chest", function(now: number): number -- дышит, и она качается с ним
		return 0.06 * sin(2.6 * (now - down)) * hill(now, down + 0.5, down + 1, wake - 0.4, wake)
	end)
	k:curve(on, calm, "roll", function(now: number): number -- от каждого поглаживания подаётся боком к ней
		return -0.03 * d * (1 + sin(4.6 * (now - on))) * hill(now, on, on + 0.3, calm - 0.4, calm)
	end)
	for q = on + 0.3, wake - 0.3, 0.85 do
		k:cue(q, "gust", 0.15)
		Touch.burst(k, q, k:at(-1.5 * arm, 4.2, 0), "note", 2, 1)
		o.body.lean(q, r, 0.05 * arm, 4, 1.5)
	end
	local ear = calm + 0.1 -- лапа замерла: ухо дёрнулось, один глаз приоткрылся, она накрыла плотнее
	k:pose(ear, ear + 0.1, ear + 0.2, ear + 0.4, { ears = 1, tilt = 0.15 })
	k:cue(wake, "yip", 0.4)
	k:pose(wake, wake + 0.3, up - 0.15, up + 0.2, { neck = 0.3, head = 0.12, jaw = -0.6, ears = 0.5, look = -0.6 * d }) -- потянулся, зевнул, глянул на неё
	k:wait(up + 0.5)
	local h = home(k, up + 0.5, rate * 1.15)
	k:pose(h - 0.1, h + 0.2, h + 0.35, h + 0.65, { pitch = -0.18, neck = -0.24, ears = 0.5 })
	return h + 0.6
end

return {
	bench = Bow.hurry(Lanes.fit(function(k: any): any
		local o = sofa(k)
		local own = k.fan and k.s == "celestial_qilin"
		local c = k:at(0, 0, 0) * V3(1, 0, 1)
		local f, r = k.thing.LookVector, k.thing.RightVector
		local front, right = f:Dot(-c.Unit), r:Dot(-c.Unit)
		k.straight = true
		local _, behind = Touch.perch(k, if k.big then BIG else SEAT, if k.big then 2.8 else 1.6)
		if k.air then
			behind = 0.45 * k.body.back
		end
		local p, yaw = seat(k, behind)
		local room = front > 0.5 and Kit.free(k.info, p.X, p.Z, yaw) and Kit.free(k.info, p.X * 0.5, p.Z * 0.5, yaw * 0.5)
		local place, turned, stand, pace = nil :: Vector3?, 0, p, 1
		if k.big then -- большому парящему на неё не сесть: хвост уходит в снег. Дуют, а остальные садятся с любой стороны
			room = false
			if not k.air then
				local _, _, _, under = Touch.perch(k, BIG, 1e9)
				place, turned, stand, pace = throne(k, under, if own then BOW + 1.9 else 0.12) -- любимцу ещё поклониться и поспать
			end
		end
		local stop
		if own and not k.big then
			stop = beside(k, o)
		end
		if own and place then
			stop = qilin(k, o, place, turned, stand, pace)
		elseif not stop then
			local t = min(0.3, k:notice(true) * 0.35)
			if k.s == "phoenix" then
				stop = roost(k, o, t)
			elseif place then
				stop = crush(k, o, 0.12, place, turned, stand, pace)
			elseif not room then
				stop = nuzzle(k, o, t, if front < -0.6 or abs(right) < 0.3 then 0 elseif right > 0 then 1 else -1)
			elseif k.joke then
				stop = tickle(k, o, t, p, yaw)
			else
				stop = rest(k, o, t, p, yaw)
			end
		end
		Touch.guard(k)
		if k.air and k.big then
			Touch.aloft(k, 0.3, stop - 0.3)
		end
		Lanes.wings(k)
		Lanes.finish(k, stop)
		return Bow.done(k)
	end)),
}
