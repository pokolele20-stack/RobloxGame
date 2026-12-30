--!nonstrict
-- Готовые куски для сцен у вещей: подойти, ударить тем, чем это тело бьёт, испугаться, чихнуть, танцевать. И вещь, которая отвечает: кренится, сминается, подпрыгивает.
-- yaw всюду: куда зверь смотрит в деле. Вещь стоит перед ним.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Touch = require(script.Parent.Touch)
local Walk = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Walk")) :: any
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, sqrt, exp = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.sqrt, math.exp
local ease, hill = Kit.ease, Kit.hill

local Acts = {}

-- Доля полного оборота в угол от -pi до pi: оборвут под конец бочки, и тело доворачивается, а не раскручивается назад через снег.
function Acts.lap(u: number): number
	return (2 * math.pi * u + math.pi) % (2 * math.pi) - math.pi
end
-- Дойти шагом, но не дольше срока.
function Acts.walk(k: any, t: number, x: number, z: number, rate: number, most: number, yaw: number?): number
	local s = k:last()
	local far = V3(x - s[2], 0, z - s[3]).Magnitude
	if k.air then
		local time = max(0.45, min(most, far / 7 + 0.2))
		k:wait(t)
		k:glide(max(t, s[1]) + time, x, s.y, z, yaw)
		return max(t, s[1]) + time
	end
	local turn = abs((yaw or 0) - s.yaw)
	return k:go(t, x, z, yaw or 0, min(if turn > 0.6 then 1.15 else 1.9, max(rate, far * 1.25 / (k.body.speed * 0.62 * most))))
end
-- Сколько свободного места за спиной, не больше far.
function Acts.room(k: any, x: number, z: number, yaw: number, far: number): number
	local back = A(0, yaw, 0) * V3(0, 0, 1)
	while far > 0.3 and not Kit.free(k.info, x + back.X * far, z + back.Z * far, yaw) do
		far -= 0.4
	end
	return max(0, far)
end
-- Свободен ли весь путь от a к b (оси сцены) лицом yaw: ни чужих вещей, ни ограды, ни зверей за всё дело. Kit.free смотрит одну точку, а катятся насквозь.
function Acts.open(k: any, a: Vector3, b: Vector3, yaw: number): boolean
	local info = k.info
	if info.shut then
		return false
	end
	if not k.others then
		local list = {}
		for _, t in info.yard.list do
			if t ~= info.thing then
				table.insert(list, t)
			end
		end
		k.others = Walk.field(Walk.boxes(list))
	end
	local n = math.ceil((b - a).Magnitude / 1.2)
	for i = 0, n do
		local at = info.spot * CF(a:Lerp(b, i / max(1, n))) * A(0, yaw, 0)
		local w = math.atan2(-at.LookVector.X, -at.LookVector.Z)
		if not Kit.fits(k.others, info.body, at.X, at.Z, w, 0.1) then
			return false
		end
		for _, o in info.yard.tracks or {} do
			if o.role ~= info.pet.role then
				for t = info.from, info.to, 0.5 do
					local x, z, c = Walk.place(o, t)
					if Walk.here(o, t) and Walk.touch(info.body, at.X, at.Z, w, o.body, x, z, c, 0.1) then
						return false
					end
				end
			end
		end
	end
	return true
end
-- Никого ли на дуге вещи за всё дело: places { x, z, r } (оси сцены). Соседа смотрит там, куда он дойдёт за это время, и держится от него на полкорпуса. Ещё высокие вещи двора. low: на какой высоте она проходит над ними.
function Acts.vacant(k: any, places: { { number } }, low: number?): boolean
	local info = k.info
	if info.shut then
		return false
	end
	for _, q in info.yard.tracks or {} do
		if q.role ~= info.pet.role then
			local gap = 0.5 * (q.body.nose + q.body.back)
			for t = info.from, info.to, 0.2 do
				if Walk.here(q, t) then
					local x, z, w = Walk.place(q, t)
					for _, d in q.body.discs do -- круги тела вдоль хребта
						local p = info.spot:PointToObjectSpace(V3(x + math.sin(w) * d[1], 0, z + math.cos(w) * d[1]))
						for _, g in places do
							if V3(p.X - g[1], 0, p.Z - g[2]).Magnitude < g[3] + d[2] + gap then
								return false
							end
						end
					end
				end
			end
		end
	end
	local others = {}
	for _, t in info.yard.list do
		if t ~= info.thing then
			table.insert(others, t)
		end
	end
	for _, b in Walk.boxes(others) do
		if b.h > (low or 3) then
			for _, g in places do
				local p = info.spot * V3(g[1], 0, g[2])
				if V3(max(0, abs(p.X - b.x) - b.hx), 0, max(0, abs(p.Z - b.z) - b.hz)).Magnitude < g[3] then
					return false
				end
			end
		end
	end
	return true
end
-- Хватит ли дела, чтобы дойти до x, z, отыграть act секунд и вернуться шагом.
function Acts.near(k: any, x: number, z: number, act: number): boolean
	local s = k:last()
	return V3(x - s[2], 0, z - s[3]).Magnitude / k.body.speed * 3.1 < k.full - act
end
-- Где начинается вещь на прямой от зверя к ней: z в осях сцены, где её верх выше y.
function Acts.edge(k: any, y: number, x: number?): number
	local c = k:at(0, 0, 0)
	for z = 0, c.Z, -0.2 do
		if k:top(x or c.X, z) > y then
			return z
		end
	end
	return c.Z
end
-- Встать мордой к точке goal так, чтобы точка тела достала и ничего не задело вещь выше снега и ниже top. Возвращает x, z.
function Acts.stand(k: any, point: string, goal: Vector3, yaw: number, top: number, slack: number?): (number, number)
	local look = A(0, yaw, 0)
	local x, z = Bow.stand(k, point, goal, yaw, slack or 0.9)
	local back = (look:Inverse() * (V3(x, 0, z) - goal * V3(1, 0, 1))).Z
	if not k.air then
		back = max(back, 0.25 - Touch.front(k, top, if k.s == "prism_mantis" then 3 else 1.6)) -- у богомола вперёд торчат клешни
	end
	local p = goal + look * V3(0, 0, back)
	return p.X, p.Z
end

---------------------------------------------------------------------------
-- Вещь на пружине
---------------------------------------------------------------------------
export type Thing = {
	lean: (number, Vector3, number, number?, number?) -> (), press: (number, number, number, number) -> (), puff: (number, number) -> (), round: ({ { number } }, Vector3?) -> (), hop: (number, number) -> number, layers: { (number) -> (CFrame, Vector3?) }, state: (number) -> (CFrame, Vector3),
}
function Acts.thing(k: any, node: string): Thing
	local own = k.thing
	local leans, presses, puffs, hops = {}, {}, {}, {}
	local o: any = { layers = {} }
	-- Качнулась от удара в сторону dir на amp радиан. w: частота, calm: как быстро стихает.
	function o.lean(at: number, dir: Vector3, amp: number, w: number?, calm: number?)
		table.insert(leans, { at, (own:VectorToObjectSpace(dir) * V3(1, 0, 1)).Unit, amp, w or 16, calm or 4 })
	end
	-- Смята по высоте на amp с at по to, потом распрямляется с дрожью. soft: за сколько мнётся.
	function o.press(at: number, to: number, amp: number, soft: number)
		table.insert(presses, { at, to, amp, soft })
	end
	-- Раздулась и опала.
	function o.puff(at: number, amp: number)
		table.insert(puffs, { at, amp })
	end
	function o.hop(at: number, high: number): number
		local time = sqrt(8 * high / Kit.G)
		table.insert(hops, { at, time, high })
		o.press(at + time - 0.02, at + time + 0.05, 0.08, 0.04)
		return at + time
	end
	function o.state(t: number): (CFrame, Vector3)
		local cf, y, s, fat = CFrame.identity, 0, 0, 0
		for _, q in leans do
			local u = t - q[1]
			if u > 0 then
				local a = q[3] * sin(q[4] * u) * exp(-q[5] * u)
				cf = CFrame.fromAxisAngle(V3(q[2].Z, 0, -q[2].X), a) * cf
			end
		end
		for _, q in presses do
			local u = t - q[1] + q[4]
			if u > 0 then
				s += if t < q[2] then q[3] * ease(u / q[4]) else q[3] * cos(22 * (t - q[2])) * exp(-6 * (t - q[2])) * ease(u / q[4])
			end
		end
		for _, q in puffs do
			fat += q[2] * Kit.ring(t, q[1], 1, 20, 5)
		end
		for _, q in hops do
			local u = t - q[1]
			if u > 0 and u < q[2] then
				y += 4 * q[3] * (u / q[2]) * (1 - u / q[2])
			end
		end
		local size = V3(1 + 0.45 * s + fat, max(0.15, 1 - s + fat * 0.6), 1 + 0.45 * s + fat)
		cf = CF(0, y, 0) * cf
		for _, f in o.layers do
			local a, b = f(t)
			cf *= a
			if b then
				size *= b
			end
		end
		return cf, size
	end
	-- Тело толкает её: list радиусы по высоте { y, r }. Отъезжает сразу, возвращается сама.
	function o.round(list: { { number } }, middle: Vector3?)
		local skin, mid = Touch.skin(k), middle or Vector3.zero
		local lean, before = Vector3.zero, nil :: number?
		local wide = 0
		for _, q in list do
			wide = max(wide, q[2] + 0.42 * q[1])
		end
		table.insert(o.layers, function(t: number): CFrame
			lean *= exp(-7 * (if before then clamp(t - before, 0, 0.05) else 0.016))
			before = t
			local top = list[#list][1]
			skin.fresh(own * (mid + V3(0, top / 2, 0)), top / 2 + wide, true)
			local far, push = 0, Vector3.zero
			for _, v in skin.list do
				local q = own:PointToObjectSpace(v) - mid
				if q.Y < 0.5 or q.Y > top then
					continue
				end
				q -= V3(lean.X, 0, lean.Z) * q.Y
				local r = list[1][2]
				for i = 2, #list do
					if q.Y <= list[i][1] then
						local a, b = list[i - 1], list[i]
						r = a[2] + (b[2] - a[2]) * clamp((q.Y - a[1]) / (b[1] - a[1]), 0, 1)
						break
					end
				end
				local side = V3(q.X, 0, q.Z)
				local deep = (r - side.Magnitude) / q.Y
				if deep > far and side.Magnitude > 0.05 then
					far, push = deep, -side.Unit
				end
			end
			lean += push * min(far, 0.12)
			if lean.Magnitude > 0.42 then
				lean = lean.Unit * 0.42
			end
			return CFrame.fromAxisAngle(if lean.Magnitude > 1e-4 then V3(lean.Z, 0, -lean.X).Unit else Vector3.xAxis, lean.Magnitude)
		end)
	end
	k:toy(node, function(t: number): (CFrame, Vector3?)
		local cf, size = o.state(t)
		return cf, if (size - Vector3.one).Magnitude > 1e-4 then size else nil
	end)
	return o
end

-- Деталь вещи (шапка, хвост, колпак), которая умеет слетать. pin: её шарнир в осях вещи, body: Acts.thing тела, на котором она сидит.
-- o.fly(с секунды, летит, куда, оборотов): куда nil домой, иначе функция(t) -> место шарнира в осях вещи (o.head() голова). o.idle(t): как живёт дома.
function Acts.part(k: any, body: any, node: string, pin: Vector3): any
	local o: any = { list = {} }
	local from: { [any]: CFrame } = {}
	function o.fly(at: number, time: number, to: any, turns: number?)
		table.insert(o.list, { at = at, time = time, to = to, turns = turns or 0 })
		table.sort(o.list, function(a, b)
			return a.at < b.at
		end)
	end
	-- На голове: up и ahead сдвигают от макушки, tilt: сползла вперёд.
	function o.head(tilt: number?, up: number?, ahead: number?): (number) -> CFrame
		local crown = Touch.crown(k)
		local place = CF(crown[2] + V3(0, up or 0, -(ahead or 0))) * A(tilt or 0, 0, 0)
		return function(): CFrame
			return Touch.bone(k, crown[1]) * place
		end
	end
	k:toy(node, function(t: number): (CFrame, Vector3?)
		local cf, size = body.state(t)
		local home = cf * CF(pin * size)
		local now: any = nil
		for _, q in o.list do
			if t < q.at then
				break
			end
			now = q
		end
		if not now or not now.to and t >= now.at + now.time then
			local u = if now then t - now.at - now.time else 9
			local drop = if u < 0.7 then CF(0, 0.35 * abs(sin(16 * u)) * exp(-7 * u), 0) * A(0.12 * sin(18 * u) * exp(-6 * u), 0, 0) else CFrame.identity
			o.last = home * drop
			return if o.idle and u > 0.7 then drop * o.idle(t) else drop, nil
		end
		local goal = if now.to then now.to(t) else home
		local at: CFrame
		if t < now.at + now.time then
			from[now] = from[now] or o.last or home
			at = Touch.arc(from[now], goal, now.time, (t - now.at) / now.time, now.turns)
		else
			at = goal * CF(0, 0.3 * Touch.pop({ { now.at + now.time, 0.7 } }, t), 0)
		end
		o.last = at
		local own = cf:Inverse() * at
		return CF(own.Position / size - pin) * own.Rotation, nil
	end)
	return o
end
-- Летит вверх и обратно за time: на столько поднимется.
function Acts.time(high: number): number
	return sqrt(8 * high / Kit.G)
end

---------------------------------------------------------------------------
-- Удар тем, чем это тело бьёт
---------------------------------------------------------------------------
-- goal: место удара на поверхности вещи, top: высота вещи (тело ниже неё не заходит за край), power: 0.5 легонько, 1 от души.
-- Возвращает секунду удара. Каким способом: "paw" "ram" "peck" "arm" "tent" "kick" "dash" "trunk".
function Acts.way(k: any): string
	local kind = k.kind
	if kind == "tent" then
		return "tent"
	elseif k:has("trunk") then
		return "trunk"
	elseif k.air then
		return "dash"
	elseif kind == "hand" and k:has("armR") and k.s ~= "yeti_king" then
		return "arm"
	elseif kind == "bird" then
		return "peck"
	elseif k.two then
		return "kick"
	elseif kind == "paw" or k.s == "yeti_king" or k.s == "toxic_hydra" then
		return "paw"
	end
	return "ram"
end
function Acts.strike(k: any, t: number, goal: Vector3, yaw: number, top: number, power: number, way: string?): (number, string)
	local how = way or Acts.way(k)
	local look = A(0, yaw, 0)
	local d = k.dir
	local function at(x: number, y: number, z: number): Vector3
		return goal + look * V3(x, 0, z) + V3(0, y, 0)
	end
	if how == "ram" or how == "dash" then -- отошёл, разбежался, лбом
		local tool = if k.air or k.kind == "low" then "nose" else "brow"
		local high = goal.Y
		local x, z = Acts.stand(k, tool, goal, yaw, top)
		local function on(): boolean -- доехал за ударом, и копыта оказались бы на самой вещи
			for _, l in k.legs do
				for _, reach in { 0, 0.4 } do
					local q = V3(x, 0, z) + look * V3(l.a.X, 0, (if l.front then k.foot.toe else l.a.Z) - 0.8 + reach)
					if k:top(q.X, q.Z) > 0.25 then
						return true
					end
				end
			end
			return false
		end
		for _ = 1, if k.air then 0 else 30 do
			if not on() then
				break
			end
			local q = look * V3(0, 0, 0.2)
			x, z = x + q.X, z + q.Z
		end
		local s = k:last()
		local wind = Acts.room(k, x, z, yaw, (1.4 + 0.13 * k.h) * (0.5 + 0.5 * power))
		local p = V3(x, 0, z) + look * V3(0, 0, wind)
		local ready = if V3(p.X - s[2], 0, p.Z - s[3]).Magnitude > 0.4 or abs(yaw - s.yaw) > 0.1 then Acts.walk(k, t, p.X, p.Z, 1, 0.8, yaw) else t
		local dig = if k.air then 0.35 else 0.45
		k:pose(ready - 0.15, ready + 0.1, ready + dig - 0.05, ready + dig + 0.1, { lift = -0.06, neck = 0.12, head = -0.2, slide = 0.08, ears = -0.9, tail = 0.5, pitch = 0.05, fold = 0.5 })
		k:curve(ready, ready + dig, "roll", function(now: number): number
			return 0.06 * sin(20 * (now - ready)) * hill(now, ready, ready + 0.1, ready + dig - 0.12, ready + dig)
		end)
		k:wait(ready + dig)
		local hit = ready + dig + max(0.26, wind / 13)
		local over = look * V3(0, 0, -0.25)
		local y = if k.air then clamp(goal.Y - k:now(tool).Y, -k:room(), 6) else 0
		table.insert(k.stops, { hit, x + over.X, z + over.Z, y = y, yaw = yaw, how = if k.air then "fly" else "run" })
		local follow = look * V3(0, 0, -0.45) -- вес доезжает вслед за ударом
		table.insert(k.stops, { hit + 0.1, x + over.X + follow.X, z + over.Z + follow.Z, y = y, yaw = yaw, how = if k.air then "fly" else nil })
		k:pose(hit - 0.18, hit - 0.03, hit + 0.05, hit + 0.25, { neck = -0.26, head = -0.34, pitch = -0.08, ears = -0.9, slide = -0.03, beat = 0.6 })
		k:touch(tool, hit - 0.13, hit, hit + 0.03, hit + 0.2, V3(goal.X, high, goal.Z), 0.9)
		return hit, how
	elseif how == "paw" then
		local l = k:front(d)
		local len = k.len
		local reach = 0.62 * len
		local back = max(-l.a.Z + reach, 0.3 - Touch.front(k, top, 1.6))
		local aside = (k.beside or 0) * k.h
		local p = goal + look * V3(-l.a.X * 0.8 - d * aside, 0, if aside > 0 then max(0.8 * back, 0.3 - Touch.front(k, top, 1.6)) else back)
		local ready = Acts.walk(k, t, p.X, p.Z, 1, 0.8, yaw)
		local hit = ready + 0.58 + 0.012 * k.h
		local up = clamp((goal.Y - 0.6 * len) / max(1, k.foot.back - k.foot.front), 0, 0.55)
		if up > 0.08 and #k.legs >= 4 then
			k:rear(ready + 0.12, hit - 0.24, hit + 0.12, up + 0.1, { [l] = true })
		else
			k:pose(ready, hit - 0.15, hit - 0.1, hit + 0.02, { pitch = 0.08, slide = 0.04, neck = 0.14, lift = 0.01 })
		end
		k:pose(hit - 0.4, hit - 0.12, hit - 0.08, hit + 0.02, { chestY = 0.2 * d, look = -0.15 * d, ears = -0.5, jaw = -0.3 })
		k:pose(hit - 0.05, hit + 0.04, hit + 0.1, hit + 0.4, { chestY = -0.2 * d, roll = -0.08 * d, neck = -0.1, tail = 0.4 })
		k:paw(l, hit - 0.5, hit + 0.5, { { hit - 0.12, at(d * (1.2 + 0.6 * aside), 0.5 * len * power, 0.75 * len), -0.9 }, { hit, at(0, 0, 0.05), -0.5, hit = true }, { hit + 0.05, at(-d * 0.2, -0.1, 0), -0.4 }, { hit + 0.2, at(-d * 0.6, -0.2 * goal.Y, 0.5 * len), -0.3 } })
		return hit, how
	elseif how == "kick" then -- в прыжке двумя ногами
		local len = k.len
		local z = max(0.75 * len + 0.6, 0.6 - Touch.front(k, top, 1.6))
		local p = goal + look * V3(0, 0, z)
		local ready = Acts.walk(k, t, p.X, p.Z, 1, 0.8, yaw)
		local high = max(1.2, goal.Y - 0.25 * len)
		local b = p + look * V3(0, 0, min(1.2, Acts.room(k, p.X, p.Z, yaw, 1.2)))
		local down = k:leap(ready + 0.15, b.X, b.Z, 0, high, yaw)
		local time = sqrt(8 * high / Kit.G)
		local hit = down - time / 2
		for _, l in k.legs do
			local own = at(l.side * 0.55, 0, 0.1)
			k:paw(l, hit - 0.17, hit + 0.18, { { hit - 0.05, own + look * V3(0, 0, 0.8), -0.9 }, { hit, own, -1.1, hit = true }, { hit + 0.05, own, -1.1 } })
		end
		k:pose(hit - 0.15, hit - 0.02, hit + 0.03, hit + 0.2, { pitch = 0.35, ears = -0.9, tail = 0.8, jaw = -0.3, arms = 0.8 })
		return hit, how
	end
	-- Клюв, рука, хобот, щупальце: замах, миг тишины, удар.
	local tool = if how == "arm" then (if d > 0 then "armR" else "armL") elseif how == "trunk" then "trunk" elseif how == "tent" then "tentAL" else "nose"
	local x, z = Acts.stand(k, tool, goal, yaw, top, if how == "peck" then 0.86 else 0.84)
	local ready = Acts.walk(k, t, x, z, 1, 0.8, yaw)
	local hit = ready + 0.5 + 0.008 * k.h
	local h = k.h
	local side = if how == "arm" then d else 0
	k:touch(tool, hit - 0.55, hit - 0.2, hit + 0.05, hit + 0.4, function(now: number): Vector3
		local far = if now < hit then ease((hit - now) / 0.09) else ease((now - hit) / 0.16) * 0.7
		if how == "peck" then -- вся шея назад и вверх, потом клюв летит вперёд
			return at(0, 0.24 * h * far * power, (0.05 + 0.3 * h) * far)
		end
		return at(side * 0.14 * h * far, 0.16 * h * far * power, (0.05 + 0.17 * h) * far)
	end, 0.95)
	if how == "peck" then
		k:pose(hit - 0.5, hit - 0.2, hit - 0.09, hit, { pitch = 0.12 * power, slide = 0.05, lift = -0.03, ears = -0.6, tail = 0.4 })
	end
	k:pose(hit - 0.45, hit - 0.16, hit - 0.08, hit, { pitch = 0.16 * power, slide = 0.05, neck = 0.2, tail = 0.3, chestY = 0.22 * side, ears = 0.5, beat = 0.2, arms = 0.4 })
	k:pose(hit - 0.04, hit + 0.03, hit + 0.07, hit + 0.3, { pitch = -0.12 * power, slide = -0.035, tail = -0.2, chestY = -0.22 * side, neck = -0.08 })
	return hit, how
end

-- Где сейчас точка тела в осях сцены (для клубов снега и листьев), up: на сколько выше.
-- Парящему, у кого челюсть, плавник или хвост в игре метут снег: всю сцену держится выше на столько-то (маленький, выросший). Для вещей, у которых внизу делать нечего.
local ALOFT = { toxic_angler = { 1.5, 2.7 }, frost_narwhal = { 0.8, 1.6 }, astral_leviathan = { 0.8, 1.6 }, candy_hippocampus = { 1.1, 0.8 }, candy_glaucus = { 0.9, 0.6 } }
function Acts.aloft(k: any)
	local up = ALOFT[k.s]
	if up then
		k:pose(0, 0.5, k.full - 0.6, k.full, { lift = (if k.big then up[2] else up[1]) / k.h })
	end
end
function Acts.on(k: any, point: string, up: number?): (number) -> Vector3
	local own = k:now(point) + V3(0, up or 0, 0)
	return function(t: number): Vector3
		return k.path(t).at * own
	end
end
-- На какой высоте держать точку морды, чтобы челюсть, бивни и усы не ушли под землю.
function Acts.clear(k: any, point: string, y: number): number
	local own = k:tip(point).Y
	for i = 1, 6 do
		local name = "low" .. i
		if k:has(name) and k:tip(name).Z < k.foot.mid then
			y = max(y, own - k:tip(name).Y + 0.25)
		end
	end
	return y
end
-- Подбрасывает рыхлое (снег, листья) рогами, руками или щупальцами: n раз, каждый раз выше. top: насколько высоко рыхлое, в котором можно стоять.
-- on(секунда броска, который раз, место). Возвращает секунду последнего броска.
function Acts.scoop(k: any, t: number, c: Vector3, n: number, top: number, on: (number, number, Vector3) -> ()): number
	local h, d = k.h, k.dir
	local arms = if k.kind == "hand" and k:has("armR") then { "armR", "armL" } elseif k.kind == "tent" then { "tentAL", "tentAR" } elseif k.big and k:has("trunk") then { "trunk" } else { "nose" }
	local head = arms[1] == "nose" or arms[1] == "trunk"
	local goal = c + V3(0, if head then Acts.clear(k, arms[1], if k.kind == "hoof" then max(1.8, 0.26 * h) else 1.6) else 1.3, if head then 3.1 else 2.4)
	local _, z = Acts.stand(k, arms[1], goal + V3(if head then 0 else k:tip(arms[1]).X * 0.8, 0, 0), 0, top, 0.9)
	local ready = Acts.walk(k, t, c.X, z, 1, 0.9, 0) + 0.12
	local high = h * (if head then 0.38 else 0.45)
	local pace = 0.72 + 0.006 * h
	local last = ready + 0.35 + pace * n
	local function toss(i: number): number
		return ready + 0.35 + pace * (i - 1) + 0.12 * pace
	end
	if k.s == "yeti_king" then -- стоит на руках: гребёт одной, потом другой
		arms = {}
		for i = 1, n do
			local l = k:front(if i % 2 == 0 then -d else d)
			local p = toss(i)
			local low = goal + V3(l.side * 1.6, -0.4, 0.4)
			k:paw(l, p - 0.5, p + 0.48, { { p - 0.2, low + V3(0, 1.4, 1), -0.6 }, { p - 0.08, low, -0.4, hit = true }, { p + 0.12, low + V3(0, 0.75 * k.len, 1.6), -0.9 } })
			k:pose(p - 0.1, p + 0.1, p + 0.16, p + 0.4, { chestY = -0.16 * l.side, look = 0.1 * l.side })
		end
	end
	for _, arm in arms do
		local mine = if #arms == 1 then 0 elseif k:tip(arm).X > 0 then 1 else -1
		k:touch(arm, ready - 0.1, ready + 0.32, last, last + 0.4, function(now: number): Vector3
			local w = (now - ready - 0.35) / pace + 0.35
			local i = clamp(math.floor(w), 0, n - 1)
			local u = w - i -- 0 внизу, 0.65 бросок
			local grow = 0.6 + 0.4 * (i + 1) / n
			local lift = if w < 0 then 0 else ease((u - 0.33) / 0.2) * (1 - ease((u - 0.74) / 0.26)) * grow
			local dip = if u < 0.35 then sin(pi * max(0, u) / 0.35) else 0
			return goal + V3(mine * (1.1 + 0.9 * lift), (high + 0.8) * lift - 0.3 * dip, 1.1 * lift - 0.9 * dip)
		end, 0.95)
	end
	k:look(ready, "", 0)
	for i = 1, n do
		local p, s = toss(i), 0.55 + 0.45 * i / n
		k:pose(p - 0.32, p - 0.14, p - 0.08, p, { pitch = -0.08 * s, lift = (if k.kind == "hoof" then -0.025 else -0.07) * s, slide = -0.01, ears = -0.5, chest = -0.05 })
		k:pose(p - 0.06, p + 0.08, p + 0.14, p + 0.36, { pitch = 0.13 * s, neck = if head then 0.2 * s else 0.1, lift = 0.012, tail = 0.5, ears = 0.6, jaw = -0.25, roll = 0.04 * (if i % 2 == 0 then 1 else -1) })
		on(p, i, goal)
	end
	return toss(n)
end

---------------------------------------------------------------------------
-- Чувства
---------------------------------------------------------------------------
-- Испугался: подскок назад на всех лапах, приземлился присев. Возвращает секунду касания.
function Acts.startle(k: any, t: number, power: number, far: number?): number
	local s = k:last()
	local yaw = s.yaw
	local back = Acts.room(k, s[2], s[3], yaw, far or (0.8 + 0.11 * k.h) * power)
	local p = V3(s[2], 0, s[3]) + A(0, yaw, 0) * V3(0, 0, back)
	k:pose(t, t + 0.07, t + 0.3, t + 0.6, { ears = 0.9, neck = 0.24, head = 0.06, jaw = -0.45, flash = 0.6, arms = 0.9, spread = 1, beat = 0.6, tail = if k.s == "inferno_dragon" then 0 else 0.7 }) -- драконий хвост, вздрогнув, бил в пол и отрывал лапы раньше прыжка
	local down
	if k.air then
		k:wait(t)
		k:glide(t + 0.28, p.X, s.y * 0.3 + (0.6 + 0.05 * k.h) * power, p.Z, yaw)
		k:glide(t + 0.75, p.X, 0, p.Z, yaw)
		k:pose(t, t + 0.1, t + 0.25, t + 0.6, { pitch = if k.s == "astral_leviathan" then 0.08 else 0.25 })
		down = t + 0.6
	else
		local keep = k.body.sink
		k.body.sink = min(keep, 0.15 + 0.01 * k.h)
		down = k:leap(t, p.X, p.Z, 0, (0.45 + 0.045 * k.h) * power, yaw)
		k.body.sink = keep
		k:cue(down, "thud", 0.5)
	end
	k:pose(down - 0.05, down + 0.1, down + 0.3, down + 0.6, { lift = -0.05, slide = 0.03, neck = 0.1 })
	return down
end
-- Вещь подаёт голос первой (Bow, k.hint). at: оси вещи. move(s, узел): как она качнулась, s гаснет от размаха 1. clump: на неё упал ком снега.
function Acts.call(k: any, at: Vector3, kind: string, count: number, move: (number, string) -> (CFrame?, Vector3?), clump: boolean?)
	k.hint = { once = true, cue = "voice", power = 0.35, at = k.thing * at, kind = kind, count = count, clump = clump, move = function(u: number, node: string): (CFrame, Vector3?)
		local cf, size = move(sin(17 * u) * (1 - u) ^ 2, node)
		return cf or CFrame.identity, size
	end }
end
-- Ветер в морду: шерсть, уши, хвост назад, глаза закрыты, упёрся.
function Acts.blown(k: any, a: number, b: number, power: number)
	k:pose(a, a + 0.08, b - 0.1, b + 0.2, { ears = -1, shut = 1, neck = 0.1 * power, head = 0.08, slide = 0.06 * power, tail = -0.2, whip = 0.3, lift = -0.03, arms = -0.3 })
	k:curve(a, b, "tilt", function(now: number): number
		return 0.09 * power * sin(31 * (now - a)) * hill(now, a, a + 0.1, b - 0.15, b)
	end)
	k:curve(a, b, "roll", function(now: number): number
		return 0.035 * power * sin(23 * (now - a) + 1) * hill(now, a, a + 0.1, b - 0.15, b)
	end)
end
-- Хобот отстаёт от удара в hit, качается и взлетает: протрубил в call.
function Acts.trumpet(k: any, call: number, hit: number)
	k:raw(function(now: number, out: { [string]: Vector3 })
		local high = Kit.hill(now, call - 0.12, call + 0.2, call + 0.62, call + 1.05)
		for i = 1, 5 do
			local late = hit - 0.1 + 0.05 * i
			local wave = Kit.ring(now, late, 0.42 + 0.06 * i, 9 - i * 0.5, 2.6) * (1 - high)
			out[`Trunk{i}`] = (out[`Trunk{i}`] or Vector3.zero) + Vector3.new(wave + high * (if i == 1 then 0.95 else 0.42) + 0.05 * high * math.sin(now * 40 + i), 0, 0)
		end
	end)
	k:pose(call - 0.12, call + 0.2, call + 0.6, call + 1.05, { neck = 0.32, head = 0.16, pitch = 0.05, jaw = -0.8, ears = 0.8, tail = 0.6 })
	k:cue(call + 0.05, "trumpet", 0.9)
end
-- Чих: щекотно, вдох, вдох, апчхи. Возвращает секунду чиха; тело отбросило назад.
function Acts.sneeze(k: any, t: number, power: number, lies: boolean?): number -- lies: чихает лёжа, корпус на месте
	local hit = t + 0.85
	local j = if lies then 0 elseif k.kind == "hoof" then 0.4 else 0.85 -- на тонких прямых ногах корпусу некуда нырять
	local deep = if lies and k.s == "void_tarasque" then 0.35 else 1 -- лежит, а клыки до земли: кивает мельче
	local huge = k.air and k.big -- парящего великана чих подбрасывает плавно: от рывка вниз хвост хлещет по снегу
	if huge then
		k:pose(t, hit - 0.05, hit + 0.35, hit + 1.3, { lift = 0.1 })
	end
	k:pose(t, t + 0.18, t + 0.24, t + 0.38, { neck = 0.14, head = 0.1, shut = 0.6, ears = 0.3, jaw = -0.12 })
	k:pose(t + 0.32, t + 0.5, t + 0.54, t + 0.64, { neck = 0.22, head = 0.16, shut = 0.8, ears = 0.4, jaw = -0.25, pitch = 0.03 })
	k:pose(t + 0.56, hit - 0.08, hit - 0.03, hit + 0.02, { neck = 0.36, head = 0.24, shut = 1, ears = 0.6, jaw = -0.5, pitch = if huge then 0.05 else 0.12 * j, slide = if huge then -0.08 else 0.06 * j, lift = if huge then 0 else 0.02 * j, chest = 0.06 })
	k:pose(hit - 0.05, hit + 0.06, hit + 0.12, hit + 0.42, { neck = -0.34 * deep, head = -0.3 * deep, shut = 1, ears = -1, jaw = -0.6, pitch = -0.14 * j, slide = if huge then -0.13 else -0.05 * j, lift = if huge then 0 else -0.08 * j, tail = if huge then 0.35 else 0.8, chest = -0.08, spread = 0.7, arms = 0.6 })
	k:cue(hit, "sneeze", power)
	return hit
end
-- Танцует с a до b, beat: секунд на удар. У каждого тела свой танец.
-- Раскачка в такт, видная по силуэту: на каждый удар тело переваливается на другую сторону, одно крыло или рука вверх, другая вниз. dir: в какую сторону первый удар.
function Acts.sway(k: any, a: number, b: number, beat: number, amp: number, dir: number)
	local function side(now: number): number -- от -1 до 1, на ударе уже там
		local p = (now - a) / beat
		local n = math.floor(p)
		local to = if n % 2 == 0 then dir else -dir
		return (if n == 0 then 0 else -to) + (if n == 0 then to else 2 * to) * ease((p - n) / 0.45)
	end
	local function on(now: number): number
		return hill(now, a, a + 0.1, b - 0.25, b)
	end
	k:curve(a, b, "roll", function(now: number): number
		return 0.2 * amp * side(now) * on(now)
	end)
	k:curve(a, b, "tilt", function(now: number): number -- голова держится прямее тела
		return -0.16 * amp * side(now) * on(now)
	end)
	k:raw(function(now: number, out: { [string]: Vector3 })
		if now > a and now < b then
			local s = side(now) * on(now)
			for _, q in { { "R", 1 }, { "L", -1 } } do
				local up = math.clamp(-s * (q[2] :: number), -0.35, 1) * amp
				out["Wing" .. q[1]] = V3(0, 0, (q[2] :: number) * 0.75 * up)
				out["Arm" .. q[1]] = V3(0.9 * up, 0, (q[2] :: number) * 0.55 * up)
			end
		end
	end)
end
function Acts.dance(k: any, a: number, b: number, beat: number, on: ((number, number) -> ())?, amp: number?): number
	local m = amp or 1
	local n = 0
	local t = a
	local s = k:last()
	local kind = k.kind
	if kind == "hop" or k.s == "shroom_armadillo" then -- подскоки из стороны в сторону с поворотом, последний на место
		Acts.sway(k, a, a + beat * math.ceil((b - a) / beat - 0.01), beat, m, k.dir)
		while t + beat < b do
			n += 1
			local side = if n % 2 == 1 then k.dir else -k.dir
			local wide = if t + 2 * beat >= b then 0 else side
			local yaw = s.yaw + 0.45 * m * wide
			local keep = k.body.sink
			k.body.sink = 0.09
			local down = k:leap(t, s[2] + 0.07 * k.h * wide, s[3], 0, min(1.6, Kit.G * (beat - 0.2) ^ 2 / 8), yaw)
			k.body.sink = keep
			k:cue(down, "thud", 0.25)
			k:pose(t, down - 0.1, down + 0.02, down + beat * 0.7, { ears = 0.6, tail = 0.8, whip = 0.8 * side, curl = 0.3 * side })
			k:pose(down - 0.02, down + 0.06, down + 0.08, down + 0.2, { lift = -0.06 })
			if on then
				on(down, n)
			end
			t = down + max(0.06, beat - (down - t) - 0.02)
		end
		return t
	end
	local steps = k.legs
	if (kind == "bird" or kind == "hand") and b - a > beat then
		Acts.sway(k, a, a + beat * math.floor((b - a) / beat + 0.01), beat, m, k.dir)
	end
	while t + beat <= b do
		n += 1
		local side = if n % 2 == 0 then k.dir else -k.dir
		local hit = t + beat * 0.5
		if on then
			on(hit, n)
		end
		if k.air then -- покачивается и закладывает виражи
			k:pose(t, hit, hit + 0.04, t + beat * 1.3, { roll = 0.26 * m * side, lift = -0.03, tail = 0.5, look = 0.2 * side, beat = 0.5, tilt = -0.2 * side })
		elseif kind == "bird" then -- кивает и приподнимает крылья
			k:pose(t, hit, hit + 0.04, t + beat, { neck = -0.24 * m, head = 0.12, lift = -0.05 * m, tilt = 0.2 * m * side, spread = 0.7, beat = 0.5, tail = 0.4 })
			k:pose(hit, hit + beat * 0.4, hit + beat * 0.45, hit + beat * 0.9, { neck = 0.14 * m, shift = 0.03 * m * side, roll = 0.05 * m * side })
		elseif kind == "hand" then -- руки вверх и вниз
			k:pose(t, hit, hit + 0.04, t + beat, { arms = if n % 2 == 0 then 1.2 else 0.3, reach = 0.5, lift = -0.05 * m, roll = 0.09 * m * side, chestY = 0.2 * m * side, tilt = 0.2 * side, neck = 0.08 })
		elseif kind == "tent" then
			k:pose(t, hit, hit + 0.04, t + beat, { roll = 0.13 * m * side, lift = -0.05, arms = 0.9, curl = 0.5 * side, tilt = 0.22 * side, spread = 0.6 })
		else -- топает по очереди, бёдра в одну сторону, голова в другую
			local heavy = kind == "heavy"
			k:pose(t, hit, hit + 0.04, t + beat * 1.2, { roll = (if heavy then 0.1 else 0.07) * m * side, shift = 0.03 * m * side, lift = -0.045, chestY = 0.12 * m * side, look = -0.2 * m * side, tilt = 0.22 * m * side, neck = (if n % 2 == 0 then 0.1 else -0.08) * (2 * m - 1), tail = 0.5, whip = 0.6 * side, ears = 0.4 * side })
			local l = steps[1]
			for _, q in steps do
				if q.side == side and q.front == (n % 4 < 2) then
					l = q
				end
			end
			if l and #steps >= 4 then
				local rest = A(0, s.yaw, 0) * V3(l.a.X, 0, l.a.Z) + V3(s[2], 0, s[3])
				k:paw(l, hit - beat * 0.42, hit + 0.02, { { hit - beat * 0.14, rest + V3(0, (if m > 2 then 0.4 else 0.26) * k.len, 0), -0.4 }, { hit, rest, 0, hit = true } })
			end
			k:cue(hit, "thud", if heavy then 0.45 else 0.2)
		end
		t += beat
	end
	return t
end
-- Отбросило назад на лапах. Возвращает, когда остановился.
function Acts.recoil(k: any, t: number, far: number): number
	local s = k:last()
	local yaw = s.yaw
	local back = Acts.room(k, s[2], s[3], yaw, if k.air then far else min(far, 2.2))
	local p = V3(s[2], 0, s[3]) + A(0, yaw, 0) * V3(0, 0, back)
	if k.air then
		k:wait(t)
		k:glide(t + 0.5, p.X, 0, p.Z, yaw)
		k:pose(t, t + 0.12, t + 0.3, t + 0.7, { pitch = 0.2, tail = 0.5 })
		return t + 0.5
	elseif back < 0.3 then
		return t + 0.2
	end
	local stop = k:skid(t, max(0.3 + 0.06 * back, back / 3), p.X, p.Z, yaw)
	k:cue(t + 0.05, "skid", 0.6)
	k:snow(t + 0.08, (V3(s[2], 0.1, s[3]) + p) / 2, 1.4, 0.7)
	k:pose(t - 0.03, t + 0.1, stop - 0.05, stop + 0.25, { pitch = 0.16, neck = 0.2, lift = -0.05, ears = 0.8, jaw = -0.35, F = { 0, -0.3, 0 }, B = { 0, -0.25, 0 } })
	return stop
end
-- Остаток времени от того же дела: стряхивает с себя то, что набралось (солома, снег, сахарная пудра), вслушивается и встряхивается ещё раз, слабее.
function Acts.shed(k: any, a: number, z: number, what: string, count: number)
	local n = max(1, math.floor((z - a) / 1.25 + 0.3))
	local step, s = (z - a) / n, k:last()
	local soft = if k.big and k.s == "void_tarasque" then 0.4 else 1 -- колени у снега: от полной тряски лапы ехали
	for i = 0, n - 1 do
		local at, power = a + i * step, 1 - 0.3 * i
		k:move("shake", at + 0.15, min(0.95, step - 0.15), 0.9 * power * soft)
		k:pose(at, at + 0.12, at + 0.2, at + 0.5, { lift = -0.03 * soft, neck = -0.12, ears = -0.5 })
		Touch.burst(k, at + 0.32, V3(s[2], 0.62 * k.h, s[3]), what, math.ceil(count * power), 1)
		k:pose(at + 0.75 * step, at + 0.85 * step, at + 0.95 * step, at + 1.15 * step, { tilt = (if i % 2 == 0 then 0.3 else -0.3) * k.dir, neck = 0.1, ears = 0.6, tail = 0.4 })
	end
end
-- Три касания по нарастающей: с ходу мордой, лапой посильнее, со всей силы. Первое к 0,8 с. loud: вещь слишком мелкая или до неё далеко, топает с места.
-- on(i, секунда, сила): что ответила вещь. how: чем бить второй и третий раз. same: и первый раз тем же. Возвращает секунду третьего.
function Acts.stomp(k: any, t: number, power: number): number
	local s = k:last()
	k:pose(t, t + 0.15, t + 0.25, t + 0.4, { neck = 0.1, tilt = 0.2 * k.dir, ears = 0.4 })
	local at = k:leap(t + 0.1, s[2], s[3], 0, 0.5 + 0.9 * power, s.yaw)
	k:cue(at, "thud", 0.6 + 0.4 * power)
	k:snow(at, V3(s[2], 0.1, s[3] + k.foot.mid), 2 + power, power)
	return at
end
function Acts.trio(k: any, goal: Vector3, yaw: number, top: number, how: string?, loud: boolean, on: (number, number, number) -> (), same: boolean?, two: boolean?): number -- two: дело короткое, а зверю далеко: два тычка вместо трёх
	local hit
	if loud then
		hit = Acts.stomp(k, 0.1, 0.3)
	elseif same then
		hit = (Acts.strike(k, 0.02, goal, yaw, top, 0.35, how))
	else
		local tool = if k:has("trunk") then "trunk" elseif k.kind == "tent" then "tentAL" else "nose"
		k:look(0, "thing", 0.9)
		local x, z = Acts.stand(k, tool, goal, yaw, top, 0.86)
		local ready = Acts.walk(k, 0.02, x, z, 1.9, 0.45, yaw)
		hit = max(ready + 0.12, 0.62)
		k:touch(tool, hit - 0.45, hit, hit + 0.05, hit + 0.3, goal, 0.95)
		k:pose(hit - 0.3, hit - 0.05, hit + 0.03, hit + 0.2, { jaw = -0.25, ears = 0.3 })
	end
	on(1, hit, 0.2)
	k:pose(hit + 0.05, hit + 0.2, hit + 0.3, hit + 0.45, { tilt = 0.25 * k.dir, ears = 0.7, tail = 0.4 }) -- ого
	for i = if two then 3 else 2, 3 do
		local power = if i == 2 then 0.55 else 1
		hit = if loud then Acts.stomp(k, hit + 0.35, power) else (Acts.strike(k, hit + (if i == 2 then 0.2 else 0.3), goal, yaw, top, power, how))
		on(i, hit, power)
	end
	return hit
end
return Acts
