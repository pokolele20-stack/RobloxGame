--!strict
-- Большие препятствия миров на дороге: из чего собраны и как движутся. Правила лежат в Pieces, здесь только вид.
-- У вида своя связка моделей (view.rigs): у каждой своё место вдоль дороги, и гаснет за санями она по нему.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Path = require(script.Parent.Path)
local Pieces = require(Shared.Pieces)
local Track = require(Shared.Track)
local Zones = require(Shared.Zones)
local Alive = require(script.Parent.Alive)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)

local Trap = {}
local HALF, LANE = Balance.TRACK_HALF, Balance.LANE
local SIDE = HALF + 5 -- где стоят дерево и излучатели
local AWAY = CFrame.new(0, -400, 0)
local PI = math.pi
local sin, cos, exp, abs, clamp = math.sin, math.cos, math.exp, math.abs, math.clamp
local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local hex = Color3.fromHex

export type Bone = { rig: Rig.Rig, d: number, long: number, at: CFrame, t0: number?, broken: boolean? }
export type Sled = { d: number, x: number, y: number, v: number, front: number, keep: boolean, tow: boolean } -- keep: смотрит пассажир, проеханное не гаснет; front: насколько вожак впереди саней

Trap.BEAM = { snow = "ob_snow_beam", pine = "ob_root_arch", crystal = "ob_crystal_beam", desert = "ob_desert_beam", candy = "ob_candy_beam", lava = "ob_lava_beam", shroom = "ob_shroom_beam", space = "ob_space_beam" }
local RAY = { [3] = "FF9BF2", [8.5] = "8CFFF4" } -- высота луча и его цвет, как у излучателя
local VEIL = 8 -- на столько вверх затянуто светом над верхним лучом

-- Ставит модель. d и x: место на дороге, y: выше неё, yaw: поворот, long: сколько она занимает вперёд.
local breathe: () -> () = function() end -- стройка раздаётся по кадрам (TrackView)
local function put(view: any, id: string, d: number, x: number, y: number?, yaw: number?, long: number?): Bone
	breathe()
	local at = Path.frame(d, x, y or 0) * CFrame.Angles(0, yaw or 0, 0)
	local bone: Bone = { rig = Alive.lend(id), d = d, long = long or 0, at = at }
	bone.rig:place(at)
	table.insert(view.rigs, bone)
	return bone
end
local function dust(view: any, at: CFrame, o: any): ParticleEmitter
	return Make.emitter(Make.anchor(at, Alive.box(view)), o)
end
-- Мягкий толчок: быстро уходит и возвращается, качаясь. u: секунд после удара.
local function ring(u: number, soft: number, quick: number): number
	return exp(-u * soft) * cos(u * quick)
end
-- Узел сплющивается: его детали меняют размер вокруг точки узла. wide: во сколько раз стал шире, без него объём прежний.
local function squash(rig: any, name: string, k: number, wide: number?)
	local node = rig.nodes[rig.index[name] or 1]
	local rest = node.flat
	if not rest then
		rest = {}
		for i, part in node.parts do
			rest[i] = { size = part.Size, rel = node.rel[i] }
		end
		node.flat = rest
	end
	local w = wide or 1 / math.sqrt(k)
	for i, r in rest do
		-- Оси детали могут быть повёрнуты: по каждой берётся её доля вверх.
		local rot = r.rel.Rotation
		local function along(axis: Vector3): number
			local up = abs((rot * axis).Y)
			return w + (k - w) * up * up
		end
		node.parts[i].Size = r.size * V(along(Vector3.xAxis), along(Vector3.yAxis), along(Vector3.zAxis))
		node.rel[i] = CFrame.new(r.rel.Position * V(w, k, w)) * rot
	end
end
local function bitsOf(bone: any): { string }
	if not bone.names then
		bone.names = {}
		for name in (bone.rig :: any).index do
			if string.find(name, "^Bit") then
				table.insert(bone.names, name)
			end
		end
		table.sort(bone.names)
	end
	return bone.names
end

local BUILD: { [string]: (any, Track.Item, Zones.Zone) -> () } = {}
local MOVE: { [string]: (any, Track.Item, number, number, Sled) -> () } = {}

-- Ком: лежит на снежном склоне, скатывается через вал и растёт, пока пересекает дорогу.
function BUILD.ball(view, item)
	put(view, "ob_snowball", item.d, 0)
	view.roll, view.was, view.k = 0, -(item.phase :: number) * 46, 1
	view.dust = dust(view, view.rigs[1].at, { color = WHITE, color2 = hex("CFE6FF"), size = 3, life = 0.7, speed = 12, spread = 50, rate = 40, smoke = true })
	view.dust.Enabled = false
end
local function slope(x: number): number
	local off = abs(x)
	if off > 41 then
		return 5
	elseif off > 29 then
		local u = (off - 29) / 12
		return 5 * u * u * (3 - 2 * u)
	end
	local u = clamp((29 - off) / 9, 0, 1)
	return if off > 20 then 5.6 * u * (1 - u) else 0 -- подскок с бортика на дорогу
end
function MOVE.ball(view, item, t, dt)
	local age = Pieces.age(item, t)
	local u = math.max(0, age) / Pieces.CUE
	local from = -(item.phase :: number) * 46
	local x = from + (item.x - from) * (if u < 1 then u ^ 1.3 else 1 + 1.3 * (u - 1))
	local r = Pieces.size(item, t)
	local rig = view.rigs[1].rig
	local k = r / 7
	if abs(k - view.k) > 0.004 then
		squash(rig, "Roll", k, k)
		view.k = k
	end
	view.roll -= (x - view.was) / r
	view.was = x
	local up = slope(x)
	local wait = if age < 0 then 0.05 * sin(t * 9) else 0
	rig:set("Roll", 0, 0, view.roll + wait)
	local at = Path.frame(item.d, x, up)
	rig:place(at * CFrame.new(0, r - 7, 0))
	view.dust.Enabled = age > 0 and up < 1
	view.dust.Parent.CFrame = at
	if up < 0.2 and not view.hit and u > 0.2 then
		view.hit = true
		Fx.burst(at, 16, { color = WHITE, size = 3.4, life = 0.6, speed = 24, smoke = true })
		Sound.play("land", 0.7)
	end
end

-- Тонкий лёд и плиты над лавой: под санями трескается, за ними куски проседают и качаются.
local SHEET = { ice = { "ob_ice", "ob_ice_crack", "ob_ice_bits", 22 }, slab = { "ob_slab", "ob_slab_crack", "ob_slab_bits", 20 } } :: { [string]: any }
function BUILD.thin(view, item)
	local kind = SHEET[if item.model == "slab" then "slab" else "ice"]
	local step = kind[4]
	for i = 0, math.round((item.move :: number) / step) - 1 do
		put(view, kind[1], item.d + (i + 0.5) * step, item.x, 0, if i % 2 == 1 then PI else 0, step)
	end
	view.sheet = kind
	if step == 20 and item.x == 0 then -- дороги под плитами нет, там лава (TrackView)
		local long = item.move :: number
		local pool = Make.part(V(HALF * 2 + 8, 1, long), Path.frame(item.d + long / 2, 0, -3), hex("FF7A1F"), Alive.box(view), Enum.Material.Neon)
		pool.CastShadow = false
	end
end
function MOVE.thin(view, item, t, dt, sled)
	local kind, long: number = view.sheet, view.sheet[4]
	for i, bone: any in view.rigs do
		if not bone.t0 then
			if sled.y <= 0.3 and abs(sled.x - item.x) < item.r and abs(sled.d - bone.d) < long / 2 then
				Alive.back(bone.rig)
				bone.rig = Alive.lend(kind[2])
				bone.rig:place(bone.at)
				bone.t0, bone.names = t, nil
				Fx.burst(Path.frame(sled.d, sled.x, 0.5), 10, if long == 22 then { color = hex("DFF6FF"), color2 = hex("58BFF6"), size = 1.6, life = 0.6, speed = 26, gravity = 60 } else { color = hex("FFD767"), color2 = hex("FF5A1F"), size = 1.5, life = 0.6, speed = 26, gravity = 60 })
				Sound.play(if long == 22 then "ice" else "smash", 0.9 + 0.1 * (i % 3))
			end
		else
			-- Волна идёт от начала секции к концу, каждый кусок оседает по-своему.
			local names = bitsOf(bone)
			for j, name in names do
				local u = math.max(0, t - bone.t0 - 0.03 * j)
				local deep = 0.5 + (j * 5 % 4) * 0.35
				local set = 1 - ring(u, 3.2, 10)
				local calm = 0.06 * sin(t * 2.2 + j * 1.7) * math.min(1, u)
				bone.rig:shift(name, CFrame.new(0, -deep * set - 0.15 * calm, 0) * CFrame.Angles(((j * 7 % 5) - 2) * 0.13 * set + calm, 0, ((j * 3 % 5) - 2) * 0.14 * set + calm))
			end
			bone.rig:place(bone.at)
		end
	end
end

-- Дерево: скрипит, медленно трогается, рушится и подпрыгивает на дороге.
function BUILD.fall(view, item)
	local side = item.phase :: number
	put(view, "ob_tree", item.d, side * SIDE, 0, if side > 0 then 0 else PI)
end
function MOVE.fall(view, item, t)
	local age, from, down = Pieces.age(item, t), Pieces.DOWN[1], Pieces.DOWN[2]
	local a
	if age < 0 then
		a = 0.012 * sin(t * 1.3 + item.d)
	elseif age < from then
		local u = age / from
		a = 0.07 * u * u + 0.012 * sin(age * 38) * (1 - u)
	elseif age < down then
		a = 0.07 + (PI / 2 - 0.07) * ((age - from) / (down - from)) ^ 2.3
	else
		local w = age - down
		a = PI / 2 - 0.13 * abs(sin(w * 7.5)) * exp(-w * 4.2)
	end
	local rig = view.rigs[1].rig
	rig:set("Fall", 0.02 * sin(age * 31) * exp(-abs(age - down) * 6), 0, a)
	rig:place(view.rigs[1].at)
	if age > 0 and not view.creak then
		view.creak = true
		Sound.play("creak")
	end
	if age > down and not view.hit then
		view.hit = true
		for x = -22, 22, 11 do
			Fx.burst(Path.frame(item.d, x, 0.5), 9, { color = hex("E8F6C8"), color2 = hex("86C93A"), size = 3.6, life = 0.7, speed = 24, smoke = true })
		end
		Alive.chips(Path.frame(item.d, -(item.phase :: number) * 16, 3), Vector3.zero, 12)
		Alive.push(item.d, 0, 60, 1.2)
		Fx.shake(2.4)
		Sound.play("timber")
	end
end

-- Порог и балка. В кристальном мире вместо них лучи между двумя излучателями.
local function rays(view: any, item: Track.Item, high: number)
	put(view, "ob_ray", item.d, SIDE, 0, 0)
	put(view, "ob_ray", item.d, -SIDE, 0, PI)
	view.high, view.beams = high, {}
	for i, fat in { 0.7, 1.7 } do
		local part = Make.part(V(1, fat, fat), AWAY, if i == 1 then WHITE else hex(RAY[high]), Alive.box(view), Enum.Material.Neon, Enum.PartType.Cylinder)
		part.CastShadow = false
		part.Transparency = if i == 1 then 0 else 0.45
		view.beams[i] = part
	end
	-- Занятая сторона затянута светом: нижний луч до земли, верхний вверх. Где пусто, туда и ехать.
	local veil = Make.part(V(1, 1, 0.3), AWAY, hex(RAY[high]), Alive.box(view), Enum.Material.Neon)
	veil.CastShadow, veil.Transparency = false, 1
	view.veil = veil
	view.sparks = dust(view, Path.frame(item.d, 0, high), { color = hex(RAY[high]), color2 = WHITE, size = 0.8, life = 0.5, speed = 9, rate = 0, glow = 1 })
end
function BUILD.log(view, item, z)
	if item.model == "beam_low" then
		rays(view, item, 3)
	elseif item.model == "waffle" then
		for lane = -1, 1 do
			put(view, "ob_waffle", item.d, lane * LANE)
		end
	else
		put(view, "ob_root_low", item.d, 0, 0, if item.id % 2 == 0 then PI else 0)
	end
end
function BUILD.bar(view, item, z)
	if item.model == "beam_high" then
		rays(view, item, 8.5)
	else
		put(view, if item.model == "root_high" then "ob_root_arch" else (Trap.BEAM :: any)[z.id], item.d, 0, 0, if item.id % 2 == 0 then PI else 0)
	end
end
local function shine(view: any, item: Track.Item, t: number, dt: number, sled: Sled)
	if not view.beams then
		return
	end
	-- Луч вырастает из обоих излучателей к середине, потом дрожит.
	local gap = item.d - sled.d
	if gap < 230 and not view.lit then
		view.lit = t
		Sound.play("laser")
	end
	local u = if view.lit then clamp((t - view.lit) / 0.35, 0, 1) else 0
	local e = u * u * (3 - 2 * u)
	local name = if view.high > 5 then "High" else "Low"
	for i, bone in view.rigs do
		bone.rig:set(name, (t * 2.4 + i) % (PI * 2), 0, 0)
		bone.rig:place(bone.at)
	end
	local reach = SIDE - 5
	for i, part in view.beams do
		local fat = (if i == 1 then 0.6 else 1.6) * (1 + 0.16 * sin(t * 31 + i * 2) + 0.1 * sin(t * 13))
		part.Size = V(math.max(0.1, reach * 2 * e), fat, fat)
		part.CFrame = if u > 0 then Path.frame(item.d, 0, view.high) else AWAY
		part.Transparency = if i == 1 then 1 - e else 1 - 0.5 * e
	end
	local w = if view.lit then clamp((t - view.lit - 0.25) / 0.4, 0, 1) else 0
	local tall = (if view.high > 5 then VEIL else view.high) * w * (2 - w)
	view.veil.Size = V(reach * 2, math.max(0.1, tall), 0.3)
	view.veil.CFrame = if w > 0 then Path.frame(item.d, 0, view.high + (if view.high > 5 then tall else -tall) / 2) else AWAY
	view.veil.Transparency = 0.66 + 0.05 * sin(t * 9)
	view.sparks.Rate = if u > 0 and u < 1 then 90 else 0
	view.sparks.Enabled = u > 0 and u < 1
end
MOVE.log, MOVE.bar = shine, shine

-- Стеклянная стена: треснувшая секция дрожит, чем ближе сани, тем сильнее, и разлетается от первого зверя упряжки.
function BUILD.block(view, item)
	squash(put(view, "ob_glass", item.d, item.x).rig, "", 1.3, 1) -- выше прыжка
end
function BUILD.crack(view, item)
	put(view, "ob_glass_crack", item.d, item.x)
end
function MOVE.crack(view, item, t, dt, sled)
	local bone = view.rigs[1]
	if item.d - sled.d < sled.front and abs(sled.x - item.x) < item.r then
		Sound.play("glass")
		Trap.smash(view, bone.at.LookVector * sled.v, sled)
		return
	end
	local near = clamp(1 - (item.d - sled.d) / 130, 0, 1)
	for j, name in bitsOf(bone) do
		local s = near * near * 0.07 * sin(t * 34 + j * 2.1) + 0.02 * sin(t * 2 + j)
		bone.rig:shift(name, CFrame.new(0, 0, near * near * 0.35 * sin(j * 1.9)) * CFrame.Angles(s, 0, s * 0.7))
	end
	bone.rig:place(bone.at)
end

-- Воронка: дно крутится, песок летит к середине.
function BUILD.pit(view, item)
	put(view, "ob_pit", item.d, 0)
	view.dust = dust(view, view.rigs[1].at * CFrame.new(0, 2, 0), { color = hex("FFE3AE"), size = 3.4, life = 1, speed = 14, spread = 80, rate = 14, smoke = true })
end
function MOVE.pit(view, item, t, dt, sled)
	local bone = view.rigs[1]
	local near = clamp(1 - (item.d - sled.d) / 160, 0, 1)
	view.turn = (view.turn or 0) - dt * (0.9 + 2.2 * near)
	bone.rig:shift("Turn", CFrame.new(0, 0.12 * sin(t * 5), 0) * CFrame.Angles(0, view.turn, 0))
	bone.rig:place(bone.at)
	view.dust.Rate = 14 + 30 * near
end

-- Колонна катится навстречу и чуть подпрыгивает на стыках плит.
function BUILD.column(view, item)
	put(view, "ob_column", Pieces.d(item, 0), item.x)
	view.dust = dust(view, view.rigs[1].at, { color = hex("FFE3AE"), size = 2.6, life = 0.6, speed = 10, spread = 50, rate = 34, smoke = true })
	view.dust.Enabled = false
end
function MOVE.column(view, item, t)
	local bone = view.rigs[1]
	local d = Pieces.d(item, t)
	local gone = item.d + Pieces.ROLL * Pieces.CUE - d
	bone.d = d
	bone.rig:set("Roll", gone / 3.5, 0, 0.03 * sin(gone * 0.31))
	bone.at = Path.frame(d, item.x, 0.5 * abs(sin(gone * 0.157)))
	bone.rig:place(bone.at)
	view.dust.Enabled = Pieces.age(item, t) > 0
	view.dust.Parent.CFrame = bone.at
end

-- Желе: дышит, под санями сплющивается и ещё ходит волной.
function BUILD.bounce(view, item)
	put(view, "ob_jelly", item.d, item.x, 0, item.id % 4 * PI / 2)
end
function MOVE.bounce(view, item, t, dt)
	local bone = view.rigs[1]
	if view.kicked == 0 then
		Sound.play("boing")
	end
	view.kicked = (view.kicked or 9) + dt
	local u = view.kicked
	local k = 1 + 0.045 * sin(t * 3.1 + item.d) - 0.6 * ring(u, 4.2, 19)
	squash(bone.rig, "Jelly", k)
	local lean = 0.09 * exp(-u * 3.4) * sin(u * 15) + 0.02 * sin(t * 2.3)
	bone.rig:set("Jelly", lean, 0, lean * 0.6)
	bone.rig:shift("Fruit", CFrame.new(0, (k - 1) * 3, 0) * CFrame.Angles(lean * 1.6, 0, lean))
	bone.rig:place(bone.at)
end

-- Карусель: угол тот же, что в правилах, иначе лапа била бы мимо себя.
function BUILD.wheel(view, item)
	put(view, "ob_carousel", item.d, 0)
end
function MOVE.wheel(view, item, t)
	local bone = view.rigs[1]
	bone.rig:shift("Turn", CFrame.new(0, 0.12 * sin(t * 6), 0) * CFrame.Angles(0, t * Pieces.SPIN + (item.phase :: number), 0))
	bone.rig:place(bone.at)
end

-- Жерло: спит, за полсекунды раскаляется и бьёт столбом огня.
local TALL = 27
function BUILD.flame(view, item)
	put(view, "ob_vent", item.d, item.x)
	put(view, "ob_vent_hot", item.d, item.x).rig:place(AWAY)
	put(view, "ob_flame", item.d, item.x).rig:place(AWAY)
	view.dust = dust(view, view.rigs[1].at * CFrame.new(0, 2, 0), { color = hex("FFD060"), color2 = hex("FF5A1F"), size = 1.1, life = 0.9, speed = 22, spread = 24, rate = 5, gravity = -8, glow = 1 })
end
function MOVE.flame(view, item, t)
	local age, at = Pieces.age(item, t), view.rigs[1].at
	local left = (item.phase :: number) - age
	local hot = age > 0 and left < 0.55
	local shake = if hot and left > 0 then 0.18 * (1 - left / 0.55) else 0
	view.rigs[1].rig:place(if hot then AWAY else at)
	view.rigs[2].rig:place(if hot then at * CFrame.new(shake * sin(t * 60), 0, shake * cos(t * 53)) else AWAY)
	view.dust.Rate = if left < 0 then 60 elseif hot then 45 else 5
	local fire = view.rigs[3].rig
	if left > 0 then
		return
	end
	if not view.hit then
		view.hit = true
		Sound.play("fire")
		Fx.shake(1.4)
		Fx.burst(at, 18, { color = hex("FFD060"), color2 = hex("FF5A1F"), size = 2.6, life = 0.6, speed = 40, glow = 1 })
	end
	local u = -left
	local rise = 1 - ring(u, 9, 14) -- вылетает выше своей высоты и садится
	for i = 1, 4 do
		local s = t * (7 + i) + i * 1.7
		fire:shift("F" .. i, CFrame.new(0, 0.5 * sin(s * 1.3), 0) * CFrame.fromEulerAnglesYXZ(0.05 * sin(s), t * (1.6 + 0.5 * i) * (if i % 2 == 0 then -1 else 1), 0.05 * cos(s * 0.9)))
	end
	fire:place(at * CFrame.new(0, TALL * (math.min(rise, 1.06) - 1), 0))
end

-- Лоза на санях, пока держит: рывки её расшатывают.
local held: Rig.Rig? = nil
function Trap.grip(at: CFrame, left: number, t: number)
	if left <= 0 then
		if held then
			Alive.back(held)
			held = nil
		end
		return
	end
	local rig = held or Alive.lend("ob_vine")
	held = rig
	local tight = clamp(left / 0.5, 0, 1)
	for i = 1, 6 do
		local s = t * (5 + 0.4 * i) + i * 1.3
		rig:set("V" .. i, (0.55 * tight + 0.08 * sin(s)) * cos(i * 1.05), 0.2 * sin(s * 0.6), (0.55 * tight + 0.08 * cos(s)) * sin(i * 1.05))
	end
	rig:place(at * CFrame.new(0, -0.6 - 2 * (1 - tight), 0))
end
function Trap.loose(at: CFrame)
	Fx.burst(at * CFrame.new(0, 2, 0), 18, { color = hex("8CFF9E"), color2 = hex("37B963"), size = 1.6, life = 0.7, speed = 34, gravity = 60 })
end
function Trap.flash(item: Track.Item)
	local color = hex(if item.model == "good" then "7DFFD0" else "FF6A7A")
	for _, x in { item.x, item.move :: number } do
		Fx.burst(Path.frame(item.d + 8, x, 5), 26, { color = color, color2 = WHITE, size = 2.6, life = 0.6, speed = 46, glow = 1 })
	end
end

-- Верхняя дорога: шляпки пружинят под санями.
function BUILD.cap(view, item)
	local long = item.move :: number
	put(view, "ob_cap_ramp", item.d + 7, item.x, 0, 0, 14)
	local count = math.round(long / 24)
	local step = (long - 14) / count
	for i = 0, count - 1 do
		put(view, "ob_cap", item.d + 14 + (i + 0.5) * step, item.x, 0, if i % 2 == 0 then 0 else PI, step)
	end
end
function MOVE.cap(view, item, t, dt, sled)
	for i, bone in view.rigs do
		if i == 1 then
			continue
		end
		if not bone.t0 and sled.y > 5 and abs(sled.x - item.x) < item.r and sled.d > bone.d - bone.long / 2 then
			bone.t0 = t
			Sound.play("boing", 0.9 + 0.08 * i, 0.6)
		end
		local u = if bone.t0 then t - bone.t0 else 9
		local dip = 0.5 * exp(-u * 4) * sin(u * 13)
		bone.rig:shift("Cap", CFrame.new(0, -dip, 0) * CFrame.Angles(0.02 * sin(t * 1.4 + i) - dip * 0.05, 0, 0.02 * sin(t * 1.1 + i * 2)))
		bone.rig:place(bone.at)
	end
end

-- Лозы: шевелятся, тянутся к саням, хватают.
function BUILD.vine(view, item)
	put(view, "ob_vine", item.d, item.x, 0, item.id % 2 * PI)
end
function MOVE.vine(view, item, t, dt, sled)
	local bone = view.rigs[1]
	local gap = item.d - sled.d
	local near = clamp(1 - (gap - 8) / 90, 0, 1)
	near *= near
	view.kicked = (view.kicked or 9) + dt
	local grab = exp(-view.kicked * 3)
	local to = bone.at:PointToObjectSpace(Path.frame(sled.d + 14, sled.x, 0).Position)
	local way = V(to.X, 0, to.Z)
	way = if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis
	for i = 1, 6 do
		local s = t * (1.6 + 0.2 * i) + i * 1.3
		local reach = near * (0.34 + 0.1 * sin(s * 2.2)) + grab * 0.8
		bone.rig:set("V" .. i, way.Z * reach + 0.1 * sin(s), 0.16 * sin(s * 0.7), -way.X * reach + 0.1 * cos(s * 1.1))
	end
	bone.rig:place(bone.at)
end

-- Портал: воронка крутится, рама дышит, при входе вспыхивает.
function BUILD.portal(view, item)
	local good = item.model == "good"
	put(view, if good then "ob_portal_good" else "ob_portal_bad", item.d, item.x)
	view.dust = dust(view, view.rigs[1].at * CFrame.new(0, 6, 0), { color = hex(if good then "7DFFD0" else "FF6A7A"), color2 = WHITE, size = 1, life = 0.8, speed = 10, rate = 22, glow = 1 })
end
function MOVE.portal(view, item, t, dt)
	local bone = view.rigs[1]
	view.kicked = (view.kicked or 9) + dt
	view.turn = (view.turn or 0) + dt * (2.2 + 16 * exp(-view.kicked * 3)) * (if item.model == "good" then 1 else -1)
	bone.rig:set("Swirl", 0, 0, view.turn)
	bone.rig:place(bone.at * CFrame.new(0, 0.18 * sin(t * 1.7 + item.d), 0))
end

-- Невесомость: два края обрыва, между ними медленно плывут камни.
function BUILD.gap(view, item)
	local long = item.move :: number
	put(view, "ob_cliff", item.d, 0)
	put(view, "ob_cliff", item.d + long, 0, 0, PI)
	view.stones = {}
	for i = 1, math.max(4, long // 16) do
		local side = if i % 2 == 0 then 1 else -1
		local bone = put(view, "ob_float" .. i % 3 + 1, item.d + (i - 0.5) * 16, side * (12 + i * 37 % 24), -9 - i * 5 % 8, i * 2.1)
		table.insert(view.stones, bone)
	end
end
function MOVE.gap(view, item, t)
	for i, bone in view.stones do
		bone.rig:place(bone.at * CFrame.new(0, 1.4 * sin(t * 0.7 + i * 1.9), 0) * CFrame.Angles(0.12 * sin(t * 0.5 + i), t * 0.12 * (if i % 2 == 0 then 1 else -1), 0.12 * cos(t * 0.43 + i)))
	end
end
function BUILD.ramp() end -- в невесомости трамплина нет: края обрыва стоят у пропасти

-- Собирается ли предмет здесь или у него обычная модель. Своё у них только с этими моделями.
local ONLY = { block = "glass", bounce = "jelly", gap = "float", ramp = "float" } :: { [string]: string }
function Trap.has(item: Track.Item): boolean
	return BUILD[item.kind] ~= nil and (ONLY[item.kind] == nil or ONLY[item.kind] == item.model)
end
-- Во что превращается от удара: стоит наготове, иначе создавалось бы в самый кадр удара.
local LATER = { thin = { "ob_ice_crack", "ob_ice_bits" }, column = { "ob_column_bits" }, slab = { "ob_slab_crack", "ob_slab_bits" }, block = { "ob_glass_crack" }, crack = { "ob_glass_crack" } } :: { [string]: { string } }
function Trap.build(view: any, zone: Zones.Zone, rest: () -> ())
	breathe = rest
	view.rigs = {}
	BUILD[view.kind](view, view.item, zone)
	for i, id in LATER[if view.item.model == "slab" then "slab" else view.kind] or {} do
		while not Alive.ready(id, if i == 1 and view.sheet then #view.rigs else 1) do
			breathe()
		end
	end
end
-- Занято ли место у обочины: там стоит дерево, излучатель или лежит ком.
function Trap.beside(item: Track.Item, d: number, x: number): boolean
	return (item.kind == "ball" or item.kind == "fall" or item.kind == "log" or item.kind == "bar") and abs(item.d - d) < 16 and abs(x) < 62
end
local LIVELY = 420
-- Камера третьего в погоне висит впереди саней: на сколько и насколько она уже там. Что идёт сквозь неё, того не видно (Trip.view).
Trap.eye = { d = 0, k = 0 }
-- Насколько погашен предмет: gap от саней до его дальнего края. У водителя проеханное гаснет совсем,
-- у пассажира только пока идёт мимо его камеры, и загорается снова: дальше его топчет хранитель.
-- tow: за санями едет ватрушка, до неё предметы видны всем.
function Trap.past(gap: number, keep: boolean, tow: boolean): number
	if keep and tow then
		return clamp((14 - gap) / 6, 0, 1) * clamp((gap + 16) / 8, 0, 1)
	elseif tow then
		local eye = gap - Trap.eye.d
		return math.max(clamp((-26 - gap) / 8, 0, 1), 1.25 * clamp((24 - eye) / 6, 0, 1) * clamp((eye + 18) / 8, 0, 1) * Trap.eye.k)
	elseif keep then
		return clamp((14 - gap) / 6, 0, 1) * clamp((gap + 30) / 12, 0, 1)
	end
	return clamp((-7 - gap) / 12, 0, 1)
end
function Trap.item(view: any, t: number, dt: number, sled: Sled)
	local item = view.item
	local gap = item.d - sled.d
	local move = MOVE[view.kind]
	if move and gap < LIVELY and gap + (item.move or 0) > -60 then
		move(view, item, t, dt, sled)
		if not view.rigs then
			return -- разбилось в этом кадре
		end
	end
	-- Проеханное гаснет и не закрывает сани от камеры. У длинного препятствия по секциям.
	for _, bone in view.rigs do
		local past = Trap.past(bone.d + bone.long / 2 - sled.d, sled.keep, sled.tow)
		if view.kind ~= "thin" and view.kind ~= "gap" and ((bone :: any).past or 0) ~= past then
			(bone :: any).past = past
			for _, part in bone.rig.model:GetChildren() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = 0.8 * past
				end
			end
		end
	end
end
-- Разбито: своими кусками. Лёд ломается только под санями, остальные плиты лежат дальше.
local BITS = { column = "ob_column_bits", block = "ob_glass_crack" } :: { [string]: string }
local KEEP = { wheel = true, flame = true, pit = true, cap = true, gap = true } :: { [string]: boolean }
local function burst(id: string, at: CFrame, view: any, forward: Vector3)
	local rig = Alive.lend(id)
	rig:place(at)
	Rig.flush()
	if not Alive.smash({ rig = rig, kind = view.kind, item = view.item }, forward) then
		Alive.back(rig)
	end
end
-- by: ломает хранитель, он сносит и карусель.
function Trap.smash(view: any, forward: Vector3, sled: Sled, by: boolean?): CFrame?
	local item = view.item
	if view.kind == "thin" then
		if by then
			return nil
		end
		burst(view.sheet[3], Path.frame(sled.d + 6, item.x), view, forward)
		return Path.frame(sled.d, item.x)
	end
	local at = Path.frame(item.d, sled.x, 2)
	-- Сани идут прямо в столб карусели: шатёр с лапами срывает целиком. Задела только лапа: карусель стоит дальше.
	if view.kind == "wheel" and (by or abs(sled.x - item.x) < 10 and sled.d < item.d + 6) then
		local bone = view.rigs[1]
		view.rigs = nil
		if not Alive.smash({ rig = bone.rig, kind = view.kind, item = item, whole = true }, forward) then
			Alive.back(bone.rig)
		end
		return at
	end
	if by and KEEP[view.kind] then
		return nil
	elseif not by and KEEP[view.kind] then
		Alive.chips(at, forward, 14)
		return at
	end
	if view.kind == "crack" or BITS[view.kind] then
		burst(BITS[view.kind] or "ob_glass_crack", view.rigs[1].at, view, forward)
	else
		for x = -1, 1 do
			Alive.chips(Path.frame(item.d, if item.r > 12 then x * LANE else view.was or item.x, 3), forward, 10)
		end
	end
	Trap.drop(view)
	return at
end
function Trap.drop(view: any)
	for _, bone in view.rigs do
		Alive.back(bone.rig)
	end
	view.rigs = nil
end

return Trap
