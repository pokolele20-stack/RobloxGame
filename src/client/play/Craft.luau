--!nonstrict
-- Приёмы сцен у вещей: чем этот зверь трогает вещь, где для этого встаёт и как наклоняется. Лапы при этом стоят на снегу.
--   local s = Craft.skin(k)                       поверхность вещи: s(y) на какой глубине сцены она со стороны зверя на высоте y
--   local m = Craft.bump(k, t, { y = 3 })         подошёл, замахнулся, ткнул. m.hit миг касания, m.free когда отпустил, m.p место
local Acting = require(script.Parent.Parent.Acting)
local Bow = require(script.Parent.Bow)
local Bits = require(script.Parent.Bits)
local Hull = require(script.Parent.Hull)
local Kit = require(script.Parent.Kit)
local Skins = require(script.Parent.Skins)

local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, max, min, abs, sin, cos, clamp, floor = math.pi, math.max, math.min, math.abs, math.sin, math.cos, math.clamp, math.floor
local Craft = {}
local ease, hill = Kit.ease, Kit.hill

local parsed: { [string]: { { number } } } = {}
-- Расстояние от оси вещи до её поверхности со стороны, откуда смотрит зверь.
function Craft.skin(k: any): (number, number?, number?) -> number
	local id = k.info.thing.id
	local list = parsed[id]
	if not list then
		list = {}
		for j, row in (Skins :: any)[id] do
			list[j] = {}
			for q in string.gmatch(row, "%S+") do
				table.insert(list[j], tonumber(q) :: number / 10)
			end
		end
		parsed[id] = list
	end
	local c = k:at(0, 0, 0)
	return function(y: number, x: number?, z: number?): number
		if y < 0 then
			return 0
		end
		local d = k.thing:VectorToObjectSpace(V3((x or 0) - c.X, 0, (z or 0) - c.Z))
		local side = math.atan2(d.X, d.Z) / (pi / 8) % 16
		side = if side >= 16 then 0 else side -- минус ничтожный угол по модулю 16 округляется до самих шестнадцати
		local j = floor(side)
		local one, two = list[j + 1], list[(j + 1) % 16 + 1]
		local i = clamp((y - 0.25) / 0.5 + 1, 1, #one)
		local a = floor(i)
		local b = min(#one, a + 1)
		local p, q = one[a] + (two[a] - one[a]) * (side - j), one[b] + (two[b] - one[b]) * (side - j)
		return p + (q - p) * (i - a)
	end
end
-- Самое широкое место вещи между высотами.
function Craft.wide(skin: (number) -> number, from: number, to: number): number
	local r = 0
	for y = from, to, 0.25 do
		r = max(r, skin(y))
	end
	return r
end

-- Кости, которые тянут точку. Грудь не гнётся: на ней передние ноги.
local function chain(k: any, point: string): { string }
	local list = k:chain(point)
	if #list == 0 then
		list = k:chain("nose")
	end
	local held = false
	for _, l in k.legs do
		held = held or (l.parent and k.rig.nodes[l.parent].name == "Chest") or l.parent == "Chest"
	end
	if held and #list > 1 and list[#list] == "Chest" then
		table.remove(list)
	end
	return list
end

-- Дальше этого от оси вещи её нет ни с какой стороны, по высотам через полstud.
local rims: { [string]: { number } } = {}
local function rim(k: any): { number }
	local id = k.info.thing.id
	local out = rims[id]
	if not out then
		Craft.skin(k)
		out = {}
		local high = 1
		for _, row in parsed[id] do
			high = max(high, #row)
		end
		for i = 1, high do
			local far = 0
			for d = -1, 1 do
				for _, row in parsed[id] do
					far = max(far, row[clamp(i + d, 1, #row)] or 0)
				end
			end
			out[i] = far
		end
		rims[id] = out
	end
	return out
end

-- Шкура зверя точками в покое (оси сцены, стоит в нуле). head: кость гнётся вместе с шеей list; лапы отдельно, они остаются на снегу.
type Spot = { p: Vector3, head: boolean, leg: boolean, tail: boolean, j: number } -- j: на какой кости цепочки сидит, 0: на теле
local function shape(k: any, list: { string }): { Spot }
	local top = list[#list]
	-- Дело меряет зверя много раз с одной и той же шеей.
	local key = `{table.concat(list, " ")} {k.rig.scale}`
	local kept = k.info.shapes or {}
	k.info.shapes = kept
	if kept[key] then
		return kept[key]
	end
	local out: { Spot } = {}
	local claws = k.s == "magma_therizino" and top ~= "ArmL1" and top ~= "ArmR1" -- когти поджаты назад, см. tuck
	local legs = {}
	for _, l in k.legs do
		for _, name in l.bones do
			legs[name] = true
		end
	end
	for bone, text in (Hull :: any)[k.s] or {} do
		local i = k.rig.index[bone]
		if not i or claws and string.sub(bone, 1, 3) == "Arm" then
			continue
		end
		local head, leg, up = false, false, i
		local on = 0
		while up do
			local node = k.rig.nodes[up]
			head = head or node.name == top
			if on == 0 then
				on = table.find(list, node.name) or 0
			end
			leg = leg or legs[node.name] == true
			up = node.parent
		end
		local home, n = k.rig.nodes[i].home, {}
		for q in string.gmatch(text, "%S+") do
			table.insert(n, tonumber(q) :: number / 10)
		end
		for j = 1, #n, 3 do
			table.insert(out, { p = home + V3(n[j], n[j + 1], n[j + 2]) * k.rig.scale, head = head, leg = leg, tail = string.sub(bone, 1, 4) == "Tail", j = on })
		end
	end
	kept[key] = out
	return out
end
-- Насколько глубоко точка сидит в вещи (плюс внутри).
local function deep(skin: any, c: Vector3, p: Vector3): number
	local dx, dz = p.X - c.X, p.Z - c.Z
	local d2 = dx * dx + dz * dz
	if p.Y < 0 or d2 > 40 then
		return -9
	end
	local r = skin(p.Y, p.X, p.Z)
	return if r <= 0 then -9 else r - math.sqrt(d2)
end

-- Насколько парящий висит выше, чем стоит модель.
local function hover(k: any): number
	return if k.air then k:now("belly").Y - k:tip("belly").Y else 0
end
Craft.hover = hover

-- Как достать точкой тела до goal (оси сцены): где встать, насколько наклониться и присесть, чтобы больше ничем вещь не задеть. Шею гнёт так же, как потом Reach.
-- soft: насколько в неё можно уйти. Парящий поднимается сам: y.
export type Plan = { miss: number?, point: string, z: number, y: number, tilt: number, cost: number, deep: number, chain: { string }, drop: number }
local PASS = { 0.4, 0.4, 0.75, 0.75, 1 }
-- Числа от a до b, начиная с ближайшего к mid: дешёвые способы раньше, и дорогие отсекаются, не считаясь.
local function near(a: number, b: number, mid: number): { number }
	local out = {}
	for i = a, b do
		table.insert(out, i)
	end
	table.sort(out, function(p: number, q: number): boolean
		local x, y = abs(p - mid), abs(q - mid)
		return if x == y then p < q else x < y
	end)
	return out
end
-- cap: способ дороже этого не нужен, на нём поиск прекращается. rough: прикинуть цену по редким пробам, чтобы дорогие способы потом отсеклись сразу.
function Craft.plan(k: any, point: string, goal: Vector3, soft: number?, most: number?, cap: number?, rough: boolean?): Plan
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	local tip, list = k:tip(point), chain(k, point)
	local n, limit = #list, most or 0.85
	local mild = soft or 0
	local far = rim(k)
	local function dig(p: Vector3): number -- deep, но заведомо чужое место не меряет
		local dx, dz = p.X - c.X, p.Z - c.Z
		local d2 = dx * dx + dz * dz
		if p.Y < 0 or d2 > 40 then
			return -9
		end
		local r = (far[clamp(floor((p.Y - 0.25) / 0.5 + 1), 1, #far)] or 0) + 0.15
		if d2 > r * r then
			return r - math.sqrt(d2) - 0.15
		end
		return deep(skin, c, p)
	end
	local hang = hover(k)
	local off = if k.air then k:now(point) - tip - V3(0, hang, 0) else Vector3.zero -- в воздухе голова держится не там, где у модели: выше и ближе, чем тело
	if k.air then
		goal -= off
	end
	local back = Bow.axis(k, -1)
	-- Сцену строят дважды (второй раз со сдвигом начала), а место у вещи то же.
	local plans = k.info.plans or {}
	k.info.plans = plans
	local key = `{point} {goal} {soft} {most} {c} {off} {hang} {back} {k.thing.LookVector}`
	if plans[key] then
		return table.clone(plans[key])
	end
	local home: { Vector3 } = {}
	for j, name in list do
		home[j] = k.rig.nodes[k.rig.index[name]].home
	end
	local long = (tip - home[n]).Magnitude
	local span = 0 -- вся цепочка, вытянутая в струну
	for j = 1, n do
		span += ((if j == 1 then tip else home[j - 1]) - home[j]).Magnitude
	end
	local best: Plan? = nil
	local cost = cap or 1e9
	local air: boolean = k.air
	local floorY = 99 -- ниже этого парящий ляжет на снег
	local body, head, feet: { Vector3 } = {}, {}, {}
	for _, q in shape(k, list) do
		if q.leg and not air then
			table.insert(feet, q.p)
		elseif q.j > 0 then
			local h = home[q.j]
			table.insert(head, { x = q.p.X, y = q.p.Y - h.Y, z = q.p.Z - h.Z, j = q.j, up = min(q.p.Y, 0.15) })
		else
			table.insert(body, { x = q.p.X, y = q.p.Y - back.Y, z = q.p.Z - back.Z, up = min(q.p.Y, 0.15) })
		end
		floorY = min(floorY, q.p.Y)
	end
	local toes: { [number]: number } = {} -- ноги стоят, их место зависит только от отхода
	local steps = near(if mild >= 9 then -14 else -5, if air then -3 else 11, if air then -4 else 0)
	local py, pz, ang, rel = table.create(n + 1, 0), table.create(n + 1, 0), table.create(n, 0), table.create(n, 0)
	for _, i in near(if air and limit > 1.1 then -25 elseif air then -14 elseif point == "trunk" then 0 elseif #k.legs == 2 then -9 elseif #k.legs > 4 then -2 else -7, 7, 0) do -- короткие столбы под бахромой: низко не кланяется, иначе ноги отрываются
		local a = i * 0.05
		if 1.6 * abs(a) >= cost then
			break
		end
		if rough and i % 3 ~= 0 then
			continue
		end
		local ca, sa = cos(a), sin(a)
		local sag = 0 -- насколько наклон опускает нижнюю точку парящего
		if air then
			sag = 9
			for _, q in body do
				sag = min(sag, back.Y + ca * q.y - sa * q.z)
			end
			for _, q in head do
				local h = home[q.j]
				sag = min(sag, back.Y + ca * (q.y + h.Y - back.Y) - sa * (q.z + h.Z - back.Z))
			end
			sag = floorY - sag
		end
		local ty = back.Y + ca * (tip.Y - back.Y) - sa * (tip.Z - back.Z)
		local tz = back.Z + sa * (tip.Y - back.Y) + ca * (tip.Z - back.Z)
		for low = 0, if air or rough or #k.legs > 4 then 0 elseif #k.legs == 2 then 4 else 2 do -- насколько присел
			Kit.breathe()
			local squat = -0.05 * low * k.h
			local crush = 0 -- нога короче складки не станет: ниже этого стопа уходит под снег
			if k.kind == "hoof" then -- у остальных ноги гнутся глубже
				for _, l in k.legs do
					local down = l.h.Y - (back.Y + ca * (l.h.Y - back.Y) - sa * (l.h.Z - back.Z) + squat)
					crush = max(crush, down - 0.75 * l.room)
				end
			end
			for _, step in steps do
				if rough and step % 3 ~= 0 then
					continue
				end
				local z = if air then goal.Z - tz + (step + 4) * 0.07 * k.h else step * 0.05 * k.h
				local y = if air then clamp(goal.Y - hang - ty, sag - hang - floorY + 0.1 + 0.05 * k.h, 0.9 * k.h) else squat
				local v = 14 * crush + 1.6 * abs(a) + (if air then 0.1 elseif k.kind == "hop" then 1 else 0.4) * abs(z) / k.h + 0.12 * low
				if v >= cost or not air and V3(0, goal.Y - y - ty, goal.Z - z - tz).Magnitude > 1.6 * long then
					continue
				end
				if not air then -- нога в вещи не стоит никогда
					local on = toes[step]
					if not on then
						on = -9
						for _, p in feet do
							on = max(on, dig(p + V3(0, 0, z)))
						end
						toes[step] = on
					end
					v += 8 * max(0, on)
					if v >= cost then
						continue
					end
				end
				-- Дешевле этого не выйдет: корень цепочки дальше, чем она тянется, а довод точки стоит изгиба.
				local ry, rz = back.Y + ca * (home[n].Y - back.Y) - sa * (home[n].Z - back.Z) + y + hang, back.Z + sa * (home[n].Y - back.Y) + ca * (home[n].Z - back.Z) + z
				local gap = math.sqrt((goal.Y - y - hang - ty) ^ 2 + (goal.Z - z - tz) ^ 2)
				if v + 14 * max(0, math.sqrt((goal.Y - ry) ^ 2 + (goal.Z - rz) ^ 2) - span - 0.05) + 0.35 * max(0, gap - 0.05) / span >= cost then
					continue
				end
				-- Цепочка доворачивается, как в Reach.
				for j = 1, n + 1 do
					local h = if j > n then tip else home[j]
					py[j] = back.Y + ca * (h.Y - back.Y) - sa * (h.Z - back.Z) + y + hang
					pz[j] = back.Z + sa * (h.Y - back.Y) + ca * (h.Z - back.Z) + z
					if j <= n then
						ang[j], rel[j] = a, 0
					end
				end
				for _, share in PASS do
					for j = 1, n do
						local ay, az, by, bz = py[n + 1] - py[j], pz[n + 1] - pz[j], goal.Y - py[j], goal.Z - pz[j]
						local turn = math.atan2(ay * bz - az * by, ay * by + az * bz) * share
						local to = clamp(rel[j] + turn, -limit, limit)
						turn = to - rel[j]
						rel[j] = to
						local cc, ss = cos(turn), sin(turn)
						for m = 1, j do
							ang[m] += turn
							if m < j then
								local dy, dz = py[m] - py[j], pz[m] - pz[j]
								py[m], pz[m] = py[j] + cc * dy - ss * dz, pz[j] + ss * dy + cc * dz
							end
						end
						py[n + 1], pz[n + 1] = py[j] + cc * ay - ss * az, pz[j] + ss * ay + cc * az
					end
				end
				local miss = math.sqrt((py[n + 1] - goal.Y) ^ 2 + (pz[n + 1] - goal.Z) ^ 2)
				v += 14 * max(0, miss - 0.05)
				for j = 1, n do
					v += 0.35 * abs(rel[j])
				end
				if v >= cost then
					continue
				end
				local deepest, under = -9, 0
				local lost = false -- уже хуже найденного: дальше тело не меряет
				for _, q in head do -- бивни и подбородок не пашут снег
					local cj, sj = cos(ang[q.j]), sin(ang[q.j])
					local root = off + V3(0, py[q.j], pz[q.j])
					local p = V3(q.x, py[q.j] + cj * q.y - sj * q.z, pz[q.j] + sj * q.y + cj * q.z)
					under = max(under, q.up - p.Y)
					p += off
					deepest = max(deepest, dig(p), dig(p:Lerp(root, 0.45))) -- точка и место на полпути к кости: клок длинный, его середина тоже задевает
					if v + 4 * max(0, deepest + 0.15 - mild) + 14 * under >= cost then
						lost = true
						break
					end
				end
				if lost then
					continue
				end
				for _, q in body do
					local p = V3(q.x, back.Y + ca * q.y - sa * q.z + y + hang, back.Z + sa * q.y + ca * q.z + z)
					under = max(under, q.up - p.Y)
					deepest = max(deepest, dig(p))
					if v + 4 * max(0, deepest + 0.15 - mild) + 14 * under >= cost then
						lost = true
						break
					end
				end
				if lost then
					continue
				end
				v += 4 * max(0, deepest + 0.15 - mild) + 14 * under
				if v < cost then
					cost, best = v, { miss = miss, point = point, z = z, y = y + hang, tilt = a, cost = v, deep = deepest, chain = list, drop = if air then 0 else 0.05 * low }
				end
			end
		end
	end
	local out = best or { point = point, z = 0, y = hang, tilt = 0, cost = 99, deep = 0, chain = list, drop = 0 }
	if not rough and (best or not cap) then
		plans[key] = table.clone(out)
	end
	return out
end
-- Сколько отойти назад, чтобы стойка с наклоном тела tilt и шеи neck (вверх плюс) не задевала вещь: место z.
function Craft.room(k: any, tilt: number?, neck: number?, gap: number?): number
	local list = chain(k, "nose")
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	local a = tilt or 0
	local back = Bow.axis(k, -1)
	local root: Vector3 = k.rig.nodes[k.rig.index[list[#list]]].home
	local turn, bend = A(a, 0, 0), A(a + (neck or 0), 0, 0)
	local lift = V3(0, hover(k), 0)
	local spots = {}
	for _, q in shape(k, list) do
		table.insert(spots, lift + (if q.leg and not k.air then q.p elseif q.head then back + turn * (root - back) + bend * (q.p - root) else back + turn * (q.p - back)))
	end
	for z = -0.3 * k.h, 0.9 * k.h, 0.05 * k.h do
		local most = -9
		for _, p in spots do
			most = max(most, deep(skin, c, p + V3(0, 0, z)))
		end
		if most < -(gap or 0.3) then
			return z
		end
	end
	return 0.9 * k.h
end

-- Самый удобный из способов.
function Craft.best(k: any, points: { string }, goal: Vector3, soft: number?): Plan
	local best: Plan? = nil
	for i, name in points do
		if k:has(name) then
			local p = Craft.plan(k, name, goal, soft, nil, if best then best.cost - (i - 1) * 0.35 else nil)
			p.cost += (i - 1) * 0.35
			if not best or p.cost < best.cost then
				best = p
			end
		end
	end
	return best or Craft.plan(k, "nose", goal, soft)
end
-- Точка ложится на место, тело наклоняется под неё.
function Craft.lay(k: any, point: string, plan: Plan, a: number, hit: number, c: number, d: number, where: any, most: number?)
	k:pose(a, hit, c, d, { pitch = plan.tilt, hinge = -1, lift = -plan.drop })
	k:touch(point, a, hit, c, d, where, most or 0.8)
	k.touches[#k.touches].chain = plan.chain
	k.touches[#k.touches].own = not k.air and (plan.miss or 0) < 0.6 -- наклон уже подобран с оглядкой на снег и на саму вещь
end

-- Чем этот зверь любит трогать вещи: первое в списке ближе к его повадке, если неудобно, берёт следующее.
local OWN: { [string]: { string } } = { astral_leviathan = { "nose", "chin" }, yeti_king = { "paw", "nose" }, magma_therizino = { "nose", "brow" }, frost_narwhal = { "chin", "nose" }, toxic_angler = { "chin", "nose" }, star_anomalocaris = { "armL", "nose" }, crystal_dragon = { "nose", "chin" } }
local WAYS: { [string]: { string } } = {
	hop = { "armL", "nose" }, paw = { "paw", "brow", "nose" }, hoof = { "paw", "brow", "nose" }, heavy = { "trunk", "nose", "brow" }, low = { "armL", "nose", "brow" },
	hand = { "armL", "paw", "nose", "brow" }, bird = { "nose", "brow" }, fly = { "nose", "brow" }, tent = { "tentAL", "nose" },
}
-- Лапой: откуда дотянется.
local function pawplan(k: any, goal: Vector3, soft: number?): (Plan, any)
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	local l = k:front(k.dir)
	local spots = shape(k, { "Head" })
	local best: Plan? = nil
	for step = -6, 11 do
		Kit.breathe()
		local z = step * 0.05 * k.h
		local d = (l.a.Z + z - goal.Z) / k.len -- насколько лапа вынесена вперёд
		local far = V3(0, l.h.Y - goal.Y, l.h.Z + z - goal.Z).Magnitude / (l.l1 + l.l2)
		local v = max(0, 0.3 - d) * 5 + max(0, far - 0.96) * 16 + max(0, goal.Y - 0.8 * l.h.Y) * 3 + 0.4 * abs(z) / k.h + 0.1 * abs(d - 0.6)
		local most = -9
		for _, q in spots do
			most = max(most, deep(skin, c, q.p + V3(0, 0, z)))
		end
		v += 4 * max(0, most + 0.15 - (soft or 0))
		if not best or v < best.cost then
			best = { point = "paw", z = z, y = 0, tilt = 0, cost = v, deep = most, chain = {}, drop = 0 }
		end
	end
	return best :: Plan, l
end

-- Дело короче отведённого: пока ждёт, не стоит столбом, а примеряется к вещи по-своему. С a по z (до нуля сцены).
local function step(k: any, t: number, dir: number, high: number, ahead: number?) -- переступил или копнул
	local l = k:front(dir)
	if #k.legs == 0 or k.air then
		return
	end
	k:paw(l, t, t + 0.36, { { t + 0.17, function(now: number): Vector3
		return k:home(l, now) + V3(0, high * k.len, -(ahead or 0) * k.len)
	end, -0.4 } })
end
Craft.step = step
local EAGER: { [string]: (any, number, number) -> () } = {
	hop = function(k, a, z) -- уши и топоток
		k:curve(a, z, "ears", function(t: number): number
			return 0.5 * sin((t - a) * 15) * hill(t, a, a + 0.2, z - 0.2, z)
		end)
		k:pose(a, a + 0.2, z - 0.2, z, { arms = 0.7, lift = -0.03, neck = -0.05 })
	end,
	paw = function(k, a, z) -- припал и виляет задом
		k:pose(a, a + 0.25, z - 0.25, z, { lift = -0.06, pitch = -0.05, neck = 0.08, ears = 0.5 })
		k:move("yard_wag", a, z - a, 1.3)
	end,
	hoof = function(k, a, z) -- роет копытом
		for t = a + 0.05, z - 0.4, 0.42 do
			step(k, t, k.dir, 0.3, 0.25)
			k:pose(t, t + 0.15, t + 0.2, t + 0.4, { neck = -0.1, tail = 0.25 })
		end
	end,
	heavy = function(k, a, z) -- с ноги на ногу
		k:curve(a, z, "roll", function(t: number): number
			return 0.04 * sin((t - a) * 6) * hill(t, a, a + 0.3, z - 0.3, z)
		end)
		k:curve(a, z, "ears", function(t: number): number
			return 0.5 * sin((t - a) * 9) * hill(t, a, a + 0.3, z - 0.3, z)
		end)
	end,
	low = function(k, a, z) -- припал, голова туда-сюда, хвост метёт
		k:pose(a, a + 0.25, z - 0.25, z, { lift = -0.05, neck = 0.08 })
		k:curve(a, z, "look", function(t: number): number
			return 0.3 * sin((t - a) * 5) * hill(t, a, a + 0.25, z - 0.25, z)
		end)
		k:curve(a, z, "tail", function(t: number): number
			return 0.4 * sin((t - a) * 9) * hill(t, a, a + 0.25, z - 0.25, z)
		end)
	end,
	hand = function(k, a, z) -- потирает руки
		k:pose(a, a + 0.25, z - 0.25, z, { neck = -0.08, tail = 0.2 })
		k:curve(a, z, "arms", function(t: number): number
			return (0.5 + 0.2 * sin((t - a) * 13)) * hill(t, a, a + 0.25, z - 0.25, z)
		end)
	end,
	bird = function(k, a, z) -- рывками: одним глазом, другим
		local s = k.dir
		for t = a, z - 0.34, 0.4 do
			k:pose(t, t + 0.08, t + 0.32, t + 0.4, { tilt = 0.42 * s, look = 0.3 * s, neck = -0.05 })
			k:pose(t + 0.12, t + 0.16, t + 0.18, t + 0.24, { shut = 1 })
			k:pose(t + 0.1, t + 0.2, t + 0.24, t + 0.38, { ears = 0.7, tail = 0.2 })
			s = -s
		end
	end,
	fly = function(k, a, z)
		k:curve(a, z, "roll", function(t: number): number
			return 0.16 * sin((t - a) * 5) * hill(t, a, a + 0.3, z - 0.3, z)
		end)
		k:pose(a, a + 0.3, z - 0.3, z, { neck = -0.08, tail = 0.35, spread = 0.4 })
	end,
	tent = function(k, a, z)
		k:curve(a, z, "roll", function(t: number): number
			return 0.09 * sin((t - a) * 6) * hill(t, a, a + 0.3, z - 0.3, z)
		end)
		k:pose(a, a + 0.3, z - 0.3, z, { spread = 0.7 })
	end,
}
function Craft.eager(k: any, a: number, z: number) -- ждёт ответа вещи с a по z по-своему, не столбом
	if z - a > 0.45 then
		EAGER[k.kind](k, a, z)
	end
end
-- Теризино держит когти поджатыми назад: иначе они висят прямо в вещи.
local function tuck(k: any)
	local lead = k.lead
	k:raw(function(t: number, out: { [string]: Vector3 })
		local u = hill(t, -lead - 0.05, -lead + 0.35, k.long - 0.4, k.long)
		out.ArmL1, out.ArmR1 = V3(-0.95 * u, 0, 0), V3(-0.95 * u, 0, 0)
	end)
end
-- Заметил и решился. Времени мало: решается быстрее.
function Craft.notice(k: any): number
	if k.lead > 0.5 then
		EAGER[k.kind](k, -k.lead + 0.1, 0.05)
		k.eager = true
	end
	if k.s == "magma_therizino" and k.info.thing.id ~= "bowl" then
		tuck(k)
	end
	return k:notice(true)
end
-- Дорога точки: { { секунда, место или f(t) }, ... }, между ними плавно, дугой вверх на up.
function Craft.route(list: { { any } }, up: number?): (number) -> Vector3
	return function(t: number): Vector3
		local n = #list
		local function at(i: number): Vector3
			local w = list[i][2]
			return if type(w) == "function" then w(t) else w
		end
		if t <= list[1][1] then
			return at(1)
		end
		for i = 2, n do
			if t < list[i][1] then
				local u = ease((t - list[i - 1][1]) / (list[i][1] - list[i - 1][1]))
				return at(i - 1):Lerp(at(i), u) + V3(0, 4 * (up or 0) * u * (1 - u), 0)
			end
		end
		return at(n)
	end
end
-- Повернулся к вещи задом и откинулся на неё спиной под углом tilt: на каком z стоять, чтобы спина как раз легла.
function Craft.rump(k: any, tilt: number): number
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	local back = Bow.axis(k, -1)
	local ca, sa, z = cos(tilt), sin(tilt), -99
	for _, q in shape(k, { "Head" }) do
		if not q.leg and not q.tail and abs(q.p.X) < 0.25 * k.h then -- хвост отогнётся, садится он задом
			local dy, dz = q.p.Y - back.Y, q.p.Z - back.Z
			local y = back.Y + ca * dy - sa * dz
			local r = if y > 0.5 then skin(y) else 0
			if r > 0 then
				z = max(z, back.Z + sa * dy + ca * dz + r)
			end
		end
	end
	return c.Z + z
end
-- Вполоборота широких ставит Bow.done, повернув готовую дорогу. Но когда йети держит вещь на весу, вместе с ним надо повернуть и её: такая сцена поворачивается сама с начала.
local function askew(k: any, z: number, p: Vector3, turn: number?): (number, number, number) -- yaw, x, z
	local w = turn or (if k.big then 0.44 else 0.52)
	k.straight = true
	local open = if (k.info.spot:Inverse() * V3(0, 0, 0)).X > 0 then -1 else 1 -- лицом к середине двора: там стоит хозяин
	for _, s in { open, 0.6 * open, -0.6 * open } do
		local x, far = sin(w * s) * (z - p.Z), p.Z + cos(w) * (z - p.Z)
		if Kit.free(k.info, x, far, w * s) then
			return w * s, x, far
		end
	end
	return 0, 0, z
end
-- Где он стоит в секунду t: из «перед собой» в оси сцены. Для мест, которые спрашивают уже во время сцены.
function Craft.at(k: any, t: number): CFrame
	return (k.path or Acting.path(k.stops))(t).at
end
-- Насколько можно не спешить: 1 времени вдоволь, меньше: сцену собирают короче (Bow.hurry).
function Craft.calm(k: any): number
	return 1 - 0.75 * (k.hurry or 0)
end
-- Где он остановился, пока сцена ещё собирается.
function Craft.here(k: any): CFrame
	local s = k:last()
	return CF(s[2], s.y or 0, s[3]) * A(0, s.yaw or 0, 0)
end
-- Йети сел на зад: таз вниз и назад, спина почти прямо, руки свободны.
function Craft.sit(k: any, a: number, b: number, c: number, d: number)
	k:pose(a, b, c, d, { pitch = 1, hinge = -1, lift = -0.22, slide = 0.2, neck = -0.2, head = -0.1 })
end
-- Он же на корточках тянется к предмету на снегу: таз сзади держит вес, пока обе руки заняты.
function Craft.squat(k: any, a: number, b: number, c: number, d: number)
	k:pose(a, b, c, d, { pitch = 0.05, hinge = -1, lift = -0.2, slide = 0.16, neck = -0.05 })
end
-- Подошёл боком к предмету с серединой p, который возьмёт в лапы. F переводит «как стоял бы прямо» в оси сцены, W только поворот.
function Craft.beside(k: any, t: number, z: number, p: Vector3, turn: number?): (number, CFrame, CFrame)
	local w, x, far = askew(k, z, p, turn)
	local W = A(0, w, 0)
	return k:go(t, x, far, w, 1.1), CF(p) * W * CF(-p), W
end
-- Идёт к точке по прямой. Крупному нужен шаг спокойнее, иначе он приседает на вытянутых ногах.
local function walk(k: any, t: number, z: number): number
	if k.kind == "hop" then -- прыгун шагом не ходит: скок
		if abs(z - k:last()[3]) < 0.4 then
			return k:last()[1]
		end
		return k:leap(t, 0, z, 0, 0.5 + 0.05 * k.h) + 0.12
	end
	return k:go(t, 0, z, 0, if k.s == "yeti_king" then 1.1 elseif k.big or k.kind == "heavy" then 0.8 else 0.95)
end
Craft.walk = walk
-- Конец сцены: возвращается на место шагом, пока дожёвывает или радуется, потом отдача.
function Craft.back(k: any, t: number): number
	if k.air then
		local s = k:last()
		if abs(s[3]) + s.y > 0.05 then
			t = max(t, s[1])
			k:wait(t)
			k:glide(t + max(0.5, 0.09 * V3(0, s.y, s[3]).Magnitude), 0, 0, 0)
		end
		return k:last()[1]
	end
	return walk(k, t, 0)
end
-- Сборщик сцены: длинную Bow собирает заново короче.
Craft.scene = Bow.hurry

-- y..top: на каких высотах можно трогать, берёт удобнейшую.
export type Bump = { y: number, top: number?, ways: { string }?, hold: number?, depth: number?, r: number?, soft: number?, flat: boolean?, calm: boolean?, where: ((number, number) -> Vector3)?, wind: number? }
-- Чем и на какой высоте удобнее всего тронуть. Считается один раз на зверя у этой стороны вещи.
local found: { [string]: any } = {}
function Craft.find(k: any, o: Bump): (Plan, Vector3)
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	local ways = o.ways or OWN[k.s] or WAYS[k.kind]
	local key = string.format("%s %s %s %.1f %.1f %.1f %.1f %.1f %.1f %d %s", k.s, tostring(k.big), k.info.thing.id, k.thing.LookVector.X, k.thing.LookVector.Z, c.Z, o.y, o.top or 0, (o.r or o.depth or 0) + 10 * (o.soft or 0) + (if o.calm then 100 else 0), k.dir, table.concat(ways, " "))
	local was = found[key]
	if was then
		return was[1], was[2]
	end
	local rest: number? = nil
	local best: Plan?, at = nil, V3(0, o.y, c.Z + (o.r or skin(o.y) - (o.depth or 0)))
	local tries: { { p: Vector3, way: string, i: number, cost: number } } = {}
	local bend = if k.kind == "tent" then 1.5 else 0.85
	for y = o.y, o.top or o.y, 0.8 do
		local p = V3(0, y, c.Z + (o.r or skin(y) - (o.depth or 0)))
		for i, way in ways do
			if way == "paw" then
				if #k.legs == 0 or k.air or not o.flat and k.s ~= "yeti_king" then -- на стену лапу плашмя не кладёт
					continue
				end
			elseif not k:has(way) then
				continue
			end
			table.insert(tries, { p = p, way = way, i = i, cost = if way == "paw" then 0 else Craft.plan(k, way, p, o.soft, bend, nil, true).cost })
		end
	end
	table.sort(tries, function(x: any, y: any): boolean -- с того, что похоже на лучшее: остальные отсекутся его ценой
		return if x.cost == y.cost then (if x.p.Y == y.p.Y then x.i < y.i else x.p.Y < y.p.Y) else x.cost < y.cost
	end)
	for _, q in tries do
		local plan = if q.way == "paw" then pawplan(k, q.p, o.soft) else Craft.plan(k, q.way, q.p, o.soft, bend, if best then best.cost - (q.i - 1) * 0.3 else nil)
		plan.cost += (q.i - 1) * 0.3
		if o.calm and not k.air then -- туда ещё надо подойти с головой как в покое
			rest = rest or Craft.room(k, if k.kind == "bird" then -0.14 else 0, 0, 0.1) -- птица на ходу клонится вперёд
			plan.cost += 2.5 * max(0, rest :: number - plan.z)
		end
		if not best or plan.cost < best.cost then
			best, at = plan, q.p
		end
	end
	best = best or Craft.plan(k, "nose", at, o.soft)
	local over = (best :: Plan).deep - (o.soft or 0) - 0.15 -- чуб и рога длиннее носа: касаются они, а нос не доходит
	if over > 0 and (best :: Plan).point ~= "paw" then
		at += V3(0, 0, min(over, if k.s == "toxic_angler" then 2.2 else 0.9))
		best = Craft.plan(k, (best :: Plan).point, at, o.soft)
	end
	found[key] = { best, at }
	return best :: Plan, at
end
-- Подошёл, замахнулся и ткнул в вещь на высоте o.y. o.where(t, x): где это место, когда вещь уже поехала. Возвращает { hit, free, p, tool, z }.
function Craft.bump(k: any, t: number, o: Bump): any
	local c = k:at(0, 0, 0)
	local hold = o.hold or 0.1
	local wind = ((o.wind or 0.36) + 0.008 * k.h) * (0.6 + 0.4 * Craft.calm(k))
	local plan, p = Craft.find(k, o)
	local where = o.where or function(_: number, x: number): Vector3
		return p + V3(x, 0, 0)
	end
	local out: any
	if not o.where then
		where = function(_: number, x: number): Vector3
			return p + V3(x, 0, 0)
		end
	end
	out = { tool = plan.point, p = p, z = plan.z, cost = plan.cost, deep = plan.deep, chain = plan.chain, tilt = plan.tilt }
	local go = t
	if k.air then
		k:wait(t)
		go = t + 0.5 + 0.008 * k.h
		k:glide(go, 0, plan.y + 0.04 * k.h, plan.z + 0.12 * k.h)
	else
		go = walk(k, t, plan.z)
	end
	local hit = go + wind + 0.08
	local free = hit + hold
	out.hit, out.free = hit, free
	if k.air then
		k:glide(hit - 0.2 - 0.004 * k.h, 0, plan.y + 0.03 * k.h, plan.z + 0.14 * k.h)
		k:pose(go - 0.1, hit - 0.1, free, free + 0.4, { beat = 0.35, fold = 0.35 }) -- плавники вверх: снизу снег
		k:glide(hit, 0, plan.y, plan.z)
		k:glide(free, 0, plan.y, plan.z)
		k:glide(free + 0.6 + 0.008 * k.h, 0, max(0, plan.y) * 0.8, max(plan.z + 0.1 * k.h, 0))
	end
	if plan.point == "paw" then
		local x = k:front(k.dir).a.X * 0.7
		k:press(k.dir, hit, free, function(now: number): Vector3
			return where(now, x)
		end, 0.4 * k.len, wind)
		k:pose(go - 0.05, hit - 0.14, hit - 0.1, hit, { pitch = 0.08, neck = 0.16, slide = 0.02, ears = 0.3 })
		k:pose(hit - 0.05, hit + 0.05, free, free + 0.3, { pitch = -0.03, neck = 0.02, lift = -0.012, tail = 0.2 })
		return out
	end
	k:pose(hit - 0.3, hit, free, free + 0.4, { pitch = plan.tilt, hinge = -1, lift = -plan.drop })
	local both = string.sub(plan.point, -1) == "L"
	for side = if both then -1 else 0, if both then 1 else 0, 2 do
		local name = if side == 1 then string.sub(plan.point, 1, -2) .. "R" else plan.point
		if k:has(name) then
			local x = side * min(0.9, 0.11 * k.h)
			k:touch(name, hit - 0.24, hit, free, free + 0.32, function(now: number): Vector3
				return where(now, x)
			end, if k.kind == "tent" then 1.5 else 0.85)
			k.touches[#k.touches].chain = chain(k, name)
			k.touches[#k.touches].own = not k.air and (plan.miss or 0) < 0.6
		end
	end
	k:pose(go - 0.1, hit - 0.24, hit - 0.2, hit, { slide = 0.04, neck = 0.12, ears = -0.4, arms = if both then 0.5 else 0 }) -- отвёл назад
	k:pose(hit - 0.16, hit, free, free + 0.35, { tail = 0.25 })
	return out
end

-- Встал на дыбы и рухнул обеими передними на край или верх вещи (плоское место на высоте o.y). Возвращает то же, что bump.
function Craft.slam(k: any, t: number, o: Bump): any
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	local p = V3(0, o.y, c.Z + (o.r or skin(o.y) - (o.depth or 0)))
	local where = o.where or function(_: number, x: number): Vector3
		return p + V3(x, 0, 0)
	end
	local plan = pawplan(k, p, o.soft)
	local go = walk(k, t, plan.z)
	local hit = go + 0.7 + 0.008 * k.h
	local free = hit + (o.hold or 0.12)
	local busy = {}
	for _, side in { -1, 1 } do
		local l = k:front(side)
		local x = math.clamp(l.a.X * 0.7, -0.75 * p.Y - 1, 0.75 * p.Y + 1)
		busy[l] = true
		k:paw(l, go, free + 0.55, { { hit - 0.16, function(now: number): Vector3
			return k:home(l, now) + V3(0, 1.1 * k.len, -0.3 * k.len)
		end, -0.8 }, { hit, function(now: number): Vector3
			return where(now, x)
		end, 0, hit = true }, { free, function(now: number): Vector3
			return where(now, x)
		end, 0 }, { free + 0.16, function(now: number): Vector3
			return where(now, x) + V3(0, 0.35 * k.len, 0.15 * k.len)
		end, -0.4 } })
	end
	k:rear(go, hit - 0.28, hit, if #k.legs > 4 then 0.16 else 0.42, busy) -- шестиногий высоко не встаёт
	k:pose(go + 0.05, hit - 0.24, hit - 0.16, hit, { neck = 0.12, ears = 0.6, jaw = -0.3 })
	k:pose(hit - 0.04, hit + 0.05, free, free + 0.4, { neck = -0.12, lift = -0.03, ears = -0.5, tail = 0.3 })
	return { hit = hit, free = free, p = p, z = plan.z, tool = "slam", cost = plan.cost, deep = plan.deep, chain = plan.chain, tilt = plan.tilt }
end

-- Топот великана у вещи: подходит вплотную, лапы у самого края, морда над ней. Возвращает, когда готов. Парящий плюхается пузом: Craft.flop.
function Craft.near(k: any, t: number, neck: number?): number
	return if k.air then t else walk(k, t, Craft.room(k, 0, neck or 0.25, 0.5))
end
-- Плюхнулся пузом в снег у самой вещи. at: миг удара (раньше t + 0.7 не выйдет), возвращает его.
function Craft.flop(k: any, t: number): number
	local z = Craft.room(k, 0, 0, 0.5)
	local h = t + 0.75 + 0.008 * k.h
	k:wait(t)
	k:glide(t + 0.4, 0, 0.22 * k.h, z)
	k:glide(h, 0, -0.8 * k:room(), z)
	k:glide(h + 0.45, 0, 0.12 * k.h, z)
	k:pose(t + 0.05, t + 0.35, t + 0.45, h, { pitch = 0.12, beat = 0.7, fold = 0.2, tail = 0.4 })
	k:pose(h - 0.05, h + 0.05, h + 0.12, h + 0.45, { pitch = -0.04, beat = 0.5, tail = -0.3, shut = 1 })
	return h
end

-- Отступил на шаг, чтобы дальше крутить головой и не задевать вещь: место z. tilt, neck: как высоко будет держать голову.
function Craft.aside(k: any, t: number, gap: number?, neck: number?): number
	local s = k:last()
	local z = max(s[3], Craft.room(k, 0, neck, (gap or 0.3) + 0.03 * k.h))
	if k.air then
		local was = k.stops[#k.stops - 1]
		if s.how == "fly" and s[1] > t and was and was[1] <= t + 0.05 then -- ещё отлетает после касания: тем же полётом и до нового места
			s[1], s[3] = max(s[1], t + 0.5 + 0.008 * k.h), z
			return s[1]
		end
		k:wait(t)
		k:glide(max(t, s[1]) + 0.5 + 0.008 * k.h, 0, s.y, z)
		return k:last()[1]
	end
	if s.yaw and abs(s.yaw) > 0.1 then -- стоит боком: пятится по своей же линии
		local far = max(0, z - s[3])
		return if far < 0.3 then t else k:go(t, s[2] + math.sin(s.yaw) * far, s[3] + cos(s.yaw) * far, s.yaw, 0.9)
	end
	return if z - s[3] < 0.3 then t else walk(k, t, z)
end
-- Рука или щупальце берётся за место с hit до c. У йети руки и есть передние ноги.
-- Показывает хобот, лапу, морду туда, куда дотянется: корпус за ними не лезет.
function Craft.show(k: any, point: string, a: number, hit: number, c: number, d: number, where: any, most: number?)
	k:touch(point, a, hit, c, d, where, most or 1.3)
	if k:has(point) then
		k.touches[#k.touches].own = true
	end
end
function Craft.hold(k: any, point: string, a: number, hit: number, c: number, d: number, where: any, most: number?)
	if k.s == "yeti_king" then
		local l = k:front(if string.sub(point, -1) == "L" then -1 else 1)
		k:paw(l, a, d, { { hit, where, 0, hit = true }, { c, where, 0 } })
	else
		k:touch(point, a, hit, c, d, where, most or 1.4)
	end
end

-- Отряхивается с головы до хвоста, лапы стоят: у кого общая встряска тащит ноги. Волна идёт от носа назад.
function Craft.wring(k: any, a: number, z: number, amp: number)
	local w = 26 - 0.35 * k.h
	for i, d in { { "tilt", 0.32 }, { "look", 0.14 }, { "roll", 0.07 }, { "tail", 0.35 } } do
		k:curve(a, z, d[1], function(t: number): number
			return amp * d[2] * sin((t - a - 0.05 * i) * w) * hill(t, a, a + 0.12, z - 0.35, z)
		end)
	end
	k:pose(a, a + 0.1, z - 0.2, z, { shut = 1, ears = -0.4, lift = -0.02 })
end

-- Парящий крутит бочку вокруг своей середины: с a по z, turns оборотов. На какой высоте для этого лететь, говорит Craft.clear.
function Craft.clear(k: any): number
	local mid, far = 0.42 * k.h, 0
	for _, q in shape(k, { "Head" }) do
		far = max(far, V3(q.p.X, q.p.Y - mid, 0).Magnitude)
	end
	return max(0, far * 1.05 - mid - hover(k)) + 0.3
end
function Craft.roll(k: any, a: number, z: number, turns: number)
	local was = k.over
	local mid = V3(0, 0.42 * k.h + hover(k), 0)
	k.over = function(t: number, p: any)
		if was then
			was(t, p)
		end
		if t > a and t < z then
			p.at *= CF(mid) * A(0, 0, turns * 2 * pi * Kit.ease((t - a) / (z - a))) * CF(-mid)
			p.mid = mid -- оборвут посреди бочки: YardLife докрутит вокруг той же точки
		end
	end
end
-- Летит на свет: с t по z кружит у верхушки вещи всё ближе и к z встаёт на место plan, мордой к ней. thin: насколько широка верхушка.
function Craft.orbit(k: any, t: number, z: number, laps: number, plan: Plan, thin: number)
	local c = k:at(0, 0, 0)
	local far, close = plan.z - c.Z + 0.16 * k.h, thin + 0.42 * k.h
	k:wait(t)
	k:glide(z, 0, plan.y + 0.05 * k.h, plan.z + 0.16 * k.h)
	k.over = function(now: number, p: any)
		if now <= t or now >= z then
			return
		end
		local v = (now - t) / (z - t)
		local u = 0.5 * Kit.ease(v) + 0.5 * v - 0.01 * sin(2 * pi * v)
		local a = 2 * pi * laps * u * k.dir
		local wide = close + (-c.Z - close) * (1 - Kit.ease(v / 0.35)) + (far - close) * Kit.ease((v - 0.78) / 0.22)
		local high = (plan.y + 0.05 * k.h) * Kit.ease(v / 0.4) + 0.05 * k.h * sin(v * 14) * hill(v, 0, 0.2, 0.8, 1)
		local turn = hill(v, 0, 0.16, 0.8, 1) -- по кругу мордой вперёд, в начале и в конце мордой к вещи
		p.at = CF(c.X + sin(a) * wide, high, c.Z + cos(a) * wide) * A(0, a + turn * pi * 0.42 * k.dir, 0) * A(0, 0, 0.3 * turn * k.dir)
	end
end
-- Стучит точкой plan.point в место where столько раз, сколько секунд в hits, с одного места. Между ударами голова отходит.
function Craft.taps(k: any, plan: Plan, hits: { number }, where: any)
	if plan.point == "paw" then -- одна лапа на все удары, на снег между ними не встаёт
		local keys = {}
		local function away(now: number): Vector3
			return Bits.at(where, now) + V3(0, 0.12 * k.len, 0.3 * k.len)
		end
		for i, h in hits do
			local gap = if hits[i + 1] then hits[i + 1] - h else 1
			if i == 1 then
				table.insert(keys, { h - 0.14, away, -0.3 })
			end
			table.insert(keys, { h, where, 0, hit = true })
			table.insert(keys, { h + 0.05, where, 0 })
			table.insert(keys, { h + 0.05 + min(0.16, 0.4 * gap), away, -0.3 })
			if gap > 0.5 and hits[i + 1] then
				table.insert(keys, { hits[i + 1] - 0.14, away, -0.3 })
			end
		end
		k:paw(k:front(k.dir), hits[1] - 0.5, hits[#hits] + 0.65, keys)
		return
	end
	for i, h in hits do
		local before = if i > 1 then min(0.26, (h - hits[i - 1]) * 0.5) else 0.3
		local after = if hits[i + 1] then min(0.24, (hits[i + 1] - h) * 0.45) else 0.32
		Craft.lay(k, plan.point, plan, h - before, h, h + 0.03, h + after, where, if k.kind == "tent" then 1.5 else nil)
		if string.sub(plan.point, 1, 3) == "arm" then
			k:pose(h - before, h - 0.08, h, h + after, { arms = 0.3 })
		else
			k:pose(h - before - 0.02, h - 0.1, h - 0.07, h, { neck = 0.14, slide = 0.02 })
		end
	end
end
-- Подошёл или подлетел на место plan, замахнулся за wind секунд. Возвращает миг касания.
function Craft.come(k: any, t: number, plan: Plan, wind: number): number
	if not k.air then
		return walk(k, t, plan.z) + wind
	end
	local go = t + 0.45 + 0.008 * k.h
	k:wait(t)
	k:glide(go, 0, plan.y + 0.02 * k.h, plan.z + 0.16 * k.h + 0.4)
	k:glide(go + wind, 0, plan.y, plan.z)
	return go + wind
end

return Craft
