--!strict
-- Вылупление: отдельная сцена высоко над миром. Яйцо трескается только от нажатий, потом зверь появляется по-своему (Entrances) и встаёт мордой к игроку.
-- Выпала ступень: до имени идёт ещё одна сцена (Ascend). Само ничего не начинается и не закрывается, случайное нажатие появление не обрывает.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Skills = require(script.Parent.Skills)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)
local Animator = require(script.Parent.Animator)
local Rig = require(script.Parent.Rig)
local Party = require(script.Parent.Party)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Entrances = require(script.Parent.Entrances)
local HatchWorld = require(script.Parent.HatchWorld)
local Ascend = require(script.Parent.Ascend)
local Art = require(script.Parent.Art)

local Hatch = {}
local STAGE = CFrame.new(0, 2000, 4000) * CFrame.Angles(0, math.pi, 0) -- -Z сцены смотрит на солнце: там стоит камера
local REACH = { 7.5, 9.5, 12.5, 16, 21 } -- рост зверя на сцене по редкости
local THEME: { [string]: number } = { storm_wolf = 2, phoenix = 6, yeti_king = 1, celestial_qilin = 5, void_tarasque = 8 } -- мир зверей не из обычных яиц
local Framing = require(script.Parent.HatchFraming)
local HERO = { 0.42, 0.34, 0.86, 0.5 } -- поворот камеры, её высота и взгляд в ростах зверя, расстояние
local HIDE = CFrame.new(0, -500, 0)
local MORE = 1.1 -- столько секунд после имени нажатие ещё не закрывает сцену
local V2, V3, rnd = Vector2.new, Vector3.new, math.random
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local function soft(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Сцена: детали в координатах помоста, реплики по времени, полёт осколков
---------------------------------------------------------------------------
local Show = {}
Show.__index = Show

function Show.box(e: any, size: Vector3, at: CFrame, color: Color3, neon: boolean?): Part
	local p = Make.part(size, STAGE * at, color, e.props, if neon then Enum.Material.Neon else nil)
	p.CastShadow = not neon
	return p
end

-- Острый кусок: осколок, комок, искра, язык огня.
function Show.shard(e: any, size: Vector3, at: CFrame, color: Color3, neon: boolean?): BasePart
	local p = Make.shard(size, STAGE * at, color, e.props, neon)
	p.CastShadow = not neon
	return p
end

-- Лежачий круг радиуса r.
function Show.disc(e: any, r: number, h: number, at: CFrame, color: Color3, neon: boolean?): Part
	local p = Make.part(V3(h, r * 2, r * 2), HIDE, color, e.props, if neon then Enum.Material.Neon else nil, Enum.PartType.Cylinder)
	p.CastShadow = not neon
	e.turn[p] = CFrame.Angles(0, 0, math.pi / 2)
	e:put(p, at)
	return p
end

function Show.ball(e: any, size: Vector3, at: CFrame, color: Color3, neon: boolean?): Part
	local p = e:box(size, at, color, neon)
	Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere
	return p
end

function Show.prop(e: any, id: string, height: number, at: CFrame): Model
	return Rig.static(id, height, STAGE * at, nil, e.props)
end

function Show.put(e: any, p: any, at: CFrame)
	if p:IsA("Model") then
		p:PivotTo(STAGE * at)
	else
		p.CFrame = STAGE * at * (e.turn[p] or CFrame.identity)
	end
end

-- fn(t, dt) каждый кадр; при пропуске сцены вызывается один раз с её последним временем.
function Show.live(e: any, fn: (number, number) -> ())
	table.insert(e.lives, fn)
end

-- Один раз в момент at: удар, звук, вспышка. При пропуске не играет.
function Show.cue(e: any, at: number, fn: () -> ())
	table.insert(e.cues, { at = at, fn = fn })
end

function Show.gone(e: any, p: Instance, at: number)
	e:live(function(t: number)
		if t >= at and p.Parent then
			p:Destroy()
		end
	end)
end

function Show.toss(e: any, p: BasePart, v: Vector3)
	p.CastShadow = false
	table.insert(e.fly, { p = p, v = v, spin = V3(rnd() * 14 - 7, rnd() * 14 - 7, 0), die = e.clock + 1.3 + rnd() * 0.5 })
end

-- Осколки во все стороны из точки.
function Show.burst(e: any, at: Vector3, n: number, color: Color3, speed: number, size: number?)
	local s = size or 1
	for _ = 1, n do
		local k = s * (0.6 + rnd() * 0.9)
		local dir = V3(rnd() * 2 - 1, 0.3 + rnd() * 1.1, rnd() * 2 - 1).Unit
		local size3 = V3(k * (0.3 + rnd() * 0.3), k * (0.9 + rnd() * 0.7), k * (0.5 + rnd() * 0.5))
		e:toss(e:shard(size3, CFrame.new(at + dir * s) * CFrame.Angles(rnd() * 6, rnd() * 6, 0), color:Lerp(WHITE, rnd() * 0.35)), dir * speed * (0.6 + rnd() * 0.7))
	end
	local here = STAGE * CFrame.new(at)
	Fx.burst(here, n, { color = color, color2 = WHITE, size = s * 2.6, life = 0.8, speed = speed, tex = Art.star, glow = 1 })
	Fx.burst(here, math.ceil(n * 0.7), { color = color:Lerp(WHITE, 0.4), color2 = WHITE, size = s * 1.1, life = 1.1, speed = speed * 1.3, gravity = 14, tex = Art.glow, glow = 1 })
	Fx.burst(here, math.ceil(n * 0.3), { color = color:Lerp(WHITE, 0.65), size = s * 3, life = 0.9, speed = speed * 0.45, smoke = true, tex = Art.smoke })
end

-- Кольцо по полу от удара.
function Show.wave(e: any, at: number, color: Color3, r: number, from: Vector3?)
	local p, g = HatchWorld.plane(V2(1, 1), e.props)
	local pic = HatchWorld.pic(g, Art.ring, color)
	p.CFrame = STAGE * CFrame.new((from or Vector3.zero) + V3(0, 0.3, 0)) * CFrame.Angles(math.pi / 2, 0, 0)
	e:live(function(t: number)
		local u = math.clamp((t - at) / 0.7, 0, 1)
		local d = 1 + r * 2.6 * (1 - (1 - u) ^ 2)
		p.Size = V3(d, d, 0.05)
		pic.ImageTransparency = if u <= 0 or u >= 1 then 1 else u * u
	end)
	e:cue(at, function()
		-- Пыль от удара расходится по полу.
		local dust = Make.anchor(STAGE * CFrame.new((from or Vector3.zero) + V3(0, 0.6, 0)), e.props)
		local puff = Make.emitter(dust, { color = color:Lerp(WHITE, 0.55), size = r * 0.16, life = 1, speed = r * 1.6, spread = 180, smoke = true, drag = 3, tex = Art.smoke })
		puff.SpreadAngle = V2(180, 4)
		puff.EmissionDirection = Enum.NormalId.Front
		puff:Emit(18)
	end)
end

function Show.boom(_e: any, power: number, sound: string?, pitch: number?)
	Fx.shake(power)
	if sound then
		Sound.play(sound, pitch)
	end
end

function Show.glow(e: any, at: Vector3, color: Color3, range: number, power: number): PointLight
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, power, false
	local spot = Make.anchor(STAGE * CFrame.new(at), e.props)
	light.Parent = spot
	return light
end

-- Пятно мягкого света лицом к камере.
function Show.orb(e: any, art: string, color: Color3, size: number): any
	local p = Make.anchor(STAGE * HIDE, e.props)
	HatchWorld.sprite(p, art, color, size)
	return p
end

function Show.puff(_e: any, orb: BasePart, size: number)
	HatchWorld.size(orb, size)
end

-- Треугольная пластина из двух клиньев: { деталь, её место }.
function Show.tri(e: any, a: Vector3, b: Vector3, c: Vector3, thick: number, color: Color3): { any }
	local ab, ac, bc = b - a, c - a, c - b
	-- Высота падает на самую длинную сторону.
	if ab.Magnitude >= ac.Magnitude and ab.Magnitude >= bc.Magnitude then
		a, c = c, a
	elseif ac.Magnitude >= ab.Magnitude and ac.Magnitude >= bc.Magnitude then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local high = math.abs(ab:Dot(up))
	local out = {}
	for i, side in { ab, ac } do
		local sign = if i == 1 then 1 else -1
		local size = V3(thick, high, math.abs(side:Dot(back)))
		local at = CFrame.fromMatrix(a + side / 2, right * sign, up, back * sign)
		local p = Instance.new("WedgePart")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Size, p.CFrame = Enum.Material.Neon, color, size, STAGE * at
		p.Parent = e.props
		out[i] = { p, at }
	end
	return out
end

-- Полоса мягкого света от a до b. show(насколько видно).
function Show.beam(e: any, a: Vector3, b: Vector3, color: Color3, wide: number): (number) -> ()
	local s = HatchWorld.shaft(e, color, e.props)
	s.beam.Width0, s.beam.Width1, s.beam.LightEmission = wide, wide, 1
	e:put(s.top, CFrame.new(a))
	e:put(s.foot, CFrame.new(b))
	return function(k: number)
		s.beam.Transparency = NumberSequence.new(1 - math.clamp(k, 0, 1))
	end
end

-- Картинка, лежащая в плоскости: put ставит, size меняет размер.
function Show.film(e: any, art: string, color: Color3): (Part, ImageLabel)
	local p, g = HatchWorld.plane(V2(1, 1), e.props)
	return p, HatchWorld.pic(g, Art[art], color)
end

-- Свет мира: сейчас value, в момент at становится next.
function Show.mood(e: any, value: number, next: number, at: number)
	e.world.want, e.world.light = value, value
	HatchWorld.paint(e.world)
	e:live(function(t: number)
		if t >= at and not e.named then
			e.world.want = next
		end
	end)
end

function Show.flash(_e: any, color: Color3)
	Hud.flash(color:ToHex())
end

-- Идёт или прыгает по точкам { время, место, высота прыжка }. Морда по ходу, в конце к камере.
function Show.walk(e: any, t: number, dt: number, path: { any }): (CFrame, string, number)
	local from = path[1]
	local pos, mood, speed, yaw = from[2], "idle", 0, 0
	for i = 2, #path do
		local to = path[i]
		pos = to[2]
		if t < to[1] then
			local u = math.clamp((t - from[1]) / (to[1] - from[1]), 0, 1)
			local move, high = to[2] - from[2], to[3] or 0
			pos = from[2] + move * u + V3(0, high * 4 * u * (1 - u), 0)
			speed = move.Magnitude / (to[1] - from[1])
			mood = if high > 0 then "air" elseif speed > 1 then "run" else "idle"
			yaw = if math.abs(move.X) + math.abs(move.Z) > 0.5 then math.atan2(-move.X, -move.Z) else e.yaw or 0
			break
		end
		from = to
	end
	local now = e.yaw or yaw
	e.yaw = now + ((yaw - now + math.pi) % (math.pi * 2) - math.pi) * (1 - math.exp(-dt * 13))
	return CFrame.new(pos) * CFrame.Angles(0, e.yaw, 0), mood, speed
end

---------------------------------------------------------------------------
-- Помост
---------------------------------------------------------------------------
local function build(r: any): any
	local pet = PetData.pets[r.s]
	local egg = if r.egg then Eggs.eggs[r.egg] else nil
	local index = if egg then math.max(1, egg.zone) else THEME[r.s] or pet.zone
	local zone = Zones.list[index]
	local tier = if r.g then PetData.TIER[r.g] else nil
	local rise = tier ~= nil and (r.egg ~= nil or r.wild == true) -- после слияния ступень уже была
	local rig = Party.petRig(r.s, r.m, REACH[pet.rarity], nil, if rise then nil else r.g)
	local rare = Color3.fromHex(PetData.RARITY[pet.rarity].color)
	local full = rig.full or rig.size
	local act = Entrances[r.s]
	local e: any = setmetatable({
		r = r, pet = pet, egg = egg, zone = zone, rig = rig, act = act, time = act.time, tint = if tier then Color3.fromHex(tier.color) else rare, rare = rare, tier = tier, rise = rise,
		show = math.max(pet.rarity, if tier then math.min(5, 3 + tier.order // 2) else 0), rainbow = if tier then tier.id == "eternal" else pet.rarity == 5,
		tall = full.Y, wide = full.X, long = full.Z, size = rig.height, clock = 0, t = 0, phase = "egg", hits = 0, idle = 0, kick = 0,
		stage = STAGE, lives = {}, cues = {}, fly = {}, turn = {}, eye = Vector3.zero, spot = Vector3.zero, done = false,
	}, Show)
	e.folder = Instance.new("Folder")
	e.folder.Name = "Hatch"
	e.props = e.folder
	local dark = zone.edge:Lerp(zone.sky, 0.4):Lerp(BLACK, 0.74)
	e.dark = dark
	local R = math.clamp(math.max(full.X * 0.6, full.Z * 0.62), 11, 24)
	e.R = R
	-- Пригорок мира: верх ровный, бока уходят в туман.
	e:disc(R, 3, CFrame.new(0, -1.5, 0), zone.ground)
	-- Расстояние, с которого зверь целиком в верхних трёх четвертях экрана.
	local view = Env.view()
	e.far = math.max(full.Y / 0.6, full.X / (0.82 * view.X / view.Y)) / 0.728 + full.Z * 0.3
	-- Летающие парят выше помоста и машут крыльями.
	e.up = if rig.gait == "fly" then full.Y * 0.1 else 0
	e.far *= (if rig.gait == "fly" then 1.16 else 1) * (act.far or 1)
	e.fit = Framing[r.s] or { 0, 0, 1 }
	e.unit = 2 * math.tan(math.rad(20)) * e.far * HERO[3] -- высота экрана в studs там, где стоит зверь
	-- Мир зверя по бокам последнего кадра, целиком в экране: середина за спиной и ногами свободна.
	local yaw = act.hero or HERO[1]
	local turn, dist = CFrame.Angles(0, -yaw, 0), e.far * e.fit[3] * HERO[3]
	for i, f in { -0.72, 0.72, -1.7, 1.7 } do
		local id = zone.id .. "_" .. ({ "a", "b", "c", "a" })[i]
		local back = R * 0.55 + 9 + i % 2 * 3
		local wide = math.tan(math.rad(20)) * math.max(view.X / view.Y, 1.2)
		e:prop(id, Rig.tall(id) * math.clamp(R / 17, 0.7, 1.15), turn * CFrame.new(f * wide * (dist + back), -0.75, back) * CFrame.Angles(0, i * 1.7, 0))
	end
	e.world = HatchWorld.new(e, zone.id, e.folder)
	e.folder.Parent = Rig.root
	e.props = Instance.new("Folder")
	e.props.Parent = e.folder
	rig:place(STAGE * HIDE)
	return e
end

---------------------------------------------------------------------------
-- Яйцо
---------------------------------------------------------------------------
local EGG = 7 -- рост яйца на сцене
local function lay(e: any)
	e.shell = Rig.new(e.r.egg, EGG)
	e.nest = e:prop("nest", 3, CFrame.new(0, 0, 0))
	e.need = math.clamp(e.pet.rarity + 2, 3, 6) + (if e.rise then 1 else 0) -- чем реже зверь, тем крепче скорлупа
	e.light = e:glow(V3(0, 4, 0), WHITE, 22, 0)
	e.cracks = {}
end

-- Точка на скорлупе: a вокруг, y по высоте от 0 до 1.
local function skin(e: any, a: number, y: number): Vector3
	local k = EGG * 0.365 * math.sqrt(math.max(0.05, 1 - ((y - 0.37) / 0.5) ^ 2))
	return V3(math.sin(a) * k, y * EGG, -math.cos(a) * k)
end

-- Удар по скорлупе: новая светящаяся трещина. Свет поднимается по цветам редкости.
local function knock(e: any)
	e.hits += 1
	e.idle, e.kick = 0, 1
	local last = e.hits >= e.need
	local color = if last and e.rise then e.tint else Color3.fromHex(PetData.RARITY[math.clamp(math.ceil(e.hits / e.need * e.pet.rarity), 1, 5)].color)
	e.light.Color, e.light.Brightness = color, 0.45 + 0.75 * e.hits / e.need
	local a, y = -1.3 + e.hits * 0.5 + rnd() * 0.3, 0.28 + rnd() * 0.15
	local from = skin(e, a, y)
	for i = 1, 7 do
		a += (if i % 2 == 0 then -1 else 1) * (0.1 + rnd() * 0.2) + 0.05
		y += 0.05 + rnd() * 0.03
		local to = skin(e, a, y)
		local mid, way = (from + to) / 2, to - from
		local bar = e:box(V3(0.17, 0.5, way.Magnitude + 0.1), CFrame.identity, color, true)
		table.insert(e.cracks, { p = bar, at = CFrame.lookAt(mid, to, mid * V3(1, 0, 1)) })
		from = to
	end
	for _, c in e.cracks do
		c.p.Color = color
	end
	e:burst(skin(e, rnd() * 2 - 1, 0.6), 5, Color3.fromHex(e.egg.shell), 16, 0.5)
	Sound.play("crack", 0.85 + e.hits * 0.09)
	Fx.shake(0.5 + e.hits * 0.3)
end

local function crumble(e: any)
	-- Скорлупа разлетается пластинами.
	local main, spot = Color3.fromHex(e.egg.shell), Color3.fromHex(e.egg.spot)
	for i = 1, 36 do
		local at = skin(e, i * 2.4, (i - 0.5) / 40)
		local out = (at - V3(0, EGG * 0.45, 0)).Unit
		local k = 0.7 + rnd() * 1.1
		local turn = CFrame.Angles(0, 0, rnd() * 6) * CFrame.Angles(0, math.pi / 2, 0) -- треугольная пластина плашмя к скорлупе
		e:toss(Make.wedge(V3(0.28, k * 1.3, k), STAGE * CFrame.lookAt(at, at + out) * turn, if i % 3 == 0 then spot else main, e.props), out * (26 + rnd() * 16) + V3(0, 16, 0))
	end
	Fx.burst(STAGE * CFrame.new(0, 4, 0), 30, { color = main, color2 = e.tint, size = 2.4, life = 0.8, speed = 40 })
	e.shell:destroy()
	for _, c in e.cracks do
		c.p:Destroy()
	end
	e.shell, e.cracks = nil, {}
	e.light.Brightness = 0
	Sound.play("hatch")
	Fx.shake(2)
end

-- Легендарный зверь, секретный или со ступенью: яйцо поднимается, раскручивается, из трещин бьют лучи.
local CHARGE = 1.7
local function charge(e: any)
	e.phase, e.t = "charge", 0
	e.shafts = {}
	for i = 1, 9 do
		local s = HatchWorld.shaft(e, if i % 3 == 0 then WHITE else e.tint, e.props)
		s.beam.Width0, s.beam.Width1 = 0.5, 4.5
		s.dir = CFrame.Angles(0, i * 2.4, 0) * CFrame.Angles(-0.9 + i % 4 * 0.6, 0, 0)
		e.shafts[i] = s
	end
	e.core = e:orb("glow", e.tint, 1)
	e.world.want = 0.22
	Sound.play("zone", 1.3)
end
local function charging(e: any, dt: number)
	e.t += dt
	local u = e.t / CHARGE
	e.spin = (e.spin or 0) + dt * (2 + 26 * u * u)
	local shake = 0.05 + 0.1 * u
	local at = CFrame.new(rnd() * shake, 1 + 2.4 * soft(u * 1.3), rnd() * shake) * CFrame.Angles(0, e.spin, math.sin(e.t * 40) * 0.05)
	e.shell:place(STAGE * at)
	for _, c in e.cracks do
		c.p.CFrame = STAGE * at * c.at
	end
	local mid = at * CFrame.new(0, EGG * 0.45, 0)
	for i, s in e.shafts do
		local on = soft(u * 2.4 - i * 0.16)
		e:put(s.top, mid)
		e:put(s.foot, mid * s.dir * CFrame.new(0, 0, -(6 + 22 * on)))
		s.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - on * 0.85), NumberSequenceKeypoint.new(1, 1) })
	end
	e:put(e.core, mid)
	HatchWorld.size(e.core, EGG * (0.6 + 2.4 * u * u))
	e.light.Color, e.light.Brightness = e.tint, 1.2 + 1.8 * u
	e.kick = 0.6 * u
	Fx.shake(0.25 + 1.1 * u)
end
local function discharge(e: any)
	for _, s in e.shafts do
		s.top:Destroy()
		s.foot:Destroy()
	end
	e.core:Destroy()
	e.kick = 0
end

---------------------------------------------------------------------------
-- Имя и редкость
---------------------------------------------------------------------------
local function caption(e: any)
	local r, pet = e.r, e.pet
	local rarity = PetData.RARITY[pet.rarity]
	local f = Ui.box(e.back, UDim2.fromScale(0.5, if e.tier then 0.8 else 0.87), UDim2.fromOffset(1160, if e.tier then 230 else 190), V2(0.5, 0.5))
	local name = (if r.m ~= "normal" then L.name(PetData.MUTATION[r.m]) .. " " else "") .. L.name(pet)
	local px = Ui.fitpx(name, 760, 66, true)
	local _, wide = Ui.title(f, name, UDim2.fromScale(0.5, 0), px, V2(0.5, 0))
	-- Бирки под именем: ступень, редкость, сила. Под ними, что умеет ступень.
	local rank, pulls = L.name(rarity), L.t("pulls", L.num(PetData.power(r.s, r.m, r.x, r.g)))
	local row: { { any } } = { { rank, Ui.RANK[pet.rarity], -3 }, { pulls, Ui.INK, 2 } }
	if e.tier then
		table.insert(row, 1, { L.name(e.tier), Ui.TIER[e.tier.id], 2 })
	end
	local total = -12
	for _, one in row do
		one[4] = Ui.wide(one[1], 30) + 42
		total += one[4] + 12
	end
	local x = -total / 2
	for _, one in row do
		Ui.tag(f, one[1], UDim2.new(0.5, x + one[4] / 2, 0, 112), 30, one[2], V2(0.5, 0.5), one[3])
		x += one[4] + 12
	end
	if e.tier then
		-- Сила и умения: картинка, название и что оно делает. Выскакивают по одному.
		local skills = Skills.of(e.tier.id)
		local wide = math.min(236, 1150 / #skills)
		for i, skill in skills do
			local plate = Ui.panel(f, UDim2.new(0.5, (i - (#skills + 1) / 2) * wide, 0, 184), UDim2.fromOffset(wide - 12, 76), Ui.INK, V2(0.5, 0.5), "card")
			Ui.sticker(plate, skill.pic, UDim2.new(0, 28, 0.5, -3), UDim2.fromOffset(70, 70)).Rotation = -6
			Ui.text(plate, skill.name, UDim2.fromOffset(68, 7), UDim2.new(1, -76, 0, 26), Ui.fitpx(skill.name, wide - 84, 21, true), { align = Enum.TextXAlignment.Left, color = Ui.C.yellow })
			Ui.text(plate, skill.text, UDim2.fromOffset(68, 31), UDim2.new(1, -76, 0, 36), 14, { align = Enum.TextXAlignment.Left, wrap = true })
			local pop = Ui.scale(plate, if Env.test then 1 else 0.01)
			task.delay(0.3 + i * 0.14, function()
				Ui.tween(pop, 0.3, { Scale = 1 })
			end)
		end
	end
	if r.new then
		Ui.tag(f, L.t("new"), UDim2.new(0.5, wide / 2 + 18, 0, 20), 26, Ui.C.red, V2(0, 0.5), 6)
	end
	if r.wild then
		Ui.tag(f, L.t("caught_wild"), UDim2.new(0.5, -wide / 2 - 18, 0, 20), 26, Ui.C.green, V2(1, 0.5), -5)
	end
	local scale = Ui.scale(f, if Env.test then 1 else 0.5)
	Ui.tween(scale, 0.35, { Scale = 1 })
	Sound.play(if pet.rarity >= 4 then "win" else "hatch")
end

---------------------------------------------------------------------------
-- Кадр
---------------------------------------------------------------------------
local function camera(e: any, dt: number)
	local cam = Env.camera()
	local yaw, high, far, look
	local spot = Vector3.zero
	if e.phase == "egg" or e.phase == "empty" or e.phase == "charge" then
		local near = 21 - math.min(e.hits, 6) * 0.9 - e.kick * 1.2 + (if e.phase == "charge" then 5 * soft(e.t / CHARGE) else 0)
		yaw, high, far, look = 0.3 + 0.12 * math.sin(e.clock * 0.7), 5.4, near, 2.7
		if e.phase == "empty" then
			far, high = 15, 7.5
			look = 1.4
		elseif e.phase == "charge" then
			look += 2 * soft(e.t / CHARGE)
		end
		e.tight = if e.phase == "empty" then e.tight or 0 else 0
	else
		local keys = e.act.cam
		local last = { e.time, e.act.hero or HERO[1], HERO[2], HERO[3], HERO[4] }
		local a, b = keys[1], keys[1]
		for i = 1, #keys + 1 do
			local k = keys[i] or last
			b = k
			if e.t < k[1] then
				break
			end
			a = k
		end
		local u = if b[6] or a == b then 0 else soft((e.t - a[1]) / (b[1] - a[1])) -- шестым в ключе true: склейка, а не проезд
		local drift = math.max(0, e.t - e.time)
		yaw = a[2] + (b[2] - a[2]) * u + 0.16 * math.sin(drift * 0.45)
		high, far, look = (a[3] + (b[3] - a[3]) * u) * e.tall, (a[4] + (b[4] - a[4]) * u) * e.far, (a[5] + (b[5] - a[5]) * u) * e.tall - e.far * 0.055 + e.up
		-- К последнему кадру зверь целиком в экране: поправка измерена по картинке.
		local fit = soft((e.t - e.time + 0.8) / 0.8)
		far *= 1 + (e.fit[3] - 1) * fit
		look += e.fit[2] * e.unit * fit
		high += e.fit[2] * e.unit * fit
		-- Взгляд тянется за зверем.
		local p = e.here or Vector3.zero
		spot = V3(p.X, math.max(0, p.Y), p.Z) * 0.45
		if e.up_ then
			far *= e.up_.zoom
			yaw += e.up_.swing
		end
		if a ~= e.lastKey and a[6] then
			e.spot = spot
		end
		e.lastKey = a
	end
	e.spot = e.spot:Lerp(spot, 1 - math.exp(-dt * 7))
	local pos = V3(math.sin(yaw) * far, high, -math.cos(yaw) * far) + e.spot * 0.5
	local to = V3(0, look, 0) + e.spot
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(STAGE * pos, STAGE * to) * Fx.shakeOffset(dt)
end

local function start(e: any)
	e.phase, e.t = "act", 0
	e.world.want = 0.97
	if e.nest then
		e.nest:Destroy()
	end
	e.play = e.act.play(e)
end

function Show.step(e: any, dt: number)
	e.clock += dt
	e.kick *= math.exp(-dt * 5)
	for i = #e.fly, 1, -1 do
		local s = e.fly[i]
		if e.clock > s.die then
			s.p:Destroy()
			table.remove(e.fly, i)
		else
			s.v -= V3(0, 75 * dt, 0)
			s.p.CFrame = (s.p.CFrame + STAGE:VectorToWorldSpace(s.v) * dt) * CFrame.Angles(s.spin.X * dt, s.spin.Y * dt, 0)
		end
	end
	if e.phase == "egg" then
		e.idle += dt
		-- Яйцо ждёт нажатий, само не трескается. Надпись дышит, чтобы её заметили.
		e.hint.UIScale.Scale = 1 + 0.06 * math.max(0, math.sin(e.clock * 5))
		local t = e.clock
		local at = CFrame.new(0, 1 + e.kick * 0.9, 0) * CFrame.Angles(math.sin(t * 27) * 0.12 * e.kick, 0, math.sin(t * 34) * 0.3 * e.kick + math.sin(t * 5) * 0.05)
		e.shell:place(STAGE * at)
		for _, c in e.cracks do
			c.p.CFrame = STAGE * at * c.at
		end
		if e.hits >= e.need and e.idle > 0.28 then
			e.hint.Visible = false
			if e.pet.rarity >= 4 or e.rise then
				charge(e)
			else
				crumble(e)
				e:flash(WHITE)
				start(e)
			end
		end
	elseif e.phase == "charge" then
		charging(e, dt)
		if e.t >= CHARGE then
			discharge(e)
			crumble(e)
			if e.pet.rarity == 5 then
				-- Обманка: свет погас, гнездо пустое.
				e.phase, e.t = "empty", 0
			else
				e:flash(e.tint)
				start(e)
			end
		end
	elseif e.phase == "empty" then
		e.t += dt
		if e.t > 1.5 then
			e:flash(e.tint)
			start(e)
		end
	else
		-- Зверь встал. Выпала ступень: часы появления стоят, пока идёт её сцена.
		if e.rise and e.t + dt >= e.time then
			e.t = e.time
			e.up_ = e.up_ or Ascend.begin(e, e.tier.id)
		else
			e.t += dt
		end
		local t = e.t
		for i = #e.cues, 1, -1 do
			local c = e.cues[i]
			if c.at <= t then
				table.remove(e.cues, i)
				c.fn()
			end
		end
		for _, fn in e.lives do
			fn(t, dt)
		end
		local at, mood, speed, still = e.play(t, dt)
		if at then
			-- Зверь встаёт серединой против камеры: у рогатых и хвостатых она не там, где лапы.
			local yaw = e.act.hero or HERO[1]
			at = CFrame.new(V3(-math.cos(yaw), 0, -math.sin(yaw)) * e.fit[1] * e.unit * soft((t - e.time + 0.8) / 0.8)) * at
			e.here = at.Position
			if t > e.time + (if mood == "roar" then 2 else 1.4) then
				mood = "idle"
			end
			if e.up_ then
				local move, does, over = e.up_.step(dt)
				at = move * at
				e.here = at.Position
				mood, speed, still = does, 0, false
				if over then
					e.up_, e.rise = nil, false
				end
			end
			Animator.step(e.rig, if still then 0 else dt, STAGE * at, mood, speed or 0)
		else
			e.rig:place(STAGE * HIDE)
		end
		e.skip.frame.Visible = not e.named and e.t > 0.6
		if t >= e.time and not e.rise and not e.named then
			e.named = true
			e.skip.frame.Visible = false
			HatchWorld.reveal(e.world)
			caption(e)
		end
		-- Закрывается тоже нажатием, не раньше чем имя прочли.
		e.more.Visible = e.named == true and t > e.time + MORE
	end
	camera(e, dt)
	HatchWorld.step(e.world, dt)
end

-- Нажатие стучит по яйцу, а в самом конце закрывает сцену. Появление обрывает только своя кнопка.
function Show.tap(e: any)
	if e.phase == "egg" then
		if e.hits < e.need then
			knock(e)
		end
	elseif e.named and e.t > e.time + MORE then
		e.done = true
	end
end
function Show.hurry(e: any)
	if e.phase ~= "act" or e.named then
		return
	end
	table.clear(e.cues)
	e.t = e.time
	if e.rise then
		e.up_ = e.up_ or Ascend.begin(e, e.tier.id)
		e.up_.skip()
		e.up_, e.rise = nil, false
	end
end

function Show.destroy(e: any)
	World.gloom = 0
	e.folder:Destroy()
	e.rig:destroy()
	if e.shell then
		e.shell:destroy()
	end
	e.back:Destroy()
end

local layer: Frame? = nil
function Hatch.begin(r: any): any
	local parent = layer or Ui.screen("Hatch", 8)
	layer = parent
	local e = build(r)
	e.back = Ui.new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false }, parent)
	e.back.Activated:Connect(function()
		e:tap()
	end)
	e.skip = Ui.button(e.back, L.t("skip"), UDim2.new(1, -24, 0, 24), UDim2.fromOffset(150, 54), Ui.C.slate, function()
		e:hurry()
	end, { anchor = V2(1, 0), px = 24 })
	e.more = Ui.text(e.back, L.t("tap_close"), UDim2.new(0.5, 0, 1, -8), UDim2.fromOffset(600, 30), 22, { anchor = V2(0.5, 1), over = true })
	e.skip.frame.Visible, e.more.Visible = false, false
	if e.egg then
		lay(e)
		e.hint = Ui.tag(e.back, L.t("crack"), UDim2.fromScale(0.5, 0.88), 38, Ui.C.yellow, V2(0.5, 0.5), -2)
		Ui.scale(e.hint, 1)
	else
		start(e)
	end
	return e
end

---------------------------------------------------------------------------
-- Очередь
---------------------------------------------------------------------------
local busy = false
local queue: { any } = {}
local KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true }

-- Нажатие по текущей сцене, как пальцем.
local scene: any = nil
function Hatch.tap()
	if scene then
		scene:tap()
	end
end

function Hatch.show(result: any)
	table.insert(queue, result)
	if busy then
		return
	end
	busy = true
	while not Hud.home() do
		task.wait(0.2) -- ответ сервера пришёл уже в заезде: сцена подождёт возвращения
	end
	-- Остальной интерфейс прячется: он закрыл бы сцену, а сообщение сервера выдало бы зверя раньше времени.
	local was = Hud.quiet(true)
	local hidden = {}
	for _, gui in Env.gui:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "Hatch" and gui.Name ~= "Cover" then
			gui.Enabled = false
			table.insert(hidden, gui)
		end
	end
	local cam = Env.camera()
	local fov, at = cam.FieldOfView, cam.CFrame
	World.indoors = true
	-- Игрок стоит: клавиши движения и пробел сейчас стучат по яйцу, а не ведут его к воротам.
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
	end
	local e: any
	local keys = UserInputService.InputBegan:Connect(function(input: InputObject)
		if e and KEYS[input.KeyCode] then
			e:tap()
		elseif e and input.KeyCode == Enum.KeyCode.ButtonY then
			e:hurry()
		end
	end)
	while #queue > 0 do
		e = Hatch.begin(table.remove(queue, 1))
		scene = e
		-- Ошибка в одной сцене не должна оставить игрока без камеры и кнопок.
		local ok, err = pcall(function()
			while not e.done do
				e:step(math.min(task.wait(), 0.1))
			end
		end)
		if not ok then
			warn(err)
		end
		e:destroy()
	end
	keys:Disconnect()
	scene = nil
	World.indoors = false
	if root then
		root.Anchored = false
	end
	-- Сцена бывает только в лагере, там камера всегда у игрока. Прежний режим не возвращаем: его мог держать показ места из обучения.
	cam.CameraType, cam.FieldOfView, cam.CFrame = Enum.CameraType.Custom, fov, at
	for _, gui in hidden do
		gui.Enabled = true
	end
	Hud.quiet(was)
	busy = false
end

return Hatch
