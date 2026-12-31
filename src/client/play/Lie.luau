--!nonstrict
-- Лёг, шлёпнулся, сел, повалялся: туловище по-настоящему на опоре (Touch.lay), ноги разложены вокруг, а не согнуты под ним. a..b ложится, c..d встаёт.
local Kit = require(script.Parent.Kit)
local Touch = require(script.Parent.Touch)
local V3 = Vector3.new
local max, min, sin, abs, clamp = math.max, math.min, math.sin, math.abs, math.clamp

local Lie = {}
-- У лежачего таз ниже щиколотки: копыто кладётся набок, чтобы нога не протыкала лёд.
local function flat(l: any, y: number): number
	return math.acos(clamp(0.7 * y / max(0.01, l.a.Y), 0.25, 1))
end
-- Стопа на льду: нога от таза вытянута в сторону dir (оси зверя), почти прямая, иначе колено уходит под лёд.
local function out(k: any, l: any, t: number, body: CFrame, dir: Vector3, share: number): Vector3
	local hip = body * l.h
	local full = share * ((l.l1 or 0.5 * k.len) + (l.l2 or 0.5 * k.len))
	local y = k:top(hip.X, hip.Z)
	local dy = max(0, hip.Y - y - l.a.Y)
	local far = math.sqrt(max(0.05 * full * full, full * full - dy * dy))
	local p = hip + k.path(t).at.Rotation * dir.Unit * far
	return V3(p.X, k:top(p.X, p.Z) + 0.03, p.Z)
end
Lie.out, Lie.flat = out, flat
-- Сел на зад: корпус вверх, задние лапы вперёд по льду, передние машут в воздухе. a..b садится, c..d встаёт.
function Lie.rump(k: any, a: number, b: number, c: number, d: number, tilt: number)
	local len = k.len
	local up: number
	tilt, up = Touch.seat(k, tilt)
	Touch.lay(k, a, b, c, d, function(): Vector3
		return V3(tilt, 0, 0)
	end, function(l: any, t: number, _: number, body: CFrame): Vector3?
		local here = k.path(t).at
		local hip = body * l.h
		if l.front and #k.legs > 2 then
			local p = hip + here.Rotation * V3(l.side * 0.3 * len, (-0.3 + 0.16 * sin(15 * (t - a) + l.side)) * len, -0.62 * len)
			return V3(p.X, max(p.Y, 0.35), p.Z)
		end
		return out(k, l, t, body, V3(l.side * 0.3, 0, -1), 0.86)
	end, function(l: any): number
		return if l.front and #k.legs > 2 then -0.7 else -0.5
	end, nil, up)
end
-- Присел задом на высокое (скамейка): таз на high, задние лапы свесил вперёд, передние стоят на снегу. Возвращает, на сколько круп позади места зверя.
function Lie.perch(k: any, a: number, b: number, c: number, d: number, high: number, wide: number): number
	local tilt, behind, deep = Touch.perch(k, high, wide)
	Touch.lay(k, a, b, c, d, function(): Vector3
		return V3(tilt, 0, 0)
	end, function(l: any, t: number, _: number, body: CFrame): Vector3?
		local hip = body * l.h
		local here = k.path(t).at
		if l.front and #k.legs > 2 then
			local p = here * V3(1.05 * l.a.X, 0, l.a.Z - 0.1 * k.len)
			return V3(p.X, k:top(p.X, p.Z), p.Z)
		end
		local p = out(k, l, t, body, V3(l.side * 0.35, 0, -1), if k.big then 0.96 else 0.8)
		return if p.Y > high - 0.3 then V3(p.X, hip.Y - 0.5 * k.len, p.Z) else p
	end, function(l: any): number
		return if l.front and #k.legs > 2 then 0 else -0.4
	end, nil, deep)
	return behind
end
-- Бёдра находят опору рывком: высоту ведёт пружина, она отстаёт на сотые секунды, зато тяжёлого не дёргает.
function Lie.smooth(k: any, a: number, b: number, stiff: number?)
	local STIFF = stiff or 60
	local each, over = k.each, k.over
	local kept, last = nil :: { number }?, nil :: { number }? -- высота, скорость и секунда прошлого кадра и этого
	k.over = function(t: number, p: any)
		over(t, p)
		if t < a or t > b then
			return
		end
		local y, v = p.at.Y, 0
		local dt = if kept then t - kept[3] else -1
		if kept and dt >= 0 and dt < 0.1 then
			local gap, pull = kept[1] - y, math.exp(-STIFF * dt)
			local go = kept[2] + STIFF * gap
			y, v = y + (gap + go * dt) * pull, (kept[2] - STIFF * go * dt) * pull
			p.at += V3(0, y - p.at.Y, 0)
		end
		last = { y, v, t }
	end
	k.each = function(t: number)
		if each then
			each(t)
		end
		if last and last[3] == t then
			kept = last
		end
	end
end
-- На пузо, лапы врозь звездой. back: все лапы назад, как у пингвина. under: втянул под себя.
function Lie.flop(k: any, a: number, b: number, c: number, d: number, back: boolean?, under: boolean?)
	local nose = Touch.chin(k)
	Touch.lay(k, a, b, c, d, function(): Vector3
		return V3(nose, 0, 0)
	end, function(l: any, t: number, _: number, body: CFrame): Vector3?
		if under then
			local p = k.path(t).at * V3(0.65 * l.a.X, 0, 0.7 * l.a.Z)
			return V3(p.X, k:top(p.X, p.Z) + 0.05, p.Z)
		end
		return out(k, l, t, body, if back then V3(l.side * 0.45, 0, 1) else V3(l.side, 0, if l.front then -0.9 else 0.9), 0.95)
	end, function(l: any, y: number): number
		return if under then 0 else flat(l, y) * (if l.front and not back then -1 else 1)
	end)
end
-- На спину через бок side и обратно. Прыжка нет: туловище всё время катится по опоре, высоту ему задаёт собственная шкура.
-- Встаёт так: качнулся в одну сторону, в другую, перевалился через плечо и бедро, подставил передние лапы, потом задние, и только на них поднялся.
-- Только для низких (kind low): длинноногий поднялся бы раньше, чем достанет лапами до земли.
Lie.SWAY = 5.2
Lie.ROCK = 0.28 -- один качок перед тем, как встать
function Lie.back(k: any, a: number, b: number, c: number, d: number, side: number, tip: number?)
	local home = k.rig.nodes[k.rig.index.Body].home
	local ROCK = Lie.ROCK
	local function step(x: number): number
		x = clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	local function lain(t: number): number -- 0 стоит, 1 на спине
		return if t < b then clamp((t - a) / (b - a), 0, 1) elseif t < c then 1 else clamp(1 - (t - c) / (d - c), 0, 1)
	end
	local function rock(t: number): number
		local u = (t - c) / ROCK + 2
		return if u <= 0 or u >= 2 then 0 elseif u < 1 then -0.3 * sin(math.pi * u) ^ 2 else 0.4 * sin(math.pi * (u - 1))
	end
	local function roll(t: number): number -- поворот вокруг хребта
		local x = (lain(t) - 0.12) / 0.88
		local far = if t < c then step(x) else max(0, x) ^ 1.5
		local w = clamp((t - b) * 3, 0, 1) * clamp((c - 2 * ROCK - t) * 4, 0, 1)
		return 3 * far + rock(t) + 0.5 * w * sin(Lie.SWAY * (t - b))
	end
	local weight: any = nil
	local function turn(t: number): Vector3
		local w = if weight then max(0.02, weight(t)) else 1
		local far = roll(t)
		local w2 = clamp((t - b) * 3, 0, 1) * clamp((c - t) * 4, 0, 1)
		return V3((tip or 0) * clamp(far / 3, 0, 1) + 0.06 * w2 * sin(3.1 * (t - b)), 0, side * far) / w
	end
	-- Катится, а не вертится на месте: лежит чуть в стороне от того места, где стоял.
	local wide = min(0.7 * k.foot.wide, 1.3)
	local function shift(t: number): number
		return -side * wide * clamp(roll(t) / 3, 0, 1)
	end
	-- Своя шкура прошлого кадра в осях туловища; поворот этого кадра известен, значит, известен и её низ.
	local rig = k.rig
	local node = rig.nodes[rig.index.Body]
	-- Лежит на туловище, а на боку и на бёдрах: они у низких шире туловища. Бедро мягкое, немного проминается.
	local parts = { { Touch.skin(k, nil, "^[BCH][ouh][dem]"), 0 }, { Touch.skin(k, nil, "^[LA][er][gm][FB]?[LR]1$"), 0.12 } }
	local function spin(t: number): CFrame
		local v = turn(t) * weight(t)
		return CFrame.fromEulerAnglesYXZ(v.X, v.Y, v.Z)
	end
	local shape: { Vector3 }, hard, hip, turned = {}, 0, 0, CFrame.identity
	local kept: number?, fresh = nil, 0
	local each, root, last, was = k.each, nil :: CFrame?, nil :: CFrame?, 0
	k.each = function(t: number)
		if each then
			each(t)
		end
		if root and weight and t > a and t < d then
			local here = node.world
			-- Touch.skin отдаёт точки в осях двора, уже сдвинутые вслед за местом зверя: возвращает их в оси туловища.
			local now = k.info.pet.at
			local moved = if last and (last.Position - now.Position).Magnitude < 3 then now * last:Inverse() else CFrame.identity
			last = now
			local m = here:Inverse() * moved:Inverse() * k.info.pet.act.base * k.info.spot
			table.clear(shape)
			for i, q in parts do
				q[1].fresh()
				for _, p in q[1].list do
					table.insert(shape, m * p)
				end
				if i == 1 then
					hard = #shape
				end
			end
			hip = here.Position.Y - root.Position.Y
			turned = root.Rotation:Inverse() * here.Rotation * spin(was):Inverse()
		end
		root, was = k.info.pet.at, t
		kept = if #shape > 0 and t > a and t < d then fresh else nil
	end
	local function under(t: number, at: CFrame): number -- на какой высоте место зверя, чтобы туловище лежало на опоре
		local soft = parts[2][2]
		local sum = 0
		for i = -1, 1 do -- гранёное тело перекатывается с ребра на ребро: среднее по соседним мигам без запаздывания
			local m, y = at.Rotation * turned * spin(t + 0.02 * i), -1e9
			for n, p in shape do
				local q = m * p
				y = max(y, k:top(at.X + q.X, at.Z + q.Z) - q.Y - (if n > hard then soft else 0))
			end
			sum += y
		end
		-- Бёдра гнутся от высоты, а высота считается по бёдрам: половина шага за кадр, чтобы не задрожало.
		fresh = sum / 3 - hip
		if kept and abs(fresh - kept) < 1 then
			fresh = kept + (fresh - kept) * (if lain(t) > 0.62 then 0.8 else 0.6)
		end
		local flat = step((lain(t) - 0.45) / 0.2)
		if tip and tip > 0 then -- у чешуйчатого точек шкуры мало: на другом боку спина круглее, чем по ним выходит
			return fresh + k.rig.scale * flat * (0.03 + 0.2 * max(0, roll(t) - 2.7) + 0.2 * (if t < b then Kit.hill(roll(t), 1.7, 2.1, 2.5, 2.9) else 0))
		end
		return fresh - 0.07 * flat -- чуть в ворс
	end
	local base = 0
	local high = if tip and tip > 0 then 0.48 else 0.7 -- чешуйчатый узкий и длинноногий: встаёт с бока позже, иначе повиснет, пока лапы не под ним
	local before = k.over
	k.over = function(t: number, p: any)
		if before then
			before(t, p)
		end
		base = p.at.Position.Y
	end
	weight = Touch.lay(k, a, b, c, d, turn, nil, function(l: any): number
		return 0.4 * l.side
	end, "ball")
	local lay = k.over
	local blind: number?, join: { number }? = nil, nil -- вошёл посреди дела: первые кадры шкуры ещё нет, найденная по ней высота подходит плавно
	k.over = function(t: number, p: any)
		lay(t, p)
		if t <= a or t >= d then
			return
		end
		local r = lain(t)
		p.at += p.at.Rotation * V3(shift(t), 0, 0)
		local up = if #shape > 0 then under(t, p.at) else p.at.Position.Y
		local to = up + (base - up) * step((high - r) / 0.45) -- поднимается уже на лапах
		if #shape == 0 then
			if t > a + 0.1 then
				to += 0.12 * k.h * abs(sin(roll(t))) * step(r / 0.3) -- на боку лежит на бёдрах, они шире туловища
				blind = to
			end
		elseif blind then
			join, blind = { t, blind - to }, nil
		end
		if join then
			to += join[2] * (1 - step((t - join[1]) / 0.18))
		end
		p.at += V3(0, to - p.at.Position.Y, 0)
	end
	k:raw(function(t: number, own: { [string]: Vector3 })
		local lead = Kit.hill(t, c, c + 0.25 * (d - c), c + 0.4 * (d - c), c + 0.75 * (d - c)) -- плечо впереди, бедро за ним
		if lead > 0 then
			own.Chest = (own.Chest or Vector3.zero) + V3(0, 0, -0.22 * side * lead)
		end
	end)
	for _, l in k.legs do
		local list = k.paws[l.name]
		local q = list and list[#list]
		if q and q.from == a then
			local n = (if l.front then 0 else 2) + (if l.side > 0 then 0 else 1)
			local late = (if l.front then 0.66 else 0.54) - (if l.side == side then 0 else 0.2) -- верхняя перешагивает первой, нижняя вытягивается из-под брюха последней
			local function at(t: number): Vector3
				local p = k.path(t).at
				local r = lain(t)
				-- На спине: согнуты и раскинуты, у каждой свой ритм, передние лениво гребут, задние подёргиваются. В перекате прижаты к животу.
				local free = step((r - 0.75) / 0.25)
				local w = (3.4 + 0.9 * n) * (t - a) + 1.9 * n
				local kick = max(0, sin(1.7 * (t - a) + 2.3 * n)) ^ 3 * sin(17 * (t - a))
				local far = free * (l.side * (0.4 + 0.2 * sin(0.8 * w + n)) - 2 * side * rock(t)) - 0.12 * (1 - free) * l.side
				local along = free * ((if l.front then -0.12 else 0.2) + 0.3 * sin(w) + 0.14 * kick)
				local fold = (if l.side == side then 0.72 else 0.3) * (1 - free) + free * (0.46 + 0.26 * sin(1.3 * w + 2 * n))
				local body = p * CFrame.new(home) * spin(t) * CFrame.new(-home)
				local air = body * (V3(l.a.X, 0, l.a.Z):Lerp(V3(l.a.X, home.Y, l.a.Z), fold) + V3(far, 0, along) * k.len)
				local floor = p * V3(l.a.X - shift(t), 0, l.a.Z)
				floor = V3(floor.X, k:top(floor.X, floor.Z), floor.Z)
				local s = step((r - late + 0.12) / 0.16) -- 0 стоит, 1 в воздухе
				local to = floor:Lerp(air, s)
				return V3(to.X, max(to.Y, k:top(to.X, to.Z) + 0.1 * k.len * s), to.Z)
			end
			local set = d - (late - 0.12) * (d - c)
			local tilt = q.points[2][3]
			q.points = { { a, at, 0 }, { b, at, tilt }, { c, at, tilt }, { set, at, 0 }, { d, at, 0 } }
		end
	end
end
return Lie
