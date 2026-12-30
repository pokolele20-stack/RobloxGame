--!nonstrict
-- Лёг, шлёпнулся, сел, повалялся: туловище по-настоящему на опоре (Touch.lay), ноги разложены вокруг, а не согнуты под ним. a..b ложится, c..d встаёт.
local Kit = require(script.Parent.Kit)
local Touch = require(script.Parent.Touch)
local V3 = Vector3.new
local max, min, sin, clamp = math.max, math.min, math.sin, math.clamp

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
-- На спину через бок side: разомлел, корпус качается с боку на бок, ноги болтаются каждая сама по себе. Последний качок сильнее, с него и перекатывается на лапы.
Lie.SWAY = 5.2
function Lie.back(k: any, a: number, b: number, c: number, d: number, side: number, tip: number?)
	local body = k.rig.nodes[k.rig.index.Body].home
	Touch.lay(k, a, b, c, d, function(t: number): Vector3
		local w = clamp((t - b) * 3, 0, 1) * clamp((c - t) * 4, 0, 1)
		local last = Kit.hill(t, c - 0.6, c - 0.32, c - 0.2, c + 0.1)
		return V3((tip or 0) + 0.06 * w * sin(3.1 * (t - b)), 0, side * (3 + 0.5 * w * (1 - last) * sin(Lie.SWAY * (t - b)) + 0.5 * last))
	end, function(l: any, t: number, _: number, now: CFrame): Vector3?
		-- Согнуты и раскинуты: у каждой свой ритм, передние лениво гребут, задние подёргиваются.
		local n = (if l.front then 0 else 2) + (if l.side > 0 then 0 else 1)
		local w = (3.4 + 0.9 * n) * (t - a) + 1.9 * n
		local kick = max(0, sin(1.7 * (t - a) + 2.3 * n)) ^ 3 * sin(17 * (t - a))
		local out = l.side * (0.4 + 0.2 * sin(0.8 * w + n)) * k.len
		local along = (if l.front then -0.12 else 0.2) * k.len + 0.3 * k.len * sin(w) + 0.14 * k.len * kick
		return now * (V3(l.a.X, 0, l.a.Z):Lerp(V3(l.a.X, body.Y, l.a.Z), 0.46 + 0.26 * sin(1.3 * w + 2 * n)) + V3(out, 0, along))
	end, function(l: any, t: number): number
		return 0.5 * sin(4.3 * t + 2 * l.side + (if l.front then 1 else 0)) -- кисти висят
	end, "ball")
	-- Рога и хвост длиннее спинных шипов и держали бы спину на весу: она опускается до самой опоры (или приподнимается, если утонула), голову и хвост сцена уводит вверх.
	local trunk = Touch.skin(k, nil, "^[BCH][ouh][dem]") -- Body, Chest, Hump
	local sink, seen = 0, nil :: number?
	local each, over = k.each, k.over
	k.each = function(t: number)
		if each then
			each(t)
		end
		if seen and t > seen then
			local dt = min(t - seen, 0.05)
			if t > b - 0.1 and t < c then
				trunk.fresh()
				local y = 1e9
				for _, p in trunk.list do
					y = min(y, p.Y - k:top(p.X, p.Z))
				end
				sink = clamp(sink + (y - 0.03) * min(1, 14 * dt), -0.1 * k.h, 0.2 * k.h)
			else
				sink *= math.exp(-9 * dt)
			end
		end
		seen = t
	end
	k.over = function(t: number, p: any)
		if over then
			over(t, p)
		end
		p.at -= V3(0, sink, 0)
	end
	-- Переваливаясь через бок, отталкивается: туловище приподнято, пока под ним проходят лапы.
	local before = k.over
	k.over = function(t: number, p: any)
		if before then
			before(t, p)
		end
		local w = Kit.hill(t, a, b, c, d)
		p.at += V3(0, 4 * w * (1 - w) * (if t < c then 0.11 else 0.14) * k.h, 0)
	end
	-- Переваливается с толчка: ногам нижнего бока нужно место, иначе они уходят в снег.
	local before = k.over
	k.over = function(t: number, p: any)
		if before then
			before(t, p)
		end
		for _, q in { { a, b }, { c, d } } do
			local u = (t - q[1]) / (q[2] - q[1])
			if u > 0 and u < 1 then
				p.at += V3(0, 0.09 * k.h * sin(math.pi * u) ^ 2, 0)
			end
		end
	end
end
return Lie
