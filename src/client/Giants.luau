--!strict
-- Великаны у дороги на экране: просыпаются заранее, бьют точно в миг из Sim, отвечают на промах и попадание, уходят.
-- Исход решает Sim (правила в shared/Strike.luau), здесь только рисунок. Удар великана это файл giants/<мир>.luau, второй его удар giants/<мир>2.luau: позы, ключи, свои эффекты.
-- Как добавить нового: docs/giants.md.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Sim = require(Shared:WaitForChild("Sim"))
local Strike = require(Shared:WaitForChild("Strike"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Alive = require(script.Parent.Alive)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)

-- Поза: кость -> { наклон, поворот, завал, вбок, вверх, назад }, градусы и единицы лепки. Правая сторона берётся с левой зеркалом.
-- Root: { наклон, поворот, завал, к дороге (минус) и от неё, вверх, вдоль дороги }, здесь сдвиги уже в studs.
-- Если у великана задан reach, то «к дороге» это доля пути до места удара: 0 дома, 1 край тела лежит на краю удара.
-- Gaze { 0..1 }: насколько голова следит за санями. PlantL { 0..1 }: насколько лапа стоит на земле и не едет.
export type Pose = { [string]: { number } }
-- at: секунды от удара (до него минус), в дорожках после удара секунды с их начала. ease: как поза приходит, смотри EASE.
export type Key = { at: number, pose: string, ease: string? }
export type Look = {
	id: string, height: number,
	x: number, d: number, yaw: number, -- где стоит: вбок от середины дороги, вперёд от места удара, поворот от «прямо на дорогу» к игроку
	poses: { [string]: Pose },
	main: { Key }, hit: { Key }, miss: { Key }, pass: { Key }, -- до удара и сам удар; задел; увернулись; встреча не состоялась
	soft: { [string]: { number } }, -- мягкое: частота, затухание, насколько отстаёт от рывков тела
	feet: { { string } }, -- лапы: плечо, локоть, кисть и, если лап больше двух, имя своего PlantL
	gaze: { neck: string, head: string, eyes: { string }, lids: { string }, up: number, shut: number? }?, -- shut: при каком наклоне веко закрыто, обычно -78
	reach: number, -- сколько studs от Root до края тела в миг удара, 0: место удара от саней не зависит
	cues: { { at: number, act: (Giant) -> () } },
	build: ((Giant) -> ())?,
	frame: ((Giant, number) -> ())?,
	mark: ((Giant, Strike.Live) -> ())?, -- своя метка вместо общей
	-- Ниже необязательное. Чего нет, то как у моржа.
	ahead: { number }?, -- стоит дальше d на столько секунд езды: { секунды, не меньше, не больше }. Растянутый удар виден целиком
	turn: number | ((Giant) -> number) | nil, -- когда начинается hit или miss, секунды от удара (обычно 0,45)
	sole: number?, -- какая доля высоты кисти остаётся под стоящей лапой (обычно 0,62: ласт сплющен)
	gone: ((Giant) -> boolean)?, -- когда его пора убрать, если не сразу за местом удара
	camera: ((Giant, any, any) -> ())?, -- поправка камеры сверх общей: место и взгляд. Сани в g.ride
	far: number?, -- за сколько studs до места уже нужен на экране: кто обгоняет сани, тот появляется рядом с ними
	side: ((Strike.Spot) -> number)?, -- 1 справа от дороги, -1 слева. Позы пишутся для правой стороны
	lift: { number }?, -- камера поднимает взгляд, пока великан высоко: { с какой секунды, до какой, на сколько }
	pure: boolean?, -- ответ начинается с позы без добавок кадра: взгляд и дрожь продолжаются сами и не складываются дважды
	prop: string?, -- вещь сцены, её модель качается заранее вместе с великаном
	kin: any?, -- что файл первого удара отдаёт второму: позы, дыхание, своё тело
	wake: number?, -- за сколько секунд до удара хранитель и камера уступают место, если больше трёх
}
export type Giant = {
	look: Look, spot: Strike.Spot, rig: Rig.Rig, zone: Zones.Zone, folder: Folder,
	t: number, -- секунды от удара
	track: string, since: number, live: Strike.Live?, hit: boolean, struck: boolean, cue: number,
	names: { string }, slot: { [string]: number }, dense: { [string]: { number } }, now: { number }, from: { number }, out: { number }, vel: { number },
	fixed: { [string]: CFrame }, -- кости, которые стоят в мире сами по себе (сугроб, волна)
	root: CFrame, home: CFrame, was: Vector3, speed: Vector3, jerk: Vector3, yaw: number, pitch: number, blink: number,
	pace: number, at: number, -- с какой скоростью едут сани при встрече; где он стоит на дороге
	ride: { d: number, x: number, v: number }, -- сани сейчас: место, вбок, скорость
	side: number, s: Sim.State, dt: number,
	edge: number, foot: { [number]: Vector3 }, dust: { [string]: { any } }, sled: Vector3, data: { [string]: any },
}

local Giants = {}
local HALF = Balance.TRACK_HALF
local RAD = math.pi / 180
local SEE, PAST = 940, 300 -- с какого расстояния стоит (на большой скорости дальше) и когда его убрать
local now: Giant? = nil
local last = 0 -- кого уже показали

-- Файлы великанов сами просят этот модуль, поэтому берутся при первой встрече, а не при загрузке.
local folder = script.Parent:WaitForChild("giants") :: Instance
local function lookOf(zone: number, act: number): Look?
	local module = folder:FindFirstChild(Zones.list[zone].id .. (if act == 2 then "2" else ""))
	return if module then (require :: any)(module) else nil
end

-- Файл и модель великана берутся заранее: в начале заезда для своего мира, у ворот для следующего. При первой встрече кадр не проседает.
local warmed: { [number]: boolean } = {}
local function warm(zone: number)
	local z = Zones.list[zone]
	if not z or warmed[zone] then
		return
	end
	warmed[zone] = true
	local ok, look = pcall(lookOf, zone, 1)
	local fine, second = pcall(lookOf, zone, 2)
	local models = ReplicatedStorage:FindFirstChild("Models")
	local list = {}
	for _, id in { ok and look and look.id, fine and second and second.prop } :: { any } do
		table.insert(list, id and models and models:FindFirstChild(id) or nil)
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

local EASE: { [string]: (number) -> number } = {
	line = function(u) return u end,
	soft = function(u) return u * u * (3 - 2 * u) end,
	fall = function(u) return u * u end, -- разгоняется: падение, бросок
	drop = function(u) return u ^ 3 end,
	rise = function(u) return 1 - (1 - u) ^ 3 end, -- вырывается и замирает
	back = function(u) return 1 + 2.7 * (u - 1) ^ 3 + 1.7 * (u - 1) ^ 2 end, -- проскакивает и возвращается
}

-- Земля под точкой: дорога, бортик и обочина на разной высоте.
function Giants.floor(x: number): number
	return if math.abs(x) < HALF + 0.6 then 0.05 elseif math.abs(x) < HALF + 4 then 1.4 else -2.4
end

local function other(name: string): string?
	local a, b = string.match(name, "^(.*)L(%d*)$")
	return if a and b and a ~= "" then a .. "R" .. b else nil
end

local function put(list: { number }, i: number, v: { number }, flip: boolean)
	for k = 1, 6 do
		list[i + k] = (v[k] or 0) * (if flip and (k == 2 or k == 3 or k == 4) then -1 else 1)
	end
end

-- after: где стоит следующий великан.
local function spawn(spot: Strike.Spot, s: Sim.State, after: number): Giant?
	local zone = Zones.list[spot.zone]
	local look = lookOf(spot.zone, spot.act)
	if not look or not Rig.exists(look.id) then
		return nil
	end
	local side = if look.side then look.side(spot) else 1
	local pace = math.max(s.v, s.stats.cruise * 0.9)
	local more = look.ahead
	if more then
		look = table.clone(look)
		look.d += math.clamp(pace * more[1], more[2], more[3])
	end
	local rig = Rig.new(look.id, nil, nil, "normal", look.id)
	Rig.resize(rig, look.height / rig.height)
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Giant", Rig.root
	local names, slot = { "Root", "Gaze", "PlantL", "PlantR", "Way" }, {} :: { [string]: number }
	for _, node in rig.nodes do
		table.insert(names, node.name)
	end
	for _, foot in look.feet do
		if foot[4] and not table.find(names, foot[4]) then
			table.insert(names, foot[4])
		end
	end
	for i, name in names do
		slot[name] = (i - 1) * 6
	end
	local dense = {}
	for id, pose in look.poses do
		local list = table.create(#names * 6, 0)
		for name, v in pose do
			if not slot[name] then
				warn(`{look.id}: в позе {id} нет кости {name}`)
				continue
			end
			local pair = other(name)
			if side < 0 then
				-- Слева от дороги всё зеркально: левая лапа играет за правую.
				local twin = pair or (string.gsub(name, "R(%d*)$", "L%1"))
				put(list, slot[if slot[twin] then twin else name], v, true)
				if pair and slot[pair] and not pose[pair] then
					put(list, slot[name], v, false)
				end
				continue
			end
			put(list, slot[name], v, false)
			if pair and slot[pair] and not pose[pair] then
				put(list, slot[pair], v, true)
			end
		end
		dense[id] = list
	end
	local first = dense[look.main[1].pose]
	local g: Giant = {
		look = look, spot = spot, rig = rig, zone = zone, folder = folder,
		t = -20, track = "main", since = 0, live = nil, hit = false, struck = false, cue = 1,
		names = names, slot = slot, dense = dense, now = table.clone(first), from = table.clone(first), out = table.clone(first), vel = table.create(#first, 0),
		fixed = {}, root = CFrame.identity, home = Path.frame(spot.d + look.d, side * look.x, -2.4) * CFrame.Angles(0, side * (90 + look.yaw) * RAD, 0),
		was = Vector3.zero, speed = Vector3.zero, jerk = Vector3.zero, yaw = 0, pitch = 0, blink = 1,
		pace = pace, at = spot.d + look.d, ride = { d = s.d, x = s.x, v = pace }, side = side, s = s, dt = 0,
		edge = 0, foot = {}, dust = {}, sled = Vector3.zero, data = { after = after },
	}
	if look.build then
		look.build(g)
	end
	return g
end

-- Облако с именем hit само накрывает сани, если их задело.
-- Облако, которое включается на время: частицы заводятся один раз и ходят по местам.
function Giants.cloud(g: Giant, name: string, size: Vector3, soft: Make.Soft)
	local part = Make.anchor(CFrame.new(0, -500, 0), g.folder)
	part.Size = size
	local e = Make.soft(part, soft)
	e.Enabled = false
	g.dust[name] = { part, e, 0 }
end
function Giants.puff(g: Giant, name: string, at: CFrame, time: number)
	local d = g.dust[name]
	d[1].CFrame, d[2].Enabled, d[3] = at, true, time
end

local function sample(g: Giant)
	local list: { Key } = (g.look :: any)[g.track]
	local t = if g.track == "main" then g.t else g.since
	local a, b, u = nil :: Key?, list[1], 1
	for i, key in list do
		if key.at > t then
			b = key
			a = list[i - 1]
			break
		end
		a, b = key, key
	end
	local from = if a then g.dense[a.pose] else g.from
	local start = if a then a.at else 0
	if a == b then
		u = 1
	elseif not a and g.track == "main" then
		from, u = g.dense[b.pose], 1
	else
		u = EASE[b.ease or "soft"](math.clamp((t - start) / math.max(b.at - start, 1e-3), 0, 1))
	end
	local to, out = g.dense[b.pose], g.now
	for i = 1, #out do
		out[i] = from[i] + (to[i] - from[i]) * u
	end
end

local function switch(g: Giant, track: string)
	if g.track ~= track then
		if g.look.pure then
			sample(g)
		end
		g.track, g.since = track, 0
		table.move(g.now, 1, #g.now, 1, g.from)
	end
end

-- Добавка к позе этого кадра: дыхание, дрожь, взгляд.
function Giants.add(g: Giant, name: string, rx: number, ry: number?, rz: number?, x: number?, y: number?, z: number?)
	local i = g.slot[name]
	if i then
		local o = g.now
		o[i + 1] += rx
		o[i + 2] += ry or 0
		o[i + 3] += rz or 0
		o[i + 4] += x or 0
		o[i + 5] += y or 0
		o[i + 6] += z or 0
	end
end
local add = Giants.add

local function gaze(g: Giant, dt: number)
	local z = g.look.gaze
	if not z then
		return
	end
	local w = math.clamp(g.now[g.slot.Gaze + 1], 0, 1)
	local p = ((g.data.body or g.root) :: CFrame):PointToObjectSpace(g.sled)
	local yaw = math.clamp(math.atan2(-p.X, -p.Z) / RAD, -75, 75)
	local pitch = math.clamp(math.atan2(p.Y - z.up * g.rig.scale, Vector2.new(p.X, p.Z).Magnitude) / RAD, -40, 25)
	local k = 1 - math.exp(-dt * 7)
	g.yaw += (yaw - g.yaw) * k
	g.pitch += (pitch - g.pitch) * k
	add(g, z.neck, g.pitch * 0.25 * w, g.yaw * 0.35 * w)
	add(g, z.head, g.pitch * 0.35 * w, g.yaw * 0.45 * w, -g.yaw * 0.12 * w)
	-- Глаза смотрят сразу, голова догоняет.
	local ex, ey = math.clamp(pitch - g.pitch * 0.6, -14, 14) * w, math.clamp(yaw - g.yaw * 0.8, -22, 22) * w
	for _, eye in z.eyes do
		add(g, eye, ex, ey)
	end
	g.blink -= dt
	if g.blink < -0.16 then
		g.blink = 1.2 + (g.spot.dice[1] * 7 + g.t * 1.7) % 2
	end
	if g.blink < 0 then
		local shut = 1 - math.abs(g.blink / 0.08 + 1)
		for _, lid in z.lids do
			local i = g.slot[lid] + 1
			g.now[i] += ((z.shut or -78) - g.now[i]) * math.max(0, shut)
		end
	end
end

local function turnTo(from: Vector3, to: Vector3): CFrame
	local a, b = from.Unit, to.Unit
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(a:Dot(b), -1, 1)))
end

-- Лапа стоит: плечо и локоть сгибаются так, чтобы кисть осталась на своём месте.
local function plant(g: Giant, k: number, names: { string }, w: number)
	local rig = g.rig
	local a, b, c = rig.nodes[rig.index[names[1]]], rig.nodes[rig.index[names[2]]], rig.nodes[rig.index[names[3]]]
	if w <= 0.001 then
		g.foot[k] = nil :: any
		return
	end
	local spot = g.foot[k]
	if not spot then
		local at = c.world.Position
		local x = Path.frame(g.at):PointToObjectSpace(at).X
		spot = Vector3.new(at.X, Path.frame(g.at).Y + Giants.floor(x) + (c.home :: Vector3).Y * (g.look.sole or 0.62), at.Z)
		g.foot[k] = spot
	end
	local want = c.world.Position:Lerp(spot, w)
	local shoulder, elbow = a.world.Position, b.world.Position
	local l1, l2 = b.offset.Position.Magnitude, c.offset.Position.Magnitude
	local to = want - shoulder
	local far = math.clamp(to.Magnitude, math.abs(l1 - l2) + 0.1, (l1 + l2) * 0.999)
	to = to.Unit * far
	-- Локоть остаётся с той же стороны, куда смотрел.
	local side = (elbow - shoulder) - to.Unit * (elbow - shoulder):Dot(to.Unit)
	side = if side.Magnitude > 0.01 then side.Unit else a.world.LookVector
	local along = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
	local mid = shoulder + to.Unit * along + side * math.sqrt(math.max(0, l1 * l1 - along * along))
	local function bend(node: any, tip: Vector3, aim: Vector3)
		local turn = turnTo(tip - node.world.Position, aim - node.world.Position)
		local rot = node.world.Rotation
		node.rot *= rot:Inverse() * turn * rot
		node.world = CFrame.new(node.world.Position) * turn * rot
	end
	bend(a, elbow, mid)
	b.world = a.world * b.offset * b.rot
	bend(b, (b.world * c.offset).Position, shoulder + to)
	c.world = b.world * c.offset * c.rot
	local _, heading = g.root:ToEulerAnglesYXZ()
	local flat = CFrame.Angles(0, heading, 0) -- подошва вровень с землёй, как вылеплена
	c.rot = c.rot:Lerp(b.world.Rotation:Inverse() * flat, w)
end

local function apply(g: Giant, dt: number)
	local rig, now, out, vel, slot = g.rig, g.now, g.out, g.vel, g.slot
	-- Мягкое идёт за позой на пружине и отстаёт от рывков тела.
	local steps = math.ceil(dt / 0.012)
	local h = dt / steps
	table.move(now, 1, #now, 1, out) -- жёсткое сразу
	for name, s in g.look.soft do
		local i = slot[name]
		local keep = g.data[name]
		if not keep then
			keep = table.create(6, 0)
			for k = 1, 6 do
				keep[k] = now[i + k]
			end
			g.data[name] = keep
		end
		local w, z, lag = s[1], s[2], s[3] or 0
		for k = 1, 6 do
			local push = if k == 1 then -g.jerk.Z * lag elseif k == 3 then g.jerk.X * lag elseif k == 5 then -g.jerk.Y * lag * 0.02 else 0
			local p, v = keep[k], vel[i + k]
			for _ = 1, steps do
				v += ((now[i + k] - p) * w * w - 2 * z * w * v + push * w) * h
				p += v * h
			end
			keep[k], vel[i + k] = p, v
			out[i + k] = p
		end
	end
	-- Кости и прямой проход, чтобы поставить лапы.
	local scale = rig.scale
	for _, node in rig.nodes do
		local i = slot[node.name]
		node.rot = CFrame.new(out[i + 4] * scale, out[i + 5] * scale, out[i + 6] * scale) * CFrame.fromEulerAnglesYXZ(out[i + 1] * RAD, out[i + 2] * RAD, out[i + 3] * RAD)
		local base = if node.parent then rig.nodes[node.parent].world else g.root
		local hold = g.fixed[node.name]
		if hold then
			node.rot = (base * node.offset):Inverse() * hold
		end
		node.world = base * node.offset * node.rot
	end
	for k, names in g.look.feet do
		plant(g, k, names, now[slot[names[4] or (if string.find(names[1], "L%d*$") then "PlantL" else "PlantR")] + 1])
	end
	rig:place(g.root)
end

-- ---------- метка на дороге ----------
local pool: { BasePart } = {}
local used = 0
local marks: Folder? = nil
local function bar(size: Vector3, at: CFrame, color: Color3, clear: number)
	used += 1
	local p = pool[used]
	if not p then
		if not marks then
			local new = Instance.new("Folder")
			new.Name, new.Parent = "Marks", Rig.root
			marks = new
		end
		p = Make.part(size, at, color, marks :: Folder, Enum.Material.Neon)
		p.CastShadow = false
		pool[used] = p
	end
	p.Size, p.CFrame, p.Transparency = size, at, clear
	if p.Color ~= color then
		p.Color = color
	end
end
local function wipe()
	for i = used + 1, #pool do
		if pool[i].Transparency < 1 then
			pool[i].Transparency = 1
			pool[i].CFrame = CFrame.new(0, -4000, 0)
		end
	end
	used = 0
end

-- Опасность одного цвета во всех мирах: коралл с белой каймой. Стрелки «сюда» другого цвета, их с опасностью не спутать.
local DANGER, SAFE, WHITE = Color3.fromHex("FF4438"), Color3.fromHex("16D9C4"), Color3.new(1, 1, 1)
local function colors(_zone: Zones.Zone): (Color3, Color3)
	return DANGER, WHITE
end

-- Удар на земле: кайма сразу во весь размер, внутри полосы растут к мигу удара и мигают всё чаще. Пятно отличается от полосы самой каймой.
local LOW = 7.5 -- проём под занавесом, как у низких балок
local function blowMark(zone: Zones.Zone, live: Strike.Live, blow: Strike.Blow)
	local wait = blow.at - live.t
	if wait > Strike.WARN or live.t > blow.at + math.min(blow.hold, 0.14) then
		return
	end
	local main, rim = colors(zone)
	local u = math.clamp(1 - wait / Strike.WARN, 0, 1)
	local come = math.clamp(u * 8, 0, 1)
	local beat = math.sin(live.t * (9 + 22 * u * u))
	local clear = if wait < 0.22 then 0 else 0.2 + 0.2 * beat
	local thick = (2.6 + 0.5 * beat) * (0.4 + 0.6 * come) -- кайма дышит вместе с заливкой
	if blow.low then
		-- Закрыто над головой: занавес висит, низ белый. Тот же знак, что у высокого луча.
		local at = (blow.a + blow.b) / 2
		bar(Vector3.new(HALF * 2, 9 * come, 0.6), Path.frame(at, 0, LOW + 4.5 * come), main, 0.45 + 0.15 * beat)
		bar(Vector3.new(HALF * 2, thick * 0.35, 1), Path.frame(at, 0, LOW), rim, 1 - come)
		return
	end
	local a, b = Strike.span(blow, math.min(live.t, blow.at))
	local mid, long = (a + b) / 2, b - a
	local left, right = math.max(-HALF, blow.x - blow.r), math.min(HALF, blow.x + blow.r)
	local grow = 0.12 + 0.88 * u
	local n = if blow.round then 5 else math.clamp(math.floor(long / 6), 1, 6)
	if blow.round then
		for i = 1, 10 do
			local q, r = i / 10 * 2 * math.pi, (i + 1) / 10 * 2 * math.pi
			local x1, d1, x2, d2 = blow.x + math.cos(q) * blow.r, mid + math.sin(q) * long / 2, blow.x + math.cos(r) * blow.r, mid + math.sin(r) * long / 2
			local p, e = Path.frame(d1, math.clamp(x1, -HALF, HALF), 0.3).Position, Path.frame(d2, math.clamp(x2, -HALF, HALF), 0.3).Position
			if (p - e).Magnitude > 0.5 then
				bar(Vector3.new(thick, 0.3, (p - e).Magnitude + thick * 0.8), CFrame.lookAt((p + e) / 2, e), rim, 1 - come)
			end
		end
	else
		for _, x in { left + thick / 2, right - thick / 2 } do
			local p, e = Path.frame(a, x, 0.3).Position, Path.frame(b, x, 0.3).Position
			bar(Vector3.new(thick, 0.3, (p - e).Magnitude), CFrame.lookAt((p + e) / 2, e), rim, 1 - come)
		end
		for _, d in { a, b } do
			bar(Vector3.new(right - left, 0.3, thick), Path.frame(d, (left + right) / 2, 0.3), rim, 1 - come)
		end
	end
	for i = 1, n do
		local v = (i - 0.5) / n * 2 - 1
		local wide = if blow.round then blow.r * math.sqrt(math.max(0, 1 - v * v * 0.96)) else (right - left) / 2 - 1.6
		local cx = if blow.round then blow.x else (left + right) / 2
		local l, r = math.max(-HALF, cx - wide * grow), math.min(HALF, cx + wide * grow)
		if r - l > 0.5 then
			bar(Vector3.new(r - l, 0.24, math.max(1.4, long / n * 0.62)), Path.frame(mid + v * long / 2 * (if blow.round then grow else 1), (l + r) / 2, 0.26) * CFrame.Angles(0, 0, 0), main, math.max(1 - come, clear))
		end
	end
end

Giants.bar, Giants.blow, Giants.colors = bar, blowMark, colors -- из них великан складывает свою метку

-- Стрелки рядом с упряжкой: куда уходить. Волну показывают стрелки вперёд по всей дороге, ветер стрелки против него. Кто уже в стороне, их не видит.
local GAP = 24
local function arrows(live: Strike.Live, s: Sim.State)
	local first = live.blows[1]
	if live.shape == "chain" or live.how == "duck" or live.t > first.at + first.hold then
		return
	end
	local main, rim = SAFE, WHITE
	local ahead = live.how == "jump"
	local to = if live.how == "wind" then 22 elseif ahead then nil else Strike.free(live, s.x, 1)
	local way = if ahead then 0 elseif to and math.abs(to - s.x) > 1.5 then math.sign(to - s.x) else nil
	if not way or live.how == "wind" and live.t < first.at - 1.2 then
		return
	end
	local a = if live.how == "wind" then s.d + 170 else first.a - 6
	-- Чем быстрее, тем реже и крупнее, чтобы не сливались.
	local big = math.clamp(s.v / 150, 1, 2.4)
	local gap = GAP * math.ceil(big * 2) / 2
	local wide = 1 + (big - 1) * 0.35
	local row = math.ceil((s.d + 34) / gap)
	for i = row, row + 5 do
		local d = i * gap
		if d > a then
			break
		end
		local lit = math.clamp(0.75 + 0.6 * math.sin(live.t * 14 - (i - row) * 1.1 * (if way == 0 then 1 else 0.6)), 0.1, 1)
		for _, x in if way == 0 then { -15, 15 } else { math.clamp(s.x + (way :: number) * 13, -22, 22) } do
			for side = -1, 1, 2 do
				local at = Path.frame(d, x, 0.32)
				at *= if way == 0 then CFrame.new(side * 3.1 * wide, 0, 0) * CFrame.Angles(0, side * 0.85, 0) else CFrame.new(0, 0, side * 3 * wide) * CFrame.Angles(0, (way :: number) * side * 0.72, 0)
				bar(Vector3.new(9 * wide, 0.3, 2.8 * wide), at, if i % 2 == 0 then main else rim, 1 - lit * 0.9)
			end
		end
	end
end

-- ---------- жизнь ----------
local function finish()
	local g = now
	if g then
		g.rig:destroy()
		g.folder:Destroy()
		now = nil
	end
end

function Giants.clear()
	finish()
	last = 0
	used = 0
	wipe()
end

-- До удара меньше столько-то секунд или он только что был: хранитель и камера уступают место.
function Giants.busy(before: number): boolean
	local g = now
	return g ~= nil and g.track ~= "pass" and g.t > -before and g.t < 1.1
end
-- Удар приходит вот-вот или тело летит над санями: оба седока пригибаются. before: за сколько секунд до удара.
function Giants.near(before: number): boolean
	local g = now
	return g ~= nil and g.track ~= "pass" and g.t > -before and g.t < 0.42
end
-- Морда впереди и чем-то занята: приборы у верхнего края уступают ей место.
function Giants.shown(): boolean
	local g = now
	local seen = g and g.data.seen
	if not g or g.track == "pass" or not seen then
		return false
	end
	-- К удару морда закрывала полосу: метры возвращаются только через секунду, иначе лягут на пролетающее тело.
	if g.t > -0.3 and g.t < 0 and seen[4] > 0.25 then
		g.data.quiet = true
	end
	return seen[4] > 0.25 or g.data.quiet == true and g.t < 1
end
-- Хранитель схватил сани рядом с великаном: сцене поимки тот не нужен. Зовётся на склейке, поэтому пропажи не видно.
function Giants.aside(d: number, room: number?)
	local g = now
	if g and (math.abs(g.at - d) < (room or 130) or math.abs(g.spot.d - d) < (room or 130)) then
		finish()
		used = 0
		wipe()
	end
end
-- С какой стороны дороги великан, пока он занят делом. nil: хранителю можно где угодно.
function Giants.side(): number?
	local g = now
	return if g and Giants.busy(math.max(3, g.look.wake or 0)) then g.side else nil
end
-- Насколько вал земли отжал упряжку вбок и как быстро отжимает: только рисунок, место саней решает Sim. Великан пишет это в g.data.shove.
function Giants.shove(dt: number): (number, number)
	local g = now
	if not g or not g.data.shove then
		return 0, 0
	end
	local was = (g.data.shoved or 0) :: number
	local to = g.data.shove :: number
	g.data.shoved = to
	return to, math.clamp((to - was) / math.max(dt, 0.001), -60, 60)
end
-- Отодвинуть упряжку от тела: сани держатся правее left и левее right. Между двумя телами проходят посередине, за бордюр их не выталкивает, обратно возвращаются плавно.
function Giants.squeeze(g: Giant, dt: number, left: number, right: number)
	local x = math.clamp(g.ride.x, -24, 24)
	local push = math.clamp(if left > right then (left + right) / 2 else math.clamp(g.ride.x, left, right), -24, 24) - x
	local was = (g.data.shove or 0) :: number
	g.data.shove = was + (push - was) * (1 - math.exp(-dt * (if math.abs(push) > math.abs(was) then 26 else 5)))
end
function Giants.now(): Giant?
	return now
end

-- Событие заезда. Отдаёт правду, если оно про великана.
function Giants.event(e: Sim.Event): boolean
	local g = now
	local mine = g and g.spot.id == e.value
	if e.kind == "giant_skip" then
		if g and mine then
			switch(g, "pass")
		end
		return true
	elseif e.kind == "giant_hit" or e.kind == "giant_smash" or e.kind == "giant_shield" or e.kind == "giant_soft" then
		if g then
			g.hit = true
			if g.dust.hit then
				Giants.puff(g, "hit", CFrame.new(g.sled), 0.3)
			end
		end
		return true
	end
	return string.sub(e.kind, 1, 5) == "giant"
end

function Giants.update(dt: number, s: Sim.State)
	if s.intro then
		return
	end
	warm(s.zone)
	if s.d > Zones.list[s.zone].start + 900 then
		warm(s.zone + 1)
	end
	local g = now
	if not g then
		-- Новичок видит только холм: великаны проснутся в следующем заезде.
		local all = Track.giantsOf(s.seed)
		for i, spot in all do
			local look = lookOf(spot.zone, spot.act)
			if spot.d > s.d + math.clamp(s.v * 4.8, SEE, look and look.far or 1040) then
				break
			elseif spot.id > last and spot.d > s.d + 60 and (not s.stop or spot.d < s.stop) then
				last = spot.id
				g = spawn(spot, s, if all[i + 1] then all[i + 1].d else math.huge)
				now = g
				break
			end
		end
		if not g then
			wipe()
			return
		end
	end
	local g = g :: Giant
	local live = s.giant
	if live and live.id ~= g.spot.id then
		live = nil
	end
	g.live, g.s, g.dt = live, s, dt
	local v = math.max(s.v, s.stats.cruise * 0.9)
	-- Часы великана идут от удара: до предупреждения по расстоянию, дальше ровно как в Sim. Назад они не идут.
	if live then
		g.t = math.max(g.t, live.t - Strike.WARN)
	elseif g.struck or g.t > -Strike.WARN - 0.02 then
		g.t += dt
	elseif s.giantNext > 0 then
		g.t = math.max(g.t, math.min(-Strike.WARN - 0.01, -(g.spot.d - s.d) / v))
	end
	g.since += dt
	g.struck = g.struck or live ~= nil
	local look = g.look
	g.sled = Path.frame(s.d + 6, s.x, 4 + s.y).Position
	g.ride.d, g.ride.x, g.ride.v = s.d, s.x, v
	-- Край удара: рядом с санями, а не на них. Задетых сносит снегом, зверь в упряжку не падает.
	local first = live and live.blows[1]
	if first and look.reach > 0 and g.t < 0 then
		g.edge = math.max(first.x - first.r, s.x + 8)
	end
	if g.track == "main" and g.t > (if type(look.turn) == "function" then look.turn(g) else (look.turn :: number?) or 0.45) then
		switch(g, if g.hit then "hit" else "miss")
	end
	sample(g)
	-- Дыхание есть всегда, поза никогда не застывает.
	local i = g.slot.Root
	local o = g.now
	gaze(g, dt)
	if look.frame then
		look.frame(g, dt)
	end
	local short = if look.reach > 0 then (g.edge + look.reach - look.x) * math.min(o[i + 4], 1) else o[i + 4]
	g.root = Path.frame(g.at + o[i + 6], (g.data.placeX or g.side * look.x) + short, o[i + 5]) * CFrame.Angles(0, ((g.data.placeYaw or g.side * (90 + look.yaw)) + o[i + 2]) * RAD, 0) * CFrame.Angles(o[i + 1] * RAD, 0, o[i + 3] * RAD)
	-- Рывок тела в его же осях: от него мотает мягкое.
	-- У длинного тела, которое идёт по кривой, рывок берётся от головы: g.data.body.
	local body: CFrame = g.data.body or g.root
	local at = if g.data.body then body.Position else (body * CFrame.new(0, 20, 0)).Position
	if dt > 0 then
		local speed = if g.was == Vector3.zero then Vector3.zero else (at - g.was) / dt
		local jerk = body:VectorToObjectSpace((speed - g.speed) / math.max(dt, 1 / 120))
		g.jerk = g.jerk:Lerp(if jerk.Magnitude > 900 then jerk.Unit * 900 else jerk, 0.6)
		g.speed, g.was = speed, at
	end
	-- Быстрые сани видят великана уже проснувшимся: что он сделал раньше, вдогонку не звучит.
	if g.cue == 1 then
		while look.cues[g.cue] and look.cues[g.cue].at < g.t - 0.15 do
			g.cue += 1
		end
	end
	while look.cues[g.cue] and g.t >= look.cues[g.cue].at do
		if g.track ~= "pass" or look.cues[g.cue].at < -Strike.WARN then
			look.cues[g.cue].act(g)
		end
		g.cue += 1
	end
	apply(g, dt)
	for _, d in g.dust do
		d[3] -= dt
		if d[3] < 0 and d[2].Enabled then
			d[2].Enabled = false
		end
	end
	if live then
		if look.mark then
			look.mark(g, live)
		else
			for _, blow in live.blows do
				if blow.kind == "hit" then
					blowMark(g.zone, live, blow)
				end
			end
		end
		arrows(live, s)
	end
	wipe()
	if if look.gone and g.track ~= "pass" then look.gone(g) else s.d > g.spot.d + (g.data.past or math.max(17, look.d) - 17 + PAST) then
		finish()
	end
end

-- Морда в кадре: ниже верхней пятой экрана и не у самого края, а сани не уходят за нижний. Чего не хватило взгляду, добирают отъезд и угол.
local function face(g: Giant, d: number, pos: any, look: any, fov: number): number
	local rig = g.rig
	local a, b = rig.index.EyeL, rig.index.EyeR
	if not a or not b then
		return 0
	end
	local at = (rig.nodes[a].world.Position + rig.nodes[b].world.Position) / 2
	local q = Path.frame(d):PointToObjectSpace(at)
	local up = q.Y + g.look.height * 0.17
	local wake = g.look.wake or 4.2
	local k = Giants.step(g.t, -wake, -wake + 0.7) * (1 - Giants.step(g.t, 3.2, 3.9)) * math.clamp((q.Y + 4) / 14, 0, 1) * Giants.step(-q.Z - pos.d, 45, 80)
	local seen = g.data.seen
	if not seen then
		seen = { q.X, up, -q.Z, 0 }
		g.data.seen = seen
	end
	-- Прыжки и кивки камеру не трясут: место морды сглажено.
	local w = 1 - math.exp(-g.dt * 7)
	for i, v in { q.X, up, -q.Z, k } do
		seen[i] += (v - seen[i]) * w
	end
	k = seen[4]
	local fd, fx = seen[3] - pos.d, seen[1] - pos.x
	if k < 0.01 or fd < 12 then
		return 0
	end
	local half = math.tan(math.rad(fov) / 2)
	local ld, lx = look.d - pos.d, look.x - pos.x
	local long = math.sqrt(ld * ld + lx * lx)
	-- Вбок: не дальше двух третей от середины, иначе взгляд доворачивается.
	local side = math.atan2(fx, fd) - math.atan2(lx, ld)
	local edge = math.atan(half * 1.78 * 0.66)
	local turn = (side - math.clamp(side, -edge, edge)) * k
	local yaw = math.atan2(lx, ld) + turn
	look.x, look.d = pos.x + math.sin(yaw) * long, pos.d + math.cos(yaw) * long
	-- Вверх: макушка на четверть экрана ниже верхнего края. Сани держатся у нижнего.
	local ahead = fd * math.cos(yaw) + fx * math.sin(yaw)
	local pitch = math.atan2(look.y - pos.y, long)
	local need = math.atan2(seen[2] - pos.y, math.max(ahead, 10)) - math.atan(half * 0.5)
	local most = math.atan2(-pos.y, -pos.d) + math.atan(half * 0.86)
	local more = 0
	if need > most then
		more = math.min(math.deg(need - most) * 0.9, 16)
		pos.d -= 10 * k * math.min(1, more / 12)
		need = most + math.rad(more) * 0.5
	end
	look.y += (math.max(pitch, need) - pitch) * k * long * (1 + math.tan(pitch) ^ 2)
	return more * k
end

-- Камера: перед ударом чуть выше и левее, взгляд правее, чтобы великан был в кадре целиком. Сквозь него она не проходит.
function Giants.camera(d: number, pos: any, look: any, fov: number): number
	local g = now
	if not g or g.track == "pass" then
		return 0
	end
	local k = math.clamp((g.t + 3.6) / 1.2, 0, 1) * math.clamp((1.1 - g.t) / 0.7, 0, 1)
	k = k * k * (3 - 2 * k)
	pos.y += 5 * k
	pos.x -= 5 * k * g.side
	look.x += 9 * k * g.side
	look.y += 10 * k -- голова ниже полосы погони
	pos.d -= 8 * k
	local lift = g.look.lift
	if lift then
		local u = math.clamp((g.t - lift[1]) / 0.6, 0, 1) * math.clamp((lift[2] - g.t) / 0.6, 0, 1)
		look.y += lift[3] * u * u * (3 - 2 * u)
	end
	-- Замах виден целиком, с мордой: камера отходит и смотрит выше.
	local tall = math.clamp((g.t + 1.25) / 0.6, 0, 1) * math.clamp((0.05 - g.t) / 0.3, 0, 1)
	tall = tall * tall * (3 - 2 * tall)
	pos.d -= 13 * tall
	look.y += 9 * tall
	-- В миг удара камера чуть отстаёт: последствия и морда остаются в кадре дольше.
	local late = math.clamp((g.t + 0.25) / 0.35, 0, 1) * math.clamp((1.3 - g.t) / 0.7, 0, 1)
	pos.d -= 11 * late * late * (3 - 2 * late)
	-- Тело лежит на дороге: камера проходит мимо него.
	local far = math.abs(d + pos.d - g.at)
	if g.struck and g.look.reach > 0 and far < 60 then
		local near = 1 - math.clamp((far - 35) / 25, 0, 1)
		pos.x += (math.min(pos.x, g.edge - 11) - pos.x) * near * math.clamp((g.t + 0.4) / 0.4, 0, 1)
	end
	if g.look.camera then
		g.look.camera(g, pos, look)
	end
	local wide = 4 * k + face(g, d, pos, look, fov + 4 * k)
	if g.t > 1 then
		pos.x = math.clamp(pos.x, -21, 21) -- провожает взглядом с дороги: за бортиком в объектив лезли бы деревья
	end
	return wide
end

-- Место впереди саней, где он покажется ещё раз: удар они уже проехали, а ответ на него хотят увидеть. seconds: через сколько после удара сани будут там.
function Giants.far(g: Giant, seconds: number): number
	local next = Zones.list[g.spot.zone + 1]
	local at = math.min(g.spot.d + math.clamp(g.pace * seconds, 235, 1300), if next then next.start - 90 else math.huge)
	-- На огромной скорости впереди уже просыпается следующий: этот остаётся позади и место ему не занимает.
	return if g.data.after - g.pace * 3.2 < at + 60 then g.spot.d else at
end
-- Переехать туда: d по дороге, x вбок, yaw поворот к дороге. Зовётся, пока он спрятан и сани его уже миновали.
function Giants.move(g: Giant, d: number, x: number, yaw: number)
	g.at, g.data.placeX, g.data.placeYaw, g.data.past = d, x, yaw, math.max(PAST, d - g.spot.d + 60)
	g.home = Path.frame(d, x, -2.4) * CFrame.Angles(0, yaw * RAD, 0)
end

-- Сломать вал и деревья под собой и качнуть остальное.
function Giants.crush(g: Giant, x: number, half: number, wide: number, where: number?)
	local at = where or g.at
	for _, place in TrackView.sweep(at - wide, at + wide, x, half, Vector3.new(-30, 0, 0)) do
		Fx.puff(place)
	end
	Alive.push(at, x, 90, 1)
end

-- Качнуть то, что рядом, ничего не ломая.
function Giants.shake(d: number, x: number, near: number, power: number)
	Alive.push(d, x, near, power)
end

-- Поза поверх другой: общее остаётся, названное меняется.
function Giants.over(base: Pose, more: Pose): Pose
	local out = table.clone(base)
	for name, v in more do
		out[name] = v
	end
	return out
end
-- 0 до a, 1 после b, между ними плавно.
function Giants.step(t: number, a: number, b: number): number
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

-- Поворот вокруг любой оси как добавка к позе: лепестки, крылья, всё, что раскрывается не вокруг своих осей.
function Giants.swing(g: Giant, name: string, axis: Vector3, angle: number)
	local x, y, z = CFrame.fromAxisAngle(axis.Unit, angle * RAD):ToEulerAnglesYXZ()
	add(g, name, x / RAD, y / RAD, z / RAD)
end

return Giants
