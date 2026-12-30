--!nonstrict
-- Вещь чувствует тело: шкура зверя точками (Hull) в осях сцены, гибкий столб, который отъезжает от касания и качается обратно, вещица сверху, искры по секундам.
-- Всё держит своё состояние только внутри step: пропустил кадр или зашёл посреди сцены, пружина сама догонит.
local Art = require(script.Parent.Parent.Art)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Hull = require(script.Parent.Hull)
local Kit = require(script.Parent.Kit)

local CF, V3 = CFrame.new, Vector3.new
local sqrt, min, max, clamp, exp, sin, abs = math.sqrt, math.min, math.max, math.clamp, math.exp, math.sin, math.abs
local G = 85

local Touch = { G = G }

-- Точки шкуры в осях сцены на этот кадр. skip: какие кости не считать (узор имени).
local parsed: { [string]: { [string]: { Vector3 } } } = {}
local function hull(s: string): { [string]: { Vector3 } }
	local own = parsed[s]
	if not own then
		own = {}
		for bone, text in (Hull :: any)[s] or {} do
			local list, n = {}, {}
			for q in string.gmatch(text, "%S+") do
				table.insert(n, tonumber(q) :: number / 10)
			end
			for i = 1, #n, 3 do
				table.insert(list, V3(n[i], n[i + 1], n[i + 2]))
			end
			own[bone] = list
		end
		parsed[s] = own
	end
	return own
end
export type Skin = { list: { Vector3 }, fresh: (around: Vector3?, r: number?, only: boolean?, still: boolean?) -> () }
function Touch.skin(k: any, skip: string?, only: string?, gap: number?): Skin -- gap: у великана точки редки, мяч проваливается между ними: пары дальше gap получают середину
	local rig, info = k.rig, k.info
	local bones = {}
	for bone, list in hull(k.s) do
		if not (skip and string.find(bone, skip)) and (not only or string.find(bone, only)) and rig.index[bone] then
			local more = list
			if gap then
				more = table.clone(list)
				for i = 1, #list do
					for j = i + 1, #list do
						if (list[i] - list[j]).Magnitude * rig.scale > gap then
							table.insert(more, (list[i] + list[j]) / 2)
						end
					end
				end
			end
			table.insert(bones, { rig.nodes[rig.index[bone]], more })
		end
	end
	local out: { Vector3 }, was: CFrame? = {}, nil
	local scale = 0
	local points: { { Vector3 } } = {} -- точки в размере зверя: сцена спрашивает их каждый кадр
	local size: { number } = {}
	local core: { Vector3 }, wide: { number } = {}, {} -- шар, в котором лежат точки кости: середина и радиус
	-- Только кости, чьи точки могут попасть в шар around радиуса r: остальные вещи не касаются. inside: точки вне шара сцене не нужны вовсе, кости отбираются строже.
	local function fresh(around: Vector3?, r: number?, inside: boolean?, still: boolean?) -- still: кости уже этого кадра (зовут после расчёта зверя)
		if rig.scale ~= scale then
			scale = rig.scale
			for i, b in bones do
				points[i] = {}
				size[i] = 0
				for j, p in b[2] do
					points[i][j] = p * scale
					size[i] = max(size[i], p.Magnitude * scale)
				end
				local low, high = points[i][1] or Vector3.zero, points[i][1] or Vector3.zero
				for _, p in points[i] do
					low, high = low:Min(p), high:Max(p)
				end
				core[i], wide[i] = (low + high) / 2, 0.01
				for _, p in points[i] do
					wide[i] = max(wide[i], (p - core[i]).Magnitude + 0.01)
				end
			end
		end
		local root = info.pet.at
		local world = info.pet.act.base * info.spot
		-- Кости с прошлого кадра: тело с тех пор сдвинулось, точки едут вместе с ним.
		local fix = world:Inverse() * (if was and not still and (was.Position - root.Position).Magnitude < 3 then root * was:Inverse() else CFrame.identity)
		was = root
		local n = 0
		for i, b in bones do
			local bone: CFrame = b[1].world
			if around then
				if inside then
					if (fix * (bone * core[i]) - around).Magnitude > (r :: number) + wide[i] then
						continue
					end
				elseif (fix * bone.Position - around).Magnitude > (r :: number) + size[i] then
					continue
				end
			end
			local w = fix * bone
			for _, p in points[i] do
				n += 1
				out[n] = w * p
			end
		end
		for i = #out, n + 1, -1 do
			out[i] = nil
		end
	end
	return { list = out, fresh = fresh }
end

-- Точки шкуры в покое, в осях зверя. skip: какие кости не считать.
function Touch.home(k: any, skip: { string }?): { Vector3 }
	local out = {}
	for bone, list in hull(k.s) do
		local i = k.rig.index[bone]
		for _, q in skip or {} do
			if string.find(bone, q) then
				i = nil
			end
		end
		if i then
			for _, p in list do
				table.insert(out, k.rig.nodes[i].home + p * k.rig.scale)
			end
		end
	end
	return out
end
-- На сколько отодвинуть шар радиуса r от точки from по направлению dir, чтобы голова в покое его не задевала (рога, чёлка, глаза).
function Touch.clear(k: any, from: Vector3, dir: Vector3, r: number, most: number): number
	local far = r
	for bone, list in hull(k.s) do
		local i = k.rig.index[bone]
		if i and not string.find(bone, "Leg") and not string.find(bone, "Wing") and not string.find(bone, "Tail") then
			for _, p in list do
				local q = k.rig.nodes[i].home + p * k.rig.scale - from
				local along = q:Dot(dir)
				local off = q:Dot(q) - along * along
				if off < r * r then
					local need = along + sqrt(r * r - off)
					if need < most then
						far = max(far, need)
					end
				end
			end
		end
	end
	return far
end

-- Самое переднее место тела в покое среди точек ниже top и не дальше wide от середины (z в осях зверя, вперёд отрицательное): ближе него к вещи вставать нельзя.
function Touch.front(k: any, top: number, wide: number): number
	local far = 0
	for bone, list in hull(k.s) do
		local i = k.rig.index[bone]
		if i then
			for _, p in list do
				local q = k.rig.nodes[i].home + p * k.rig.scale
				if q.Y < top and abs(q.X) < wide then
					far = min(far, q.Z)
				end
			end
		end
	end
	return far
end

-- Низ туловища, повёрнутого на v вокруг кости Body: на такой высоте от места зверя.
local function under(k: any, skin: string?): ((Vector3) -> number, (Vector3) -> CFrame, Vector3)
	local rig = k.rig
	local pivot = rig.nodes[rig.index.Body].home
	local list = {}
	for bone, points in hull(k.s) do
		local i = rig.index[bone]
		if i and (string.find(bone, "^Body") or string.find(bone, "^Chest") or string.find(bone, "^Shell") or string.find(bone, "^Hips") or string.find(bone, "^Back") or string.find(bone, "^Hump") or skin and string.find(bone, skin)) then
			for _, p in points do
				table.insert(list, rig.nodes[i].home + p * rig.scale - pivot)
			end
		end
	end
	local function spin(v: Vector3): CFrame
		return CFrame.fromEulerAnglesYXZ(v.X, v.Y, v.Z)
	end
	local seen: { [number]: number } = {}
	local function low(v: Vector3): number
		local key = math.round(v.X * 1000) + math.round(v.Z * 1000) * 1e5
		if not seen[key] then
			local y, m = 1e9, spin(v)
			for _, p in list do
				y = min(y, (m * p).Y)
			end
			seen[key] = y + pivot.Y
		end
		return seen[key]
	end
	return low, spin, pivot
end
-- Как круто можно сесть, чтобы таз не ушёл ниже щиколоток, и на сколько ещё приподнять.
function Touch.seat(k: any, tilt: number): (number, number)
	local low, spin, pivot = under(k)
	local lack = 0
	while true do
		local v = V3(tilt, 0, 0)
		lack = 0
		for _, l in k.legs do
			if not l.front or #k.legs == 2 then
				lack = max(lack, 0.85 * l.a.Y + 0.05 - ((spin(v) * (l.h - pivot)).Y + pivot.Y - low(v)))
			end
		end
		if lack <= 0 or tilt < 0.35 then
			break
		end
		tilt -= 0.05
	end
	return tilt, lack
end
-- Лёг, сел или катится: туловище повёрнуто на turn(t) вокруг своей середины (добавляется к кости Body) и лежит ровно на опоре, стопы держит foot.
-- a..b ложится, c..d встаёт. foot(l, t, w, body): где стопа в осях сцены (body: повёрнутое туловище на опоре, body * точка модели), nil: стоит на своём месте. lean(l, y): наклон стопы, y: на какой высоте таз этой ноги у лежачего. skin: узор костей, кроме туловища, на которых лежит, ball: клубок, низ ищет по шкуре; deep: ещё ниже (парящий сам висит чуть выше места). Возвращает вес и body(t).
-- Морда не уходит в снег всю сцену: по шкуре прошлого кадра видно, сколько до опоры, шея поднимает голову заранее. Свёрнутому (k.balled(t)) не мешает.
function Touch.guard(k: any)
	local heads = { Touch.skin(k, nil, "^Head"), Touch.skin(k, nil, "^Jaw") }
	local rig = k.rig
	local name = if rig.index.Neck then "Neck" else "Head"
	local neck = rig.index[name]
	if not neck then
		return
	end
	local far = 0.25 * k.h
	for bone, points in hull(k.s) do
		if rig.index[bone] and (string.find(bone, "^Head") or string.find(bone, "^Jaw")) then
			for _, p in points do
				far = max(far, rig.nodes[neck].home.Z - (rig.nodes[rig.index[bone]].home + p * rig.scale).Z)
			end
		end
	end
	local nod, seen, old = 0, nil :: number?, 0
	local odd, last = false, 0 -- точки головы считаются через кадр, между счётами наклон доводится прежним
	local each = k.each
	k.each = function(t: number)
		if each then
			each(t)
		end
		odd = not odd
		if seen and t > seen and not odd then
			nod = clamp(nod + (if last > 0 then 0.6 * last else -0.7 * min(t - seen, 0.05)), 0, 1.1)
		elseif seen and t > seen then
			local y = 1e9
			for _, s in heads do
				s.fresh()
				for _, p in s.list do
					y = min(y, p.Y - k:top(p.X, p.Z))
				end
			end
			local gap = 0.06 * k.h - y - 1.5 * clamp(y - old, -0.4 * k.h, 0)
			old = y
			if k.balled and k.balled(t) then
				gap = -1
			end
			last = if gap > 0 then 0.4 * min(gap / far, 0.5) else 0
			nod = clamp(nod + (if last > 0 then last else -0.7 * min(t - seen, 0.05)), 0, 1.1)
		end
		seen = t
	end
	k:raw(function(_: number, out: { [string]: Vector3 })
		if nod > 0 then
			out[name] = (out[name] or Vector3.zero) + V3(nod, 0, 0)
		end
	end)
end
-- Сел задом на сиденье высотой high и глубиной deep, передние лапы на снегу. Возвращает: насколько поднят корпус, чтобы они стояли почти прямо, на сколько круп позади места зверя, что передать в lay как deep: опирается только то, что над сиденьем, живот впереди него ниже.
function Touch.perch(k: any, high: number, deep: number): (number, number, number, number)
	local low, spin, pivot = under(k)
	local rig = k.rig
	local points = {}
	for bone, list in hull(k.s) do
		local i = rig.index[bone]
		if i and (string.find(bone, "^Body") or string.find(bone, "^Chest") or string.find(bone, "^Shell") or string.find(bone, "^Hips")) then
			for _, p in list do
				table.insert(points, rig.nodes[i].home + p * rig.scale - pivot)
			end
		end
	end
	local function rest(tilt: number): (number, number) -- низ над сиденьем, круп
		local m = spin(V3(tilt, 0, 0))
		local far, y = -1e9, 1e9
		for _, p in points do
			far = max(far, (m * p).Z)
		end
		for _, p in points do
			local q = m * p
			if q.Z > far - deep then
				y = min(y, q.Y)
			end
		end
		return y + pivot.Y, far + pivot.Z
	end
	local tilt = if #k.legs > 2 then 0.1 else 0.85
	while #k.legs > 2 and tilt < 0.9 do
		local lift = high - rest(tilt)
		local gap = if low(V3(tilt, 0, 0)) + lift < 0.4 then -1 else 0 -- живот не в снегу
		for _, l in k.legs do
			if l.front and gap >= 0 then
				gap = max(gap, (spin(V3(tilt, 0, 0)) * (l.h - pivot)).Y + pivot.Y + lift - l.a.Y - 0.93 * ((l.l1 or 0.5 * k.len) + (l.l2 or 0.5 * k.len)))
			end
		end
		if gap > 0 then
			break
		end
		tilt += 0.05
	end
	local y, far = rest(tilt)
	local under, at = 1e9, 0 -- самая нижняя точка сидящего: у мохнатых позади неё ещё торчат шипы
	for _, p in points do
		local q = spin(V3(tilt, 0, 0)) * p
		if q.Y < under then
			under, at = q.Y, q.Z + pivot.Z
		end
	end
	return tilt, far, high - y + low(V3(tilt, 0, 0)), at
end
-- Парящий нагнулся к снегу: пока a..d, держит морду, туловище и лапы над ним, приподнимая всё тело.
function Touch.aloft(k: any, a: number, d: number)
	local body = {}
	for _, name in { "^Head", "^Jaw", "^Body", "^Chest", "^Leg", "^Arm", "^Claw", "^Spine", "^Fluke" } do
		table.insert(body, Touch.skin(k, nil, name))
	end
	local up, rate, seen = 0, 0, nil :: number?
	local each, before = k.each, k.over
	k.each = function(t: number)
		if each then
			each(t)
		end
		if seen and t > seen and t > a and t < d + 1 then
			local y = 1e9
			for _, s in body do
				s.fresh()
				for _, p in s.list do
					y = min(y, p.Y)
				end
			end
			-- Скорость подъёма меняется плавно, назад опускает только после d: иначе зверь дрожит.
			local dt = min(t - seen, 0.05)
			local want = if t > d then -2.5 * up elseif y < 0.4 then min(7 * (0.4 - y), 0.9 * k.h) else 0
			rate += (want - rate) * min(1, 9 * dt)
			up = max(0, up + rate * dt)
		end
		seen = t
	end
	k.over = function(t: number, p: any)
		if before then
			before(t, p)
		end
		if up > 0.001 and t > a then
			p.at += V3(0, up, 0)
		end
	end
end
-- Низ головы и туловища при наклоне pitch, пока зверь стоит в покое.
function Touch.keel(k: any, pitch: number): number
	return min((under(k, "^Head"))(V3(pitch, 0, 0)), (under(k, "^Jaw"))(V3(pitch, 0, 0)))
end
function Touch.lay(k: any, a: number, b: number, c: number, d: number, turn: (number) -> Vector3, foot: ((any, number, number, CFrame) -> Vector3?)?, lean: ((any, number) -> number)?, skin: string?, deep: number?): ((number) -> number, (number) -> CFrame)
	local low, spin, pivot = under(k, skin)
	do -- большому дальше ложиться: за то же время он падал бы рывком
		local far = abs((deep or 0) - low(turn(b)))
		local long = math.sqrt(far / 55)
		b = max(b, min(a + long, c - 0.15))
		d = max(d, c + long)
	end
	local function weight(t: number): number
		return Kit.hill(t, a, b, c, d)
	end
	-- Клубок и парящий на боку: форму прошлого кадра поворачиваем так, как туловище стоит сейчас, и находим её низ.
	local shape: { Vector3 }, hip, turned = {}, 0, CFrame.identity
	local stiff = if k.big then 420 else 900
	local fresh = true
	local late: { number }? = nil -- вошёл посреди дела: первый кадр без шкуры, дальше место подходит к найденному плавно
	local soft: { number }? = nil -- ход вверх и вниз сглажен пружиной: гранёный клубок не дёргается
	local drop: (number, number, boolean?) -> number
	if skin == "ball" then
		local list = {}
		local node = k.rig.nodes[k.rig.index.Body]
		for bone, points in hull(k.s) do
			if k.rig.index[bone] and not string.find(bone, if k.air then "^[ETW]" else "^[LAETFW]") then
				table.insert(list, { k.rig.nodes[k.rig.index[bone]], points })
			end
		end
		local each, root = k.each, nil :: CFrame?
		k.each = function(t: number)
			if each then
				each(t)
			end
			if root and weight(t) > 0 then
				table.clear(shape)
				local here = node.world
				local back = here:Inverse()
				for _, q in list do
					local m = back * q[1].world
					for _, p in q[2] do
						table.insert(shape, m * (p * k.rig.scale))
					end
				end
				hip = here.Position.Y - root.Position.Y
				turned = root.Rotation:Inverse() * here.Rotation * spin(turn(t - 1 / 60) * weight(t - 1 / 60)):Inverse()
			end
			fresh = root == nil
			root = k.info.pet.at
			if weight(t) > 0 then
				local to = drop(t, weight(t), true)
				local s = soft or { to, 0, t }
				local left = clamp(t - s[3], 0, 0.1)
				while left > 0 do
					local dt = min(left, 1 / 120)
					local pull = if to > s[1] then 1400 else stiff -- из снега сразу, вниз мягко
					s[2] += (pull * (to - s[1]) - 1.8 * sqrt(pull) * s[2]) * dt
					s[1] += s[2] * dt
					left -= dt
				end
				s[3] = t
				soft = s
			else
				soft = nil
			end
			k.info.pet.act.curled = if weight(t) > 0.3 then { "Tail" } else nil
		end
	end
	function drop(t: number, w: number, hard: boolean?): number -- на сколько сдвинуть место, чтобы туловище легло
		if #shape == 0 then
			local guess = ((deep or 0) - low(turn(t) * w)) * w
			late = if skin == "ball" and fresh and w > 0 then { t, guess } else nil
			return guess
		end
		local m, y = turned * spin(turn(t) * w), 1e9
		for _, p in shape do
			y = min(y, (m * p).Y)
		end
		local to = ((deep or 0) - hip - y) * w
		if hard or not soft then
			return to
		end
		local s = soft :: { number }
		local own = s[1] + s[2] * clamp(t - s[3], 0, 0.05) -- пружина шагнула в прошлом кадре, а нужно место в этом
		own = to + (own - to) * (if t < c then 1 else min(1, 4 * w)) -- к концу поправка сходит на нет, иначе последний кадр скачет
		return if late and t < late[1] + 0.2 then late[2] + (own - late[2]) * Kit.ease((t - late[1]) / 0.2) else own
	end
	-- Стопы: по шкуре прошлого кадра видно, что ушло в опору. Стопа приподнимается, бедро поднимает туловище.
	local heave, rush, sole = 0, 0, {} :: { [string]: number }
	if not k.air then
		local parts: { any } = {}
		for _, l in k.legs do
			local foot = if l.bones[3] ~= "" then l.bones[3] else l.bones[2]
			table.insert(parts, { Touch.skin(k, nil, "^" .. foot .. "$"), l.name })
			for _, b in l.bones do
				if b ~= foot and b ~= "" and skin ~= "ball" then
					table.insert(parts, { Touch.skin(k, nil, "^" .. b .. "$") })
				end
			end
		end
		local function deepest(s: Skin, t: number): number
			s.fresh()
			local y = 0
			for _, p in s.list do
				local top = k:top(p.X, p.Z)
				if top > 0.2 then -- вещь под весом осела, в мягкую (k.give) нога ещё и тонет
					top = max(0, top - (if k.dip and not k.sunk then k.dip(p.X, p.Z, t) else 0) - (k.give or 0))
				end
				y = max(y, top - p.Y)
			end
			return y
		end
		local each, seen = k.each, nil :: number?
		k.each = function(t: number)
			if each then
				each(t)
			end
			if weight(t) > 0 then
				if seen and t > seen then
					local dt = min(t - seen, 0.05)
					local thigh = 0
					for i = 1, #parts do
						local y = deepest(parts[i][1], t)
						if type(parts[i][2]) == "string" then
							local name = parts[i][2]
							sole[name] = clamp((sole[name] or 0) + (if y > 0.05 then min(30 * dt, 0.5) * y else -0.8 * dt), 0, 0.45 * k.len)
						else
							thigh = max(thigh, y)
						end
					end
					for _ = 1, 2 do -- пружиной: тело поднимается с разгоном и торможением, а не скачком на четверть глубины
						rush += (1000 * (if thigh > 0.25 then thigh - 0.15 else 0) - 50 * rush) * dt / 2
						local next = clamp(heave + (rush - (if thigh > 0.25 then 0 else 0.3)) * dt / 2, 0, 0.14 * k.h)
						rush = if next <= 0 or next >= 0.14 * k.h then 0 else rush
						heave = next
					end
				end
				seen = t
			else
				heave, rush, seen = 0, 0, nil
				table.clear(sole)
			end
		end
	end
	k:raw(function(t: number, out: { [string]: Vector3 })
		local w = weight(t)
		if w > 0 then
			out.Body = (out.Body or Vector3.zero) + turn(t) * w
		end
	end)
	local before = k.over
	k.over = function(t: number, p: any)
		if before then
			before(t, p)
		end
		local w = weight(t)
		if w > 0 then
			p.at += V3(0, drop(t, w) + heave * w * (2 - w), 0)
		end
	end
	local function body(t: number): CFrame
		return k.path(t).at * CF(pivot) * spin(turn(t) * weight(t)) * CF(-pivot)
	end
	for _, l in k.legs do
		if not l.front or l.down or #k.legs > 2 then
			local function at(t: number): Vector3
				local w = weight(t)
				local here = k.path(t).at
				local p = here * V3(l.a.X, 0, l.a.Z)
				local rest = V3(p.X, p.Y + low(turn(t) * w) * w - heave * w * (2 - w), p.Z)
				local to = if foot then foot(l, t, w, body(t)) else nil
				local q = (if to then rest:Lerp(to, w) else rest) + V3(0, (sole[l.name] or 0) * w, 0)
				return if skin == "ball" then V3(q.X, max(q.Y, k:top(q.X, q.Z) + (0.05 * w + 1.2 * w * (1 - w)) * k.len), q.Z) else q
			end
			local v = turn(b)
			local tip = if lean then lean(l, (spin(v) * (l.h - pivot)).Y + pivot.Y - low(v)) else 0
			k.paws[l.name] = k.paws[l.name] or {}
			table.insert(k.paws[l.name], { from = a, to = d, l = l, loose = weight, points = { { a, at, 0 }, { b, at, tip }, { c, at, tip }, { d, at, 0 } } })
		end
	end
	return weight, body
end

-- На сколько поднять нос лежачего, чтобы морда не ушла в снег (радианы).
function Touch.chin(k: any, neck: number?): number
	local rig = k.rig
	local pivot = rig.nodes[rig.index.Body].home
	local low, y, z = 1e9, 1e9, 0
	for bone, points in hull(k.s) do
		local i = rig.index[bone]
		if i then
			for _, p in points do
				local q = rig.nodes[i].home + p * rig.scale
				if string.find(bone, "^Body") or string.find(bone, "^Chest") then
					low = min(low, q.Y)
				elseif (string.find(bone, "^Head") or string.find(bone, "^Jaw")) and q.Y < y then
					y, z = q.Y, q.Z
				end
			end
		end
	end
	return if y > 1e8 then 0 else clamp((low + 0.06 * k.h - y) / max(1, pivot.Z - z) - (neck or 0), 0, 0.5)
end

-- Столб на пружине. pivot: ось внизу (оси сцены), long: высота от оси, r: радиус. lean(t): куда он сам хочет стоять (синусы наклона по x и z), nil: прямо.
export type Rod = { a: Vector3, v: Vector3, at: (number) -> Vector3, spot: (number, Vector3) -> Vector3, turn: (number, Vector3?) -> CFrame, kicks: { any }, catch: { any } }
function Touch.rod(k: any, pivot: Vector3, long: number, r: number, skin: Skin?, lean: ((number) -> Vector3)?, stiff: number?, calm: number?): Rod
	local W, D = (stiff or 12) ^ 2, calm or 2.2
	local rod: any = { a = Vector3.zero, v = Vector3.zero, kicks = {}, catch = {} } -- kicks: толчки { секунда, скорость }
	local last: number? = nil
	function rod.at(t: number): Vector3
		if last and t <= last then
			return rod.a
		end
		local dt = if last then min(0.05, t - last) else 1 / 60
		local goal = if lean then lean(t) else Vector3.zero
		local a, v = rod.a, rod.v
		for _, q in rod.kicks do
			if last and last < q[1] and t >= q[1] and t - q[1] < 0.2 then
				v += q[2]
			end
		end
		last = t
		local W, D = W, D
		for _, q in rod.catch do -- ловит: сам подставляется под то, что падает
			if t > q[1] - 0.3 and t < q[1] + 0.03 then
				goal, W, D = q[2], 26 ^ 2, 30
			end
		end
		for _ = 1, 4 do
			v += ((goal - a) * W - v * D) * dt / 4
			a += v * dt / 4
		end
		if skin then
			local before = a
			local half = (rod.long or long) / 2 -- точки дальше трёх радиусов от столба его не касаются
			skin.fresh(pivot + V3(a.X, sqrt(max(0.05, 1 - a.X * a.X - a.Z * a.Z)), a.Z) * half, sqrt(half * half + 9 * r * r) + 0.6, true)
			local own = k.info.pet.act.base * k.info.spot
			local away = pivot - own:PointToObjectSpace(k.rig:node("Body").Position)
			away = V3(away.X, 0, away.Z)
			away = if away.Magnitude > 0.1 then away.Unit else V3(0, 0, -1)
			for _ = 1, 3 do -- тело всегда толкает столб от себя
				local axis = V3(a.X, sqrt(max(0.05, 1 - a.X * a.X - a.Z * a.Z)), a.Z)
				local most = 0
				for _, p in skin.list do
					local q = p - pivot
					local s = q:Dot(axis)
					if s > 1 and s < (rod.long or long) then
						local side = (q - axis * s) * V3(1, 0, 1)
						local along = side:Dot(away)
						local off = (side - away * along).Magnitude
						if off < r then
							local need = along + sqrt(r * r - off * off)
							if need > 0 and need < r * 3 then
								most = max(most, need / s)
							end
						end
					end
				end
				if most < 1e-4 then
					break
				end
				a += away * most
			end
			if a ~= before then
				v += (a - before) / dt * 0.6 -- разгон от толчка, но не весь: упругий
			end
		end
		if a.Magnitude > 0.85 then
			a = a.Unit * 0.85
		end
		rod.a, rod.v = a, if v.Magnitude > 12 then v.Unit * 12 else v
		return a
	end
	-- Точка на столбе: s от оси вверх, d в какую сторону от середины.
	function rod.spot(s: number, d: Vector3): Vector3
		local a = rod.a
		return pivot + V3(a.X, sqrt(max(0.05, 1 - a.X * a.X - a.Z * a.Z)), a.Z) * s + d
	end
	function rod.turn(t: number, own: Vector3?): CFrame
		local a = k.thing:VectorToObjectSpace(own or rod.at(t))
		local flat = sqrt(a.X * a.X + a.Z * a.Z)
		return if flat < 1e-4 then CFrame.identity else CFrame.fromAxisAngle(V3(a.Z, 0, -a.X) / flat, math.asin(min(1, flat)))
	end
	return rod
end

-- Вещица на столбе (шапка) в полёте: летит прямо вверх от того места, где слетела, и садится туда, где столб теперь. Поворот узла pin внутри узла столба.
function Touch.loose(base: Vector3, pin: Vector3, from: CFrame, now: CFrame, y: number, u: number, spin: number): CFrame
	local function frame(turn: CFrame): CFrame
		return CF(base) * turn * CF(pin - base)
	end
	local a, b = frame(from), frame(now)
	local free = CF(0, y, 0) * a:Lerp(b, u * u * (3 - 2 * u)) * CFrame.Angles(0, spin, 0)
	return b:Inverse() * free
end

-- Одна дуга от места до места: по земле ровно, вверх с тяжестью двора, кувырком. Время задаёт высота: Touch.air. u: сколько пролетело.
function Touch.air(a: Vector3, b: Vector3, high: number): number
	local top = max(a.Y, b.Y) + high
	return sqrt(2 * (top - a.Y) / G) + sqrt(2 * (top - b.Y) / G)
end
function Touch.arc(a: CFrame, b: CFrame, time: number, u: number, turns: number): CFrame
	u = clamp(u, 0, 1)
	return CF(a.Position:Lerp(b.Position, u) + V3(0, 0.5 * G * time * time * u * (1 - u), 0)) * a.Rotation:Lerp(b.Rotation, u) * CFrame.Angles(2 * math.pi * turns * u, 0, 0)
end

-- Та же вещица, но держится на звере: at её место и поворот в осях вещи. k: насколько уже там.
function Touch.worn(base: Vector3, pin: Vector3, now: CFrame, at: CFrame): CFrame
	return (CF(base) * now * CF(pin - base)):Inverse() * at
end
-- Кость зверя в осях вещи.
function Touch.bone(k: any, bone: string): CFrame
	local own = k.info.pet.act.base * k.info.spot * k.thing
	return own:Inverse() * k.rig:node(bone)
end

-- Макушка: { кость, место }, куда садится шапка.
function Touch.crown(k: any): { any }
	local bone = if k.rig.index.Head then "Head" else "HeadA"
	local brow = (require(script.Parent.Points) :: any)[k.s].brow
	return { bone, V3(0, brow[3] * 0.86, brow[4] * 0.55) * k.rig.scale }
end

-- Подскоки по секундам: { когда, высота }. Возвращает высоту и сколько пролетело (0..1), nil: лежит. Садится с двумя отскоками.
function Touch.pop(list: { any }, t: number): (number, number?, any)
	for i = #list, 1, -1 do
		local at, high = list[i][1], list[i][2]
		local u = t - at
		if u >= 0 then
			for _ = 1, 3 do
				local time = sqrt(8 * high / G)
				if u < time then
					return 4 * high * (u / time) * (1 - u / time), u / time, if high > 0.6 then list[i] else nil
				end
				u -= time
				high *= 0.16
			end
			return 0, nil, nil
		end
	end
	return 0, nil, nil
end

-- Искры, снежинки, листья в секунду t. where: оси сцены.
local LEAF = { { Color3.fromHex("FFC53A"), Color3.fromHex("F08A24") }, { Color3.fromHex("E8414F"), Color3.fromHex("C7362F") }, { Color3.fromHex("8BCB45"), Color3.fromHex("FFC53A") } }
local LOOK: { [string]: any } = {
	snow = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E3F0FF"), size = 0.9, life = 0.6, speed = 10, smoke = true, spread = 60, gravity = 20 },
	crumb = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DCEBFA"), size = 0.45, life = 0.7, speed = 15, spread = 65, gravity = 50 },
	fluff = { color = Color3.fromHex("A6E6FF"), color2 = Color3.fromHex("3F7DE6"), size = 0.4, life = 0.8, speed = 9, spread = 80, gravity = 14 },
	-- Лист: свой рисунок, воздух его держит (drag), поэтому не камнем вниз, а медленно и поворачиваясь. Цвет берётся по кругу из LEAF.
	leaf = { color = Color3.fromHex("FFC53A"), color2 = Color3.fromHex("FFC53A"), size = 1.1, life = 1.7, speed = 24, spread = 65, gravity = 17, drag = 2.6, glow = 0, tex = Art.leaf },
	spore = { color = Color3.fromHex("C9A6FF"), color2 = Color3.fromHex("FFC9DF"), size = 1.5, life = 0.75, speed = 9, smoke = true, spread = 55, gravity = 1 },
	mist = { color = Color3.fromHex("FFC9DF"), color2 = Color3.fromHex("C9A6FF"), size = 0.6, life = 0.5, speed = 15, smoke = true, spread = 45, gravity = 3 },
	straw = { color = Color3.fromHex("FFD873"), color2 = Color3.fromHex("E09A2B"), size = 0.6, life = 1.1, speed = 15, spread = 50, gravity = 24 },
	sugar = { color = Color3.fromHex("FFD9EA"), color2 = Color3.new(1, 1, 1), size = 1, life = 0.8, speed = 12, smoke = true, spread = 80, gravity = 9 },
	note = { color = Color3.fromHex("FFC53A"), color2 = Color3.fromHex("FF7DB8"), size = 0.6, life = 1, speed = 8, spread = 40, gravity = -4 },
	spark = { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("FFB81F"), size = 0.5, life = 0.4, speed = 20, spread = 80, gravity = 10 },
}
function Touch.burst(k: any, at: number, where: any, kind: string, count: number, size: number?)
	if not k.bursts then
		k.bursts = {}
		local before = k.each
		local last: number? = nil
		k.each = function(t: number)
			if before then
				before(t)
			end
			for i, q in k.bursts do
				if last and last < q[1] and t >= q[1] and t - q[1] < 0.3 then
					local p = k.info.pet.act.base * k.info.spot * (if type(q[2]) == "function" then q[2](t) else q[2])
					if (workspace.CurrentCamera.CFrame.Position - p).Magnitude < 110 then
						local o = table.clone(LOOK[q[3]])
						o.size *= q[5]
						if q[3] == "leaf" then
							local pair = LEAF[i % #LEAF + 1]
							o.color, o.color2 = pair[1], pair[2]
						end
						Fx.burst(CF(p), q[4], o)
					end
				end
			end
			last = t
		end
	end
	table.insert(k.bursts, { at, where, kind, if kind == "leaf" then math.ceil(count * 0.7) else count, size or 1 })
end
-- Звук вещи в секунду at, имя по вещи (YardSound; нет такой записи: тишина). off: до какой секунды играть мелодию. Частоту, расстояние и сколько звучит разом держит Sound.thing.
function Touch.sound(k: any, at: number, name: string, pitch: number, loud: number, off: (() -> number)?)
	if not k.sounds then
		k.sounds = {}
		local songs: { any } = {} -- { звук, когда ему конец }
		local before, leave = k.each, k.leave
		local last: number? = nil
		k.each = function(t: number)
			if before then
				before(t)
			end
			local due: any = nil
			for _, q in k.sounds do
				if last and last < q[1] and t >= q[1] and t - q[1] < 0.3 and (not due or q[4] > due[4]) then
					due = q
				end
			end
			last = t
			for i = #songs, 1, -1 do -- мелодия кончается вместе с заводом
				local q = songs[i]
				if not q[1].IsPlaying then
					table.remove(songs, i)
				elseif q[2] and t > q[2]() then
					Sound.hush(q[1])
				end
			end
			if due then
				local s = Sound.thing(k, k.info.thing.id, due[2], (k.info.pet.act.base * k.info.spot * k.thing).Position, due[3], due[4])
				if s then
					table.insert(songs, { s, due[5] })
				end
			end
		end
		k.leave = function() -- сцену оборвали: вещь замолкает
			if leave then
				leave()
			end
			for _, q in songs do
				Sound.hush(q[1])
			end
		end
	end
	table.insert(k.sounds, { at, name, pitch, loud, off })
end
-- Один настоящий лист: с at падает, качаясь, к on ложится на морду (ahead: 0 макушка, 1 кончик носа), в off его стряхнули.
function Touch.leaf(k: any, at: number, on: number, off: number, ahead: number)
	local part: Part? = nil
	local crown = Touch.crown(k)
	local bone = k.rig.index[crown[1]]
	local nose = k:tip("nose") - k.rig.nodes[bone].home
	local spot = (crown[2] :: Vector3):Lerp(nose, ahead) + V3(0, 0.08, 0)
	local gone: CFrame? = nil
	local before, leave = k.each, k.leave
	local function drop()
		if part then
			part:Destroy()
			part = nil
		end
	end
	k.each = function(t: number)
		if before then
			before(t)
		end
		if t < at or t > off + 1 then
			drop()
			return
		end
		if not part then
			part = Make.part(V3(0.62, 0.05, 0.62) * math.clamp(k.h / 7, 1, 1.8), CFrame.identity, LEAF[2][1], Rig.root)
		end
		local head = k.rig.nodes[bone].world * CF(spot) * CFrame.Angles(0, math.pi / 4, 0)
		local place = head
		if t < on then
			local u = (on - t) / (on - at)
			local s = math.sin(5.2 * (on - t))
			place = CF(head.Position + V3(1.5 * s * u, 5.5 * u, 0.6 * math.cos(4 * (on - t)) * u)) * CFrame.Angles(0.5 * u, 3 * u, 0.7 * s * math.min(1, 3 * u)) * head.Rotation
		elseif t > off then
			gone = gone or head
			local u = t - off
			place = CF((gone :: CFrame).Position + V3(1.4 * math.sin(4.5 * u), math.max(k.info.pet.act.base.Y + 0.55 - (gone :: CFrame).Position.Y, 2.5 * u - 9 * u * u), 1.2 * u)) * CFrame.Angles(3 * u, 4 * u, 0.6 * math.sin(6 * u)) * (gone :: CFrame).Rotation
		end
		;(part :: Part).CFrame = place
	end
	k.leave = function()
		if leave then
			leave()
		end
		drop()
	end
end

-- Хвост спящего обёрнут вокруг тела кончиком к носу: главный признак сна. a..b обвивает, c..d отпускает, dir: куда повёрнута морда (знак look).
-- Каждая кость смотрит вдоль дуги вокруг боков, дуга спускается от корня хвоста на опору. Короткий, жёсткий и летающий хвост не трогает; вернёт, куда повернуть морду (знак look), nil: не обвил.
local AXES = { V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1) }
function Touch.wrap(k: any, a: number, b: number, c: number, d: number, dir: number): number?
	local rig = k.rig
	if k.air or k.kind == "bird" or k.kind == "tent" then
		return nil
	end
	local floor = under(k)(Vector3.zero) -- лежачий опустился на столько
	local place = k:last() -- здесь он лежит
	local spot = CF(place[2], place.y, place[3]) * CFrame.Angles(0, place.yaw, 0)
	local own, down = hull(k.s), {} :: { [number]: number }
	local roots = {}
	for i, node in rig.nodes do -- цепочки хвоста: веер у волка, два хвоста у пантеры
		if string.sub(node.name, 1, 4) == "Tail" then
			local up = node.parent
			if up and string.sub(rig.nodes[up].name, 1, 4) == "Tail" then
				down[up] = down[up] or i
			else
				table.insert(roots, i)
			end
		end
	end
	local chains, names = {}, {}
	for _, root in roots do
		local chain, long, i = {}, 0, root :: number?
		while i do
			local node, next = rig.nodes[i], down[i]
			local arm, thick = Vector3.zero, 0
			if next then
				arm = rig.nodes[next].home - node.home
			end
			for _, p in own[node.name] or {} do
				local q = p * rig.scale
				if not next and q.Magnitude > arm.Magnitude then
					arm = q
				end
			end
			local along = if arm.Magnitude > 0.01 then arm.Unit else V3(0, 0, 1)
			for _, p in own[node.name] or {} do
				local q = p * rig.scale
				thick = max(thick, (q - along * q:Dot(along)).Magnitude)
			end
			long += arm.Magnitude
			table.insert(chain, { name = node.name, arm = arm, thick = thick, home = node.home })
			i = next
		end
		if #chain > 1 then
			table.insert(chains, { chain = chain, long = long })
		end
	end
	local bones: { any } = {}
	local side = max(0.5 * k.body.w, 0.75 * k.foot.wide + 0.5 * k.foot.r)
	local function solve(turn: number): { any }
		local all = {}
		for n, q in chains do
			local cost, list = 0, {}
			local root = q.chain[1].home
			if q.long > 0.45 * (k.body.back + k.body.nose) * 0.6 then
				local mid = 0.5 * (root.Z + k.foot.front)
				local thick = 0
				for _, x in q.chain do
					thick = max(thick, 0.7 * min(x.thick, 0.16 * k.h))
				end
				local rx, rz = side + thick + 0.12 * (n - 1) * thick, max(1, root.Z - mid) + 0.3 * thick
				local function over(w: number): Vector3
					return V3(-turn * rx * sin(w), 0, mid + rz * math.cos(w))
				end
				local function arc(w: number): Vector3
					local high = -1e9 -- лежит на том, что под ним: на краю гнезда, за краем спускается
					for i = -2, 2 do
						local p = spot * over(w + 0.22 * i)
						high = max(high, floor + k:top(p.X, p.Z) - place.y)
					end
					local p = over(w)
					return V3(p.X, root.Y + (high + thick * (0.9 + 0.1 * (n - 1)) - root.Y) * Kit.ease(w / 0.9), p.Z)
				end
				local w, joint, up = 0, root, CFrame.identity
				for _, x in q.chain do
					local len = x.arm.Magnitude
					while w < 3 and (arc(w) - joint).Magnitude < len do
						w += 0.04
					end
					local to = arc(w) - joint
					-- Пружина не гнёт кость дальше 1,3 по каждой оси: ищу лучший из доступных углов, лишнего кручения не добираю.
					local own2, best, aim, rise = Vector3.zero, 1e9, up:VectorToObjectSpace(to).Unit, up:VectorToObjectSpace(Vector3.yAxis)
					local arm2 = x.arm.Unit
					for _, step in { 0.8, 0.4, 0.2, 0.1, 0.05, 0.05 } do
						for _ = 1, 3 do
							local from = own2
							for _, by in AXES do
								for _, sign in { 1, -1 } do
									local v = from + by * step * sign
									if max(abs(v.X), abs(v.Y), abs(v.Z)) <= 1.22 then
										local way = CFrame.fromEulerAnglesYXZ(v.X, v.Y, v.Z) * arm2
										local bad = 1 - way:Dot(aim) + 0.01 * v:Dot(v) + 0.6 * max(0, (way - aim):Dot(rise)) -- мимо можно вбок, но не вверх
										if bad < best - 1e-5 then
											own2, best = v, bad
										end
									end
								end
							end
						end
					end
					local world = up * CFrame.fromEulerAnglesYXZ(own2.X, own2.Y, own2.Z)
					table.insert(list, { x.name, own2 })
					cost += best
					joint += world:VectorToWorldSpace(x.arm)
					up = world
				end
			end
			table.insert(all, { cost, list })
		end
		return all
	end
	-- Хвост, вылепленный изогнутым, ложится только в одну сторону: большинство решает, куда спит морда, упрямая цепочка огибает с другого бока.
	local here, there, sum = solve(dir), solve(-dir), 0
	for i, q in here do
		sum += q[1] - there[i][1]
	end
	if sum > 0.25 then
		here, there, dir = there, here, -dir
	end
	for i, q in here do
		for _, x in (if q[1] - there[i][1] > 0.4 then there[i] else q)[2] do
			table.insert(bones, x)
		end
	end
	for _, q in bones do
		table.insert(names, q[1])
	end
	if #bones == 0 then
		return nil
	end
	k:raw(function(t: number, out: { [string]: Vector3 })
		for i, q in bones do
			local late = 0.05 * i / #bones
			local w = Kit.hill(t, a + late, b + late, c + late, d + late)
			if w > 0 then
				out[q[1]] = (out[q[1]] or Vector3.zero) + q[2] * w
			end
		end
	end)
	local each = k.each
	k.each = function(t: number)
		if each then
			each(t)
		end
		k.info.pet.act.curled = if t > b - 0.1 and t < c + 0.05 then names else nil -- пока сворачивает и разворачивает, снег отгибает как обычно
	end
	return dir
end

return Touch
