--!strict
-- Движение зверей со скелетом (tools/sculpt, имена костей и походки в docs/sculpt.md).
-- Четыре слоя: цикл шага, где стопа стоит на земле и нога гнётся сама (обратная кинематика); корпус с весом и отскоком;
-- жесты в покое; хвосты, уши, гривы и концы крыльев на пружинах, которые отстают, догоняют и хлещут на поворотах.
-- Углы вокруг осей модели: x > 0 поднимает морду и выносит ногу вперёд, y поворот влево, z крен. Левая сторона это -X.
local Rig = require(script.Parent.Rig)
local Jump = require(script.Parent.Jump)
local Haul = require(script.Parent.Haul)
local Act = require(script.Parent.Act)
local Acting = require(script.Parent.Acting)
local YardGait = require(script.Parent.YardGait)
local Serpent = require(script.Parent.Serpent)
local Gaze = require(script.Parent.Gaze)
local Hunt = require(script.Parent.Hunt)
local Reach = require(script.Parent.Reach)
local Points = require(script.Parent.play.Points)

type Part = { name: string, i: number, depth: number, side: number, seg: number, row: number, dir: Vector3 }
type Leg = { name: string, parent: number?, bones: { string }, h: Vector3, a: Vector3, toe: number, heel: number, up: number, held: number?, tuck: number?, kept: number?, slid: number?, cloud: any, half: number, room: number, steep: number, tight: boolean, l1: number, l2: number, f1: number, f2: number, bend: number, len: number, high: number, stilt: number, side: number, off: number, front: boolean, down: boolean, tip: Vector3?, foot: { number }, step: Vector3, arm: boolean, keys: { string }? } -- foot: куда тянется стопа, step: то же после перехода поз
type Bones = { [string]: Vector3 } -- поворот каждой кости: углы x, y, z

local Beast = {}

-- Веко большеглазого: k от 0 до 1. Глаз смотрит чуть вбок, и веко идёт вокруг его оси, а не вокруг оси головы.
local LIDS = { walrus_pup = { 2.0, 0.35 } } :: { [string]: { number } } -- на сколько опускается, на сколько глаз повёрнут наружу
function Beast.lid(id: string, side: string, k: number): Vector3
	local way = LIDS[id]
	local out = if side == "L" then way[2] else -way[2]
	local x, y, z = (CFrame.Angles(0, out, 0) * CFrame.Angles(-way[1] * k, 0, 0) * CFrame.Angles(0, -out, 0)):ToEulerAnglesYXZ()
	return Vector3.new(x, y, z)
end
local sin, cos, abs, max, min, pi, clamp, exp = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.clamp, math.exp
local asin, atan2 = math.asin, math.atan2
local dot: (any, any) -> number = vector.dot -- вдвое быстрее, чем через метод
local TAU = pi * 2
local V3, ZERO = Vector3.new, Vector3.zero

local SPIN: { [string]: Vector3 } = { Halo = Vector3.zAxis, Sun = Vector3.yAxis, Planet = Vector3.yAxis }
local KNOWN = { "Tail", "Wing", "Fin", "Spine", "Tent", "Leg", "Arm", "Claw", "Neck", "Head", "Jaw", "Ear", "Body", "Chest" }
-- Гибкие части: упёршись в землю, отгибаются сами; остальные поднимают всё тело.
local BEND: { [string]: boolean } = { Tail = true, Fluke = true, Wing = true, Fin = true, Tent = true, Claw = true, Spine = true, Whisker = true, Trunk = true }
-- Лицо и пальцы держит сама сцена: на пружинах глаза дрожали бы вместе с бородой. Рога жёсткие.
local STILL: { [string]: boolean } = { Horn = true, Brow = true, Lid = true, Low = true, Lip = true, Fingers = true, Thumb = true }
local ROW: { [string]: number } = { [""] = 0, F = 0, M = 1, B = 1, A = 0, C = 2, D = 3 }

-- Походка: доля цикла на земле, длина шага и высота переноса в длинах ноги, момент касания каждой ноги, предел частоты.
type Gait = { duty: number, step: number, clear: number, max: number, off: { [string]: number } }
local GAIT: { [string]: Gait } = {
	gallop = { duty = 0.36, step = 1.35, clear = 0.55, max = 3.3, off = { LegBL = 0, LegBR = 0.12, LegFL = 0.44, LegFR = 0.58, LegML = 0.7, LegMR = 0.82 } },
	trot = { duty = 0.42, step = 1.05, clear = 0.42, max = 2.9, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53, LegML = 0.5, LegMR = 0 } },
	walk = { duty = 0.55, step = 0.95, clear = 0.3, max = 2.1, off = { LegBL = 0, LegFL = 0.27, LegBR = 0.5, LegFR = 0.77, LegML = 0.63, LegMR = 0.13 } },
	biped = { duty = 0.4, step = 1.2, clear = 0.42, max = 2.8, off = { LegL = 0, LegR = 0.5, LegBL = 0, LegBR = 0.5 } },
	ape = { duty = 0.38, step = 1.15, clear = 0.4, max = 2.2, off = { ArmL = 0, ArmR = 0.13, LegL = 0.46, LegR = 0.58 } },
	-- Ластоногий: выжался на обоих передних ластах, шлёпнулся на пузо и проехал, хвостовые ласты подталкивают.
	flop = { duty = 0.46, step = 1.35, clear = 0.5, max = 2.5, off = { LegFL = 0, LegFR = 0.05, LegBL = 0.4, LegBR = 0.46 } },
	hop = { duty = 0.42, step = 1.5, clear = 0.35, max = 2.3, off = { LegBL = 0, LegBR = 0.02, LegL = 0, LegR = 0.02 } },
}

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Плавный холм: 0 на концах, 1 посередине, r это доля на подъём и спад.
local function hill(u: number, r: number): number
	return ease(min(u, 1 - u) / r)
end

-- Обочина: у края дороги бордюр от 27,5 до 30,9, за ним земля ниже. x от середины дороги, размеры те же, что в TrackView.
-- Скаты лежат снаружи бордюра: внутри него лапа уходила бы в край.
local function verge(x: number): number
	local e = abs(x)
	return if e <= 26.3 then 0 elseif e <= 31.2 then 1.4 * ease(e - 26.3) elseif e < 32.4 then 1.4 - 3.8 * ease((e - 31.2) / 1.2) else -2.4
end

local function angleOf(v: Vector3): number
	return math.atan2(v.Z, v.Y)
end

-- Раскладывает кости по видам, собирает ноги с размерами для сгибания и заводит пружины.
-- Глаз слеплен из одного свечения, тёмного века под ним нет: погасший выглядел бы пустой оправой. Эти не моргают.
local STARE = { candy_glaucus = true, ember_tarsier = true, candy_kraken = true }
-- Цепочка от корня хвоста или плавника до кости: от земли отгибается весь хвост, а не один кончик.
-- plain: щупальца хранителя гнутся как хвосты, а не держат его.
-- Кости, которые сейчас ведёт сцена двора: взятая лапа с пальцами и всё, что касается вещи.
local function held(act: any, legs: { any }, nodes: { any }, index: { [string]: number }): { [number]: boolean }
	local out: { [number]: boolean } = {}
	for _, l in legs do
		if act.grip and act.grip[l.name] then
			out[index[l.bones[2]]] = true
		end
	end
	for _, name in act.curled or {} do -- свёрнутый хвост: снег его не разгибает
		if index[name] then
			out[index[name]] = true
		end
	end
	for _, aim in act.aims or {} do
		local i = index[aim.bone]
		if i and aim.k > 0.3 then
			out[i] = true
		end
	end
	for i, node in nodes do -- родитель в списке всегда раньше
		if node.parent and out[node.parent] then
			out[i] = true
		end
	end
	return out
end
local function link(low: { any }, nodes: { any }, plain: boolean)
	local flex: { [number]: any } = {}
	for _, g in low do
		if g.limb then
			g.bend = if plain then g.limb else nil
		end
		if g.bend then
			flex[g.i] = g
		end
	end
	for _, g in low do
		g.chain = {}
		local i: number? = g.i
		while i and flex[i] do
			table.insert(g.chain, 1, flex[i])
			i = nodes[i].parent
		end
	end
end

local function sort(rig: any): any
	local feet = if rig.ground then rig.ground.feet else {}
	local kind: { [string]: { Part } } = { Other = {} }
	local nodes = rig.nodes
	for _, name in KNOWN do
		kind[name] = {}
	end
	local child: { [number]: number } = {}
	for i, node in nodes do
		if node.parent and not child[node.parent] then
			child[node.parent] = i
		end
	end
	local many = false
	for i, node in nodes do
		local head = string.match(node.name, "^%u%l+") or node.name
		local depth, up = 0, node.parent
		while up and (string.match(nodes[up].name, "^%u%l+") or "") == head do
			depth += 1
			up = nodes[up].parent
		end
		local letter, side, seg = string.match(node.name, "^%u%l+(%u?)([LR])(%d*)$")
		local dir = if child[i] then nodes[child[i]].home - node.home elseif node.parent then node.home - nodes[node.parent].home else Vector3.yAxis
		if dir.Magnitude < 0.05 then
			dir = Vector3.yAxis
		end
		local part: Part = { name = node.name, i = i, depth = depth, side = if side == "L" then -1 elseif side == "R" then 1 else 0, seg = tonumber(seg) or 1, row = ROW[tostring(letter or "")] or 0, dir = dir }
		if not STILL[head] and not (head == "Eye" and rig.index.LidL) then -- глаза без век сидят на стебельках и качаются
			table.insert(kind[head] or kind.Other, part)
		end
		if head == "Leg" and letter == "A" then
			many = true
		end
	end

	local gait = GAIT[rig.gait or "gallop"]
	local legs: { Leg } = {}
	if not many then
		for _, group in { kind.Leg, kind.Arm } do
			for _, x in group do
				local root = string.sub(x.name, 1, -2)
				local second = rig.index[root .. "2"]
				if x.seg == 1 and second and string.sub(x.name, -1) == "1" then
					local h, k = nodes[x.i].home, nodes[second].home
					local third = rig.index[root .. "3"]
					local a = if third then nodes[third].home else Vector3.new(k.X, k.Y * 0.15, k.Z)
					local v1, v2 = k - h, a - k
					local f1, f2 = angleOf(v1), angleOf(v2)
					local bend = v1.Y * v2.Z - v1.Z * v2.Y
					local front = string.sub(root, 4, 4) == "F"
					local arm = group == kind.Arm
					local toe, heel = if feet[root] then feet[root][1] * rig.scale else 0, if feet[root] then feet[root][2] * rig.scale else 0
					-- Насколько нога может подобраться: короткое бедро не даёт задрать пятку выше.
					local l1, l2 = Vector2.new(v1.Y, v1.Z).Magnitude, Vector2.new(v2.Y, v2.Z).Magnitude
					local room = max(h.Y * 0.08, h.Y - a.Y - abs(l1 - l2) - 0.05)
					table.insert(legs, {
						name = root, parent = nodes[x.i].parent, bones = { x.name, root .. "2", if third then root .. "3" else "" }, h = h, a = a, toe = toe, heel = heel, up = 0, half = 0, room = room, steep = if toe > room then math.asin(room / toe) else 1.6, tight = false,
						l1 = l1, l2 = l2, f1 = f1, f2 = f2,
						bend = if abs(bend) > 0.02 then math.sign(bend) elseif front then 1 else -1,
						-- high: копытный с высоким скакательным суставом, вся голень ниже сустава качается как рычаг.
						high = clamp((a.Y / h.Y - 0.2) / 0.15, 0, 1), len = max(0.3, h.Y - a.Y * (1 - clamp((a.Y / h.Y - 0.2) / 0.15, 0, 1))), side = x.side, off = if gait then gait.off[root] or 0 else 0, front = front or arm, arm = arm, foot = { 0, 0, 0 }, step = ZERO,
						stilt = clamp((a.Y / h.Y - 0.5) / 0.08, 0, 1), -- доля цевки в ноге больше половины: длинноногая птица
						-- Стоит ли конечность на земле: руки прямоходящих и поджатые лапки не участвуют в шаге.
						down = (a.Y < h.Y * 0.62) and (not arm or rig.gait == "ape") and not (front and rig.gait == "hop"),
					})
				end
			end
		end
	end

	-- Хранитель в погоне (anim.hunter ставит Guard): свой бег и нога, которая гнётся в трёх измерениях.
	local hunt = if rig.anim.hunter then Hunt.new(rig, legs) else nil

	-- Щупальца во все стороны (кракен): тело стоит торчком и бросается макушкой вперёд, наклон обратный.
	local fore, aft = false, false
	for _, x in kind.Tent do
		fore, aft = fore or x.dir.Z < 0, aft or x.dir.Z > 0
	end
	-- Пружины: частота, затухание, сила инерции.
	local big = max(0.75, rig.height / 7) ^ -0.4
	local soft: { any } = {}
	local function spring(list: { Part }, w: number, z: number, g: number, from: number?)
		for _, x in list do
			if x.depth >= (from or 0) then
				local own = w * big / (1 + 0.16 * x.depth)
				table.insert(soft, { p = x, name = x.name, dir = x.dir, mass = x.dir:Dot(x.dir) + 0.6, deep = x.depth > 0, ww = own * own, zz = 2 * z * own, g = g, x = ZERO, v = ZERO, acc = nil :: Vector3?, up = nil, wing = false, ear = false })
			end
		end
	end
	spring(kind.Neck, 19, 0.6, 0.1)
	spring(kind.Head, 18, 0.5, 0.12)
	spring(kind.Jaw, 26, 0.45, 0.25)
	spring(kind.Ear, 21, 0.24, 0.5)
	spring(kind.Tail, 13, 0.27, 0.42)
	spring(kind.Spine, 24, 0.7, 0.05)
	spring(kind.Tent, if aft then 10 else 18, 0.4, 0.35) -- короткие передние щупальца успевают сжаться за время приседа
	spring(kind.Fin, 15, 0.4, 0.25)
	spring(kind.Wing, 24, 0.55, 0.06, 1)
	for _, s in soft do
		s.wing = s.p.name and string.sub(s.p.name, 1, 4) == "Wing"
	end
	spring(kind.Other, 12, 0.26, 0.45)
	for _, x in kind.Ear do
		for _, s in soft do
			s.ear = s.ear or s.p == x
		end
	end
	local at: { [number]: any } = {}
	for _, s in soft do
		at[s.p.i] = s
	end
	for _, s in soft do
		local up = nodes[s.p.i].parent
		s.up = up and at[up]
	end
	local eyes = {}
	for _, part in rig.model:GetDescendants() do
		if part:IsA("MeshPart") and part.Name == "GlowEye" and not STARE[rig.id] then
			table.insert(eyes, part)
		end
	end
	local tilt = 0
	if #kind.Chest > 0 and #kind.Neck > 0 then
		local spine = nodes[kind.Neck[1].i].home - nodes[1].home
		tilt = clamp(math.atan2(spine.Y, -spine.Z) - 0.25, 0, 1.1)
	end
	-- Кости, которые могут достать до земли: как их поднимать, если крайняя точка ушла вниз.
	local low: { any } = {}
	for _, list in kind do
		for _, x in list do
			local points = rig.ground and rig.ground.low[x.name]
			if points then
				local q, far, reach = {}, 0.3, 0
				for _, p in points do
					local v = Vector3.new(p[1], p[2], p[3]) * rig.scale
					far = max(far, Vector2.new(v.X, v.Z).Magnitude)
					reach = max(reach, v.Magnitude)
					table.insert(q, v)
				end
				local head = string.match(x.name, "^%u%l+") or ""
				local leg
				for _, l in legs do
					if l.down and x.name == (if l.bones[3] ~= "" then l.bones[3] else l.bones[2]) then
						leg = l
						if hunt then
							(l :: any).sole = q
						else -- края подошвы от точки, которую ставит нога
							local edge, sole = {}, 1e9
							for _, v in q do
								table.insert(edge, v + nodes[x.i].home - l.a)
								sole = min(sole, v.Y + nodes[x.i].home.Y - l.a.Y)
							end
							(l :: any).edge, (l :: any).floor = edge, sole
						end
						for _, v in q do
							l.half = max(l.half, abs(v.X))
						end
					end
				end
				local own
				for _, l in legs do
					if l.down and l.arm and not hunt and (x.name == l.bones[1] or x.name == l.bones[2]) and not leg then
						own = l
					end
				end
				local flat = Vector2.new(x.dir.X, x.dir.Z)
				local bends = not leg and flat.Magnitude > 0.05 and (BEND[head] or (head == "Leg" and many) or (head == "Arm" and rig.gait ~= "ape"))
				table.insert(low, { i = x.i, name = x.name, q = q, leg = leg, own = own, thigh = rig.gait == "ape" and string.match(x.name, "^Leg%u1$") ~= nil, far = far, reach = reach, fix = 0, beard = string.sub(x.name, 1, 5) == "Beard", shin = string.sub(x.name, 1, 3) == "Leg", arm = string.sub(x.name, 1, 3) == "Arm", face = head == "Head" or head == "Jaw", bend = if bends then Vector3.new(-flat.Y, 0, flat.X) / flat.Magnitude else nil, limb = nil })
				if bends and hunt and hunt.bones[x.name] then -- щупальце, на котором хранитель бежит: в погоне это нога, а не хвост
					low[#low].limb = low[#low].bend
				end
			end
		end
	end
	-- Концы крыльев, которые на дороге до земли не доставали: во дворе птица кренится у вещи и сидит низко.
	for _, side in { "finL", "finR" } do
		local own: any = (Points :: any)[rig.id]
		local p = own and own[side]
		local i = p and rig.index[p[1]]
		if i and rig.ground and not rig.ground.low[p[1]] and BEND[string.match(p[1], "^%u%l+") or ""] then
			local q = V3(p[2], p[3], p[4]) * rig.scale
			local rim = { q }
			for n = 1, 5 do -- и нижний край
				local e = own["hem" .. string.sub(side, 4) .. n]
				if e then
					table.insert(rim, V3(e[2], e[3], e[4]) * rig.scale)
				end
			end
			local flat, reach = V3(q.X, 0, q.Z), 0
			for _, e in rim do
				reach = max(reach, e.Magnitude)
			end
			if flat.Magnitude > 0.05 then
				table.insert(low, { i = i, name = p[1], q = rim, far = max(0.3, flat.Magnitude), reach = reach, fix = 0, bend = V3(-flat.Z, 0, flat.X) / flat.Magnitude, yard = true })
			end
		end
	end
	link(low, nodes, hunt == nil)
	-- Бахрома на бёдрах у многоногого почти метёт снег: присед ограничен её запасом, а не только ногами.
	local hem = 1e9
	for _, g in if #legs > 4 then low else {} do
		if g.shin and string.sub(g.name, -1) == "1" and not g.leg then
			for _, v in g.q do
				hem = min(hem, nodes[g.i].home.Y + v.Y)
			end
		end
	end
	-- Чем прыгает: четырьмя лапами, двумя задними или всем телом. Шести ногам хватает ключей передней и задней пары.
	local jump = if rig.gait == "fly" and not hunt then "soar" else "hop"
	for _, l in legs do
		if l.front and l.down and jump == "hop" then
			jump = "leap"
		end
	end
	local full = rig.full or rig.size
	-- Крылья: суставы каждого и пределы общего взмаха вниз и вверх (free доля без торможения), дальше перепонка заходит за середину тела на второе крыло.
	local wings: { any } = {}
	for _, x in kind.Wing do
		local limit = x.seg == 1 and rig.ground and rig.ground.wing[x.name]
		if limit then
			local bones, i = {}, x.i :: number?
			while i do
				table.insert(bones, nodes[i].name)
				i = child[i]
			end
			table.insert(wings, { axis = 3, side = x.side, bones = bones, down = limit[1], up = limit[2], free = 0.7 })
		end
	end
	-- Хвост из пяти суставов с плавником на конце достаёт до гривы: вверх он загибается вдвое слабее остальных.
	if rig.index.Tail5 then
		table.insert(wings, { axis = 1, side = -1, bones = { "Tail", "Tail2", "Tail3", "Tail4", "Tail5" }, down = 9, up = 0.65, free = 0 })
	end
	return { hem = hem, wings = wings, span = max(full.X / 2, full.Y - rig.height / 2) / rig.height, low = low, tilt = tilt, kind = kind, legs = legs, soft = soft, many = many, gait = gait, eyes = eyes, jump = if many then "leap" else jump, steps = if many then { { name = "A", front = true, side = 0 }, { name = "C", front = false, side = 0 } } else legs, squid = fore and aft, hunt = hunt }
end

-- Жесты в покое. u от 0 до 1, o это общая поза кадра, foot смещения стоп в длинах ноги.
type Gesture = { time: number, need: ((any, any) -> boolean)?, run: (any, number, { [string]: { number } }, number) -> () }
local GESTURE: { [string]: Gesture } = {
	look = { time = 2.4, run = function(o, u, _, dir)
		-- Быстрый взгляд в сторону, задержка, взгляд в другую.
		local side = if u < 0.12 then 0 elseif u < 0.5 then dir elseif u < 0.88 then -dir * 0.7 else 0
		o.look += side * 0.75
		o.chestY += side * 0.1
		o.tilt += side * 0.12
		o.ears += 0.15
	end },
	shake = { time = 1.25, run = function(o, u, _, dir)
		-- Встряхивается: волна идёт от головы к хвосту.
		local head, body = hill(clamp(u * 1.5, 0, 1), 0.35), hill(clamp(u * 1.5 - 0.4, 0, 1), 0.35)
		o.tilt += dir * 0.55 * head * sin(u * 62)
		o.look += dir * 0.3 * head * sin(u * 62 + 0.8)
		o.roll += dir * 0.13 * body * sin(u * 62 - 1.2)
		o.neck -= 0.2 * head
		o.lift -= 0.02 * body
		o.blink = head > 0.3
	end },
	stretch = { time = 2.8, need = function(b, rig) return #b.legs >= 4 and rig.gait ~= "ape" end, run = function(o, u, foot)
		-- Потягушки: припал на передние, зевнул, потом вытянулся вперёд.
		local bow, lean = hill(clamp(u / 0.62, 0, 1), 0.4), hill(clamp((u - 0.55) / 0.45, 0, 1), 0.4)
		o.pitch -= 0.26 * bow - 0.07 * lean
		o.lift -= 0.05 * bow
		o.slide += 0.1 * bow - 0.12 * lean
		o.neck += 0.35 * bow
		o.head += 0.25 * bow - 0.1 * lean
		o.jaw -= 0.75 * hill(clamp((u - 0.12) / 0.45, 0, 1), 0.35)
		o.tail -= 0.35 * bow
		o.ears -= 0.35 * bow
		o.blink = bow > 0.6
		for _, k in { "LegFL", "LegFR" } do
			if foot[k] then
				foot[k][2] -= 0.42 * bow
			end
		end
	end },
	paw = { time = 1.9, need = function(b) return #b.legs >= 4 end, run = function(o, u, foot, dir)
		-- Роет землю лапой два раза.
		local f = foot[if dir < 0 then "LegFL" else "LegFR"] or foot[if dir < 0 then "ArmL" else "ArmR"]
		local on = hill(u, 0.15)
		if f then
			local c = (u * 2.4) % 1
			f[1] += on * 0.4 * max(0, sin(c * TAU)) ^ 0.7
			f[2] += on * (-0.42 * cos(c * TAU - 0.9) - 0.12)
			f[3] -= on * 0.6 * max(0, sin(c * TAU))
		end
		o.neck -= 0.25 * on
		o.head -= 0.12 * on
		o.look -= dir * 0.12 * on
		o.shift -= dir * 0.03 * on
		o.roll -= dir * 0.03 * on
	end },
	roar = { time = 2.3, run = function(o, u, foot)
		-- Набрал воздуха, откинулся и рявкнул вверх, в конце тряхнул головой.
		local draw, cry = hill(clamp(u / 0.3, 0, 1), 0.5), hill(clamp((u - 0.2) / 0.68, 0, 1), 0.2)
		o.neck += -0.32 * draw + 0.34 * cry
		o.head += -0.2 * draw + 0.36 * cry + 0.035 * sin(u * 170) * cry
		o.jaw -= 0.95 * cry
		o.chest += 0.05 * draw + 0.07 * cry
		o.pitch += -0.05 * draw + 0.11 * cry
		o.lift -= 0.03 * draw + 0.012 * cry
		o.ears -= 0.6 * cry
		o.spread += 0.9 * cry
		o.arms += 1.1 * cry
		o.tail += 0.2 * cry
		o.flash = cry
		o.look += 0.18 * cry * sin(u * 11)
		o.tilt += 0.3 * hill(clamp((u - 0.84) / 0.16, 0, 1), 0.4) * sin(u * 90)
	end },
	sniff = { time = 2.0, run = function(o, u)
		local on = hill(u, 0.25)
		o.neck -= 0.42 * on
		o.head -= (0.08 + 0.05 * sin(u * 75)) * on
		o.look += 0.35 * on * sin(u * 7)
		o.ears += 0.25 * on
		o.lift -= 0.015 * on
	end },
	leap = { time = 1.0, need = function(b, rig) return rig.height < 8.5 and #b.legs > 0 end, run = function(o, u, foot)
		-- Присел, прыгнул, спружинил.
		local squat, fly, land = hill(clamp(u / 0.32, 0, 1), 0.5), clamp((u - 0.28) / 0.42, 0, 1), hill(clamp((u - 0.7) / 0.3, 0, 1), 0.3)
		local h = 4 * fly * (1 - fly)
		o.lift += 0.3 * h - 0.09 * squat - 0.08 * land
		o.pitch += 0.16 * cos(fly * pi) * (if h > 0 then 1 else 0) - 0.05 * land
		o.air = h
		o.jaw -= 0.4 * h
		for _, f in foot do
			f[1] += 0.22 * h
		end
	end },
	flare = { time = 2.0, need = function(b) return #b.kind.Wing > 0 end, run = function(o, u)
		-- Расправил крылья и дважды сильно взмахнул.
		local on = hill(u, 0.2)
		o.spread += on
		o.beat += 0.75 * on * sin(clamp((u - 0.15) / 0.7, 0, 1) * TAU * 2 - pi / 2)
		o.neck += 0.18 * on
		o.pitch += 0.07 * on
		o.lift += 0.03 * on * sin(clamp((u - 0.15) / 0.7, 0, 1) * TAU * 2 + 0.6)
		o.jaw -= 0.25 * on
	end },
	barrel = { time = 1.3, need = function(b, rig) return rig.gait == "fly" and #b.kind.Tent == 0 and rig.height < 11 and b.span < 1.1 end, run = function(o, u, _, dir)
		-- Бочка в воздухе: вокруг середины тела и на высоте размаха, иначе крыло уходит под землю.
		o.roll += dir * TAU * ease(u)
		o.hub = hill(u, 0.5)
		o.lift -= 0.06 * hill(clamp(u / 0.3, 0, 1), 0.5)
		o.beat += 0.5 * sin(u * TAU * 2)
	end },
	swoop = { time = 2.6, need = function(_, rig) return rig.gait == "fly" end, run = function(o, u, _, dir)
		-- Нырок с разворотом корпуса и набор высоты.
		o.lift -= 0.13 * sin(u * TAU) * hill(u, 0.2)
		o.pitch -= 0.3 * cos(u * TAU) * hill(u, 0.25)
		o.roll += dir * 0.3 * hill(u, 0.4)
		o.look += dir * 0.35 * hill(u, 0.4)
	end },
	snap = { time = 0.9, run = function(o, u)
		-- Клацнул зубами: выпад и щелчок.
		local out = hill(clamp(u / 0.7, 0, 1), 0.3)
		o.neck -= 0.16 * out
		o.slide -= 0.05 * out
		o.jaw -= 0.8 * hill(clamp(u / 0.45, 0, 1), 0.3)
		o.pitch -= 0.04 * out
	end },
}
local NAMES = { "look", "look", "shake", "stretch", "paw", "roar", "sniff", "leap", "flare", "barrel", "swoop", "snap" }

-- Пробег одной ноги: u доля цикла. Возвращает подъём и вынос стопы в длинах ноги и её наклон.
local function stride(g: Gait, u: number, front: boolean): (number, number, number)
	local half = g.step / 2
	if u < g.duty then
		local q = u / g.duty
		local toe = max(0, (q - 0.65) / 0.35) ^ 1.6
		return 0.1 * toe, -half + g.step * q, -0.75 * toe
	end
	local q = (u - g.duty) / (1 - g.duty)
	local e = ease(q)
	-- Сначала подгиб, затем вынос вперёд с запасом и опускание на землю.
	local y = g.clear * (if front then 1.1 else 1) * sin(pi * q ^ 0.78) ^ 1.5 + 0.1 * (1 - ease(q))
	local z = half - g.step * e - 0.12 * g.step * max(0, sin(pi * q * 1.25 - 0.8)) * q
	local tilt = if q < 0.35 then -0.75 - 0.6 * ease(q / 0.35) elseif q < 0.85 then -1.35 + 1.65 * ease((q - 0.35) / 0.5) else 0.3 * (1 - ease((q - 0.85) / 0.15))
	return y, z, tilt
end

-- Рабочие переменные шага: звери считаются по одному, поэтому общие на всех. Так за кадр не создаётся ни таблиц, ни функций.
local LAST: Bones, DIFF: Bones, FADE: number, FRESH: boolean = {}, {}, 0, false
-- Поза перетекает из прежней в новую без рывка.
local function settle(key: string, now: Vector3): Vector3
	if FRESH then
		DIFF[key] = (LAST[key] or now) - now
	end
	local d = DIFF[key]
	local out = if d and FADE > 0.004 then now + d * FADE else now
	LAST[key] = out
	return out
end

-- Где кость, если зверь стоит в начале координат. mark: номер прохода, внутри него место не пересчитывается;
-- между проходами считается заново только то, что повернулось, и всё, что на нём держится.
local POSE: Bones, NODES: { any }, W: any = {}, {}, nil
local function world(i: number?): CFrame
	if not i then
		return CFrame.identity
	end
	local w = W
	if w.seen[i] == w.mark then
		return w.world[i]
	end
	w.seen[i] = w.mark
	local n = NODES[i]
	local r = POSE[n.name] or ZERO
	local own = w.own[i]
	local moved = w.turn[i] ~= r or not own
	if moved then
		own = CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z) + w.off[i]
		w.turn[i], w.own[i] = r, own
	end
	if not n.parent then
		w.world[i] = own
		return own
	end
	local base = world(n.parent)
	if moved or not rawequal(w.base[i], base) then
		w.base[i], w.world[i] = base, base * own
	end
	return w.world[i]
end

-- a.road: где зверь стоит поперёк трассы, a.face: куда он повёрнут, a.sunk: насколько его опустили у обочины. Лапы на дороге, на бордюре и за ним стоят на разной высоте.
-- Ступня от x до y стоит на самом высоком под ней: бордюр уже широкой лапы и попадает между её краями.
local ROAD: number?, SUNK = nil, 0
local function earth(x: number, y: number): number
	if not ROAD then
		return 0
	end
	local p, q = abs(ROAD + x), abs(ROAD + y)
	return (if min(p, q) < 29.2 and max(p, q) > 29.2 then 1.4 else max(verge(p), verge(q))) + SUNK
end

local HUSH = 16 -- радиан в секунду
-- Рука, которой хранитель берёт: кисть приходит в точку мира, пальцы сжимаются. Кто бежит на кулаках, отрывает её от дороги.
local function grab(clasp: any, l: any, at: CFrame, shift: CFrame, hush: { [string]: boolean? })
	local pose = POSE
	local want = (at * shift):ToObjectSpace(clasp.at)
	-- calm: хват помнит прошлый кадр, поэтому локоть и кисть не перекидываются через сустав и не щёлкают.
	local held = if clasp.calm then l.held else nil
	if clasp.calm and (not held or clasp.k < 0.05) then -- рука только берётся: путь выбирается заново
		held = {}
	end
	l.held = held
	local r1, r2, shank = Hunt.solve(nil, l, world(l.parent), if l.parent then NODES[l.parent].home else ZERO, want.Position, clasp.free, clasp.firm, held, if clasp.up then (at * shift):VectorToObjectSpace(clasp.up) else nil)
	local r3 = Hunt.ankle(shank, want.Rotation, held)
	for i, r in { r1, r2, r3 } do
		pose[l.bones[i]] = Hunt.blend(pose[l.bones[i]] or ZERO, r, clasp.k, held, i)
		if held then
			hush[l.bones[i]] = true
		end
	end
	local s = string.sub(l.name, 4, 4)
	for name, r in Hunt.GRIP do
		pose[name .. s] = Hunt.blend(pose[name .. s] or ZERO, V3(r.X, r.Y * l.side, r.Z * l.side), clasp.k * clasp.fist)
	end
end

local HANDS = {
	{ key = "L", slam = "slamL", tent = { "TentBL", "TentBL2" }, one = "ArmL1", two = "ArmL2", out = -0.18 },
	{ key = "R", slam = "slamR", tent = { "TentBR", "TentBR2" }, one = "ArmR1", two = "ArmR2", out = 0.18 },
}
local MOST, LIMIT, BENT = Vector3.one * 120 :: any, Vector3.one * 900 :: any, Vector3.one * 1.3 :: any -- пределы пружин: толчок, ускорение, угол
local EAR = Vector3.one * 11 :: any
local JUMPS = { "pitch", "chest", "neck", "head", "tail" }
local NONE: { [string]: number } = {}

-- Разбор скелета. Обычно он идёт в первом шаге, но зверя, который выйдет посреди заезда, можно разобрать заранее.
function Beast.ready(rig: Rig.Rig): any
	local b = sort(rig)
	b.joints, b.o, b.pose, b.foot, b.rest, b.swipe, b.slam, b.free = {}, {}, {}, {}, {}, {}, {}, {}
	b.cast = { mark = 0, seen = {}, turn = {}, own = {}, base = {}, world = {}, off = {} }
	for _, l in b.legs do
		for _, name in l.bones do
			b.joints[name] = true
		end
	end
	rig.anim.b = b
	return b
end

function Beast.step(rig: Rig.Rig, dt: number, at: CFrame, mood: string, speed: number)
	local a: any = rig.anim
	local b = a.b or Beast.ready(rig)
	if not a.t then
		a.phase, a.seed, a.t, a.mode = math.random(), math.random() * 6, math.random() * 20, math.random(0, 9)
		a.next, a.blink, a.last, a.diff, a.fade, a.mood = a.t + 1 + math.random() * 3, a.t + math.random() * 4, {}, {}, 0, mood
		a.bob, a.bobV, a.hit, a.lean, a.speed = 0, 0, 0, 0, speed
	end
	dt = min(dt, 0.05)
	a.t += dt
	local t, seed = a.t, a.seed
	local kind, legs = b.kind, b.legs
	local gaitName = rig.gait or "gallop"
	local gait = b.gait :: Gait?
	local h = rig.height
	local heavy = clamp(h / 8, 0.7, 2)
	-- a.plain: ноги ставит общая походка, а не погоня. Сцены, где он падает и пятится, поставлены по ней.
	local hunt: Hunt.Hunter? = if a.plain then nil else b.hunt
	if b.hunt and (b.plain == true) ~= (a.plain == true) then
		b.plain = a.plain == true
		link(b.low, rig.nodes, b.plain)
	end
	local spare: { [string]: boolean }? = if a.plain and b.hunt then b.hunt.limbs else nil -- ноги, которых без погони нет
	local float = (gaitName == "fly" or gaitName == "bird") and not hunt
	-- Рёв и хватка на бегу: ноги бегут дальше, верх тела рычит и бьёт лапой. a.side: с какой стороны добыча.
	local cry = mood == "roar" or mood == "grab"
	local fast = mood == "run" or mood == "panic" or mood == "trip" or (cry and speed > 8)
	local plan: any = nil -- двор: ноги и тело идут одним кругом шага (YardGait)
	if a.act and a.act.soft and not a.act.face then
		plan = Acting.gait(a.act, rig, b, fast, speed, dt)
		if plan then
			fast = fast or plan.body == "hop"
			if fast then
				gaitName, float = plan.body, false
			end
		end
	end
	a.since = if a.mood == mood then (a.since or 0) + dt else 0
	local swipe, slam = b.swipe, b.slam
	swipe.L, swipe.R = 0, 0 -- насколько вскинута рука: 1 над головой
	slam.L, slam.R = 0, 0 -- насколько опущено щупальце: 1 ударило по дороге

	-- Движение корня: поворот, ускорения. От них живут пружины и крен.
	local pos, look = at.Position, at.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local turn, accel, vy = 0, Vector3.zero, 0
	if a.pos and dt > 0 then
		turn = clamp(((yaw - a.yaw + pi) % TAU - pi) / dt, -6, 6)
		local vel = (pos - a.pos) / dt
		if vel.Magnitude > 400 then
			vel = a.vel or Vector3.zero
		end
		vy = vel.Y
		a.vel = a.vel or vel
		local smooth = a.vel:Lerp(vel, 1 - exp(-dt * 14))
		accel = at:VectorToObjectSpace((smooth - a.vel) / dt)
		a.vel = smooth
	end
	a.pos, a.yaw = pos, yaw
	a.turn = (a.turn or 0) + (turn - (a.turn or 0)) * (1 - exp(-dt * 10))
	a.speed += (speed - a.speed) * (1 - exp(-dt * 6))

	-- Общая поза кадра.
	local o: any = b.o
	o.lift, o.pitch, o.roll, o.slide, o.shift, o.chest, o.chestY, o.chestZ = 0, 0, 0, 0, 0, 0, 0, 0
	o.neck, o.head, o.look, o.tilt, o.jaw, o.ears, o.tail, o.spread = 0, 0, 0, 0, 0, 0, 0, 0
	o.beat, o.fold, o.arms, o.air, o.flash, o.blink, o.hub, o.yaw = 0, 0, 0, 0, 0, false, 0, 0
	local pose: Bones = b.pose
	table.clear(pose)
	local foot: { [string]: { number } } = b.foot
	local grip = 1 -- 1: стопы на земле, 0: лапы висят вместе с корпусом
	local rate = 1.4
	if gait then
		-- Частота шага из скорости и длины ноги: крупные шагают реже.
		local len = if legs[1] then legs[1].len else h * 0.4
		rate = clamp(speed * gait.duty / (gait.step * len), 1.5, gait.max * clamp(1.25 - 0.18 * heavy, 0.75, 1.15))
	else
		rate = clamp(speed / (h * 2.2 + 12), 1.1, 2.4)
	end
	if mood == "trip" then
		rate *= 1.35
	end
	-- Сцена (Acting): ноги бегут ровно от пройденного пути, жестов от себя зверь не делает.
	local act: Acting.State? = a.act
	if act then
		if not act.free then
			a.next = a.t + 0.6
		end
		if gait then
			rate = clamp(speed * gait.duty / (gait.step * (if legs[1] then legs[1].len else h * 0.4)), 0.2, gait.max * 1.4)
		end
	end
	if hunt and fast then
		rate = Hunt.rate(hunt, speed)
	end
	if plan then
		rate = plan.rate
	end
	local before = a.phase
	a.phase = (a.phase + dt * rate) % 1
	-- Счёт шагов подряд: волны с дробной частотой берут его, иначе на каждом повторе цикла они прыгали бы. За 10 шагов сходятся все.
	if a.phase < before then
		a.lap = ((a.lap or 0) + 1) % 10
	end
	local p = a.phase
	local w = p * TAU
	local run = p + (a.lap or 0)
	for _, l in legs do
		local f = l.foot
		f[1], f[2], f[3] = 0, 0, 0
		foot[l.name] = f
	end

	local breath = sin(t * 2.1 / heavy ^ 0.5 + seed)
	if fast then
		local k = if mood == "panic" then 1.12 else 1
		if gait and gaitName ~= "bird" and not hunt and not plan then
			for _, l in legs do
				if l.down then
					local u = (p - l.off) % 1
					local y, z, r = stride(gait, u, l.front)
					local f = l.foot
					f[1], f[2], f[3] = y, z * k, r
					-- Касание земли: корпус проседает под весом, летит снег.
					if ((before - l.off) % 1) > u and mood ~= "trip" then
						a.hit -= (0.5 + 0.35 * heavy) * (if gaitName == "walk" or gaitName == "ape" then 1.5 else 0.8)
						local onStep: any = a.onStep
						if type(onStep) == "function" then
							(onStep :: any)((at * CFrame.new(l.a.X, 0.2, l.a.Z - gait.step * 0.5 * l.len)).Position, heavy, l)
						end
					end
				end
			end
		end
		if hunt then
			Hunt.run(hunt, dt, at, speed, before, rate, o, foot, legs, a, heavy)
		elseif gaitName == "gallop" then
			local gather = 0.5 - 0.5 * cos(w - 2.8)
			o.lift = 0.1 * gather ^ 1.4 - 0.035
			o.pitch = 0.125 * sin(w)
			o.chest = -0.2 * cos(w)
			o.neck = -0.1 - 0.12 * sin(w - 0.35) + 0.1 * cos(w)
			o.head = 0.08 - 0.1 * sin(w - 0.7) + 0.06 * cos(w)
			o.slide = -0.05 * sin(w + 0.7)
			o.tail = -0.12 - 0.1 * cos(w - 0.9)
		elseif gaitName == "trot" then
			o.lift = 0.06 * abs(sin(w - 0.55)) ^ 0.8 - 0.025
			o.pitch = 0.03 * sin(w * 2 + 0.4)
			o.roll = 0.035 * sin(w)
			o.chestY, o.chestZ = 0.09 * sin(w), -0.05 * sin(w)
			o.neck, o.head = 0.05 * sin(w * 2 - 0.5), -0.06 * sin(w * 2 - 1)
			o.look = -0.06 * sin(w)
		elseif gaitName == "walk" then
			o.lift = 0.022 * sin(w * 2 - 0.8) - 0.012
			o.pitch = 0.03 * sin(w * 2 + 0.6)
			o.roll = 0.055 * sin(w + 0.4)
			o.shift = -0.02 * sin(w + 0.4)
			o.chestY, o.chestZ = 0.07 * sin(w), -0.04 * sin(w)
			o.neck, o.head = 0.09 * sin(w * 2 - 0.7), -0.07 * sin(w * 2 - 1.2)
			o.look, o.tilt = -0.08 * sin(w), -0.05 * sin(w)
		elseif gaitName == "biped" then
			o.lift = 0.05 * abs(sin(w - 0.7)) ^ 0.8 - 0.03
			o.pitch = -0.13 + 0.03 * sin(w * 2)
			o.roll = -0.04 * sin(w + 0.3)
			o.chestY, o.chestZ = 0.14 * sin(w), 0.03 * sin(w)
			o.neck, o.head = 0.07 + 0.08 * sin(w * 2 - 0.6), 0.05 - 0.07 * sin(w * 2 - 1.1)
			o.look = -0.1 * sin(w)
			pose.ArmL1, pose.ArmR1 = V3(0.25 - 0.55 * sin(w), 0, 0), V3(0.25 + 0.55 * sin(w), 0, 0)
			pose.ArmL2, pose.ArmR2 = V3(0.4 - 0.25 * sin(w - 0.5), 0, 0), V3(0.4 + 0.25 * sin(w - 0.5), 0, 0)
		elseif gaitName == "ape" then
			o.lift = 0.07 * (0.5 - 0.5 * cos(w - 2.9)) - 0.02
			o.pitch = 0.17 * sin(w + 2.7)
			o.chest = 0.14 * cos(w)
			o.neck, o.head = -0.1 * sin(w + 2.5), -0.08 * sin(w + 2.1)
			o.roll = 0.03 * sin(w)
		elseif gaitName == "flop" then
			o.lift = 0.075 * cos(w - 1.35) - 0.005
			o.pitch = 0.02 + 0.14 * cos(w - 0.75)
			o.chest = 0.1 * cos(w - 1.7)
			o.neck, o.head = 0.02 - 0.1 * cos(w - 1.5), -0.07 * cos(w - 2.1)
			o.slide = -0.06 * cos(w - 3.4)
			o.roll = 0.03 * sin(w + 0.4)
			o.tail = 0.24 * cos(w - 4.6)
			o.ears = 0.1 * cos(w - 2.4)
			if a.act and a.act.soft then -- двор: ласт короткий, грудь не взлетает выше, чем он достаёт, а после толчка отрывается от снега сразу
				o.lift -= 0.045 * max(0, cos(w - 0.5))
				o.chest, o.pitch = 0.06 * cos(w - 1.7), 0.02 + 0.1 * cos(w - 0.75)
				for _, l in legs do
					if l.front then
						foot[l.name][1] += 0.2 * hill(clamp((p - 0.47) / 0.3, 0, 1), 0.45)
					end
				end
			end
		elseif gaitName == "hop" then
			-- Толчок, полёт по дуге, приземление на задние.
			local d = (gait :: Gait).duty
			local fly = clamp((p - d * 0.75) / (1 - d * 0.75), 0, 1)
			local up = 4 * fly * (1 - fly)
			local squat = if p < d then hill(p / d, 0.45) else 0
			o.lift = 0.42 * up - 0.06 * squat -- глубже бедро опустится до щиколотки, и нога провернётся рывком
			o.pitch = if fly > 0 then 0.32 * cos(fly * pi) else -0.32 + 0.64 * ease(p / (d * 0.75))
			o.neck, o.head = -o.pitch * 0.35, -o.pitch * 0.4
			o.air = up
			o.ears = -0.7 * (1 - fly) * up + 0.25 * squat
			o.tail = 0.4 * cos(fly * pi) * up
			for _, l in legs do
				if not l.down then
					local f = l.foot
					f[1], f[2], f[3] = 0.3 + 0.2 * up, -0.25 * up + 0.1, -0.4
				elseif p > d then
					foot[l.name][1] += 0.25 * up
				end
			end
			for _, s in HANDS do
				pose[s.one], pose[s.two] = V3(0.5 * up - 0.2, 0, 0), V3(0.5 * up, 0, 0)
			end
		elseif gaitName == "slither" then
			o.lift = 0.012 * sin(w * 2)
			o.look = 0.08 * sin(w)
		elseif b.many then
			o.lift = 0.02 * abs(sin(w * 2)) - 0.01
			o.roll, o.pitch, o.shift = 0.03 * sin(w), 0.02 * cos(w * 2), 0.015 * sin(w)
			o.look = 0.05 * sin(w + 1)
		else
			-- Полёт: рывок вперёд на каждом взмахе.
			o.lift = 0.15 + 0.055 * sin(w + 2.4)
			o.pitch = -0.05 - 0.75 * b.tilt + 0.08 * sin(w + 1.2)
			o.roll = 0.05 * sin(t * 1.3 + seed)
			o.slide = -0.05 * sin(w + 2)
			o.neck, o.head = 0.3 * b.tilt - 0.06 * sin(w + 1), -0.05 * sin(w + 0.6)
			o.tail = 0.45 * b.tilt
			grip = 0
			for _, l in legs do
				local f = l.foot
				if l.front then
					f[1], f[2], f[3] = 0.45, 0.35 + 0.05 * sin(w), -0.9
				else
					f[1], f[2], f[3] = 0.4, 0.75 + 0.06 * sin(w), -1.1
				end
			end
		end
		if plan then
			YardGait.sway(plan.body, w, o)
			if gaitName == "hop" then
				local up, tip = YardGait.hop(plan, p)
				o.lift, o.pitch = up / h, tip
				o.neck, o.head = -tip * 0.5, -tip * 0.5
			end
		end
		o.jaw += -0.16 - 0.1 * max(0, sin(w + 0.5))
		o.ears += -0.32
		-- На разгоне корпус тянется вперёд.
		o.pitch -= clamp((speed - a.speed) * 0.006, -0.1, 0.12)
		if mood == "panic" then
			o.look = (if a.mode % 2 == 0 then 1 else -1) * (0.62 + 0.1 * sin(t * 7)) * (if sin(t * 1.1 + seed) > -0.4 then 1 else -0.2)
			o.jaw, o.ears = -0.5 - 0.12 * sin(t * 17), -0.75
			o.tilt = 0.1 * sin(t * 9)
		elseif mood == "trip" then
			o.pitch, o.roll, o.neck, o.head = -0.24 + 0.1 * sin(t * 13), 0.16 * sin(t * 11), 0.35, 0.2
			o.jaw, o.ears, o.lift = -0.6, -0.7, o.lift - 0.06
			for _, f in foot do
				f[2] *= 0.7
			end
		elseif cry then
			local c = (a.since / (1.5 * heavy ^ 0.3)) % 1
			local up, hit = ease(c / 0.42), ease((c - 0.5) / 0.12)
			o.jaw = -0.5 - 0.42 * up * (1 - 0.5 * hit)
			o.neck += 0.2 * up - 0.34 * hit * (1 - c)
			o.head += 0.2 * up - 0.12 * hit + 0.03 * sin(t * 60) * up
			o.look += (a.side or 0) * 0.35
			o.slide -= 0.07 * hit * (1 - ease((c - 0.7) / 0.3))
			if mood == "grab" then
				local left = if a.side then a.side > 0 else a.since // (1.5 * heavy ^ 0.3) % 2 < 1
				local key = if left then "L" else "R"
				local blow = hit * (1 - ease((c - 0.7) / 0.3))
				swipe[key], slam[key] = up * (1 - hit), blow
				-- Четвероногий бьёт передней лапой: занёс, выбросил вперёд и припечатал.
				local paw = foot["LegF" .. key]
				if paw then
					local k = max(up * (1 - hit), blow)
					paw[1] += (0.8 * (1 - hit) - paw[1]) * k
					paw[2] += (-0.3 - 0.35 * hit - paw[2]) * k
					paw[3] += (-0.5 * (1 - hit) - paw[3]) * k
				end
				o.chestY += (if left then -1 else 1) * (0.22 * up * (1 - hit) - 0.3 * hit * (1 - ease((c - 0.65) / 0.3)))
				-- Рука на пружинах опускается позже приказа: снег и толчок ждут, пока кулак ляжет на дорогу.
				local spot = at * CFrame.new((if left then -0.3 else 0.3) * h, 0.2, -0.5 * h)
				local met = hit > 0.5
				for _, l in legs do
					if met and not paw and l.arm and l.side == (if left then -1 else 1) and l.bones[3] ~= "" then
						local fist = at:PointToObjectSpace(rig:node(l.bones[3]).Position)
						spot = at * CFrame.new(fist.X, 0.2, fist.Z - 0.05 * h)
						met = a.slam or fist.Y < 0.24 * h or c > 0.92
					end
				end
				if met and not a.slam and type(a.onStep) == "function" then
					(a.onStep :: any)(spot.Position, heavy * 1.5)
				end
				a.slam = met
			end
		end
	elseif mood == "air" then
		-- Прыжок: вытянулся на взлёте, нос вниз на спуске, лапы готовятся встать.
		local dive = clamp(vy * 0.011, -0.3, 0.34)
		grip = 0
		o.pitch, o.lift = dive, 0.03
		o.chest = 0.08
		o.neck, o.head, o.jaw, o.ears = 0.1 - dive * 0.4, -dive * 0.4, -0.5, dive * 2
		o.tail = -0.1 - dive
		o.beat = 0.6 * sin(t * 13)
		o.spread = 1
		o.arms = 0.9
		local tuck = 1 - min(1, abs(dive) / 0.3) -- в верхней точке лапы поджаты
		for _, l in legs do
			local wag = 0.06 * sin(t * 15 + l.side)
			local f = l.foot
			if l.front then
				f[1], f[2], f[3] = 0.24 + 0.2 * tuck, -0.5 + 0.4 * tuck + wag, 0.35 - 0.7 * tuck
			else
				f[1], f[2], f[3] = 0.16 + 0.22 * tuck, 0.45 - dive * 1.2 - 0.3 * tuck + wag, -0.8
			end
		end
	elseif mood == "joy" then
		-- Радуется: пружинит на месте, рявкает, машет всем, чем можно.
		local j = (t * 1.7 / heavy ^ 0.3 + seed) % 1
		local up = if j < 0.55 then 4 * (j / 0.55) * (1 - j / 0.55) else 0
		local squat = if j >= 0.55 then hill((j - 0.55) / 0.45, 0.5) else 0
		o.lift = 0.15 * up - 0.07 * squat + (if float then 0.1 else 0)
		o.pitch = 0.1 * cos(j * TAU) + 0.03
		o.neck, o.head, o.jaw = 0.18, 0.12 + 0.12 * sin(j * TAU), -0.5 - 0.2 * up
		o.look, o.tilt = 0.3 * sin(t * 2.2), 0.18 * sin(t * 2.2 + 1)
		o.tail, o.ears = -0.25, -0.3 * up
		o.spread, o.beat, o.arms = 0.8, 0.5 * sin(j * TAU - 0.5), 0.9 + 0.3 * sin(j * TAU)
		o.air, o.flash = up, up * 0.6
		for _, l in legs do
			local f = l.foot
			f[1], f[2], f[3] = (if l.front then 0.35 else 0.2) * up, (if l.front then -0.12 else 0.1) * up, -0.5 * up
		end
	elseif mood == "pin" then
		-- Поймал: одна лапа давит на сани (a.pin: высота саней в длинах ноги), морда опускается к добыче. Рычит, раз в пару секунд рявкает в лицо.
		local c = (a.since / 2.7) % 1
		local snarl = ease((c - 0.12) / 0.1) * (1 - ease((c - 0.55) / 0.2))
		o.lift, o.pitch = -0.03 + 0.008 * breath, (if #legs > 0 then -0.12 else 0) - 0.05 * snarl
		o.chest = 0.02 * breath
		o.slide = -0.07 * snarl
		o.neck, o.head = -0.4 + 0.03 * breath + 0.12 * snarl, 0.2 + 0.1 * snarl + 0.025 * sin(t * 55) * snarl
		o.jaw = -0.3 - 0.04 * sin(t * 9) - 0.6 * snarl
		o.look, o.tilt = -(0.16 + 0.42 * snarl) * (a.side or 1), 0.1 * sin(t * 0.9)
		o.ears, o.tail = -0.75, 0.25 + 0.1 * sin(t * 1.4)
		o.spread, o.beat = 0.9 * snarl + 0.25, 0.2 * sin(t * 3)
		o.flash = snarl * 0.5
		local held = if a.clasp then a.clasp[a.side or 1] else nil
		if held then -- держит рукой: наклоняется над санями
			local side = a.side or 1
			o.pitch -= 0.1 * held.k -- ниже нельзя: борода и корни упираются в дорогу, тело поднимается, и лапы повисают
			o.lift -= 0.03 * held.k
			o.neck += 0.28 * held.k
			o.look -= 0.15 * side * held.k
			for _, l in legs do
				if l.front and l.side == side and l.down then -- нога отступает, чтобы не закрывать руку
					foot[l.name] = { 0, 0.42 * held.k, 0 }
				end
			end
		end
		for _, l in legs do
			if not held and (l.front or #legs == 2) and l.side == (a.side or 1) then
				foot[l.name] = { a.pin or 0.25, -0.35, 0 }
			end
		end
	elseif cry then
		-- Рёв на месте идёт кругами: вдох, рёв, удар. Обезьянье тело встаёт на дыбы с поднятыми кулаками и бьёт в землю.
		local u = (a.since / (2.5 * heavy ^ 0.3)) % 1
		GESTURE.roar.run(o, u, foot, 1)
		if gaitName == "ape" or gaitName == "biped" then
			local up = ease((u - 0.12) / 0.2) * (1 - ease((u - 0.74) / 0.09))
			swipe.L, swipe.R = up, up
			o.pitch += 0.3 * up
			o.lift += 0.05 * up
			o.chest += 0.12 * up
			if u > 0.8 and not a.slam and type(a.onStep) == "function" then
				for dir = -1, 1, 2 do
					(a.onStep :: any)((at * CFrame.new(dir * 0.3 * h, 0.2, -0.42 * h)).Position, heavy * 1.6)
				end
			end
			a.slam = u > 0.8
		elseif hunt then
			-- Хранитель в рёве переступает и вбивает лапу в дорогу, раз левую, раз правую.
			local dir = if (a.since // (2.5 * heavy ^ 0.3)) % 2 < 1 then -1 else 1
			local up = ease((u - 0.5) / 0.2) * (1 - ease((u - 0.76) / 0.05))
			local down = ease((u - 0.78) / 0.04) * (1 - ease((u - 0.86) / 0.14))
			o.shift -= dir * 0.03 * up
			o.roll += dir * (0.09 * up - 0.05 * down)
			o.chestY -= dir * 0.12 * up
			o.pitch += 0.06 * up - 0.07 * down
			o.lift -= 0.03 * down
			for _, l in legs do
				if l.side == dir and l.down and (l.front or #legs == 2) then
					foot[l.name] = { 0.6 * up, -0.32 * up - 0.12 * down, 0.45 * up }
				end
			end
			if u > 0.8 and not a.slam and type(a.onStep) == "function" then
				(a.onStep :: any)((at * CFrame.new(dir * 0.25 * h, 0.2, -0.35 * h)).Position, heavy * 1.5)
			end
			a.slam = u > 0.8
		end
	elseif mood == "sleep" then
		if not float and gaitName ~= "slither" and #legs > 0 then
			o.lift = -0.62 * legs[1].len / h
		end
		o.lift += 0.012 * breath
		o.chest = 0.025 * breath
		-- a.awake: от 0 до 1, проснулся и поднял морду, но ещё лежит.
		local woke = a.awake or 0
		o.neck, o.head, o.look, o.ears, o.tail = -0.5 + 0.03 * breath + 0.42 * woke, -0.12 + 0.2 * woke, 0.3 * (1 - woke), -0.3 * (1 - woke), 0.15
		o.blink = woke < 0.05
	else
		-- Покой: дыхание, перенос веса с лапы на лапу, жесты.
		local weight = sin(t * 0.55 + seed) + 0.35 * sin(t * 0.23 + seed * 3)
		o.lift = if float then 0.09 + 0.04 * sin(t * 1.5 + seed) else 0.006 * breath - 0.004 * abs(weight)
		o.pitch = if float then 0.035 * sin(t * 1.1 + seed) else 0.006 * breath
		o.roll, o.shift = 0.016 * weight, 0.018 * weight
		o.chest, o.chestY = 0.022 * breath, 0.035 * weight
		o.neck, o.head = 0.035 * breath + 0.03 * weight, -0.03 * breath
		o.look, o.tilt = 0.1 * sin(t * 0.37 + seed), 0.03 * weight
		o.jaw = -0.03 - 0.03 * breath
		o.tail = 0.05 * breath
		if float then
			o.beat, grip = 0.5 * sin(t * 4.2 / heavy ^ 0.5 + seed), if gaitName == "fly" then 0 else 1
			if gaitName == "bird" then
				o.lift, o.beat = 0.006 * breath, 0.05 * breath
			end
		end
		if t > a.next then
			-- Следующий жест: любой из тех, что умеет это тело.
			local g = GESTURE[a.want or ""]
			if not g then
				for _ = 1, 12 do
					local name = NAMES[math.random(#NAMES)]
					local need = GESTURE[name].need
					if name ~= a.did and (not need or need(b, rig)) then
						a.want = name
						break
					end
				end
				a.want = a.want or "look" -- все двенадцать раз выпало неподходящее: осмотреться умеет каждый
				a.dir = if math.random() < 0.5 then -1 else 1
				g = GESTURE[a.want]
			end
			local time = g.time * heavy ^ 0.35
			local u = (t - a.next) / time
			if u < 1 then
				g.run(o, u, foot, a.dir)
			else
				a.did, a.want = a.want, nil
				a.next = t + 1.2 + math.random() * 3.2
			end
		end
	end

	if hunt and not fast then
		Hunt.rest(hunt, dt)
	end

	-- Сцена правит позу поверх настроения: общая поза, стопы, опора.
	local tweak: ((any, any) -> number?)? = (a :: any).tweak
	if tweak then
		grip = tweak(o, foot) or grip
	end

	-- Присед перед прыжком: корпус вниз, морда и уши прижаты, хвост вверх.
	local low = a.crouch or 0
	if low > 0 and mood ~= "air" then
		o.lift -= (if float then 0.05 else 0.36 * (if legs[1] then legs[1].len / h else 0.25)) * low
		o.pitch -= 0.07 * low
		o.neck, o.head = o.neck - 0.16 * low, o.head + 0.1 * low
		o.ears, o.tail = o.ears - 0.4 * low, o.tail + 0.2 * low
	end

	-- Метель в лоб: уши прижаты, морда ниже и к груди, хвост поджат (Frost).
	local gale = a.squall or 0
	if gale > 0 then
		o.ears -= 0.85 * gale
		o.neck, o.head = o.neck - 0.2 * gale, o.head - 0.12 * gale
		o.jaw, o.tail = o.jaw * (1 - gale), o.tail - 0.15 * gale
	end

	-- Лезет в гору: лёг грудью на склон, морда вниз, толкается рывками и загребает передними дальше обычного.
	local climb = a.climb or 0
	if climb > 0 and fast then
		local tug = sin(TAU * p + 0.6)
		o.lift -= (if float then 0 else 0.13 * (if legs[1] then legs[1].len / h else 0.25)) * climb
		o.pitch -= 0.09 * climb
		o.slide -= 0.045 * tug * climb
		o.chest -= 0.05 * tug * climb
		o.neck -= (0.2 + 0.1 * tug) * climb
		o.head += (0.14 - 0.08 * tug) * climb
		o.jaw -= (0.16 + 0.12 * tug) * climb
		o.ears -= 0.35 * climb
		o.tail += (0.22 + 0.12 * tug) * climb
		for _, l in legs do
			if l.down then
				local f = foot[l.name]
				f[1] *= 1 + 0.3 * climb
				if l.front and f[2] < 0 then
					f[2] *= 1 + 0.35 * climb
				end
			end
		end
	end

	-- Прыжок ложится поверх бега: a.tau фаза, a.up высота над дорогой, a.floor высота опоры под лапами.
	-- Фаза сменилась рывком (второй прыжок сразу после первого, толчок без приседа): поза доходит за 0,12 с.
	local tau: number? = a.tau
	local j: { [string]: number }? = nil
	if tau then
		if tau > 0 and tau < 1 and a.tauWas and tau > a.tauWas and a.tauWas > 0 and dt > 0 then -- короткий скок: за четверть секунды лапы не успевают поджаться целиком
			a.brief = min(1, dt / (tau - a.tauWas) / 0.45)
		elseif tau <= 0 then
			a.brief = nil
		end
		if (not a.tauWas and (tau > -0.85 or act and act.face ~= nil)) or (a.tauWas and tau < a.tauWas - 0.3) then
			a.mix, a.held = 1, a.leap or { w = 0 }
			b.leap = nil -- прежняя поза остаётся в held, новая пишется в другую таблицу
		end
		b.leap = b.leap or {}
		local want = Jump.pose(b.jump, a.vault == true, tau, b.steps, b.leap)
		if a.flat and a.flat > 0 and b.jump == "leap" then
			b.stot = Jump.pose("stot", false, tau, b.steps, b.stot)
			for name, value in want do
				want[name] = value + ((b.stot[name] or value) - value) * a.flat
			end
		end
		local mix = a.mix or 0
		if mix > 0 then
			for name, value in want do
				want[name] = value + ((a.held[name] or value) - value) * mix * mix * (3 - 2 * mix)
			end
			a.mix = mix - dt / 0.12
		end
		a.leap, j = want, want
	elseif a.leap then
		a.leap.w -= dt / (if act and act.face ~= nil then 0.24 else 0.12)
		j = if a.leap.w > 0 then a.leap else nil
		a.leap = j
	end
	a.tauWas = tau
	local jump = if j then j.w else 0
	local rest: { [string]: number } = b.rest -- опора каждой лапы: 1 стоит на земле, 0 висит с телом
	table.clear(rest)
	o.lift += 1.5 * max(0, b.span - 0.45) * o.hub
	a.hub = (a.hub or 0) + ((if o.hub > 0 then 0.5 else 0) - (a.hub or 0)) * (1 - exp(-dt * 9))
	local hinge = Vector3.new(0, a.hub * h, 0)
	if j and jump > 0 then
		-- Стоячее тело в полёте и на бегу лежит ниже: прыжок отсчитывается от этой позы.
		local soar = b.jump == "soar"
		b.lie = b.lie or { pitch = -0.05 - 0.75 * b.tilt, neck = 0.3 * b.tilt, tail = 0.45 * b.tilt }
		local base: { [string]: number } = if soar then b.lie else NONE
		for _, name in JUMPS do
			o[name] += (j[name] * (if b.squid and name == "pitch" then -0.9 else 1) + (base[name] or 0) - o[name]) * jump
		end
		o.lift += (j.lift - o.lift) * jump
		o.roll *= 1 - jump
		o.slide *= 1 - jump
		o.jaw += (-0.45 - o.jaw) * jump * (if tau and tau > 0 and tau < 1 then (if soar then 0.5 else 1) else 0.3)
		o.ears += (-0.9 * j.pitch - 0.3 - o.ears) * jump
		o.beat = if act then o.beat + (j.beat - o.beat) * jump else j.beat
		if b.jump ~= "leap" then
			o.arms += (j.arms - o.arms) * jump
		end
		local fore, back = ZERO, ZERO
		local ahead, behind = 0, 0
		local trim = if act and act.soft and b.jump == "hop" and tau and tau > 0 and tau < 1 then 1 - (1 - (a.brief or 1)) * ease(tau / 0.2) * (1 - ease((tau - 0.8) / 0.2)) else 1
		for _, l in legs do
			if l.down or float then
				local hip = V3(0, l.h.Y, l.h.Z)
				if l.front then
					fore += hip
					ahead += 1
				else
					back += hip
					behind += 1
				end
				local f = foot[l.name]
				for i = 1, 3 do
					f[i] += (j[l.keys[i]] * trim - f[i]) * jump
				end
				local was = if l.down then grip else 0 -- летящий и до прыжка на землю не опирался
				rest[l.name] = was + (j[l.keys[4]] - was) * jump
			end
		end
		if a.fall and tau and tau > 0 and tau < 1 then
			-- Летит с обрыва: перебирает лапами в пустоте, к земле собирается и целится передними.
			local e = ease(tau / 0.2) * (1 - ease((tau - 0.68) / 0.24))
			local w = t * 15 / heavy ^ 0.3
			for _, l in legs do
				if l.down then
					local f = foot[l.name]
					local turn = w + (if l.front then 0 else 2.2) + (if l.side > 0 then 1.7 else 0)
					f[1] += 0.14 * (1 + cos(turn)) * e
					f[2] += 0.42 * sin(turn) * e
					f[3] += 0.3 * cos(turn) * e
				end
			end
			o.pitch += 0.22 * ease((tau - 0.35) / 0.4) -- дорога под ним наклонена вниз, а он держит морду выше
			o.neck -= 0.18 * e
			o.look += 0.16 * sin(t * 6 + seed) * e
			o.jaw -= 0.3 * e
			o.tail += 0.35 * sin(t * 9 + seed) * e
			o.roll += 0.07 * sin(t * 7 + seed) * e
			-- крылатый раскрывается и планирует, взмахи тем медленнее, чем он тяжелее
			o.spread, o.beat = max(o.spread, e), o.beat + (0.12 + 0.42 * sin(t * 15 / heavy ^ 0.5) - o.beat) * e
		end
		if soar or b.many then
			hinge = Vector3.new(0, h * 0.35, -rig.size.Z * 0.35 * j.hinge) * jump
		elseif ahead > 0 then
			local front, rear = fore / ahead, back / behind
			hinge = ((front + rear) / 2 + (front - rear) / 2 * j.hinge) * jump
		else
			hinge = back / max(1, behind) * jump
		end
		if tau and tau > 0 and tau < 1.5 then
			a.phase = 0.12 -- после посадки бег продолжается с толчка задних
		end
	end

	-- Тяга груза ложится поверх покоя: упёрся, рвёт верёвку, шагает без скольжения.
	local haul: Haul.State? = a.haul
	local row = 0 -- гребок плавниками и щупальцами: 1 вперёд, -1 назад
	if haul then
		hinge, row = Haul.pose(haul, dt, o, foot, rest, legs, rig)
		if haul.shove then -- замах кулака идёт от плеча: выше плеча нога-рука сама не поднимется
			swipe.L, swipe.R = 0.8 * Haul.fist(haul.shove, -1), 0.8 * Haul.fist(haul.shove, 1)
		end
	end
	if a.pose then -- поза у ворот: упёрся, сел, качает головой
		hinge = Act.pose(a.pose, dt, o, foot, legs, rig, hinge)
	end
	if act then
		local own = act
		hinge = Acting.pose(own, dt, at, o, foot, rest, legs, rig, b, fast, tau, jump, hinge, function(l: Leg): boolean
			return gait ~= nil and (p - l.off) % 1 < gait.duty
		end)
	end
	if a.towed ~= (haul ~= nil) then
		a.towed, a.fade, a.fresh = haul ~= nil, 1, true -- впрягся или выпрягся: поза перетекает
	end

	-- Крен и взгляд в поворот.
	local laid = if act and act.soft and act.grip and legs[1] then act.grip[legs[1].name] else nil
	o.roll += clamp(a.turn * 0.09, -0.3, 0.3) * (1 - (laid and laid[4] or 0)) -- лежачий в повороте не кренится
	o.chestY += clamp(a.turn * 0.05, -0.18, 0.18)
	o.look += clamp(a.turn * 0.12, -0.4, 0.4)

	-- Смена состояния: приземление и рывок с места дают толчок, поза перетекает без рывка.
	if a.mood ~= mood then
		if a.mood == "air" then
			a.hit -= 3.2 + 0.8 * heavy
		elseif (mood == "run" or mood == "panic") and a.mood ~= "run" and a.mood ~= "panic" then
			a.hit -= 2.2
		elseif mood == "joy" or mood == "air" then
			a.hit += 1.6
		end
		a.mood, a.fade, a.fresh = mood, 1, true
		a.want, a.next = nil, t + 0.8 + math.random() * 2
	end
	a.fade *= exp(-dt * (a.ease or 9)) -- a.ease: медленный переход для сцен

	-- Отскок корпуса: пружина в долях роста.
	local bw = 17 / heavy ^ 0.5
	local give = a.hit * min(1, dt * 26) -- удар о землю гасится за несколько кадров, без рывка
	a.hit -= give
	a.bobV += give
	a.bobV += (-bw * bw * a.bob - 2 * 0.38 * bw * a.bobV) * dt
	a.bob = clamp(a.bob + a.bobV * dt, -0.16, if a.strike == "soft" then 0 else 0.12)

	LAST, DIFF, FADE, FRESH = a.last, a.diff, a.fade, a.fresh == true
	local body = settle("*body", V3(o.lift, o.pitch, o.roll))
	local side = settle("*side", V3(o.slide, o.shift, grip))
	hinge = settle("*axis", hinge)
	local twist = settle("*yaw", V3(o.yaw, 0, 0)).X
	local chest = settle("*chest", V3(o.chest, o.chestY, o.chestZ))
	local lift = body.X + a.bob * (if gaitName == "slither" and act and act.soft then 0.12 elseif (float and grip == 0) or gaitName == "hop" then 0.4 else 1) -- змее приседать нечем
	if act and act.soft and h > 0 then -- не приседает глубже, чем складываются ноги: тело толкало бы стопы сквозь опору
		local most = 1e9
		for _, l in legs do
			if l.down and l.l1 then
				most = min(most, l.h.Y - l.a.Y - max(0.3 * (l.h.Y - l.a.Y), 0.85 * abs(l.l1 - l.l2)))
			end
		end
		most = min(most, (b.hem + 0.9) / 0.92)
		local deep = -lift * h
		if most < 1e8 and deep > 0.65 * most then
			local held = -(0.65 + 0.27 * (1 - exp((0.65 - deep / most) / 0.27))) * most / h
			lift = held + (lift - held) * (act.lie or 0) -- лёг или сел: ноги разложены и тело не держат
		end
	end
	if act and act.soft and legs[1] and legs[1].l1 and h > 0 then -- выпрямляется не быстрее, чем разгибается колено: иначе стопы отрываются до толчка
		local was, most = a.lifted or lift, 9 * legs[1].l1 * dt / h
		if tau and lift > was + most then
			lift = was + most
		elseif (tau and tau < 0 or not tau and a.ducked) and lift < was - most * 0.17 then -- и садится не рывком: у коротких ног присед доходит до упора за два кадра. ducked: оборвали в приседе, тело не проваливается в недобранную глубину
			lift = was - most * 0.17
		elseif not tau then
			a.ducked = nil
		end
		if tau then
			a.ducked = if tau < 0 then true else nil
		end
		a.lifted = lift
	else
		a.lifted = nil
	end
	if act and act.soft and legs[1] and (legs[1].bones[3] == "" or legs[1].cloud) then -- во дворе: вне сцен ноги-тумбы не гнутся, от приседа и наклона одни лапы уходили в снег, другие висели
		a.stiff = clamp((a.stiff or (if act.face then 0 else 1)) + (if act.face then -dt / 0.2 else dt / 0.4), 0, 1) -- погладили посреди приседа: выпрямляется, а не щёлкает
		local k = if legs[1].bones[3] == "" then ease(a.stiff) else 0
		lift += (max(lift, -0.04 * legs[1].len / h) - lift) * k
		body = V3(body.X, body.Y * (1 - 0.85 * k), body.Z * (1 - 0.5 * k))
		chest = V3(chest.X * (1 - 0.75 * k), chest.Y, chest.Z * (1 - 0.5 * k))
	end
	grip = if a.strike then 1 else side.Z -- в сцене удара лапы встают на дорогу сразу, как он приземлился
	pose.Chest = V3(chest.X - a.bob * 0.6, chest.Y, chest.Z)

	-- Шеи и головы. Когда голов несколько, каждая живёт в своём ритме.
	for _, x in kind.Neck do
		local own = x.side * 1.7
		local n = 1 + x.depth * 0.5
		pose[x.name] = V3(o.neck / n + (if x.side ~= 0 then 0.09 * sin(t * 1.5 + own) else 0), o.look * 0.42 / n + (if x.side ~= 0 then 0.13 * sin(t * 1.1 + own) else 0), 0)
	end
	for _, x in kind.Head do
		local own = x.side * 2.1
		-- Голова держит горизонт, пока корпус качается под ней. В крике запрокидывается: иначе нижняя челюсть тонет в шерсти на горле.
		pose[x.name] = V3(o.head + max(0, -0.4 - o.jaw) * 0.55 - (body.Y + chest.X) * 0.55 + (if x.side ~= 0 then 0.08 * sin(t * 2.2 + own) else 0), o.look * 0.62 + (if x.side ~= 0 then 0.18 * sin(t * 0.9 + own) else 0), o.tilt - body.Z * 0.6)
	end
	if a.munch then -- жуёт или ловит ртом (AskWood)
		o.jaw = min(o.jaw, -a.munch)
	end
	for _, x in kind.Jaw do
		pose[x.name] = V3(max(-0.95, o.jaw * (if x.side == 0 then 1 else 0.6 + 0.7 * max(0, sin(t * 1.9 + x.side * 2)))), 0, 0)
	end
	local twitch = if (t * 0.7 + seed) % 2.6 < 0.09 then -0.6 else 0
	for _, x in kind.Ear do
		-- o.ears меньше нуля: прижаты назад. У длинных ушей второе звено гнётся слабее.
		pose[x.name] = V3(-(o.ears + (if x.side < 0 then twitch else twitch * 0.2)) / (1 + 0.8 * x.depth), 0, 0.12 * o.ears * x.side)
	end
	-- Хвосты: волна бежит от корня к кончику, остальное добавляют пружины.
	-- На бегу поднятый хвост стелется назад по ветру и хлещет в такт шагу.
	local tr, tw = if fast then w * 1 else t * 1.5, if fast then 0.17 else 0.13
	for _, x in kind.Tail do
		local lag = x.depth * 1.05 + x.side * 0.5 + (x.i % 3) * 0.35
		local wind = if fast or mood == "air" then clamp(math.atan2(x.dir.Y, max(0.05, x.dir.Z)), -0.6, 1.4) * (if x.depth == 0 then 0.72 else 0.38) else 0
		if wind ~= 0 and act and rig.id == "shatter_bull" then -- нижние перья кисти у быка висят у самых бёдер: их ветер поднимает, а не прижимает
			wind = if string.sub(x.name, 1, 5) == "TailC" then -0.45 elseif x.depth == 0 then 0.55 * wind else wind
		end
		pose[x.name] = V3(wind + o.tail / (1 + x.depth) + tw * (0.7 + 0.4 * x.depth) * sin(tr - lag), tw * (0.8 + 0.5 * x.depth) * sin(t * (if fast then 4.6 else 1.1) - lag + seed), 0)
	end
	-- Змеиное тело: ползущий виляет вбок, летящий идёт волной; к хвосту размах растёт.
	local flow, swing = if fast then run * TAU else t * 1.7, if fast then 0.2 else 0.09
	local crawls = gaitName == "slither" and act ~= nil and act.soft == true and #kind.Spine > 2
	local heads: { number } = a.heads or {}
	if crawls then
		-- Двор: волна идёт назад ровно с той скоростью, с какой змея едет вперёд, поэтому тело не скользит боком по снегу. Стоит: лежит змейкой, чуть дышит.
		local list = kind.Spine
		if not a.heads then -- куда каждое звено смотрит в покое: тело вылеплено уже изогнутым
			local long = 0
			for i = 1, #list - 1 do
				local way = (rig.nodes[list[i + 1].i] :: any).home - (rig.nodes[list[i].i] :: any).home
				heads[i] = math.atan2(way.X, way.Z)
				long += way.Magnitude
			end
			heads[#list] = heads[#list - 1]
			a.heads, a.link = heads, max(0.05 * h, long / (#list - 1))
		end
		a.flow = ((a.flow or seed) + dt * 0.7 * min(speed, 1.6 * h) / (0.57 * a.link)) % (200 * pi)
		flow = a.flow
		-- Каждое звено идёт по следу того, что впереди: в повороте тело ложится дугой за головой, а не метёт хвостом вбок.
		-- На месте (разворот на полотне) оно подтягивается само.
		local look = at.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		local trace: { number } = a.trace or {}
		if not a.trace or not a.traceAt or (at.Position - a.traceAt).Magnitude > 1 + 60 * dt then
			for i = 1, #list do
				trace[i] = yaw
			end
			a.trace = trace
		end
		a.traceAt = at.Position
		local ahead = yaw
		for i = 1, #list do
			local own = trace[i]
			own += ((ahead - own + pi) % TAU - pi) * (1 - exp(-dt * (speed / (a.link :: number) + 3.5)))
			local gap = (own - ahead + pi) % TAU - pi
			own = ahead + clamp(gap, -0.5, 0.5)
			trace[i], ahead = own, own
		end
	end
	-- Насколько звено довернуть от покоя, чтобы волна шла вокруг прямой: хвост держится за головой и в забор не уходит.
	local function heading(i: number): number
		local d = i - 1
		return if d < 0 then 0 else 1.4 * min(1, (d + 1) / 6) * sin(flow - d * 0.7) + 0.05 * sin(t * 1.3 - d * 0.6) - heads[i]
	end
	local wave: { [string]: number } = {}
	for i, x in kind.Spine do
		local size = swing * (0.65 + 0.12 * x.depth)
		if crawls then
			-- Волна ложится поверх пружин: с ними хвост отставал от неё и хлестал.
			local trace = a.trace :: any
			local ahead = if i > 1 then trace[i - 1] else math.atan2(-at.LookVector.X, -at.LookVector.Z)
			wave[x.name] = heading(i) - heading(i - 1) + (trace[i] - ahead + pi) % TAU - pi
			pose[x.name] = ZERO
		elseif gaitName == "slither" then
			pose[x.name] = V3(0, 1.5 * size * sin(flow - x.depth * 0.85), 0)
		else
			pose[x.name] = V3(size * sin(flow - x.depth * 0.75), 0.6 * size * sin(flow * 0.5 - x.depth * 0.6 + seed), 0)
		end
	end
	-- Крылья: вниз резко, вверх медленнее и со сложенным локтем, концы догоняют.
	if #kind.Wing > 0 then
		local beat, fold = o.beat, 0
		if fast and float then
			beat = 0.62 * sin(w + 0.42 * sin(w))
			fold = 0.5 * max(0, cos(w))
		elseif fast then
			beat = 0.2 * sin(w + 0.3) + 0.12
			fold = 0.4
		elseif mood == "idle" or mood == "sleep" then
			fold = (if gaitName == "fly" then 0.12 else 0.42) * (1 - min(1, o.spread))
		end
		fold += o.fold
		beat += (o.beat - beat) * jump
		if act and act.soft and gaitName ~= "fly" and dt > 0 then -- кончик дошёл до снега: поднимается всё крыло от плеча, а не один кончик
			local deep = 0
			for _, g in b.low do
				if g.bend and string.byte(g.name) == 87 then
					deep = max(deep, g.fix)
				end
			end
			local was = a.wingUp or 0
			a.wingUp = was + (min(0.9, was + deep) - was) * (1 - exp(-dt * 12)) - (if deep < 0.01 then was * (1 - exp(-dt * 1.5)) else 0)
			beat += a.wingUp :: number
			fold += 0.4 * (a.wingUp :: number)
		end
		fold *= 1 - jump
		local arm = settle("*wing", V3(beat, fold, 0))
		for _, x in kind.Wing do
			local d = 1 / (1 + 0.45 * x.depth)
			local lag = if float and (fast or gaitName == "fly") then 0.35 * x.depth * cos(if fast then w else t * 4.2 / heavy ^ 0.5 + seed) else 0
			pose[x.name] = V3(0.12 * arm.Y * d, -x.side * arm.Y * (if x.depth == 0 then 0.75 else 0.5), x.side * (arm.X * d - lag * abs(arm.X) - 0.12 * arm.Y + 0.03 * breath + 0.12 * o.spread + x.row * 0.12 * sin(w)))
		end
	end
	local fr = if fast then w else t * 2 + seed
	for _, x in kind.Fin do
		local amp = if fast then 0.42 else 0.2
		local pull = row / (1 + 0.6 * x.depth)
		pose[x.name] = V3(0.3 * amp * cos(fr - x.depth) * (1 - jump), x.side * (0.55 * pull - 0.35 * amp * max(0, cos(fr)) * (1 - jump)), x.side * (0.3 * pull + amp * sin(fr + 0.35 * sin(fr) - x.depth * 0.9 - x.row * 0.8) * (1 - jump) + 0.75 * o.beat * jump / (1 + 0.5 * x.depth)))
	end
	-- Щупальца: на рывке собираются назад, потом раскрываются; концы закручиваются.
	for _, x in kind.Tent do
		local lag, wide = x.depth * 0.85 + x.i * 1.3, (if fast then 0.16 else 0.11) * (0.5 + 0.5 * x.depth)
		local jet = (if fast then 0.35 * max(0, sin(w)) ^ 2 else -0.4 * row) / (1 + 0.5 * x.depth)
		local out = Vector3.new(x.dir.X, 0, x.dir.Z)
		out = if out.Magnitude > 0.01 then out.Unit else Vector3.xAxis
		-- В прыжке все разом отходят назад под тело, перед посадкой выбрасываются вперёд.
		-- У кого щупальца растут только спереди (наутилус), перед толчком они сжимаются в кулак, а в полёте вытягиваются назад вдоль тела.
		local sweep = Vector3.zero
		if jump > 0 then
			local axis = x.dir:Cross(if o.arms < 0 then Vector3.new(0, -0.45, 0.9) else Vector3.new(0, -0.2, -1))
			sweep = if axis.Magnitude > 0.01 then axis.Unit * (abs(o.arms) * 0.8 * jump / (1 + 0.7 * x.depth)) else sweep
			if not b.squid and o.arms < 0 then
				sweep = Vector3.new((if x.depth > 0 then 1 else 1.3) * o.arms * jump, 0, 0)
			elseif not b.squid and x.depth > 0 and tau and tau < 0 then
				sweep = Vector3.new(3 * o.arms * jump, 0, 0)
			end
			jet *= 1 - jump
			wide *= 1 - 0.6 * jump
		end
		pose[x.name] = V3(wide * sin(t * (if fast then 5 else 1.6) - lag) - out.Z * jet + sweep.X, sweep.Y, wide * cos(t * (if fast then 4 else 1.25) - lag) - out.X * jet + 0.35 * o.arms * x.side * wide + sweep.Z)
	end
	-- Клешни щёлкают, руки прямоходящих поднимаются на рёве.
	for _, x in kind.Claw do
		local c = (t * (if fast then 2.6 else 0.5) + x.side * 0.27) % 1
		pose[x.name] = V3(0, x.side * (0.45 * hill(clamp(c / 0.35, 0, 1), 0.3) + 0.4 * o.arms * 0.4), 0)
	end
	for _, x in kind.Arm do
		if b.many then
			pose[x.name] = V3(0.1 * sin(t * (if fast then 5 else 1.6) - x.depth + x.side) + 0.4 * o.arms / x.seg, 0.12 * cos(t * (if fast then 4 else 1.2) + x.side), 0)
		elseif gaitName ~= "ape" or not fast then
			local cur = pose[x.name] or ZERO
			pose[x.name] = settle(x.name, V3(cur.X * (1 - jump) + (o.arms * 0.9 + 0.04 * breath) / x.seg, cur.Y, x.side * 0.35 * o.arms / x.seg))
		end
	end
	for _, x in kind.Other do
		local lag = x.depth * 0.75 + x.side
		pose[x.name] = V3((if fast then 0.09 else 0.07) * sin(t * (if fast then 6 else 1.5) - lag + seed) + o.jaw * -0.25 * x.depth, 0.06 * sin(t * (if fast then 4 else 1.1) - lag), 0)
	end
	-- Нимб, чёрное солнце и планета крутятся сами по себе, на бегу быстрее.
	for name, axis in SPIN do
		if rig.index[name] then
			local turn = t * (if fast then 1.6 else 0.6)
			local cur = pose[name] or ZERO
			pose[name] = cur + axis * turn
		end
	end
	-- Много ног: волна по рядам, на земле нога идёт ровно, перенос быстрый.
	local crawl = if haul then haul.crawl elseif act then act.crawl else nil -- в тяге ноги идут от пройденного пути
	if b.many then
		for _, x in kind.Leg do
			local u = ((crawl or run * (if fast then 1.6 else 0)) + x.row * 0.28 + (if x.side > 0 then 0.5 else 0)) % 1
			local swing, up = 0, 0
			if fast or crawl then
				if u < 0.6 then
					swing = 1 - 2 * u / 0.6
				else
					swing, up = -1 + 2 * ease((u - 0.6) / 0.4), sin(pi * (u - 0.6) / 0.4) * (if haul then min(1, haul.v) elseif act then min(1, act.vel.Magnitude) else 1)
				end
			else
				up = max(0, sin(t * 0.9 + x.row * 1.9 + x.side + seed) - 0.93) * 9 + 0.5 * o.arms * (if x.row == 0 then 1 else 0)
			end
			if j and jump > 0 then
				local k = x.row / 2 -- средняя пара между передней и задней
				swing += (-1.7 * (j.A2 + (j.C2 - j.A2) * k) - swing) * jump
				up += (2 * (j.A1 + (j.C1 - j.A1) * k) - up) * jump
			end
			-- swing 1 вынесена вперёд, -1 отведена назад. Ось поперёк ноги: торчащая вбок поворачивается, висящая вниз качается.
			local axis = x.dir.Unit:Cross(Vector3.zAxis) * (-0.38 * swing)
			pose[x.name] = settle(x.name, if x.seg == 1 then V3(axis.X, axis.Y, x.side * 0.45 * up) elseif x.seg == 2 then V3(0, 0, -x.side * 0.4 * up) else V3(0, 0, -x.side * 0.2 * up))
		end
	end

	if act then
		Acting.bones(act, kind, pose)
	end

	-- Пружины. На кость действует инерция корпуса и рывок кости, к которой она крепится.
	local push = Vector3.new(clamp(accel.X, -90, 90), clamp(accel.Y, -90, 90) + clamp((-bw * bw * a.bob) * h * 0.5, -60, 60), clamp(accel.Z, -90, 90))
	push -= Vector3.new(((rig :: any).gust or 0) * 210, 0, 0) -- боковой ветер
	local spin = clamp((a.turn - (a.turnWas or a.turn)) / max(dt, 1 / 240), -60, 60)
	a.turnWas = a.turn
	local steps = if dt > 0.022 then 2 else 1
	local sd = dt / steps
	local jolt, tight = V3(0, spin, 0), V3(0, if act and act.face then spin * 0.25 else spin, 0) -- в сцене крылья прижаты: разворот у вещи их не раскидывает
	for _ = 1, steps do
		for _, s in b.soft do
			local v, was = s.v, s.x
			local force = (s.dir:Cross(-push) / s.mass - (if s.wing then tight else jolt)) * s.g
			local acc: any = s.ww * ((pose[s.name] or ZERO) - was) - s.zz * v + vector.clamp(force :: any, -MOST, MOST) :: any
			local up = s.up
			if up and up.acc and s.deep then
				acc -= 0.35 * up.acc
			end
			acc = vector.clamp(acc, -LIMIT, LIMIT)
			s.acc = acc
			v += acc * sd
			if act and s.ear then -- длинное ухо в сцене машет, но не щёлкает из края в край
				v = vector.clamp(v, -EAR, EAR)
			end
			s.v = v
			s.x = vector.clamp(was + v * sd :: any, -BENT, BENT)
		end
	end
	for _, s in b.soft do
		pose[s.name] = s.x
	end
	for name, yaw in wave do
		pose[name] += V3(0, yaw, 0)
	end
	if hunt then
		Hunt.after(hunt, dt, pose, kind, a, body, chest, twist, rig.nodes)
		if a.fall and tau and tau > 0 and tau < 1 then
			-- Летит грудью вперёд: крылья разворачиваются к добыче парашютом, а не уходят за спину.
			local k = ease(tau / 0.22) * (1 - ease((tau - 0.75) / 0.25))
			for _, x in kind.Wing do
				local flap = 0.16 * sin(t * 9 - x.depth)
				pose[x.name] = pose[x.name]:Lerp(if x.depth == 0 then V3(-0.85, -0.25 * x.side, x.side * (flap - 0.3)) else V3(0, 0.12 * x.side, x.side * flap), k)
			end
		end
	end
	for name, r in a.extra or NONE :: any do -- поправка к отдельным костям поверх пружин (Ammo)
		local was = pose[name] or ZERO
		-- С четвёртым числом поза подмешивается вместо прежней, без него добавляется к ней.
		pose[name] = if r[4] then was:Lerp(V3(r[1], r[2], r[3]), r[4]) else was + V3(r[1], r[2], r[3])
	end
	-- a.near: с какой стороны бежит сосед по паре (1 справа). В его сторону хвост почти не машет, наружу как хочет.
	local near = a.near or 0
	if near ~= 0 then
		for _, x in kind.Tail do
			local r = pose[x.name]
			if r.Y * near > 0 then
				pose[x.name] = V3(r.X, r.Y * 0.1, r.Z)
			end
		end
	end
	-- Крылья сходятся, но друг сквозь друга не идут: у предела взмах мягко гаснет. Там же оно не складывается назад: задний край ушёл бы за середину тела.
	for _, wing in b.wings do
		local sum = 0
		for _, name in wing.bones do
			sum += (if wing.axis == 1 then pose[name].X else pose[name].Z) * wing.side
		end
		local limit = if sum > 0 then wing.up else wing.down
		local rest = limit * (1 - wing.free)
		local k = if abs(sum) > limit - rest then (limit - rest * exp((limit - rest - abs(sum)) / rest)) / abs(sum) else 1
		local fold = 1 - (abs(sum) * k / limit) ^ 2 -- в квадрате: через середину взмаха крыло проходит без щелчка
		for _, name in wing.bones do
			local r = pose[name]
			pose[name] = if wing.axis == 1 then V3(r.X * k, r.Y, r.Z) else V3(r.X, r.Y * fold, r.Z * k)
		end
	end

	-- Кости, которыми сцена двигает сама (хобот, щупальце, гребень): без пружин, чтобы удар попал в свою секунду.
	if act and act.shut then -- двор: крылья лежат вдоль тела, раскрываются на главный миг. Плечо первым, концы за ним
		local want = min(act.wide or 0, max(ease((o.spread - 0.5) / 0.4), ease((abs(o.beat) - (if #kind.Wing > 0 then 0.3 else 0.75)) / 0.35), act.fling or 0, if #kind.Wing > 0 and tau and tau > -0.3 and tau < 1.05 then jump else 0))
		local deep = 0 -- конец крыла или плавника дошёл до снега: оно раскрывается, а не роет
		for _, g in b.low do
			if g.bend and act.shut[g.name] and string.byte(g.name) ~= 84 then
				deep = max(deep, g.fix)
			end
		end
		local dug = act.dug or 0
		act.dug = dug + (min(1, 4 * deep) - dug) * (1 - exp(-dt * (if deep > 0.02 then 16 else 1.2)))
		want = max(want, act.dug :: number)
		local open = act.open or {}
		act.open = open
		for i = 1, 4 do -- первый только сглаживает начало
			local was = open[i] or want
			open[i] = if dt > 0 then was + (want - was) * (1 - exp(-dt * (if want > was then 24 else 13))) else was
			want = open[i]
		end
		for name, q in act.shut do
			local k, was = open[q.depth + 1], pose[name] or ZERO
			local turn = q.turn
			if q.live < 0.1 and q.depth == 1 then
				turn -= V3(clamp(o.pitch + (pose.Body or ZERO).X + (pose.Chest or ZERO).X, -0.6, 0.7) + 2 * k, 0, 0) -- зверь задрал нос или нагнулся: крыло остаётся вровень с землёй; раскрываясь, поднимается от плеча, а не метёт концом снег
			end
			pose[name] = (turn + q.live * was):Lerp(was, k)
		end
	end
	if act then
		for name, add in act.extra do
			pose[name] = (pose[name] or ZERO) + V3(add[1] or 0, add[2] or 0, add[3] or 0)
		end
	end
	local serpent: any = nil -- двор: кристальный дракон на ходу вытягивается из кольца
	if act and act.soft and rig.id == "crystal_dragon" then
		local state: any = a.serpent or Serpent.new()
		a.serpent = state
		local k = Serpent.step(state, legs, pose, at, speed > 1 and not act.face, tau ~= nil and tau > 0 and tau < 1, speed, dt)
		if k > 0 then
			serpent = state
			lift = lift * (1 - k) + Serpent.lift(state)
			body, twist, side = body * (1 - k), twist * (1 - k), side * (1 - k)
		end
	end

	-- Ноги и земля. Поза ставится, потом смотрю, что ушло под землю: хвост отгибается, стопа и корпус поднимаются. Так до трёх раз за кадр.
	local nodes = rig.nodes :: any
	local cast = b.cast
	POSE, NODES, W = pose, nodes, cast
	if cast.scale ~= rig.scale then -- зверь подрос
		cast.scale = rig.scale
		table.clear(cast.own)
		for i, node in nodes do
			cast.off[i] = node.offset.Position
		end
	end
	local road: number? = a.road
	ROAD, SUNK = road, a.sunk or 0
	local along, across = sin(a.face or 0), cos(a.face or 0)
	for _, l in legs :: { Leg } do
		if hunt and fast and a.ran and not act then -- из бега в удар лапой на ходу: стопа уже на своём месте, перетекать ей неоткуда
			local f = foot[l.name]
			l.step = V3(f[1], f[2], f[3])
			a.last[l.name], a.diff[l.name] = l.step, nil
		else
			local f = foot[l.name]
			local step = V3(f[1], f[2], f[3])
			l.step = if act then step else settle(l.name, step)
		end
	end
	a.ran = fast and (a.ran or a.fade < 0.1) -- на бег с места, из прыжка и с посадки лапы переходят за четверть секунды
	local free = 1 - (a.busy or 0) -- занят мордой: бить нечем (Ammo)
	for _, s in HANDS do
		local up, down = a[s.key] or 0, a[s.slam] or 0
		up += (swipe[s.key] * free - up) * (1 - exp(-dt * 20))
		down += (slam[s.key] * free - down) * (1 - exp(-dt * 14))
		a[s.key], a[s.slam] = up, down
		-- Кракен бьёт поднятым щупальцем, как рукой.
		for k, name in s.tent do
			local r = pose[name]
			if r then
				pose[name] = r + V3((0.45 * up - 1.1 * down) / k, 0, 0)
			end
		end
	end
	a.fresh = false
	local free: Bones = b.free -- поза гибких частей до земли
	for _, g in b.low do
		if g.bend then
			free[g.name] = pose[g.name] or ZERO
		end
	end
	local fly = if tau and tau > 0 and tau < 1 then a.up or 0 else 0
	local solid = (mood ~= "air" or tau ~= nil) and fly >= 0 and not a.shape -- падая с неба или пробиваясь снизу, земли не касается
	local firm = hunt ~= nil and (fast or a.strike ~= nil) -- лапы держат дорогу: ни хвост, ни борода, ни ударная лапа зверя с неё не поднимают (strike: PairHit)
	if hunt then
		hunt.firm = firm and not fast
	end
	local above = max(0, fly - (a.floor or 0)) -- в прыжке опора ниже на высоту полёта
	local relax = 1 - exp(-dt * (if firm then 24 elseif act and act.soft then 12 else 5))
	-- Кто стоит или спит: опущенное чуть выше земли не опускается дальше, и только что отогнутое не спешит назад. Иначе лапы и хвост дрожат через кадр.
	local still = not fast and speed < 1 and not act and not haul
	local loose = if still then 0.012 * h else 0
	local shift = CFrame.identity
	local hard, slack = 0, 0 -- что осталось под землёй: твёрдое поднимается сразу, мягкое за пару кадров
	if hunt then
		Hunt.sink(hunt, dt, 0)
	end
	if a.shape then -- земля в сцене остановки её забота: прежние поправки мешали бы
		a.raise = (a.raise or 0) * exp(-dt * 16)
		for _, g in b.low do
			g.fix, g.show = 0, 0
		end
	end
	-- Двор: касание гнёт и грудь, на которой висят передние ноги. Грудь доворачивается до расчёта ног, остальная шея после.
	local aims: { any }?, after: { any }?, own: { [string]: Vector3 }? = nil, nil, nil
	local keep: Reach.Keep? = nil
	local afloat = act and act.soft and gaitName == "fly"
	if act and act.aims and #act.aims > 0 then
		if act.duck and act.duck > 0.01 then
			for _, aim in act.aims do
				aim.at += Vector3.new(0, act.duck * aim.k, 0)
			end
		end
		aims, after, own = Reach.split(act.aims, rig, legs, pose)
		if act.soft and dt > 0 then
			local last = act.keep
			keep = { was = if last then last.now else {}, now = {}, most = 20 * dt, fold = {}, folded = if last then last.fold else {} }
		end
	end
	if act then
		act.keep = keep
	end
	local function fresh()
		cast.mark += 1
	end
	local busy = if act and act.soft and (act.grip or aims or after) then held(act, legs, nodes, rig.index) else nil
	if act and act.soft then -- поза сама поднимает корпус: прежняя поправка вверх на столько же меньше, иначе лапы повисали
		local now = lift * h
		a.raise = max(0, (a.raise or 0) - max(0, now - (a.liftWas or now)))
		a.liftWas = now
		body = V3(body.X, body.Y * (1 - 0.35 * (a.level or 0)), body.Z * (1 - 0.8 * (a.level or 0)))
	end
	local sunk, rose = a.dip or 0, a.raise or 0
	local lying = act ~= nil and (act.lie or 0) > 0.4 -- туловище на опоре: вес не на лапах, и лапы его не поднимают
	-- Во дворе морда, ушедшая в снег (роет, спит), приподнимается сама: иначе весь зверь взлетал с лап.
	local soft = act ~= nil and act.soft == true
	local nod, bow = (a.nod or 0) * exp(-dt * 7), {}
	local cramped = false -- стоящей ноге некуда складываться: корпус приседает не так низко
	local led = own ~= nil and kind.Head[1] ~= nil and own[kind.Head[1].name] ~= nil
	if soft then
		for i, x in kind.Head do
			bow[i] = pose[x.name] or ZERO
		end
	end
	local hush: { [string]: boolean? } = a.hush or {} -- суставы хвата: быстрее HUSH не проворачиваются, пока рука не отпустит и не догонит бег
	a.hush = hush
	for name in hush do
		hush[name] = false
	end
	for pass = 1, 3 do
		cast.mark += 1
		local dip, back = 0, 0
		for i, r in bow do
			local name = kind.Head[i].name
			pose[name] = r + V3(nod, 0, 0)
			if own and own[name] then
				own[name] = pose[name] -- касание начинается с приподнятой головы, а не роняет её за кадр
			end
		end
		for _, g in b.low do
			if g.bend then
				pose[g.name] = free[g.name] + g.bend * g.fix
			end
		end
		-- Стопа держит своё место, пока корпус качается, колено подстраивается.
		shift = CFrame.Angles(body.Y, twist, body.Z)
		shift += V3(side.Y * h, lift * h + (a.raise or 0) - (if hunt then hunt.sag else 0) - (a.dip or 0), side.X * h) + hinge - shift * hinge
		local lack = 0
		local inverse = shift:Inverse()
		if aims and own then
			for name, r in own do
				pose[name] = r
			end
			cast.mark += 1
			Reach.solve(aims, rig, pose, at * shift, world, fresh, keep)
			for _, aim in aims do
				for _, name in aim.rest do
					pose[name] = own[name]
				end
			end
			cast.mark += 1
		end
		if a.shape then -- сцена остановки: щупальца, шеи и хвост гнёт она сама
			(a.shape :: any)(pose, at * shift, pass)
		end
		for _, l in legs :: { Leg } do
			if spare and spare[l.name] then
				continue
			end
			local clasp = if hunt and a.clasp then a.clasp[if l.arm then l.side else l.name] else nil -- у руки ключ сторона, у лапы её имя: ею в сцене бьют
			if not clasp then
				(l :: any).held = nil
			end
			if l.arm and gaitName ~= "ape" or a.shape then
				if clasp then
					grab(clasp, l, at, shift, hush)
				end
				continue
			end
			local lax = if act and act.soft and act.grip and act.grip[l.name] then act.grip[l.name][4] or 0 else 0 -- лёг: нога вытянута по снегу, таз почти на нём (Touch.lay)
			local f = l.step
			local lean = if hunt then f.Z else max(f.Z * (1 - 0.35 * l.high) - f.Y * 0.75 * l.high, -l.steep - (if act and act.soft then 2 * (act.lie or 0) else 0))
			if act and act.soft and l.cloud and not hunt then -- копыто на облачке через носок не катится, иначе облачко ползёт по снегу
				lean *= 1 - 0.75 * ease(a.stiff or 0) * (1 - min(1, f.X / 0.12))
			end
			if act and act.soft and not hunt and l.down and l.bones[3] == "" then -- столбу без щиколотки наклонять нечего: подошву по её краю ставит сдвиг бедра ниже
				lean = 0
			end
			local walks = if act and act.cycle and l.down and l.bones[3] ~= "" then act.legs[l.name] else nil
			if walks and (walks.on or walks.u) then -- двор, ровный ход: наклон стопы задан кругом шага, а пятка поднимается ещё, пока ноге не хватает длины
				lean = max(f.Z, if (act :: any).cycle.body == "bird" and not walks.on then -1.4 else -l.steep)
				if walks.on then
					local hip = shift * (world(l.parent) * (l.h - (if l.parent then nodes[l.parent].home else Vector3.zero)))
					local x = l.a.X + ((act :: any).aside[l.name] or 0) - hip.X
					local z, y = l.a.Z + f.Y * l.len - hip.Z, hip.Y - l.up - ((act :: any).under[l.name] or 0)
					local full = (l.l1 + l.l2) * 0.965
					full = full * full - max(0, x * x - (l.a.X - l.h.X) ^ 2)
					local function far(r: number): boolean
						local up, back = y - l.a.Y * cos(r) - l.toe * sin(r), z - l.a.Y * sin(r) - l.toe * (1 - cos(r))
						return up * up + back * back > full
					end
					local low, high = -lean, max(-lean, min(1.05, l.steep))
					if far(low) and ((act :: any).cycle.body ~= "bird" or lean < 0) then -- птица только что встала: нога дотянется, пока тело садится, на носок рано
						for _ = 1, 6 do
							local r = (low + high) / 2
							if far(r) then
								low = r
							else
								high = r
							end
						end
						lean = -high
					end
				end
			end
			(l :: any).lean = lean
			-- Повёрнутая ступня катится через носок или пятку: щиколотка поднимается, носок не уходит в землю.
			local toe, heel = l.toe, l.heel
			local roll = if lean < 0 then -toe * (1 - cos(lean)) else heel * (1 - cos(lean))
			if act and act.soft and act.lie then -- лежачий на носок не опирается: ступня просто тянется назад
				roll *= 1 - act.lie
			end
			local rise = l.a.Y * cos(lean) + max(-toe * sin(lean), heel * sin(lean), 0)
			local knuckle = l.a.Y * cos(lean)
			if act and act.soft and (l :: any).edge and lean ~= 0 and not hunt then -- точно по точкам стопы: по длине копыта от сустава оно висело над снегом
				local s1, c1, floor0 = sin(lean), cos(lean), (l :: any).floor
				local deepest = 1e9
				for _, v in (l :: any).edge do
					deepest = min(deepest, v.Y * c1 - v.Z * s1)
				end
				local need = floor0 - deepest
				local cloud = l.cloud or nil
				if cloud == nil and l.cloud == nil then
					cloud = "HornCloud" .. string.sub(l.name, 4)
					cloud = if rig.index[cloud :: string] then cloud else nil
					l.cloud = cloud or false
				end
				if cloud then -- цилинь стоит на облачках: копыто клонится, а облачко лежит на снегу ровно
					pose[cloud] = V3(-clamp(lean, -0.5, 0.5), 0, 0)
					need *= lax
				end
				rise = l.a.Y + (if need > 0 then max(0, need - max(0, l.a.Y + floor0)) else need)
				knuckle = min(knuckle, rise) -- носок кверху, а пятки у прыгуна нет: щиколотка ниже, иначе вся стопа висит
			end
			lean += if act and l.down then act.tipped or 0 else 0 -- склон: ступня лежит по нему, а не висит плашмя
			-- Кулаки, которые толкают груз, сходятся на его ширину.
			local side = if haul and haul.wide and l.front then l.side * min(abs(l.a.X), haul.wide) elseif act then l.a.X + (act.aside[l.name] or 0) elseif hunt then l.a.X + (hunt.aside[l.name] or 0) else l.a.X
			local reach = l.a.Z + f.Y * l.len
			local x = (if hunt and not act then side else l.a.X) * across + reach * along
			local sole = l.up + (if act then act.under[l.name] or 0 else 0) -- опора под этой лапой выше или ниже тела
			local spot = Vector3.new(side, max(min(f.X * l.len, l.room + 2 * lax * l.len + (if not walks then 0 elseif (act :: any).cycle.body == "hop" then max(0, o.lift * h) elseif (act :: any).cycle.body == "bird" then l.a.Y * (1 - cos(lean)) else 0)) + (if hunt then rise else knuckle) + earth(x, x), rise + earth(x - l.half, x + l.half)) + sole, reach + l.a.Y * sin(lean) + roll)
			local toward = if act and act.soft and l.down and not hunt then act.twist[l.name] or 0 else 0
			if toward ~= 0 then -- ступня катится туда, куда смотрит сама, а не куда успело повернуться тело
				local far = spot.Z - reach
				spot += V3(far * sin(toward), 0, far * (cos(toward) - 1))
			end
			local hold = if l.down then grip else 0
			if rest[l.name] then
				hold = rest[l.name]
				spot -= Vector3.new(0, above * hold, 0)
			end
			local aim = (inverse * spot):Lerp(spot, 1 - hold)
			local base = world(l.parent)
			local home = if l.parent then nodes[l.parent].home else Vector3.zero
			if hunt then
				-- Высоту щиколотки даёт сама стопа: нижняя точка повёрнутой лапы лежит на дороге и не едет, пока лапа через неё перекатывается.
				local turn = CFrame.Angles(0, if act then act.twist[l.name] or 0 else hunt.twist[l.name] or 0, 0)
				local loose = l :: any
				local tip = l.tip
				-- щупальце: кончик лежит на дороге, в переносе закручен вверх
				local tilt = if tip then CFrame.fromAxisAngle(tip:Cross(Vector3.yAxis), hunt.fold[l.name] or 0) else CFrame.Angles(lean * loose.give, 0, 0)
				local flat = turn * tilt
				local lift = if act then min(f.X * l.len, l.room) else f.X * l.len
				for try = 1, if l.tip then 4 else 2 do
					local up, move = Hunt.stand(l, turn, tilt)
					local on = max(lift + up + earth(x, x), up + earth(x - l.half, x + l.half)) + sole - above * (if rest[l.name] then hold else 0)
					local place = Vector3.new(side, on, reach) + move
					local shank: CFrame, short: number
					pose[l.bones[1]], pose[l.bones[2]], shank, short = Hunt.solve(if fast or firm and not clasp then hunt else nil, l, base, home, (inverse * place):Lerp(place, 1 - hold))
					if l.bones[3] == "" then
						break
					end
					-- Подобрать ногу выше некуда: носок опускается меньше, чем хотел, а не чиркает под дорогой.
					if pass == 1 and try == 1 then
						short = max(0, short - (hunt.manner.free or 0) * lift) -- высоко над дорогой носок ничего не заденет
						local want = if hold > 0.5 and lean ~= 0 then clamp(loose.give * (1 - 1.2 * short / max(0.05 * l.len, up - l.a.Y)), 0, 1) else 1
						loose.give += if short > 0.005 * l.len then (want - loose.give) * (1 - exp(-dt * 40)) else (1 - loose.give) * (1 - exp(-dt * 7))
					end
					local held: boolean
					pose[l.bones[3]], held = Hunt.ankle(shank, flat:Lerp(inverse.Rotation * flat, hold))
					if held then
						break
					end
					-- Щиколотка упёрлась: стопа встала круче, чем хотела, и опора считается заново по тому, как она стоит.
					local got = pose[l.bones[3]]
					tilt = turn:Inverse() * shift.Rotation * shank * CFrame.fromEulerAnglesYXZ(got.X, got.Y, got.Z)
				end
				if clasp then
					grab(clasp, l, at, shift, hush)
				end
				if a.limbs then -- лапы в воздухе ведёт сцена: a.extra поворачивает их поверх стойки (SwapGuard)
					for _, name in l.bones do
						local r = a.extra[name]
						if r then
							local own = pose[name]
							pose[name] = V3((CFrame.fromEulerAnglesYXZ(r[1], r[2], r[3]) * CFrame.fromEulerAnglesYXZ(own.X, own.Y, own.Z)):ToEulerAnglesYXZ())
						end
					end
				end
				continue
			end
			local goal = base:PointToObjectSpace(aim) + home - l.h
			local prone = if act and act.soft and act.lie and l.bones[3] ~= "" then ease((act.lie - 0.3) / 0.5) else 0
			if act and prone > 0 and not (act.legs[l.name] and act.legs[l.name].on) then -- лежит в крене: ближе к бедру, чем нога отставлена от него вбок, лапа не встанет, а повернётся вокруг бедра вниз, под снег
				local out = abs(l.a.X - l.h.X) * prone - goal.X * l.side
				if out > 0 then
					local up = base:VectorToObjectSpace(Vector3.yAxis)
					goal += V3(out * l.side, -out * l.side * up.X / max(0.3, up.Y), 0)
				end
			end
			local top = -max(0.3 * (l.h.Y - l.a.Y), 0.85 * abs(l.l1 - l.l2)) * (1 - lax) - 0.02 * l.len * lax
			if act and act.soft and lax == 0 then -- лёг или сел: таз у самого снега, ступня лежит вровень с ним, а не под ним
				top *= 1 - 0.95 * min(1, (act.lie or 0) * 1.5)
			end
			top += 0.35 * abs(goal.X) * prone -- с опущенного бока снег выше бедра, лапа поднимается к нему
			l.tight = goal.Y > top -- корпус присел ниже поднятой лапы: колено сложено до предела, выше стопа не поднимется
			goal = Vector3.new(goal.X, min(goal.Y, top), goal.Z)
			-- Нога отведена вбок: в своей плоскости она длиннее, чем высота таза.
			local wide = l.a.X - l.h.X
			local deep = -max(0.2, goal.X * goal.X + goal.Y * goal.Y - wide * wide) ^ 0.5
			local side0 = if toward ~= 0 and act and act.legs[l.name] and act.legs[l.name].on then (if act.soft then 1.7 else 1.35) elseif act and act.soft then 1.1 else 0.8 -- на сколько нога отходит вбок
			if act and act.soft and l.down then -- тело отвернулось от стоящей лапы дальше, чем нога отходит вбок: держу высоту стопы, а не сторону, иначе она уходит в снег и подбрасывает всё тело
				local own = math.atan2(wide, -deep)
				local far = math.atan2(goal.X, -goal.Y) - own
				if abs(far) > side0 then
					local long = -goal.Y / max(0.3, cos(own + side0 * math.sign(far)))
					deep = -max(0.2, long * long - wide * wide) ^ 0.5
				end
			end
			local dist = clamp(Vector2.new(deep, goal.Z).Magnitude, abs(l.l1 - l.l2) + 0.05, (l.l1 + l.l2) * (if haul then 0.998 else 2))
			if act and act.soft and lax == 0 and dist < abs(l.l1 - l.l2) + 0.06 then -- стопа прямо под бедром, а нога короче не складывается: приподнимается корпус, стопа выше не уйдёт
				l.tight, cramped = true, true
			end
			if act and act.soft and l.down and hold > 0.99 and (not tau or tau < 0 or tau >= 1) and act.legs[l.name] and act.legs[l.name].on then -- лапа в воздухе корпус вниз не тянет
				lack = max(lack, dist - (l.l1 + l.l2) * 0.985)
			end
			-- Столбовая нога без щиколотки: согнутое колено кренит всю ступню. Стоя, она не гнётся, а уходит вверх под мех.
			local tuck = 0
			if act and act.soft and l.bones[3] == "" and l.down then
				local rest = Vector2.new(l.h.Y - l.a.Y, l.a.Z - l.h.Z).Magnitude
				if dist < rest then
					tuck = (rest - dist) * hold * (1 - ease(f.X / 0.08))
					if pass == 1 then
						l.kept = (l.tuck or 0) * exp(-dt * 10)
					end
					tuck = max(tuck, min(l.kept or 0, rest - dist)) -- оторвалась: выдвигается из-под меха плавно
					dist += tuck
				end
			end
			if not haul then
				-- У предела нога выпрямляется плавно: резкий упор щёлкал коленом.
				local full = (l.l1 + l.l2) * 0.998
				local ease = full * (if act and act.soft and l.bones[3] == "" then 0.988 else 0.93) -- без щиколотки согнутое колено кренит всю ступню
				dist = if dist > ease then ease + (full - ease) * (1 - exp((ease - dist) / (full - ease))) else dist
			end
			local ang = math.atan2(goal.Z, deep)
			local c1 = clamp((l.l1 * l.l1 + dist * dist - l.l2 * l.l2) / (2 * l.l1 * dist), -1, 1)
			local c2 = clamp((l.l2 * l.l2 + dist * dist - l.l1 * l.l1) / (2 * l.l2 * dist), -1, 1)
			local a1 = (ang - l.bend * math.acos(c1) - l.f1 + pi) % TAU - pi
			local a2 = (ang + l.bend * math.acos(c2) - l.f2 - a1 + pi) % TAU - pi
			local splay = if act then max(side0, 0.8 + 0.75 * lax) else 0.5
			local out = clamp(math.atan2(goal.X, -goal.Y) - math.atan2(wide, -deep), -splay, splay)
			-- Вбок отходит вся нога, а не бедро: поворот вокруг Z на out после поворота вокруг X на a1, разложенный на углы кости.
			local s1, k1, so, co = sin(a1), cos(a1), sin(out), cos(out)
			local x, y, z = asin(clamp(co * s1, -1, 1)), atan2(so * s1, k1), atan2(so, co * k1)
			pose[l.bones[1]], pose[l.bones[2]] = if k1 < 0 then V3(pi - x, y + pi, z + pi) else V3(x, y, z), V3(a2, 0, 0)
			if l.bones[3] ~= "" then
				local bx, by = base:ToOrientation()
				-- Корпус в крене, а ступня лежит на земле всей подошвой.
				local flat = lean - (bx + body.Y) * hold
				local turn = clamp((flat - a1 - a2 + pi) % TAU - pi, if act and act.lie then -2.3 else -1.6, 1.6) -- без целых оборотов: иначе стопа на кадр выворачивалась вверх
				if abs(toward) > 0.02 then -- точно: у высокой щиколотки малая ошибка угла увозит носок по снегу
					local past = clamp(flat - a1 - a2, -7, 7)
					past = (past + pi) % TAU - pi
					local chain = (shift * base).Rotation
					chain = (if hold > 0.999 then chain else CFrame.identity:Lerp(chain, hold)) * CFrame.Angles(0, 0, out) * CFrame.Angles(a1 + a2, 0, 0)
					x, y, z = (CFrame.Angles(turn - past, 0, 0) * chain:Inverse() * CFrame.Angles(0, toward * hold, 0) * CFrame.Angles(lean, 0, 0)):ToOrientation()
				elseif act and act.twist[l.name] then -- тело повернулось, а ступня смотрит туда, куда её поставили
					x, y, z = (CFrame.Angles(turn - flat, 0, 0) * CFrame.Angles(0, (act.twist[l.name] - twist - (if act.soft then by else 0)) * hold, 0) * CFrame.Angles(0, 0, -out - body.Z * hold) * CFrame.Angles(flat, 0, 0)):ToOrientation()
				else -- то же без разворота, сразу в углах: X на turn - flat, Z на крен, X на flat
					local sp, cp, sr, cr, sq, cq = sin(turn - flat), cos(turn - flat), sin(-out - body.Z * hold), cos(-out - body.Z * hold), sin(flat), cos(flat)
					x, y, z = asin(clamp(cp * cr * sq + sp * cq, -1, 1)), atan2(sr * sq, cp * cq - sp * cr * sq), atan2(cp * sr, cp * cr * cq - sp * sq)
				end
				pose[l.bones[3]] = V3(x, y, z)
			end
			if act and act.soft and l.bones[3] == "" and l.down then
				local one = pose[l.bones[1]]
				local hip = CFrame.fromEulerAnglesYXZ(one.X, one.Y, one.Z)
				local along = CFrame.Angles(0, 0, out) * V3(0, deep, goal.Z).Unit -- куда нога удлинилась: в своей плоскости, а не к ступне, та стоит чуть вбок от бедра
				local loose = l :: any
				if pass == 1 then -- стоит или шагает: ступня смотрит, куда поставлена; висит: куда нога. Одно в другое переходит, а не щёлкает
					loose.paw = clamp((loose.paw or 0) + (if act.grip and act.grip[l.name] and lax == 0 then dt else -dt) / 0.12, 0, 1)
					loose.own = clamp((loose.own or 0) + (if act.twist[l.name] then dt else -dt) / 0.15, 0, 1)
				end
				if loose.own > 0 then -- столб без щиколотки: ступню держит вся нога, поворачиваясь в бедре вокруг прямой бедро-ступня
					local turn = CFrame.fromAxisAngle(-goal.Unit, (toward - twist - select(2, base:ToOrientation())) * hold * loose.own)
					hip, along = turn * hip, turn * along
					pose[l.bones[1]] = V3(hip:ToEulerAnglesYXZ())
				end
				-- Столб наклонился вместе со ступнёй: край подошвы ушёл бы в снег и поехал по нему. Вся нога на столько же выше, а край, на котором стоит, на своём месте.
				local place = shift.Rotation * base.Rotation
				local foot = place * hip * CFrame.Angles(a2, 0, 0)
				local floor0 = (l :: any).floor or 0
				local deepest, edge = floor0, nil
				local row = foot:VectorToObjectSpace(Vector3.yAxis)
				for _, v in (l :: any).edge or {} do
					local y = dot(row, v)
					if y < deepest then
						deepest, edge = y, v
					end
				end
				local need = floor0 - deepest
				if need > 0 then -- лапа и так высоко над снегом: край подошвы его не достаёт, поднимать нечего
					local under = max(act.snow or 0, sole) - (if rest[l.name] then above * hold else 0) -- тело может лежать ниже снега: высота считается от снега, а не от тела
					need *= clamp(loose.paw + max(0, under - spot.Y - deepest) / need, 0, 1)
				end
				local move = -along * tuck
				if edge then
					local stay, now = CFrame.Angles(0, toward, 0) * edge, foot * edge
					local x, z = stay.X - now.X, stay.Z - now.Z
					if loose.paw > 0 then -- лапу на вещь ставит сцена: к цели приходит точка касания, а не середина ступни, у гиганта это два stud мимо плитки
						local tilt = (row.X * row.X + row.Z * row.Z) ^ 0.5
						local toX, toZ, far = -row.X / max(1e-3, tilt), -row.Z / max(1e-3, tilt), 0
						for _, v in loose.edge do
							far = max(far, v.X * toX + v.Z * toZ)
						end
						local touch = foot * V3(toX * far, floor0, toZ * far)
						local w = loose.paw * min(1, tilt / 0.2) * (1 - ease(f.X / 0.25)) -- ещё в замахе: рано
						x, z = x + (-touch.X - x) * w, z + (-touch.Z - z) * w
					end
					local share = need / (floor0 - deepest)
					move += place:VectorToObjectSpace(V3(x * share, need, z * share)) * hold
				end
				tuck += need * hold
				l.tuck = tuck
				act.tuck[l.bones[1]] = if tuck > 0.002 then CFrame.new(move) else nil
				l.slid = if tuck > 0.002 then place:VectorToWorldSpace(move).Y else 0 -- world этого сдвига не видит
			end
			local fan = (l :: any).fan
			if fan and act and act.soft then -- локоть у самого снега: рука разворачивается вокруг прямой плечо-кулак, локоть уходит вбок, кулак на месте
				local one = pose[l.bones[1]]
				local first = CFrame.fromEulerAnglesYXZ(one.X, one.Y, one.Z)
				local axis = goal.Unit
				local elbow = first * ((nodes[rig.index[l.bones[2]]] :: any).home - l.h)
				elbow -= axis * elbow:Dot(axis)
				local turn = CFrame.fromAxisAngle(axis, if axis:Cross(elbow).X * l.side > 0 then fan else -fan)
				local x, y, z = (turn * first):ToEulerAnglesYXZ()
				pose[l.bones[1]] = V3(x, y, z)
				if l.bones[3] ~= "" then -- кулак смотрит, как смотрел
					local two, three = pose[l.bones[2]], pose[l.bones[3]]
					local arm = first * CFrame.fromEulerAnglesYXZ(two.X, two.Y, two.Z)
					x, y, z = (arm:Inverse() * turn:Inverse() * arm * CFrame.fromEulerAnglesYXZ(three.X, three.Y, three.Z)):ToEulerAnglesYXZ()
					pose[l.bones[3]] = V3(x, y, z)
				end
			end
		end
		if serpent and act then
			cast.mark += 1
			local place = at * shift
			Serpent.lay(serpent, rig, legs, pose, place * world(rig.index.Body), place * world(rig.index.Chest), at.Y)
			cast.mark += 1
			lack *= 1 - serpent.k
			for _, l in legs do
				act.tuck[l.bones[1]] = nil
			end
		end
		local again = hunt ~= nil and not a.shape and Hunt.sink(hunt, dt, pass)
		-- Двор: корпус наклонился так, что стоящая нога не достаёт. Приседает весь зверь, а не висит лапа.
		if act and act.soft then
			local dip = a.dip or 0
			local most = min(0.14 * h, sunk + 0.035 * h) -- за кадр не падает: лапа, поставленная далеко, дотянется за два-три
			a.dip = min(if lack > 0.004 then dip + lack else dip * (if pass == 1 then exp(-dt * 7) else 1), most)
			again = again or lack > 0.004 and dip < most
		else
			a.dip = nil
		end
		for _, s in HANDS do
			local now = a[s.key]
			local one, two = pose[s.one], pose[s.two]
			if now > 0.004 and one and two then
				pose[s.one], pose[s.two] = one + V3(1.75 * now, 0, s.out * now), two + V3(0.55 * now, 0, 0)
			end
		end
		cast.mark += 1
		hard, slack = 0, 0
		if not solid then
			break
		end

		local room, deep = 1e9, 0
		local high = shift:VectorToObjectSpace(Vector3.yAxis)
		local wide = shift:VectorToObjectSpace(V3(across, 0, along)) -- то же поперёк дороги
		local middle = if road then road + shift.X * across + shift.Z * along else 0
		local planted = hunt ~= nil and (grip > 0.99 or hunt.firm == true) and not tau
		for _, g in b.low do
			if g.yard and not (act and act.soft) then
				continue
			end
			local leg = if afloat then nil else g.leg -- парящий ног не ставит: ими он не упирается, а поднимается весь
			if busy and busy[g.i] then -- эту кость держит сцена: лапа лежит на вещи, нос касается. Корпус она не поднимает
				continue
			end
			if act and act.soft and leg and leg.bones[3] == "" and leg.l1 then -- столб без щиколотки: подъём только сильнее сгибает его, и край ступни уходит глубже
				leg.up *= 1 - relax
				continue
			end
			if act and act.soft and leg and leg.cloud == nil then
				local cloud = "HornCloud" .. string.sub(leg.name, 4)
				leg.cloud = if rig.index[cloud] then cloud else false
			end
			if act and act.soft and leg and leg.cloud then -- и облачко, чиркнувшее краем о снег, копыто не поднимает
				leg.up *= 1 - relax
				continue
			end
			local own = planted and not g.bend and (leg ~= nil or (hunt :: any).bones[g.name] == true)
			if own then
				if leg then
					leg.up *= if (hunt :: any).firm then 0 else 1 - relax -- стопа уже стоит точно
				end
				continue
			end
			local bone = world(g.i)
			local row = bone:VectorToObjectSpace(high) -- высота точки: row · точка + начало кости
			local y0 = dot(high, bone.Position) + shift.Y + above
			local low, tip = y0 - g.reach, ZERO
			if act and act.crest and act.crest > 0 and low > act.crest and not act.slope then -- выше всей вещи: что под ней, неважно
				y0 -= act.crest
				low -= act.crest
			elseif act and act.over then -- под этой костью верх вещи, а не снег
				local clear, up = act.clear, 0
				if leg and act.under[leg.name] and not act.slope then
					up = act.under[leg.name]
				elseif clear and clear.Y < 0 then
					up = act.bare
				elseif not g.beard then
					local spot = shift * bone.Position
					up = if clear and (spot.X - clear.X) ^ 2 + (spot.Z - clear.Z) ^ 2 > clear.Y then act.bare else act.over(spot.X, spot.Z)
				end
				if g.bend and up > y0 + 0.12 * h or g.beard then -- хвост или хобот рядом с высокой вещью, а не на ней: он её не перелезает и тело за собой не тянет. Борода свисает по вещи
					up = 0
				end
				y0 -= up
				low -= up
				if leg and act.slope then -- на склоне ступня меряется от него, а не от ровного места под щиколоткой
					local tan = math.tan(act.slope)
					row += bone:VectorToObjectSpace(shift:VectorToObjectSpace(Vector3.zAxis)) * tan
					low -= g.reach * abs(tan)
				end
			end
			local need, mixed = 0, false -- need: с какой высоты точная уже ни на что не влияет
			if road then
				local x = abs(middle + dot(wide, bone.Position))
				if x + g.reach <= 26.3 then -- вся кость над ровной дорогой
					y0 -= SUNK
					low -= SUNK
				elseif x - g.reach >= 32.4 then -- вся за бордюром
					y0 -= SUNK - 2.4
					low -= SUNK - 2.4
				else
					mixed = true
					low -= 1.4 + SUNK
				end
				need = if pass > 1 then 0 elseif g.bend then g.fix * relax * g.far elseif leg then leg.up * relax else (a.raise or 0) * relax
			end
			local rough = low >= need -- высота взята с запасом, по размаху кости, а не по точкам
			if low < need then -- высоко поднятую кость по точкам не считаю
				low = 1e9
				if mixed then
					local side = bone:VectorToObjectSpace(wide)
					local x0 = middle + dot(wide, bone.Position)
					local sole = 0
					if leg then
						local left, right = 1e9, -1e9
						for _, q in g.q do
							local x = x0 + dot(side, q)
							left = min(left, x)
							right = max(right, x)
						end
						sole = earth(left - (road :: number), right - (road :: number))
					end
					for _, q in g.q do
						local y = y0 + dot(row, q) - (if leg then sole else verge(x0 + dot(side, q)) + SUNK)
						if y < low then
							low, tip = y, q
						end
					end
				else
					for _, q in g.q do
						local y = dot(row, q)
						if y < low then
							low, tip = y, q
						end
					end
					low += y0
				end
			end
			if g.bend then
				-- Отогнуть не вышло: зверя поднимает целиком.
				if pass == 1 then
					g.sunk = if low < -0.25 then (g.sunk or 0) + dt else 0
				end
				if g.sunk > 0.05 or low < -0.05 * h then
					slack = max(slack, if firm then 0 elseif act and act.soft then min(-low - 0.06 * h, (a.push or 0) + 1.2 * h * dt) else -low) -- на бегу хвост ложится на дорогу, а не поднимает лапы с неё
				end
				deep = max(deep, -low)
				if low < 0 then
					-- Гнётся первая от корня кость, поворот которой ещё поднимает эту точку.
					local spot = bone * tip
					for _, e in g.chain do
						local at = world(e.i)
						local arm = at:PointToObjectSpace(spot)
						local lever = at:VectorToObjectSpace(high):Dot(e.bend:Cross(arm))
						if e.fix < 0.9 and lever > 0.25 * arm.Magnitude then
							e.fix = min(e.fix - low / lever, 0.9)
							e.held = 0
							break
						end
					end
				elseif pass == 1 then
					g.held = min((g.held or 1) + dt, 1)
					g.fix = max(0, g.fix - min(g.fix * relax, low / g.far) * (if still then g.held ^ 2 else 1))
				end
			elseif soft and g.face and low < 0 and bone:VectorToWorldSpace(tip).Z > -0.25 * g.reach then -- в снегу затылок, грива или подбородок под самой шеей: кивок вверх их не поднимет
				g.raw = nil
				if nod > 0.03 and bone:VectorToWorldSpace(tip).Z > 0 then
					back = max(back, -low / g.reach)
				else
					room = min(room, low + 0.03 * h)
				end
			elseif soft and g.face and led then
				g.raw = nil -- голову ведёт касание: без упреждения
				dip = max(dip, (-low - 0.03 * h) / g.reach)
			elseif soft and g.face and rough then
				g.raw, g.ahead = nil, 0 -- до снега далеко: по запасу упреждать нельзя, рога и воротник кивали сами собой
			elseif soft and g.face then
				if pass == 1 and dt > 0 then -- голова ещё опускается: поднимаю заранее, пока до снега десятая секунды
					local raw = low - nod * max(0.25 * g.reach, -bone:VectorToWorldSpace(tip).Z)
					g.ahead = if g.raw then clamp((raw - g.raw) / dt * 0.1, -0.12 * h, 0) else 0
					g.raw = raw
				end
				dip = max(dip, (-low - (g.ahead or 0) - 0.03 * h) / g.reach)
			else
				local knee = soft and (g.shin or g.arm) and not leg
				local post = soft and leg and leg.bones[3] == "" -- столб без щиколотки: край ступни чуть вминается в снег, глубже поднимается вся нога
				if post then
					low += 0.015 * h + ((leg :: any).slid or 0)
				end
				if knee then -- во дворе колено чуть тонет, зато остальные лапы не отрываются
					low += (if g.thigh then 0.05 else 0.02) * h
					local own = g.own
					if own and (low < 0 or pass == 1) then -- локоть сам уходит вбок, тело из-за него не подскакивает
						local fan = own.fan or 0
						fan = clamp(fan - (if low < 0 then low / (0.6 * own.l1) else fan * (1 - exp(-dt * 6)) * clamp(low / (0.1 * h), 0, 1)), 0, 1.35)
						own.fan = if fan > 0.002 then fan else nil
					end
					if own and low < 0 then
						continue
					end
				elseif not firm and not (lying and leg) then
					hard = max(hard, -low - (if lying then 0.2 else 0) - (if act and act.soft and g.beard then 0.1 * h else 0))
				end
				if still and leg and leg.tight then
					room = min(room, low)
				end
				if leg and (post or lying or not (leg.tight and low < 0)) then
					if low < 0 or pass == 1 then
						leg.held = if low < 0 then 0 else min((leg.held or 1) + dt / 3, 1)
						leg.up = clamp(leg.up - (if low < 0 then low else min(leg.up * (if act and act.soft then 1 - exp(-dt * (if leg.bones[3] == "" then 40 else 14)) else relax), max(0, low - loose)) * (if still then (leg.held :: number) ^ 2 else 1)), 0, (if haul and leg.bones[3] ~= "" then 0.03 else 0.3) * h) -- в тяге стопа уже рассчитана, поправка складывала бы ногу
					end
				elseif lying and knee then -- лежит на брюхе: колено мнёт снег, туловище от него не поднимается
					room = min(room, max(0, low + 0.08 * h))
				elseif firm then
					if not g.beard then -- шерсть на брюхе и борода чиркают по снегу, тело из-за них не подскакивает
						room = min(room, low + 0.045 * h)
					end
				elseif act and act.soft and g.beard then -- борода ложится на вещь и на снег, зверя она не поднимает
					room = min(room, low + 0.1 * h)
				elseif lying and not leg then -- шерсть и бока чуть мнутся
					room = min(room, low + 0.2)
				else
					room = min(room, if low < 0 and not leg and not knee and g.shin then low * 2 else low) -- подъём корпуса двигает колено вполовину
				end
			end
		end
		if back > 0 and pass == 1 then
			nod = max(0, nod - min(back, 5 * dt))
			deep = max(deep, 0.02 * h)
		elseif dip > 0 then
			nod = max(nod, min(nod + dip, 1.2, (a.nod or 0) + min(8, 5 + 10 * dip) * dt)) -- чем глубже морда в снегу, тем быстрее
			deep = max(deep, dip * h)
		end
		if room < 0 or pass == 1 then
			local raise = a.raise or 0
			a.rested = if room < 0 then 0 else min((a.rested or 1) + dt / 3, 1)
			local want = clamp(raise - (if room < 0 then room else min(raise * relax, max(0, room - loose)) * (if still then a.rested ^ 2 else 1)), 0, if act and act.soft and not act.face then max(if cramped then 0.14 * h else 0.05 * h, rose * exp(-dt * 6)) else 0.25 * h) -- сцену оборвали: поднятое тело опускается, а не падает за кадр
			-- В тяге поднимаю за несколько кадров: колено на миг тонет в снегу, зато корпус не подскакивает.
			a.raise = if haul and dt > 0 and want > raise then raise + (want - raise) * (1 - exp(-dt * 16)) elseif act and act.soft then min(want, rose + 0.03 * h) else want
		end
		if max(hard, deep) < 0.01 * h and not again then
			break
		end
	end

	a.nod = if soft then nod else nil
	-- Хвост, задевший землю, отгибается за пару кадров: разом он дёргался на каждом шаге.
	for _, g in b.low do
		if g.bend then
			if crawls and dt > 0 then -- змея: длинный хвост подняться рывком не может, набирает ход и замедляется
				local w, step = 11, min(dt, 0.06)
				g.pace = (g.pace or 0) + ((g.fix - (g.show or g.fix)) * w * w - 2 * w * (g.pace or 0)) * step
				g.show = (g.show or g.fix) + (g.pace :: number) * step
			else
				g.show = (g.show or g.fix) + (g.fix - (g.show or g.fix)) * (1 - exp(-dt * 22))
			end
			pose[g.name] += g.bend * (g.show - g.fix)
		end
	end
	if act and act.soft and a.dip and a.raise then -- одно и то же вверх и вниз: вычитается, чтобы запас не кончился с обеих сторон
		local dip: any, raise: any = a.dip, a.raise
		local both = min(dip, raise)
		a.dip, a.raise = dip - both, raise - both
		-- С одной стороны колено в снегу, с другой лапа не достаёт: крен великоват для этого тела.
		a.level = clamp((a.level or 0) + (if both > 0.01 * h then 7 * dt else -2 * dt), 0, 1)
	end
	if act and act.soft and dt > 0 then -- во дворе кончик гривы или рога, чиркнувший по снегу, не подкидывает всего зверя за кадр
		local was = a.hard or 0
		hard = clamp(hard, was - 1.8 * h * dt, was + 0.9 * h * dt)
		a.hard = if hard > 0.001 then hard else nil
	end
	local floor = CFrame.new(0, if haul and gaitName ~= "fly" then 0 else max(hard, a.push or 0), 0) * shift
	if a.shape and not a.gaze then
		a.gazeK = nil -- голову ведёт сцена
	elseif a.gaze or a.gazeK then
		cast.mark += 1
		Gaze.aim(rig, kind, pose, at * floor, dt, world, function()
			cast.mark += 1
		end)
	end
	if act and act.face and not a.shape then -- засмотрелся вниз и опустил бивни или челюсть в снег: взгляд чуть выше
		local chin = (a.chin or 0) * exp(-dt * 4)
		for turn = 1, 2 do
			if chin > 0.002 then
				for _, x in kind.Head do
					pose[x.name] = (pose[x.name] or ZERO) + V3(if turn == 1 then chin else chin - (a.chin or 0), 0, 0)
				end
				cast.mark += 1
			end
			a.chin = chin
			if turn == 1 then
				local deep = 0
				local high = floor:VectorToObjectSpace(Vector3.yAxis)
				for _, q in act.face do
					deep = max(deep, (act.snow or 0) - dot(high, world(q[1]) * q[2]) - floor.Y - above)
				end
				if deep < 0.02 * h then
					break
				end
				chin = min(0.45, chin + min(deep / (0.45 * h), 3 * dt))
			end
		end
	end
	if act and act.muzzle then
		a.plain = if act.face or tau then 0 else min(1, (a.plain or 1) + 2 * dt)
	end
	if act and act.muzzle and not a.shape and (a.prop or not act.face) then -- двор, простая сцена и покой: взгляд на вещь или рытьё опускали в снег всю голову, с гривой и челюстью. Шея и голова выпрямляются ровно настолько, чтобы она легла на снег
		local high = floor:VectorToObjectSpace(Vector3.yAxis)
		local limit = (act.snow or 0) - floor.Y - above + 0.01 * h
		local function deep(): number
			local most = -1e9
			for _, q in act.muzzle do
				most = max(most, limit - dot(high, world(q[1]) * q[2]))
			end
			return most
		end
		local base = {}
		for _, list in { kind.Neck, kind.Head } do
			for _, x in list do
				local up: any = nodes[x.i].parent
				base[x] = { pose[x.name] or ZERO, up }
			end
		end
		local function put(u: number)
			for _, list in { kind.Neck, kind.Head } do
				for _, x in list do
					local was = base[x][1]
					-- шея вверх, морда прямо: как в покое, а наклон тела вперёд снят
					local lean = if base[x][2] then dot(high, world(base[x][2]).LookVector) else 0
					local more = if #kind.Neck == 0 then 0.5 elseif list == kind.Neck then 1 / (1 + 0.5 * x.depth) else -0.5
					local level = V3(max(was.X, min(0.9, -lean)) + more, was.Y, was.Z * 0.3)
					pose[x.name] = was:Lerp(level, u)
				end
				cast.mark += 1
			end
		end
		local u = (a.prop or 0) * exp(-dt * 4)
		if u > 0.002 then
			put(u)
		end
		local top = min(1, (a.prop or 0) + (7 + 30 * a.plain * a.plain) * dt) -- не разом: сцена у вещи кончилась с мордой у снега; а роет он быстро, и отставать нельзя
		if not act.face and top > u and deep() > 0 then
			local low = u
			put(top)
			if deep() < 0 then
				for _ = 1, 5 do
					local mid = (low + top) / 2
					put(mid)
					if deep() > 0 then
						low = mid
					else
						top = mid
					end
				end
			end
			u = top
			put(u)
		end
		a.prop = if u > 0.002 then u else nil
	end
	if after then -- сцена двора: нос, лапа или щупальце ложатся точно на вещь
		Reach.solve(after, rig, pose, at * floor, world, fresh, keep)
		if act and keep then -- тянулся к вещи и ушёл бивнем или челюстью в снег: касается той же вещи повыше
			local deep = 0
			local high = floor:VectorToObjectSpace(Vector3.yAxis)
			for _, q in (act.face or {}) :: { any } do
				deep = max(deep, (act.snow or 0) - dot(high, world(q[1]) * q[2]) - floor.Y - above)
			end
			act.duck = clamp((act.duck or 0) * exp(-dt * 3) + min(deep * 0.6, 1.2 * h * dt), 0, 0.3 * h) -- не разом: голова отскакивала за кадр
		end
	end
	local joints: { [string]: boolean }? = if haul or act or hunt or not fast and (a.since or 0) > 0.4 then nil else b.joints -- и ещё мгновение после остановки
	local soften = 1 - exp(-dt * (if tau then 95 else 38)) -- в приседе корпус падает быстро: отставшая нога уходила бы под дорогу
	-- Хранитель сменил движение (сел с прыжка, встал, побежал): поза целиком доходит за четверть секунды, иначе руки и лапы щёлкают.
	local melt = 1
	if hunt and not act then
		if a.meltMood ~= mood or a.meltFast ~= fast then
			a.meltMood, a.meltFast, a.melt = mood, fast, 1
		end
		a.melt *= exp(-dt * (if firm then 60 else 9))
		melt = 1 - exp(-dt * 16) * a.melt
	end
	if act and act.face then
		a.tame = 1.2 -- сцену оборвали: хвост и крылья ещё секунду идут, а не щёлкают на место
	end
	local play = act and dt > 0 and (a.tame or 0) > 0
	a.tame = max(0, (a.tame or 0) - dt)
	local trails: { [any]: number }? = nil -- какие кости отстают в сцене: 13 хвост, 7 крыло
	if play then
		trails = a.trails
		if not trails then
			trails = {}
			for _, node: any in rig.nodes do
				local head = string.sub(node.name, 1, 4)
				if head == "Tail" then
					trails[node] = 13
				elseif head == "Wing" and b.gait ~= "fly" then
					trails[node] = 7
				end
			end
			a.trails = trails
		end
	end
	for _, node: any in rig.nodes do
		local r = pose[node.name]
		if r then
			local move = act and (act.move[node.name] or act.tuck[node.name])
			if move then
				node.rot = move * CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
			elseif a.slew then -- сцена (SwapGuard): быстрее этого сустав за секунду не проворачивается
				local want = (a.move and a.move[node.name] or CFrame.identity) * CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
				local was: CFrame = node.slew or want
				local _, angle = (was:Inverse() * want):ToAxisAngle()
				node.slew = if angle > a.slew * dt then was:Lerp(want, a.slew * dt / angle) else want
				node.rot = node.slew
			elseif hush[node.name] ~= nil then
				local want = CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
				local _, angle = (node.rot:Inverse() * want):ToAxisAngle()
				if angle > HUSH * dt then
					node.rot = node.rot:Lerp(want, HUSH * dt / angle)
				else
					Rig.bend(node, r)
					if not hush[node.name] then
						hush[node.name] = nil
					end
				end
			elseif trails and trails[node] then -- в сцене хвост и тяжёлые крылья отстают, но не щёлкают
				local most = trails[node] * dt -- у крыла три сустава подряд: кончик идёт втрое быстрее
				local was, put = rawget(node, "trail"), rawget(node, "trailPut")
				if was and rawget(node, "last") == rawget(node, "rot") and node.put == put and abs(r.X - was.X) + abs(r.Y - was.Y) + abs(r.Z - was.Z) < most then -- сумма углов меньше предела: щёлкнуть нечему
					Rig.bend(node, r)
					node.trail, node.trailPut = r, node.put
				else
					local want = CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
					local _, angle = (node.rot:Inverse() * want):ToAxisAngle()
					if angle > most then
						node.rot, node.trail = node.rot:Lerp(want, most / angle), nil
					else
						Rig.bend(node, r)
						node.trail, node.trailPut = r, node.put
					end
				end
			elseif joints and joints[node.name] then
				-- Суставы ног не щёлкают: резкий поворот за один кадр растягивается на два-три.
				-- Быстрее тридцати радиан в секунду живой сустав не ходит: толчок и посадка проворачивали его на сто градусов за кадр.
				local want = CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
				local _, angle = (node.rot:Inverse() * want):ToAxisAngle()
				node.rot = node.rot:Lerp(want, min(soften, 30 * dt / max(0.001, abs(angle))))
			elseif melt < 0.98 then
				node.rot = node.rot:Lerp(CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z), melt)
			else
				Rig.bend(node, r)
			end
		end
	end
	-- Моргание: светящийся глаз гаснет на мгновение, под ним тёмное веко. У большеглазого веко своё, без него глаз как чёрная дыра.
	if t > a.blink + 0.12 then
		a.blink = t + 1.6 + math.random() * 3.6
	end
	local shut = o.blink or t > a.blink
	if LIDS[rig.id] then
		a.lid = (a.lid or 0) + ((if shut then 1 else 0) - (a.lid or 0)) * (1 - exp(-dt * 40))
		for _, side in { "L", "R" } do
			Rig.bend(rig.nodes[rig.index["Lid" .. side]], Beast.lid(rig.id, side, a.lid))
		end
	end
	a.push = (a.push or 0) + (slack - (a.push or 0)) * (1 - exp(-dt * (if slack > (a.push or 0) then 32 else 9)))
	-- В тяге поднятое тело утащило бы за собой и стоящие лапы.
	rig:place(at * CFrame.new(0, if haul and gaitName ~= "fly" then 0 else max(hard, a.push), 0) * shift)

	if shut ~= a.shut then
		a.shut = shut
		for _, eye in b.eyes do
			eye.Transparency = if shut then 1 else 0
		end
	end
	a.flash = o.flash
end

return Beast
