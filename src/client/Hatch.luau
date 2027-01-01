--!strict
-- Вылупление: отдельная сцена высоко над миром. Яйцо трескается только от нажатий, потом зверь появляется по-своему (Entrances) и встаёт мордой к игроку.
-- Выпала ступень: до имени идёт ещё одна сцена (Ascend). Само ничего не начинается и не закрывается, случайное нажатие появление не обрывает.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Balance = require(Shared:WaitForChild("Balance"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Goods = require(script.Parent.Goods)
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
local HatchEgg = require(script.Parent.HatchEgg)
local HatchCam = require(script.Parent.HatchCam)
local Acting = require(script.Parent.Acting)
local Ascend = require(script.Parent.Ascend)
local Relic = require(script.Parent.Relic)
local Art = require(script.Parent.Art)
local Loading = require(game:GetService("ReplicatedFirst"):WaitForChild("First"):WaitForChild("Loading"))
local MODELS = ReplicatedStorage:WaitForChild("Models")

local Hatch = {}
local STAGE = CFrame.new(0, 2000, 4000) * CFrame.Angles(0, math.pi, 0) -- -Z сцены смотрит на солнце: там стоит камера
local REACH = { 7.5, 9.5, 12.5, 16, 21 } -- рост зверя на сцене по редкости
local THEME: { [string]: number } = { storm_wolf = 2, phoenix = 6, shatter_bull = 6, hoop_cobra = 4, prism_ceratops = 3, yeti_king = 1, celestial_qilin = 5, void_tarasque = 8, walrus_pup = 1 } -- мир зверей не из обычных яиц
local Framing = require(script.Parent.HatchFraming)
local HERO = HatchCam.HERO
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
Hatch.Show, Hatch.STAGE = Show, STAGE -- приёмами сцены пользуется и Reborn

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
	if e.phase == "act" then
		-- На зрителя осколок почти не летит: у объектива он закрыл бы полэкрана.
		local to = (STAGE:PointToObjectSpace(Env.camera().CFrame.Position) - STAGE:PointToObjectSpace(p.Position)).Unit
		v -= to * math.max(0, v:Dot(to)) * 0.8
	end
	table.insert(e.fly, { p = p, v = v, spin = V3(rnd() * 14 - 7, rnd() * 14 - 7, 0), die = e.clock + 1.3 + rnd() * 0.5 })
end

-- Осколки во все стороны из точки. few: залп частиц один, для частых мелких взрывов (на телефон не больше 14 источников разом).
function Show.burst(e: any, at: Vector3, n: number, color: Color3, speed: number, size: number?, few: boolean?)
	local s = size or 1
	for _ = 1, n do
		local k = s * (0.6 + rnd() * 0.9)
		local dir = V3(rnd() * 2 - 1, 0.3 + rnd() * 1.1, rnd() * 2 - 1).Unit
		local size3 = V3(k * (0.3 + rnd() * 0.3), k * (0.9 + rnd() * 0.7), k * (0.5 + rnd() * 0.5))
		e:toss(e:shard(size3, CFrame.new(at + dir * s) * CFrame.Angles(rnd() * 6, rnd() * 6, 0), color:Lerp(WHITE, rnd() * 0.35)), dir * speed * (0.6 + rnd() * 0.7))
	end
	local here = STAGE * CFrame.new(at)
	Fx.burst(here, n, { color = color, color2 = WHITE, size = s * 2.6, life = 0.8, speed = speed, tex = Art.star, glow = 1 })
	if few then
		return
	end
	Fx.burst(here, math.ceil(n * 0.7), { color = color:Lerp(WHITE, 0.4), color2 = WHITE, size = s * 1.1, life = 1.1, speed = speed * 1.3, gravity = 14, tex = Art.glow, glow = 1 })
	Fx.burst(here, math.ceil(n * 0.3), { color = color:Lerp(WHITE, 0.65), size = s * 3, life = 0.9, speed = speed * 0.45, smoke = true, tex = Art.smoke })
end

-- Пыль от удара: расходится по полу во все стороны.
function Show.dust(e: any, color: Color3, r: number, from: Vector3?)
	local dust = Make.anchor(STAGE * CFrame.new((from or Vector3.zero) + V3(0, 0.6, 0)), e.props)
	local puff = Make.emitter(dust, { color = color:Lerp(WHITE, 0.55), size = r * 0.16, life = 1, speed = r * 1.6, spread = 180, smoke = true, drag = 3, tex = Art.smoke })
	puff.SpreadAngle = V2(180, 4)
	puff.EmissionDirection = Enum.NormalId.Front
	puff:Emit(18)
end
function Show.wave(e: any, at: number, color: Color3, r: number, from: Vector3?)
	e:cue(at, function()
		Show.dust(e, color, r, from)
	end)
end

function Show.boom(e: any, power: number, sound: string?, pitch: number?)
	Fx.shake(power)
	if (sound == "roar" or sound == "wild") and e.rig then -- зверь кричит своим голосом
		e.cried = e.t
		Sound.voice(e.rig.id, if sound == "roar" then "big" else "call")
	elseif sound then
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

-- Размер зверя против его роста на сцене. Родился маленьким, вырос в броске.
function Show.scale(e: any, k: number)
	if math.abs(k - e.scaled) > 0.004 or (k == 1 and e.scaled ~= 1) then
		e.rig:resize(k / e.scaled)
		e.scaled = k
	end
end

-- Игра телом: движение name начинается в момент at и длится time. Возвращает секунду удара. Список движений в Acting.
function Show.act_(e: any, name: string, at: number, time: number, k: number?, dir: number?): number
	return Acting.add(e.body, name, at, time, k, dir)
end
-- Ключи позы { { секунда, { neck = 0.2, ... } } }.
function Show.pose(e: any, keys: { Acting.Key })
	e.body.keys = keys
end
-- Путь зверя. Возвращает готовый play появления: born и grown, когда он растёт от скорлупы до полного роста.
function Show.path(e: any, stops: { Acting.Stop }, born: number, grown: number, warm: { number }?): (number, number) -> (CFrame, string, number)
	local where = Acting.path(stops)
	local from = e.scaled
	return function(t: number, _dt: number): (CFrame, string, number)
		local u = math.clamp((t - born) / (grown - born), 0, 1)
		local base = from
		if warm then -- { с, до, размер }: подрос ещё в чаше
			base += (warm[3] - from) * soft((t - warm[1]) / (warm[2] - warm[1]))
		end
		e:scale(base + (1 - base) * (1 - (1 - u) ^ 2.2))
		e.body.t = t
		return Acting.follow(e.body, e.rig.anim, where(t))
	end
end

-- Лапа встала: пыль и звук по весу. Мелкие ступают неслышно.
function Show.step_(e: any, at: Vector3, power: number)
	local heavy = e.tall / 18
	if e.t > e.time + 0.5 or power * heavy < 0.25 then
		return
	end
	local k = math.min(1.6, power * heavy)
	e:puff_(at, 2 + 4 * k, 0.7 + 1.5 * k, 5 + 8 * k)
	Sound.play("step", 1.25 - 0.4 * math.min(1, heavy), 0.35 * k)
	Fx.shake(0.32 * k)
end
-- Облачко мира у пола.
function Show.puff_(e: any, at: Vector3, n: number, size: number, speed: number, color: Color3?)
	Fx.burst(STAGE * CFrame.new(at.X, at.Y + size * 0.25, at.Z), math.ceil(n), { color = color or e.zone.ground:Lerp(WHITE, 0.6), size = size, life = 0.85, speed = speed, smoke = true, drag = 2.5, tex = Art.smoke })
end
-- Комья земли или снега из-под лап в сторону dir.
function Show.spray(e: any, at: Vector3, dir: Vector3, n: number, size: number)
	for _ = 1, n do
		local s = size * (0.35 + rnd() * 0.65)
		local v = dir * (0.6 + rnd() * 0.8) + V3(rnd() - 0.5, 0.35 + rnd() * 0.5, rnd() - 0.5) * dir.Magnitude * 0.6
		e:toss(e:shard(V3(s, s * 0.8, s), CFrame.new(at + V3(rnd() - 0.5, 0.2, rnd() - 0.5) * size * 2) * CFrame.Angles(rnd() * 6, rnd() * 6, 0), e.zone.ground:Lerp(WHITE, 0.3 + rnd() * 0.4)), v)
	end
end
-- Тяжёлый удар о землю: пыль по полу, комья, кусты отгибаются, камера вздрагивает.
function Show.slam(e: any, at: Vector3, power: number, sound: string?)
	local r = e.tall * 0.1
	local ring = Make.anchor(STAGE * CFrame.new(at.X, 0.5 + r * 0.2, at.Z), e.props)
	local dust = Make.emitter(ring, { color = e.zone.ground:Lerp(WHITE, 0.6), size = r * 1.5 * power ^ 0.5, life = 1.1, speed = e.tall * 1.5 * power, spread = 180, smoke = true, drag = 3.4, tex = Art.smoke })
	dust.SpreadAngle = V2(180, 5)
	dust.EmissionDirection = Enum.NormalId.Front
	dust:Emit(math.ceil(16 * power))
	game:GetService("Debris"):AddItem(ring, 1.6)
	e:puff_(at, 6 * power, r * 1.6, e.tall * 0.5 * power)
	for i = 1, math.ceil(8 * power) do
		local a = i * 2.4
		e:spray(at, V3(math.sin(a), 0, math.cos(a)) * (8 + e.tall * 0.5) * power, 1, 0.5 + e.tall * 0.02)
	end
	e:gust(at, 0.32 * power)
	Fx.shake(0.9 * power)
	Sound.play(sound or "land", 1.15 - 0.35 * math.min(1, e.tall / 20), math.min(1.2, 0.6 + 0.4 * power))
end
-- Ветер от точки: всё вокруг помоста отгибается по очереди и качается обратно.
function Show.gust(e: any, from: Vector3, power: number)
	for _, one in e.plants do
		one.at = one.at or STAGE:ToObjectSpace((one.p :: Model):GetPivot())
		local away = one.at.Position - V3(from.X, 0, from.Z)
		one.wait, one.push = away.Magnitude / 70, V3(away.X, 0, away.Z).Unit * power * (one.k or 1)
		one.v, one.x = one.v or Vector3.zero, one.x or Vector3.zero
	end
end
local function sway(e: any, dt: number)
	for _, one in e.plants do
		if not one.x then
			continue
		end
		if one.push then
			one.wait -= dt
			if one.wait <= 0 then
				one.v += one.push * 15
				one.push = nil
			end
		end
		if one.x.Magnitude + one.v.Magnitude * 0.05 > 0.004 then
			one.v += (-one.x * 90 - one.v * 4.5) * dt
			one.x += one.v * dt
			local axis = V3(one.x.Z, 0, -one.x.X)
			if axis.Magnitude > 1e-4 then
				one.p:PivotTo(STAGE * CFrame.new(one.at.Position) * CFrame.fromAxisAngle(axis.Unit, axis.Magnitude) * one.at.Rotation)
			end
		end
	end
end
-- Чаша из скорлупы разлетается.
function Show.shatter(e: any)
	HatchEgg.shatter(e)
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
		tall = full.Y, wide = full.X, long = full.Z, size = rig.height, clock = 0, t = 0, phase = "egg", hits = 0, idle = 0, kick = 0, freeze = 0,
		stage = STAGE, lives = {}, cues = {}, fly = {}, turn = {}, plants = {}, scaled = 1, eye = Vector3.zero, spot = Vector3.zero, done = false,
	}, Show)
	e.folder = Instance.new("Folder")
	e.folder.Name = "Hatch"
	e.props = e.folder
	e.stage = STAGE -- где помост в мире: частям, которые двигает не e:put
	e.relic = Relic.new(rig, { root = e.folder, burst = Fx.burst }) -- звери наборов: черепки, капюшон и колесо
	local dark = zone.edge:Lerp(zone.sky, 0.4):Lerp(BLACK, 0.74)
	e.dark = dark
	local R = math.clamp(math.max(full.X * 0.6, full.Z * 0.62) * (if act.shots then 1.9 else 1), if act.shots then 20 else 11, if act.shots then 46 else 24)
	e.R = R
	-- Пригорок мира: верх ровный, бока уходят в туман.
	e:disc(R, 3, CFrame.new(0, -1.5, 0), zone.ground)
	-- Расстояние, с которого зверь целиком в верхних трёх четвертях экрана.
	local view = Env.view()
	e.far = math.max(full.Y / 0.6, full.X / (0.82 * view.X / view.Y)) / 0.728 + full.Z * 0.3
	-- Летающие парят выше помоста и машут крыльями.
	e.up = if rig.gait == "fly" then full.Y * 0.1 else 0
	e.far *= (if rig.gait == "fly" then 1.16 else 1) * (act.far or 1)
	e.fit = if act.shots then { 0, 0, 1 } else Framing[r.s] or { 0, 0, 1 }
	e.unit = 2 * math.tan(math.rad(20)) * e.far * HERO[3] -- высота экрана в studs там, где стоит зверь
	-- Мир зверя по бокам последнего кадра, целиком в экране: середина за спиной и ногами свободна.
	local last = if act.shots then HatchCam.hero(e) else nil
	local yaw = if last then last.turn or 0 else act.hero or HERO[1]
	e.yawTo = yaw
	if last then
		e.unit = (last.see or 1.46) * e.tall
		e.far = e.unit / (2 * math.tan(math.rad(20))) / HERO[3]
	end
	local turn, dist = CFrame.Angles(0, -yaw, 0), e.far * e.fit[3] * HERO[3]
	for i, f in { -0.72, 0.72, -1.7, 1.7 } do
		local id = zone.id .. "_" .. ({ "a", "b", "c", "a" })[i]
		local back = R * 0.55 + 9 + i % 2 * 3
		local wide = math.tan(math.rad(20)) * math.max(view.X / view.Y, 1.2)
		local tree = e:prop(id, Rig.tall(id) * math.clamp(R / 17, 0.7, 1.15), turn * CFrame.new(f * wide * (dist + back), -0.75, back) * CFrame.Angles(0, i * 1.7, 0))
		table.insert(e.plants, { p = tree, k = 0.4 })
	end
	e.world = HatchWorld.new(e, zone.id, e.folder)
	e.folder.Parent = Rig.root
	e.props = Instance.new("Folder")
	e.props.Parent = e.folder
	rig:place(STAGE * HIDE)
	return e
end

---------------------------------------------------------------------------
-- Имя и редкость
---------------------------------------------------------------------------
local function caption(e: any)
	local r, pet = e.r, e.pet
	local rarity = PetData.RARITY[pet.rarity]
	local f = Ui.box(e.back, UDim2.fromScale(0.5, if e.tier then 0.8 else 0.885), UDim2.fromOffset(1160, if e.tier then 230 else 190), V2(0.5, 0.5))
	local name = (if r.m ~= "normal" then L.name(PetData.MUTATION[r.m]) .. " " else "") .. L.name(pet)
	local px = Ui.fitpx(name, 760, 66, true)
	local _, wide = Ui.title(f, name, UDim2.fromScale(0.5, 0), px, V2(0.5, 0))
	-- Бирки под именем: ступень, редкость, сила. Под ними, что умеет ступень.
	local rank, pulls = L.name(rarity), L.t("pulls", L.num(Balance.pull(r, Goods.edge(State.data))))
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
local function start(e: any)
	e.phase, e.t = "act", 0
	e.world.want = 0.97
	if e.nest and not e.act.bowl then
		e.nest:Destroy()
		e.nest = nil
	end
	e.rig.anim.act = nil
	if e.act.shots then
		e.body = Acting.new(STAGE)
		e.body.onFoot = function(_, at: Vector3, power: number)
			e:step_(at, power)
		end
	else
		e:scale(1)
	end
	e.play = e.act.play(e)
end

-- Яйца не было (поймали или слили): зверь падает комом света туда же, где стояло бы яйцо.
local FALL = 0.62
local function drop(e: any)
	e.phase, e.t = "fall", 0
	e.hits, e.need = 0, nil
	e.cub = 0.24
	e:scale(e.cub)
	e.star = { e:orb("glow", e.tint, 9), e:orb("glow", WHITE, 4.5) }
	Sound.play("zone", 1.5)
end
local function falling(e: any, dt: number)
	e.t += dt
	local u = math.clamp(e.t / FALL, 0, 1)
	local v = 1 - u * u -- издалека, из неба: виден с первого кадра и растёт, пока летит
	local at = V3(15 * v, 2.5 + 21 * v, 72 * v)
	for i, p in e.star do
		e:put(p, CFrame.new(at + V3(1, 3.4, 0.8) * (i - 1) * 0.2))
	end
	if u >= 1 then
		for _, p in e.star do
			p:Destroy()
		end
		Fx.burst(STAGE * CFrame.new(0, 2, 0), 26, { color = e.tint:Lerp(WHITE, 0.6), color2 = e.tint, size = 1.6, life = 0.7, speed = 34, gravity = 20, tex = Art.glow, glow = 1 })
		Fx.burst(STAGE * CFrame.new(0, 1, 0), 16, { color = WHITE, size = 4.4, life = 0.9, speed = 20, smoke = true, tex = Art.smoke })
		Sound.play("land", 0.8)
		Fx.shake(1.4)
		start(e)
	end
end

-- Летящий кусок в точке at (координаты помоста). Попал в конус между камерой и зверем: плавно уходит к его краю, морду не закрывает.
function Show.veer(e: any, at: Vector3, dt: number): Vector3
	if e.phase ~= "act" or not e.gap then
		return at
	end
	local cam = Env.camera().CFrame
	local p = cam:PointToObjectSpace(STAGE * at)
	local far, off = -p.Z, V2(p.X, p.Y)
	local need = far * 0.27 - off.Magnitude -- до края кадра по высоте на этой глубине 0.36
	if far < 0 or far > e.gap * 0.7 or need <= 0 then
		return at
	end
	off += (if off.Magnitude > 0.05 then off.Unit else V2(1, 0)) * math.min(need, 70 * dt)
	return (STAGE:PointToObjectSpace(cam:PointToWorldSpace(V3(off.X, off.Y, p.Z))))
end

-- Осколки летят, кусты качаются.
function Show.drift(e: any, dt: number)
	for i = #e.fly, 1, -1 do
		local s = e.fly[i]
		local far = if e.gap and e.phase == "act" then -Env.camera().CFrame:PointToObjectSpace(s.p.Position).Z else nil
		if e.clock > s.die or far and far < e.gap * 0.35 then
			s.p:Destroy()
			table.remove(e.fly, i)
		else
			s.v -= V3(0, 75 * dt, 0)
			local now = s.p.CFrame
			s.p.CFrame = CFrame.new(STAGE * e:veer(STAGE:PointToObjectSpace(now.Position) + s.v * dt, dt)) * now.Rotation * CFrame.Angles(s.spin.X * dt, s.spin.Y * dt, 0)
		end
	end
	sway(e, dt)
end
-- Реплики и всё, что живёт по часам сцены.
function Show.tick(e: any, t: number, dt: number)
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
end

function Show.step(e: any, dt: number)
	-- Остановка кадра на самом сильном ударе.
	if e.freeze > 0 then
		e.freeze -= dt
		dt *= 0.08
	end
	e.clock += dt
	e.kick *= math.exp(-dt * 5)
	e:drift(dt)
	if e.n then
		HatchEgg.step(e, dt)
	end
	if e.phase == "egg" then
		e.idle += dt
		-- Яйцо ждёт нажатий, само не трескается. Надпись дышит, чтобы её заметили.
		e.hint.UIScale.Scale = 1 + 0.06 * math.max(0, math.sin(e.clock * 5))
		if e.hits >= e.need and e.idle > 0.2 then
			e.hint.Visible = false
			HatchEgg.brace(e)
		end
	elseif e.phase == "brace" then
		if e.t >= e.span then
			HatchEgg.open(e, e.act.bowl)
			start(e)
		end
	elseif e.phase == "fall" then
		falling(e, dt)
	else
		-- Зверь встал. Выпала ступень: часы появления стоят, пока идёт её сцена.
		if e.rise and e.t + dt >= e.time then
			e.t = e.time
			e.up_ = e.up_ or Ascend.begin(e, e.tier.id)
		else
			e.t += dt
		end
		local t = e.t
		e:tick(t, dt)
		local at, mood, speed, still = e.play(t, dt)
		if at then
			-- Зверь встаёт серединой против камеры: у рогатых и хвостатых она не там, где лапы.
			local yaw = e.yawTo
			at = CFrame.new(V3(-math.cos(yaw), 0, -math.sin(yaw)) * e.fit[1] * e.unit * soft((t - e.time + 0.8) / 0.8)) * at
			e.here = at.Position
			if t >= e.time and not e.said then -- встал и подал голос
				e.said = true
				if t - (e.cried or -9) > 1.5 then
					Sound.voice(e.rig.id, "big")
				end
			end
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
			if e.body then
				e.body.free = t > e.time + 1.2 and not e.up_ -- имя прочли: дальше зверь живёт сам, своими жестами
			end
			if e.relic then
				e.relic:before(dt, speed or 0)
			end
			Animator.step(e.rig, if still then 0 else dt, STAGE * at, mood, speed or 0)
			if e.relic then
				e.relic:after(dt, STAGE * at, speed or 0)
			end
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
	HatchCam.step(e, dt)
	HatchWorld.step(e.world, dt)
end

-- Нажатие стучит по яйцу, а в самом конце закрывает сцену. Появление обрывает только своя кнопка.
function Show.tap(e: any)
	if e.phase == "egg" then
		if e.hits < e.need then
			HatchEgg.knock(e)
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
	e:shatter() -- чаша, если зверь ещё сидел в ней
	e.t = e.time
	if e.rise then
		e.up_ = e.up_ or Ascend.begin(e, e.tier.id)
		e.up_.skip()
		e.up_, e.rise = nil, false
	end
end

function Show.destroy(e: any)
	World.gloom = 0
	if e.relic then
		e.relic:destroy()
	end
	e.folder:Destroy()
	e.rig:destroy()
	if e.shell then
		e.shell:destroy()
	end
	e.back:Destroy()
end

local layer: Frame? = nil
-- Экран сцены: нажатие в любом месте, «Пропустить» и подпись «нажми, чтобы вернуться». Её же берёт Reborn.
function Hatch.panel(e: any)
	local parent = layer or Ui.screen("Hatch", 8)
	layer = parent
	e.back = Ui.new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false }, parent)
	e.back.Activated:Connect(function()
		e:tap()
	end)
	e.skip = Ui.button(e.back, L.t("skip"), UDim2.new(1, -24, 0, 24), UDim2.fromOffset(150, 54), Ui.C.slate, function()
		e:hurry()
	end, { anchor = V2(1, 0), px = 24 })
	e.more = Ui.text(e.back, L.t("tap_close"), UDim2.new(0.5, 0, 1, -3), UDim2.fromOffset(600, 30), 22, { anchor = V2(0.5, 1), over = true })
	e.skip.frame.Visible, e.more.Visible = false, false
end
function Hatch.begin(r: any): any
	local e = build(r)
	Hatch.panel(e)
	if e.egg then
		e.need = math.clamp(e.pet.rarity + 2, 3, 6) + (if e.rise then 1 else 0) -- чем реже зверь, тем крепче скорлупа
		HatchEgg.new(e)
		e.hint = Ui.tag(e.back, L.t("crack"), UDim2.fromScale(0.5, 0.88), 38, Ui.C.yellow, V2(0.5, 0.5), -2)
		Ui.scale(e.hint, 1)
	elseif e.act.shots then
		drop(e)
	else
		start(e)
	end
	return e
end

---------------------------------------------------------------------------
-- Очередь
---------------------------------------------------------------------------
local busy = false
local queue: { () -> any } = {}
local KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true }

-- Нажатие по текущей сцене, как пальцем.
local scene: any = nil
function Hatch.tap()
	if scene then
		scene:tap()
	end
end

-- Всё, что встанет на помост: скорлупа, зверь, вещи и картинки его мира.
local function props(egg: string?, pets: { string }): { Instance }
	local ids = table.clone(pets)
	local zone = if egg then (Zones.list[math.max(1, Eggs.eggs[egg].zone)].id :: string) else nil
	local list = HatchWorld.art(if zone then { zone } else {})
	if egg then
		table.insert(ids, "shell_" .. string.sub(egg, 5))
	end
	for _, model in MODELS:GetChildren() do
		if table.find(ids, model.Name) or string.find(model.Name, "^hatch_") or zone and string.find(model.Name, `^{zone}_%a$`) then
			table.insert(list, model)
		end
	end
	return list
end
-- Своё яйцо в гнезде: качается, пока зреет, вместе со всеми, кто может из него выйти.
function Hatch.warm(egg: string)
	if Env.test then
		return
	end
	local pets = {}
	for _, tier in Eggs.of(egg, Zones.indexAt(State.data.best)).tiers do
		for _, item in tier.items do
			table.insert(pets, item.id)
		end
	end
	task.spawn(Loading.now, props(egg, pets), 60)
end

function Hatch.show(result: any)
	if not Env.test then
		local list = props(result.egg, { result.s })
		if not Loading.has(list) then
			Hud.toast(L.t("hatch_wait"))
			Loading.now(list, 20)
		end
	end
	Hatch.play(function(): any
		return Hatch.begin(result)
	end, true)
end

function Hatch.leave(_ride: boolean?) end -- закрывает дела лагеря (карусель, котёл, зверь), ставит Main. ride: верхом остаётся в седле

-- make строит сцену. Сцены идут по одной, после последней камера, интерфейс и свет возвращаются.
function Hatch.play(make: () -> any, ride: boolean?)
	table.insert(queue, make)
	if busy then
		return
	end
	busy = true
	while not Hud.home() or Hud.training do
		task.wait(0.2) -- ответ сервера пришёл уже в заезде или в тренировке: сцена подождёт возвращения
	end
	Hatch.leave(ride)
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
		e = nil
		-- Ошибка в одной сцене не должна оставить игрока без камеры и кнопок.
		local ok, err = pcall(function()
			e = (table.remove(queue, 1) :: () -> any)()
			scene = e
			if not Env.test then
				local list = { e.folder } -- и то, что нашлось уже на помосте: краски этого зверя
				if e.rig then -- перерождение и ступени идут без зверя
					table.insert(list, e.rig.model)
				end
				Loading.now(list, 6)
			end
			while not e.done do
				e:step(math.min(task.wait(), 0.1))
			end
		end)
		if not ok then
			warn(err)
		end
		if e then
			e:destroy()
		end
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
