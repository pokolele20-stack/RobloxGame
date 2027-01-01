--!strict
-- Упряжка: сани и питомцы впереди. Одинаково рисует свои сани и сани других игроков.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Balance = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Balance"))
local Zones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Zones"))
local Packs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Packs"))
local Rig = require(script.Parent.Rig)
local Harness: { [string]: { any } } = require(script.Parent.Harness)
local Make = require(script.Parent.Make)
local Hills = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hills"))
local Leap = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Leap"))
local Sim = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sim"))
local Track = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Track"))
local Path = require(script.Parent.Path)
local Animator = require(script.Parent.Animator)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Stretch = require(script.Parent.Stretch)
local Seats = require(script.Parent.Seats)
local Skid = require(script.Parent.Skid)
local Trace = require(script.Parent.Trace)
local Soil = require(script.Parent.Soil)
local Relic = require(script.Parent.Relic)
local Dome = require(script.Parent.Dome)

local Party = {}
Party.__index = Party
local MAX_SHOWN = 6
-- Куда на задке садится пассажир, относительно места каюра: у каждых саней там своё украшение. Подобрано замером (tools/preview/seatfit.py): ничего не протыкает и сидит, а не висит.
-- За что держится общая постромка: высота и на сколько вглубь от носков полозьев. Полозья по бокам, посередине там пусто.
local TOW: { [string]: { number } } = {
	sled_start = { 1.6, 2.4 }, sled_husky = { 2.1, 4.3 }, sled_moss = { 2.2, 3.4 }, sled_crystal = { 2.2, 3.2 }, sled_sun = { 2.8, 3.6 }, sled_candy = { 2.6, 3.2 },
	sled_lava = { 2.4, 1.8 }, sled_shroom = { 2.4, 2.8 }, sled_comet = { 2.3, 3 }, sled_yeti = { 2.4, 2.4 }, sled_aurora = { 2.8, 3.4 }, sled_drakkar = { 2.8, 3.2 },
}
local HIND: { [string]: Vector3 } = {
	sled_start = Vector3.new(0, 3, 3.25), sled_husky = Vector3.new(0, 3.6, 3.25), sled_moss = Vector3.new(0, 3.5, 3.25), sled_crystal = Vector3.new(0, 3.35, 5.75),
	sled_sun = Vector3.new(0, 3.4, 4.25), sled_candy = Vector3.new(0, 3.75, 4), sled_lava = Vector3.new(0, 3.25, 3.5), sled_shroom = Vector3.new(0, 4.7, 3.25),
	sled_comet = Vector3.new(0, 4.75, 2.75), sled_yeti = Vector3.new(0, 3, 4.25), sled_aurora = Vector3.new(0, 4, 3), sled_drakkar = Vector3.new(0, 3.5, 2.25),
}
local SLED = 0.8 -- сани меньше зверей: главные в кадре звери
local SOLO = 12 -- шире этого зверь занимает весь ряд
local TALL = 11 -- выше этого рост в заезде прибавляется втрое медленнее: взрослый великан в полный рост один закрывал полдороги

type Puller = { rig: Rig.Rig, ahead: number, lane: number, x: number, rope: Part, row: number, hop: Leap.Hop, hook: CFrame?, trail: Trail?, tail: number, relic: any }
export type Party = {
	sled: Rig.Rig, pets: { Puller }, seat: Vector3, frame: CFrame, tilt: number,
	pitch: number, cower: number, -- пойманы: насколько задран нос саней, насколько звери обернулись и присели
	loud: boolean?, -- слышны ли шаги: только у своей упряжки
	loot: Rig.Rig?, -- украденное яйцо на коленях: едет из фильма до конца первой погони
	snow: ParticleEmitter, fire: ParticleEmitter, holder: Part, trails: { Trail },
	update: (Party, number, number, number, number, number, number, Animator.Mood, ((Leap.Hop, number, number, number) -> (number, number))?, boolean?) -> (),
	destroy: (Party) -> (),
}

export type Member = { s: string, m: string, level: number, g: string? }
-- "вид:мутация:уровень:ступень,..." -> список, ступень есть не у всех.
function Party.parse(text: string?): { Member }
	local out = {}
	for species: any, mutation: any, level: any, tier: any in string.gmatch(text or "", "([%w_]+):(%w+):(%d+):?(%a*)") do
		if PetData.pets[species] then
			table.insert(out, { s = species, m = mutation, level = tonumber(level) :: number, g = if PetData.TIER[tier] then tier else nil })
		end
	end
	return out
end

-- Рост зверя: редкость, помноженная на возраст. share уменьшает (в упряжке звери ниже, чем на базе).
function Party.reach(pet: Member, base: number, share: number): number
	return (base + (PetData.pets[pet.s].size - 6) * share) * PetData.grown(pet.level)
end

-- Рост во дворе, на который сняты мерки тел (Walk.SIZE). Уровень множит его на PetData.bulk.
function Party.home(s: string): number
	return Party.reach({ s = s, m = "normal", level = 10 }, 6, 0.55)
end
-- Во сколько раз зверь крупнее роста tuned, на котором ставилась езда. Под седлом он такой же, как во дворе; только малыш, на котором седоку тесно, подрастает до 0,71.
function Party.saddle(s: string, level: number, tuned: number): number
	return math.max(0.71, Rig.heightFor(s, Party.home(s)) * PetData.bulk(s, level) / tuned)
end

local GLOW = { "C9D3E6", "7FC9FF", "D08CFF", "FFD93D", "FF6BC1" }
function Party.petRig(species: string, mutation: string, reach: number, wide: number?, tier: string?): (Rig.Rig, Trail?)
	local rig = Rig.new(species, Rig.heightFor(species, reach, wide), nil, mutation, species)
	local pet = PetData.pets[species]
	local trail = Fx.aura(rig, pet.rarity, mutation, GLOW[pet.rarity])
	if tier then
		Fx.tier(rig, tier)
	end
	return rig, trail
end

-- Сколько места на бегу от середины зверя до морды и до хвоста.
function Party.ends(rig: Rig.Rig, species: string): (number, number)
	local run = Stretch[species]
	return run[4] * rig.size.Y, run[5] * rig.size.Y
end

-- Верёвка между двумя точками.
local function tie(rope: Part, a: Vector3, b: Vector3, thick: number)
	local gap = b - a
	local long = math.max(gap.Magnitude, 0.05)
	if math.abs(rope.Size.Z - long) > 0.02 then -- новый размер дорог: на сотую шва его не меняю
		rope.Size = Vector3.new(thick, thick, long)
	end
	table.insert(Rig.moveParts, rope)
	table.insert(Rig.moveFrames, CFrame.lookAt(a + gap / 2, b))
end

-- Постромка без зверя: от a стекает на снег и лежит до самого b, а натянут её, так выпрямляется. loose: 1 лежит, 0 натянута. rest: ещё два куска к rope, их заводит сама.
local function lay(rest: { [Part]: { Part } }, rope: Part, a: Vector3, b: Vector3, floor: number, loose: number, thick: number)
	local more = rest[rope]
	if loose < 0.01 then
		if more and more[1].Transparency < 1 then
			more[1].Transparency, more[2].Transparency = 1, 1
		end
		return tie(rope, a, b, thick)
	end
	if not more then
		more = {}
		for i = 1, 2 do
			more[i] = Make.part(Vector3.new(thick, thick, 1), rope.CFrame, rope.Color, rope.Parent :: Instance)
			more[i].CastShadow = false
		end
		rest[rope] = more
	end
	more[1].Transparency, more[2].Transparency = 0, 0
	local flat = (b - a) * Vector3.new(1, 0, 1)
	local long = math.max(flat.Magnitude, 0.01)
	local way = flat / long
	local near, down = math.min(0.9, long * 0.2), math.min(2.6, long * 0.5)
	local one = (a + (b - a) * (near / long)):Lerp(a + way * near + Vector3.yAxis * (floor - a.Y) * 0.55, loose)
	local two = (a + (b - a) * (down / long)):Lerp(a + way * down + Vector3.yAxis * (floor - a.Y), loose)
	tie(rope, a, one, thick)
	tie(more[1], one, two, thick)
	tie(more[2], two, b, thick)
end

Party.tie, Party.lay, Party.SLED, Party.TOW = tie, lay, SLED, TOW

local MID: { [string]: Vector3 } = {}
-- Середина груди внутри зверя. Без замера берётся середина тела.
local function chest(rig: Rig.Rig): CFrame
	local ring = Harness[rig.id]
	if not ring then
		return CFrame.new(rig:node("Body").Position)
	end
	local mid: Vector3? = MID[rig.id]
	if not mid then
		local sum = Vector3.zero
		for i = 2, #ring do
			sum += Vector3.new(ring[i][1], ring[i][2], ring[i][3])
		end
		mid = sum / (#ring - 1)
		MID[rig.id] = mid
	end
	return rig:node(ring[1]) * CFrame.new(mid :: Vector3 * rig.scale)
end
Party.chest = chest

-- flair: ключ набора (shared/Packs), из которого цветной след за полозьями.
-- kit: упряжка гонки вдвоём, у обоих одна и та же. paint: цвет постромок и флажка, по нему видно, чьи сани, reach: рост зверей.
function Party.new(team: { Member }, sled: string, kit: { paint: string, reach: number }?, flair: string?): Party
	local self: any = setmetatable({ cord = {}, rest = {}, slide = 0, amp = 0.6, skid = Skid.sled(), turning = { x = 0, v = 0 }, pets = {}, lines = {}, arc = 0, soft = 1, pitch = 0, yaw = 0, bank = 0, cower = 0, tilt = 0, tiltV = 0, weigh = 0, nose = 0, noseV = 0, wasV = 0, dip = 0, dipV = 0, climb = 0, drop = nil, yay = 99, fell = 0, gust = 0, gustV = 0, frame = CFrame.identity, sway = 0, swayV = 0, tuck = 0, clock = 0, past = {}, spots = {}, jolt = nil, crushed = {}, smash = function(item: any) end }, Party)
	self.sled = Rig.new(sled, Rig.tall(sled) * SLED)
	self.tow = TOW[sled] or { 1.6, 3 }
	local flag = kit and self.sled.model:FindFirstChild("Flag__Skin")
	if flag then
		flag.TextureID, flag.Color = "", Color3.fromHex((kit :: any).paint)
	end
	self.seat = ((self.sled.model:GetAttribute("seat") :: Vector3?) or Vector3.new(0, 2.4, 0.6)) * SLED
	self.fit = Seats[sled] or Seats.sled_start
	self.hind = self.seat + (HIND[sled] or Vector3.new(0, 3, 3)) + Vector3.new(0, self.fit.pal[1], self.fit.pal[2])

	table.sort(team, function(a, b)
		return Party.reach(a, 6, 1) > Party.reach(b, 6, 1)
	end)
	-- Широкие (крылья, щупальца, рога) идут по одному, остальные парами. Ряд занимает место от морды до хвоста.
	local rows: { { Rig.Rig } } = {}
	local species: { [Rig.Rig]: string } = {}
	local trails: { [Rig.Rig]: Trail } = {}
	local open: { Rig.Rig }? = nil
	for i = 1, math.min(#team, MAX_SHOWN) do
		local pet = team[i]
		local reach = Party.reach(pet, 7.2, 0.7)
		local rig, trail = Party.petRig(pet.s, pet.m, if kit then kit.reach else math.min(reach, TALL + (reach - TALL) * 0.3), 32, pet.g)
		species[rig] = pet.s
		if trail then
			trails[rig] = trail
		end
		if rig.full and rig.full.X > SOLO then
			table.insert(rows, { rig })
		elseif open then
			table.insert(open, rig)
			open = nil
		else
			open = { rig }
			table.insert(rows, open)
		end
	end
	local ahead = self.sled.size.Z / 2 + 2
	for index, row in rows do
		local front = 0
		local back = 0
		for k, rig in row do
			-- Место по сетке: докуда зверь дотягивается мордой и хвостом на бегу и в прыжке, и полоса, в которой он не задевает соседа.
			local reach = Stretch[species[rig]]
			front = math.max(front, reach[1] * rig.size.Y)
			back = math.max(back, reach[2] * rig.size.Y)
			local lane = if #row == 1 then 0 else (if k == 1 then -1 else 1) * (reach[3] * rig.size.Y + 0.4)
			local rope = Make.part(Vector3.new(0.28, 0.28, 1), CFrame.identity, Color3.fromHex(if kit then kit.paint else "FF4D5E"), Rig.root)
			rope.CastShadow = false
			table.insert(self.pets, { rig = rig, ahead = 0, lane = lane, x = 0, side = 0, lean = 0, fore = 0, rope = rope, row = index, hop = Leap.new(), body = Leap.body(rig), trail = trails[rig], tail = reach[2] * rig.size.Y, wide = reach[3] * rig.size.Y })
		end
		self.lines[index] = Make.part(Vector3.new(0.36, 0.36, 1), CFrame.identity, Color3.fromHex(if kit then kit.paint else "D93A4C"), Rig.root)
		self.lines[index].CastShadow = false
		for k = #self.pets - #row + 1, #self.pets do
			self.pets[k].ahead = ahead + back
			self.front = math.max(self.front or 0, ahead + back + front * 0.8) -- морда вожака впереди саней
			self.pets[k].rig.anim.near = -math.sign(self.pets[k].lane)
		end
		ahead += back + front + 1
	end
	self.length = ahead
	for _, pet in team do
		if ((PetData.pets[pet.s].perk or {}) :: any).dome then
			self.dome = Dome.new(Rig.root)
		end
	end
	-- Снег из-под лап: один источник на всю упряжку, переставляется под каждый шаг.
	self.dust = Make.anchor(CFrame.identity, Rig.root)
	local puff = Make.emitter(self.dust, { color = Color3.new(1, 1, 1), size = 1, life = 0.45, speed = 8, spread = 60, smoke = true, gravity = 12 })
	self.puff = puff
	for _, p in self.pets do
		p.rig.anim.onStep = function(at: Vector3, heavy: number, leg: any)
			self.dust.CFrame = CFrame.new(at)
			puff:Emit(math.clamp(math.floor(1 + heavy * 3), 1, 5))
			if self.loud then
				Sound.step(heavy)
				Trace.step(p.rig, leg)
			end
		end
	end
	for _, p in self.pets do
		p.relic = Relic.new(p.rig)
		p.body.ram = p.relic ~= nil or nil
		if p.rig.id == "prism_ceratops" then
			self.keeper = p.relic
		end
		p.slim = math.clamp(0.25 + 0.42 * p.rig.size.Y / math.max(1, 2 * p.body.half), 0.45, 1.25) -- насколько ложится в крутой поворот
		p.quick = 90 + 90 * p.slim -- и как быстро
	end
	-- Рывок цвета мира, из которого вожак.
	local lead = team[1] and PetData.pets[team[1].s]
	local flame = if lead and lead.zone > 0 then Zones.list[lead.zone].edge else Color3.fromHex("5CF0FF")

	self.holder = Make.anchor(CFrame.identity, Rig.root)
	self.snow = Make.emitter(self.holder, { color = Color3.new(1, 1, 1), size = 1.1, life = 0.6, speed = 7, spread = 55, rate = 40, smoke = true, gravity = 5 })
	self.fire = Make.emitter(self.holder, { color = flame, color2 = Color3.fromHex("FF6BF2"), size = 4.5, life = 0.4, speed = 30, spread = 18, rate = 90, glow = 1 })
	self.fire.Enabled = false
	-- Снег из-под полоза, пока сани уходят на соседнюю полосу.
	self.edge = Make.anchor(CFrame.identity, Rig.root)
	self.carve = Make.emitter(self.edge, { color = Color3.new(1, 1, 1), size = 1.7, life = 0.55, speed = 34, spread = 16, rate = 130, smoke = true, gravity = -40 })
	self.carve.Enabled = false
	self.trails = {}
	for side = -1, 1, 2 do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(side * 2.4 - 0.5, 0.2, 0), Vector3.new(side * 2.4 + 0.5, 0.2, 0)
		a.Parent, b.Parent = self.holder, self.holder
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0.45, 1)
		trail.Lifetime = 0.8
		trail.Parent = self.holder
		table.insert(self.trails, trail)
	end
	local pack = flair and Packs.byKey[flair]
	if pack then
		self.flair = true
		local one, two = Color3.fromHex(pack.trail[1]), Color3.fromHex(pack.trail[2])
		local keys = {}
		for i, hue in pack.trail do
			keys[i] = ColorSequenceKeypoint.new((i - 1) / (#pack.trail - 1), Color3.fromHex(hue))
		end
		for _, trail in self.trails do
			trail.Color, trail.Transparency = ColorSequence.new(keys), NumberSequence.new(0.1, 1)
			trail.Lifetime, trail.LightEmission = 1.1, 0.5
			trail.WidthScale = NumberSequence.new(1.5, 0.3)
		end
		self.spark = Make.emitter(self.holder, { color = one, color2 = two, size = 1.3, life = 0.8, speed = 9, spread = 40, rate = 22, gravity = -6, glow = 0.7 })
		self.spark.Enabled = false
	end
	return self
end

function Party.setFire(self: any, on: boolean)
	self.fire.Enabled = on
end

-- Украшения, которые висят там, где друг держит горячее яйцо: на это время они отплывают в сторону.
local ASIDE: { [string]: { [string]: Vector3 } } = {
	sled_aurora = { SpinStar = Vector3.new(0, 0.4, 2.6) }, sled_crystal = { LampHeart = Vector3.new(0, 0.5, -1.4), SpinHalo = Vector3.new(0, 0, -0.9) }, sled_comet = { SpinRing = Vector3.new(0, -1.5, -2.1) },
	sled_moss = { LampB = Vector3.new(2.2, 0.2, -2.3) }, sled_candy = { LampCloud = Vector3.new(-1.2, 0, 0) }, sled_yeti = { SpinFlake = Vector3.new(0, 0, -0.4), LampR = Vector3.new(-0.35, 0, -0.45), LampL = Vector3.new(0.35, 0, -0.45) },
}
-- Подвижное на санях: флаги и фонари качаются пружиной, колёса крутятся, пламя дрожит.
function Party.swing(self: any, dt: number, vx: number, v: number)
	self.clock += dt
	self.swayV += ((-vx / 55 - self.sway) * 60 - self.swayV * 5) * dt
	self.sway += self.swayV * dt
	local t = self.clock
	local free = 1 - 0.9 * (self.still or 0) -- в смене мест метла и ведро не бьют по ногам
	for i, node in self.sled.nodes do
		local name = node.name
		if string.find(name, "^Flag") then
			-- tuck: друг на задке размахивает руками, метёлка сбоку отведена от него, хвост посередине качается слабее.
			local x = node.offset.Position.X
			self.sled:set(name, 0, (self.sway * 0.9 + math.sin(t * 9 + i) * 0.13) * (1 - 0.85 * self.tuck) * free + (if math.abs(x) > 0.5 then 0.75 * math.sign(x) * self.tuck else 0), math.sin(t * 6 + i) * 0.05 * free)
		elseif string.find(name, "^Lamp") or string.find(name, "^Sway") then
			self.sled:set(name, (math.sin(t * 5 + i) * 0.1 + math.clamp(v / 900, 0, 0.25)) * free, 0, (self.sway * 1.2 + math.sin(t * 3.4 + i * 2) * 0.05) * free)
		elseif string.find(name, "^Spin") then
			self.sled:set(name, 0, 0, t * (1 + v / 60))
		elseif string.find(name, "^Flame") then
			self.sled:set(name, math.sin(t * 31 + i) * 0.12, math.sin(t * 23) * 0.1, 0)
		end
		local aside = self.tuck > 0 and ASIDE[self.sled.id] and ASIDE[self.sled.id][name]
		if aside then
			node.rot = CFrame.new(node.offset.Rotation:Inverse() * (aside * self.tuck)) * node.rot
		end
	end
end

-- Удар великана: сани подбрасывает, кренит и заносит, звери приседают и сбиваются с шага, каюра мотает. side: куда толкнуло, power: 1 в полную силу.
-- Только рисунок: место саней на дороге решает Sim.
function Party.bump(self: any, side: number, power: number)
	self.jolt = { t = 0, side = side, power = power }
end
-- Один толчок пружиной: вылетает к 1 и, покачавшись, встаёт на место.
local function spring(t: number, rate: number, calm: number): number
	return if t <= 0 then 0 else math.exp(-calm * t) * math.sin(rate * t)
end
-- Добавка к саням от удара: высота, вбок, наклон.
local function jolted(j: any): (number, number, CFrame)
	local t, k = j.t, j.power
	local fly = math.clamp(t / 0.42, 0, 1)
	local again = math.clamp((t - 0.42) / 0.2, 0, 1)
	local up = (4 * fly * (1 - fly) * 4.2 + 4 * again * (1 - again) * 0.7) * k
	return up, spring(t, 6.5, 4) * 4.5 * j.side * k,
		CFrame.Angles(0, -spring(t, 7.5, 3.6) * 0.62 * j.side * k, 0) * CFrame.Angles(spring(t, 11, 5) * 0.3 * k, 0, -spring(t, 9.5, 3.8) * 0.75 * j.side * k)
end
-- Каюра от удара мотает сильнее и позже саней.
function Party.reel(self: any): CFrame
	local j = self.jolt
	if not j then
		return CFrame.identity
	end
	local t = j.t - 0.05
	return CFrame.Angles(spring(t, 10, 4) * 0.5 * j.power, 0, spring(t, 8.5, 3.2) * 0.8 * j.side * j.power)
end

-- Насколько каждому зверю отойти, чтобы ряд обтёк высокое препятствие и пара не столкнулась.
function Party.lanes(self: any, s: Sim.State, d: number): { number }
	local out: { number } = self.spots
	for i, p in self.pets do
		local own = p.x + (p.gate or 0) + p.lane
		out[i] = Leap.aside(p.hop, s, d + p.ahead + p.fore, own, p.body) - own
		local pair = self.pets[i - 1]
		if pair and pair.row == p.row then
			local close = p.lane - pair.lane - (own + out[i] - (pair.x + pair.lane + out[i - 1]))
			if close > 0 then
				if math.abs(out[i]) < math.abs(out[i - 1]) then
					out[i] += close
				else
					out[i - 1] -= close
				end
			end
		end
	end
	return out
end

-- Сани вышли из другого портала: звери, которые уже там, остаются на месте, остальные прыгают вместе с ними.
function Party.warp(self: any, dx: number)
	self.wasX += dx
	for _, p in self.pets do
		p.x += dx
		p.gate = 0
	end
end
-- Насколько вбок ушёл зверь, если он впереди саней уже проскочил портал.
local function through(s: Sim.State, ahead: number, x: number): number
	for index = math.floor(s.d / Track.CHUNK), math.floor(ahead / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			if item.kind == "portal" and item.d > s.d - 4 and item.d < ahead and not s.taken[item.id] and math.abs(item.x - x) < item.r then
				return (item.move :: number) - item.x
			end
		end
	end
	return 0
end

-- Крутой поворот (Sim.corner). slide: насколько сани сейчас идут юзом, 1 вправо, -1 влево. Растёт и спадает вместе с дугой, без перелёта (Skid).
-- Вовремя нажали: юз в полную силу. Проспали: слабее, и сани валит наружу. turning: 0..1, поворот рядом.
function Party.drift(self: any, dt: number, d: number, s: Sim.State?, v: number)
	local w = s and s.drift
	self.bends = s ~= nil and not s.race and Path.fore == 0
	local steep = if self.bends then Path.steep(d + v * Skid.AHEAD) else 0
	if w then
		self.amp = if w.out then -0.35 elseif w.ok and not w.free then 1 else 0.6
	elseif steep == 0 then
		self.amp = 0.6
	end
	self.slide = Skid.step(self.skid, steep, self.amp, dt)
	if steep == 0 and math.abs(self.slide) < 0.002 then
		self.slide, self.skid.slide.x, self.skid.slide.v = 0, 0, 0
	end
	Skid.chase(self.turning, if w or steep ~= 0 then 1 else 0, 5, dt)
	-- Снег веером из-под задка, пока сани боком.
	self.fan = (self.fan or 0) - dt
	if self.loud and self.amp == 1 and math.abs(self.slide) > 0.45 and self.fan <= 0 then
		self.fan = 0.09
		local side = -math.sign(self.slide)
		Fx.burst(self.frame * CFrame.new(side * self.sled.size.X * 0.45, 0.3, self.sled.size.Z * 0.32) * CFrame.Angles(0.5, 0, -side * 1.15), 2, { color = Soil.color(d), size = 1.9, life = 0.45, speed = 26, spread = 20, smoke = true, gravity = 34 })
	end
end

-- d, x, y — положение саней на трассе; v — скорость; vx — боковая скорость.
-- s: заезд, по нему звери прыгают и расступаются; flight — сани летят с трамплина, а звери уже внизу.
-- bones: сколько времени позы зверей не считались. 0: звери едут в прежней позе. Не задано: позы считаются каждый кадр.
-- Вал песчаной воронки: высота на каждом расстоянии от её середины, как у модели ob_pit.
local DUNE = { { 0, 0.2 }, { 5, 0.3 }, { 9, 0.55 }, { 12.4, 1 }, { 14.5, 1.6 }, { 16.2, 2.9 }, { 17.4, 2.3 }, { 20, 0 } }
local function dune(r: number): number
	for i = 2, #DUNE do
		local a, b = DUNE[i - 1], DUNE[i]
		if r < b[1] then
			return a[2] + (b[2] - a[2]) * (r - a[1]) / (b[1] - a[1])
		end
	end
	return 0
end
-- Насколько вал поднимает сани и задирает им нос.
local function bank(s: Sim.State, d: number, x: number): (number, number)
	for index = math.max(0, math.floor((d - 30) / 200)), math.floor((d + 30) / 200) do
		for _, item in Sim.chunk(s, index) do
			if item.kind == "pit" and math.abs(item.d - d) < 30 then
				local nose, tail = dune(math.sqrt((item.d - d - 5) ^ 2 + (item.x - x) ^ 2)), dune(math.sqrt((item.d - d + 5) ^ 2 + (item.x - x) ^ 2))
				return math.max(nose, tail) * 0.35 + (nose + tail) * 0.325, math.atan((nose - tail) / 10)
			end
		end
	end
	return 0, 0
end

function Party.update(self: any, dt: number, d: number, x: number, y: number, v: number, vx: number, mood: Animator.Mood, s: Sim.State?, flight: boolean?, bones: number?)
	local k = 1 - math.exp(-dt * 10)
	-- Упёрлись в край дороги: руль ещё повёрнут, а вбок сани уже не едут, и бежать боком незачем.
	if x == self.wasX then
		vx = 0
	end
	self.wasX = x
	self.call = (self.call or 0) + dt
	-- Крен и нос на пружинах: сани ложатся в поворот, выравниваются с перелётом, задирают нос на разгоне и клюют им при ударе.
	self.noseV += math.clamp(v - self.wasV, -40, 40) * 0.075
	self.wasV = v
	if self.fell < -20 and y <= 0.05 then
		self.dipV = self.fell * 0.3 -- приземлились: просели и подскочили
	end
	local n = math.max(1, math.ceil(dt * 120))
	for _ = 1, n do
		local h = dt / n
		self.tiltV += ((vx / 52 * (1 - 0.4 * self.turning.x) * (1 - 0.5 * (self.calm or 0)) + self.weigh - self.tilt) * 340 - self.tiltV * 17) * h
		self.tilt += self.tiltV * h
		self.noseV += (-self.nose * 110 - self.noseV * 9) * h
		self.nose += self.noseV * h
		self.dipV += (-self.dip * 380 - self.dipV * 15) * h
		self.dip += self.dipV * h
	end
	-- Боковой ветер: сани и звери кренятся по нему и мелко дрожат.
	local wind = if s then Sim.wind(s) else 0
	-- Порыв валит с размаху, а когда стих, упряжка качается обратно за середину и успокаивается.
	for _ = 1, 2 do
		self.gustV += ((wind - self.gust) * 130 - self.gustV * 6.5) * dt / 2
		self.gust += self.gustV * dt / 2
	end
	local gust = -self.gust * (1 + 0.22 * math.sin(self.clock * 23))
	self:drift(dt, d, s, v)
	local slide: number = self.slide
	-- Горка: где сани сейчас. climb: лезут вверх, drop: фаза полёта (Hills.tau). Каюр и друг берут отсюда же.
	local hilly = s ~= nil and not s.race and Path.fore == 0
	local was = self.drop
	local drop = if hilly then Hills.tau(d) else nil
	self.climb, self.drop = if hilly then Hills.climb(d) else 0, drop
	local fly = if drop then math.clamp(drop, 0, 1) else 0
	if was and was < 1 and drop and drop >= 1 then
		self.dipV = -15 -- грохнулись на скат
		self.noseV -= 1.6
		self.yay = 0
	end
	self.yay += dt
	-- Над краем нос ещё смотрит вверх, потом клюёт, а у земли сани садятся на задний край полозьев.
	local rear = 0.34 * math.sin(math.pi * math.clamp(fly / 0.42, 0, 1)) + 0.2 * math.sin(math.pi * math.clamp((fly - 0.6) / 0.4, 0, 1))
	local free = 1 - (self.still or 0) -- still: на санях стоят (Swap), их не мотает
	local wag = math.sin(math.pi * fly) * free
	local sway = if drop and drop >= 1 then math.max(free, math.min(1, self.yay / 0.12)) else free -- удар о землю чувствуется всегда
	local air = y > 0.4 or y < 0 or fly > 0 and fly < 1 -- под снегом чужие сани прячет CampView
	local jolt = self.jolt
	local hop, slip, spin = 0, 0, CFrame.identity
	if jolt then
		jolt.t += dt
		hop, slip, spin = jolted(jolt)
		if jolt.t > 1.4 then
			self.jolt = nil
		end
	end
	if self.tug then
		self.tug = if self.tug < 1.2 then self.tug + dt else nil -- поводья рванули: дёрнуло и вожаков
	end
	-- Мелкая дрожь дороги под полозьями.
	local rough = if air then 0 else sway * math.clamp(v / 80, 0, 1.4)
	hop += math.max(self.dip, -0.45) * sway + 0.09 * rough * math.noise(d / 7, 3)
	local lift, tip = (self.heel or 0) * math.max(0, math.sin(self.pitch)), 0 -- heel: нос задрали, а задок не уходит под дорогу (Halt)
	if s and s.zone == 4 then
		local high, lean = bank(s, d, x)
		tip = lean * math.clamp(1 - (y - high) / 2, 0, 1) -- в прыжке вал под полозьями не чувствуется
		lift += math.max(0, high - y)
	end
	-- Прыжок: нос задран, пока сани летят вверх, над верхней точкой клюёт, а к земле они выравниваются на полозья.
	local up = y - (if s then Sim.floor(s, d, x, y) else 0)
	local rush = if dt > 0 then (y - (self.lastY or y)) / dt else 0
	local want = if up > 0.4 and not self.still then (if rush > 0 then 0.36 * math.min(1, rush / 45) else -0.2 * math.min(1, -rush / 30) * math.clamp((up - 1.5) / 5, 0, 1)) else 0
	self.arc += (want * self.soft - self.arc) * (1 - math.exp(-dt * (if want > self.arc then 22 else 11)))
	self.soft = 1 -- камера пассажира просит задирать нос меньше: он сидит к носу спиной, и сани закрыли бы ему хранителя
	lift += math.max(0, math.abs(math.sin(self.arc)) * self.sled.size.Z / 2 - math.max(0, up)) -- край полоза не уходит под дорогу
	local over = Path.room(d)
	slip -= Skid.SLIP * slide
	local at = Path.frame(d, math.clamp(x + slip, -27 - over, 27 + over), y + 0.1 + hop + lift)
	if slide ~= 0 then -- юз: нос остаётся на верёвках, наружу выносит задок
		local nose = self.sled.size.Z * 0.42
		at *= CFrame.new(0, 0, -nose) * CFrame.Angles(0, -Skid.YAW * slide * free, 0) * CFrame.new(0, 0, nose)
	end
	at *= CFrame.new(0, 0, 0.5 * self.climb * free * math.sin(self.clock * 11)) * CFrame.Angles(rear + self.arc, 0.05 * wag * math.sin(self.clock * 7), 0.07 * wag * math.sin(self.clock * 9)) -- в гору упряжка тянет рывками
	local lean = self.tilt * (0.2 + 0.8 * free) -- на стоящих людях сани в поворот почти не ложатся
	local roll = math.clamp(-lean * 0.3 - Skid.ROLL * slide * free, -0.44, 0.44) + self.bank + 0.014 * rough * math.noise(d / 9, 11)
	self.frame = at * spin * CFrame.Angles(0, self.yaw, 0) * CFrame.Angles((self.pitch + math.clamp(self.nose, -0.24, 0.16)) * sway + tip + 0.011 * rough * math.noise(d / 11, 7) + if fly > 0 and fly < 1 then 0.1 * math.clamp(math.min(fly, 1 - fly) / 0.04, 0, 1) elseif air then self.nod or 0.1 else 0, -lean * 0.33, roll + gust * 0.42)
	self.nod = nil
	self.frame += Vector3.yAxis * (self.sled.size.X * 0.4 * math.abs(math.sin(gust * 0.42 + roll))) -- кренится через полоз, а не сквозь дорогу
	if self.loot then
		self.loot:place(self:seatFrame() * CFrame.new(0, 1, -2.1))
	end
	self:swing(dt, vx + 26 * slide, v)
	self.sled:place(self.frame)
	self.holder.CFrame = self.frame * CFrame.new(0, 0.4, self.sled.size.Z / 2)
	local soil = if s and s.race then 1 else Soil.zone(d)
	if soil ~= self.soil then
		self.soil = soil
		Soil.paint(self.snow, soil, 1.1)
		Soil.paint(self.carve, soil, 1.7)
		Soil.paint(self.puff, soil, 1, true)
	end
	self.snow.Enabled = not air and v > 20
	for _, trail in self.trails do
		trail.Enabled = not air and (self.flair or not (self.loud and Trace.on)) -- вместо белых полос настоящая колея, след из набора виден всегда
	end
	if self.spark then
		self.spark.Enabled = not air and v > 20
	end
	local out = -math.sign(if math.abs(slide) > 0.25 then slide else vx)
	self.carve.Enabled = not air and v > 20 and (math.abs(vx) > 22 or math.abs(slide) > 0.25)
	self.carve.Rate = 130 * (1 - 0.92 * self.tuck) * (1 - 0.5 * math.abs(slide)) -- друг с ношей на задке: снег из-под полоза его не прячет
	self.edge.CFrame = self.frame * CFrame.new(out * self.sled.size.X * 0.42, 0.3, self.sled.size.Z * 0.12) * CFrame.Angles(-0.35, 0, -out * 0.85)
	-- Прыжок бежит по упряжке волной: каждый ряд чуть позже.
	-- tau: фаза прыжка по высоте и скорости саней. Полёт симметричный, поэтому середина там, где скорость ноль.
	local vy = (y - (self.lastY or y)) / math.max(dt, 0.001)
	self.lastY = y
	self.fell = if y > 0.05 then vy else 0
	local tau: number? = nil
	local rise = y - (if s then Sim.floor(s, d, x, y) else 0) -- на верхней дороге сани едут, а не летят
	if rise > 0.4 and not flight then
		tau = math.clamp(0.5 - vy / (2 * math.sqrt(vy * vy + (if s and s.spry then 2 * Sim.FALL else 210) * rise)), 0, 1)
		self.down = 0
	elseif self.down then
		self.down += dt
		tau = 1 + self.down / Leap.LAND
		if self.down > Leap.LAND then
			self.down, tau = nil, nil
		end
	end
	if y < 0 then
		table.clear(self.past) -- прячутся все разом, а не волной
	end
	local new = self.past[39] or {} -- самая старая запись идёт в дело снова
	self.past[39] = nil
	new.dt, new.y, new.tau = dt, if flight then 0 else rise, tau
	table.insert(self.past, 1, new)
	local spots = if s then self:lanes(s, d) else nil
	for i, p in self.pets do
		-- Передние поворачивают первыми, задние тянутся следом.
		local lead = math.clamp(p.ahead / 30, 0.3, 1.2)
		p.x += (x + vx * 0.09 * lead - p.x) * (1 - math.exp(-dt * (15 - 2 * lead)))
		local wait, own, ownTau = p.row * 0.035, rise, tau
		for _, was in self.past do
			own, ownTau = was.y, was.tau
			wait -= was.dt
			if wait <= 0 then
				break
			end
		end
		local side = p.side
		if spots then
			side += (spots[i] + (p.pull or 0) - side) * (1 - math.exp(-dt * 16)) -- pull: в сцене зверя тянет вбок
		end
		-- brim: на таком расстоянии от середины дороги (mid) стоят кусты. Крайний упирается в них боком и дальше не идёт, напарник держит от него своё место.
		p.stuck = 0
		if self.brim then
			local base = p.x + p.gate + p.lane * math.cos(p.lean) + side - (p.mid or 0)
			local way = if base > 0 then 1 else -1
			local outer = p
			for _, q in self.pets do
				if q.row == p.row and q.lane * way > outer.lane * way then
					outer = q
				end
			end
			local limit = self.brim - outer.body.half - (outer.lane - p.lane) * way
			p.stuck = math.max(0, base * way - limit)
			side -= way * p.stuck
		end
		-- Куда повёрнут: по тому, как зверь на деле смещается вбок. Разворачивается не рывком, а пара поворачивает строем, как одно целое: иначе хвост одного проходит сквозь другого.
		local lean = -math.atan((vx + (side - p.side) / math.max(dt, 0.001)) / math.max(v, 60 + 70 * (self.calm or 0))) -- calm: в малиннике сани ползут, и тот же увод вбок развернул бы упряжку рывком
		p.lean += (lean - p.lean) * (1 - math.exp(-dt * 12))
		p.side = side
		p.fore = p.lane * math.sin(p.lean)
		local ahead = d + p.ahead + p.fore + Party.spare(self) + (p.push or 0) -- push: в сцене зверь подался вперёд или назад
		p.gate = if s and s.zone == 8 then through(s, ahead, s.x) else 0
		local px = math.clamp(p.x + p.gate + p.lane * math.cos(p.lean) + side, -32 - over, 32 + over)
		local up = own
		local anim: any = p.rig.anim
		if s then
			local high, floor = Leap.at(p.hop, s, ahead, px, p.body)
			-- Сани прыгают через то, что зверь уже перемахнул: второй раз он не прыгает. Решается один раз, в начале прыжка саней.
			if own <= 0.4 then
				p.skip = nil
			elseif p.skip == nil then
				p.skip = p.hop.to ~= nil or (p.hop.land and d - p.hop.land < v * 0.45) or false
			end
			if p.skip then
				own, ownTau = 0, nil
			end
			up = math.max(own + floor, high)
			Leap.pose(anim, p.hop, up, floor)
			if own > 0.4 and own + floor >= high then
				anim.vault, anim.floor = false, floor
			end
		end
		local was, phase = p.tau, if own > 0.4 and anim.floor and own + anim.floor >= up then ownTau else p.hop.tau or ownTau
		-- На горке каждый зверь срывается с обрыва сам, когда добежит до края.
		local off = if hilly then Hills.tau(ahead) else nil
		anim.fall, anim.climb = off ~= nil, if hilly then Hills.climb(ahead) else 0
		if off then
			phase = off
			anim.vault, anim.floor = false, 0
		end
		anim.tau, anim.up, p.tau = phase, if off then 60 * math.clamp(off, 0, 1) * (1 - math.clamp(off, 0, 1)) else up, phase
		-- Толчок и посадка: снег из-под лап, тяжёлые бьют сильнее.
		if phase and was and ((was < 0 and phase >= 0) or (was < 1 and phase >= 1)) then
			self.dust.CFrame = Path.frame(ahead + (if phase >= 1 then p.rig.size.Z * 0.3 else -p.rig.size.Z * 0.3), px, 0.4)
			self.puff:Emit(math.clamp(math.floor(6 + p.rig.height), 8, 22))
			if self.loud and phase >= 1 then
				Trace.stamp(p.rig)
			end
		end
		local fear = self.cower
		if p.join then -- добежал, и только потом оборачивается
			local u = math.clamp((self.call - p.join.at) / 0.45, 0, 1)
			fear *= u * u * (3 - 2 * u)
		end
		anim.crouch = fear * 0.7
		-- У края дороги лапы встают на бордюр. Повёрнутый зверь достаёт до него и длиной.
		local turn = fear * (if p.lane > 0 then 2.5 else -2.5) + p.lean + (p.veer or 0)
		anim.face = turn
		anim.road = if math.abs(px) + p.body.half + p.rig.size.Z * 0.5 * math.abs(math.sin(turn)) > Balance.TRACK_HALF - 1 + over then px else nil
		if jolt then
			-- Удар бежит по упряжке от саней к вожаку: припал к дороге, подскочил, шатнулся и выровнял бег.
			local t = jolt.t - 0.04 - p.row * 0.05
			anim.crouch = math.max(anim.crouch, math.exp(-math.max(t, 0) * 5) * math.clamp(t / 0.06, 0, 1) * jolt.power)
			px = math.clamp(px + spring(t, 8, 4.5) * 2.4 * jolt.side * jolt.power, -30 - over, 30 + over)
			local u = math.clamp((t - 0.1) / 0.3, 0, 1)
			up += 4 * u * (1 - u) * 1.5 * jolt.power
			turn -= spring(t, 9, 4) * 0.3 * jolt.side * jolt.power
		end
		if p.relic and s then
			px = p.relic:road(s, ahead, px, function(item)
				self:crush(item)
			end)
		end
		local petAt = Path.frame(ahead, px, up + (p.lift or 0)) * CFrame.Angles(0, turn, 0) -- lift: в сцене натянутая постромка приподняла зверя
		local pace: number? = nil
		if p.join then
			petAt, pace = self:arrive(p, petAt, d, px)
		end
		if p.nod then -- скачет дугами: на взлёте задирает нос, на спуске ныряет
			petAt *= CFrame.Angles(p.nod, 0, 0)
		end
		if self.tug then
			local k = spring(self.tug - (#self.lines - p.row) * 0.04, 11, 4.5)
			petAt *= CFrame.new(0, 0, 1.1 * k) * CFrame.Angles(0.2 * k, 0, 0)
		end
		-- Крутой поворот: каждый ложится в него, когда добежал сам. Высокий и узкий ниже, широкий и тяжёлый почти не наклоняется, но сильнее забирает боком.
		local steep = if self.bends then Path.steep(ahead) else 0
		p.layV = (p.layV or 0) + ((steep - (p.lay or 0)) * p.quick - (p.layV or 0) * 1.7 * math.sqrt(p.quick)) * dt
		p.lay = (p.lay or 0) + p.layV * dt
		if math.abs(p.lay) > 0.01 then
			local tip = 0.26 * p.slim * p.lay
			petAt *= CFrame.new(0, p.body.half * 0.6 * math.abs(math.sin(tip)), 0) * CFrame.Angles(0, -(0.3 - 0.16 * p.slim) * p.lay, 0) * CFrame.Angles(0, 0, -tip)
		end
		if math.abs(gust) > 0.01 then
			petAt *= CFrame.Angles(0, gust * 0.2, gust * (0.24 + 0.05 * math.sin(self.clock * 19 + i * 2)))
		end
		p.rig.gust = -gust * (1 + 0.45 * math.sin(self.clock * 31 + i * 2.3)) -- хвосты, уши и шерсть стелются по ветру
		if bones == 0 and p.pose then
			p.rig.at = petAt
			p.rig:place(petAt * p.pose)
		else
			local relic = p.relic
			if relic then
				relic:before(bones or dt, p.speed or v)
				p.push, p.lift = relic.push, relic.lift
			end
			Animator.step(p.rig, bones or dt, petAt, if pace then "run" else p.mood or mood, pace or p.speed or v)
			if relic then
				relic:after(bones or dt, petAt, p.speed or v)
			end
			p.pose = petAt:ToObjectSpace(p.rig.root)
		end
		-- Привязан за грудь: кость и середина обхвата измерены для каждого зверя.
		if bones ~= 0 or not p.hook then
			p.hook = petAt:ToObjectSpace(chest(p.rig))
		end
		p.neck = (petAt * p.hook).Position
		local join = p.join
		if join then -- петля лежит на снегу, а добежал, так она взлетает ему на грудь
			local u = math.clamp((self.call - join.at + 0.06) / 0.2, 0, 1)
			if u > 0 and not join.on then
				join.on = true
				if self.loud then
					Sound.play("lane", 1.25 + 0.1 * p.row, 0.5)
				end
			end
			local low = Path.frame(d + p.ahead + Party.spare(self) + 1, px, 0.2).Position
			p.neck = low:Lerp(p.neck, u * u * (3 - 2 * u)) + Vector3.yAxis * 1.3 * math.sin(math.pi * u)
			p.tied, p.low = u, low.Y
			if self.call > join.at + 0.45 then
				p.join, p.tied = nil, nil
			end
		end
		if p.trail then
			Fx.short(p.trail, p.tail + 1, v)
		end
	end
	self:bind()
	if self.dome then
		self.dome:update(bones or dt, if s and not s.done and not s.quit then s.dome else 0, self.frame, if self.keeper then self.keeper:crown() else nil)
	end
	for _, item in if s then s.doom else {} do
		if d + self.sled.size.Z / 2 + 8 > item.d then -- зверя в упряжке не видно или он не достал: разлетится перед самыми санями
			self:crush(item)
		end
	end
end
-- Зверь из набора снёс препятствие: один раз на каждое.
function Party.crush(self: any, item: any)
	local smash = self.smash :: (any) -> ()
	if self.crushed[item.id] ~= true then
		self.crushed[item.id] = true
		smash(item)
	end
end
-- Верёвки по тому, где сейчас сани и груди зверей.
function Party.bind(self: any)
	-- Общая верёвка идёт от саней посередине через все ряды. От неё к каждому из пары своя, впереди идущий один привязан прямо к ней.
	local from = (self.frame * CFrame.new(0, self.tow[1], -self.sled.size.Z / 2 + self.tow[2])).Position
	local i = 1
	local cord: { Vector3 } = self.cord -- где сейчас верёвки, парами точек: по ним в глубоком пуху расступается снег (AskView)
	table.clear(cord)
	-- Пока упряжка собирается: общая верёвка натянута до самого дальнего из тех, кто уже встал, дальше лежит на снегу.
	local rest: { [Part]: { Part } } = self.rest
	local taut: { number }, ahead = {}, 0
	for k = #self.pets, 1, -1 do
		local p = self.pets[k]
		ahead = math.max(ahead, p.tied or 1)
		taut[p.row] = ahead
	end
	for row, line in self.lines do
		local a, b = self.pets[i], self.pets[i + 1]
		local pair = b ~= nil and b.row == row
		local knot = a.neck
		if pair then
			local mid = (a.neck + b.neck) / 2
			knot = mid + (from - mid).Unit * math.min((from - mid).Magnitude * 0.6, (a.neck - b.neck).Magnitude * 0.55)
			local held = math.max(a.tied or 1, b.tied or 1)
			if held < 1 then
				local floor: number = a.low or b.low
				knot = Vector3.new(knot.X, floor + (from.Y - floor) * (taut[row + 1] or 0) * 0.9 + (knot.Y - floor - (from.Y - floor) * (taut[row + 1] or 0) * 0.9) * held, knot.Z)
			end
			lay(rest, a.rope, knot, a.neck, a.low or knot.Y, 1 - (a.tied or 1), 0.26)
			lay(rest, b.rope, knot, b.neck, b.low or knot.Y, 1 - (b.tied or 1), 0.26)
			table.insert(cord, knot)
			table.insert(cord, a.neck)
			table.insert(cord, knot)
			table.insert(cord, b.neck)
		end
		a.rope.Transparency = if pair then 0 else 1
		if row == 1 and (self.twang or self.mid) then -- в сцене верёвка провисла или дрожит от рывка: у первой есть середина
			local mid = self.mid or (from + knot) / 2 + Vector3.yAxis * self.twang
			if not self.half then
				self.half = Make.part(line.Size, line.CFrame, line.Color, line.Parent)
				self.half.CastShadow = false
			end
			tie(self.half, mid, knot, 0.36)
			tie(line, from, mid, 0.36)
		else
			lay(rest, line, from, knot, a.low or knot.Y, math.max(1 - taut[row], if row == 1 then math.min(0.5, 0.09 * Party.spare(self)) else 0), 0.36)
		end
		table.insert(cord, from)
		table.insert(cord, knot)
		from = knot
		i += if pair then 2 else 1
	end
end

-- Старт из двора: упряжка вбегает в кадр из-за саней и на ходу встаёт в постромки, передние первыми. last: к этой секунде стоят все.
-- Сани обегают с запасом: полоса зверя меряется вместе с хвостом и гривой (Stretch). Задним у самых саней свернуть негде,
-- поэтому вся упряжка собирается чуть впереди на слабых постромках (spare), а когда встал последний, сани её догоняют и верёвка натягивается.
local PACE, SOFT = 40, 0.15 -- скорость и насколько плавно тормозит
local BY, TAKE = 0.7, 0.7 -- просвет между зверем и санями и за сколько секунд выбирается слабина
function Party.gather(self: any, last: number)
	self.call = 0
	local rows, need = #self.lines, 0
	for _, p in self.pets do
		local way = if p.lane ~= 0 then math.sign(p.lane) elseif p.row % 2 == 0 then -1 else 1
		local out = way * (math.max(self.sled.size.X / 2, 2.6) + p.wide + BY)
		p.join = { at = last * (1 - 0.48 * (p.row - 1) / math.max(rows - 1, 1)) - (if p.lane > 0 then 0.09 else 0), out = out, on = false }
		need = math.max(need, math.abs(out - p.lane) * 3 - (p.ahead - p.tail - self.sled.size.Z / 2)) -- на столько вбок нужно вот столько вперёд
	end
	self.loose = { far = math.clamp(need, 0, 13), at = last }
end
function Party.spare(self: any): number
	local s = self.loose
	if not s then
		return 0
	end
	local u = math.clamp((self.call - s.at) / TAKE, 0, 1)
	if u >= 1 then
		self.loose = nil
	end
	return s.far * (1 - u * u * (3 - 2 * u))
end
function Party.arrive(self: any, p: any, at: CFrame, d: number, px: number): (CFrame, number?)
	local left, join = p.join.at - self.call, p.join
	local soft = 1 - math.exp(-math.max(self.call - (join.was or 0), 0) * 14) -- поворачивает не рывком
	join.was = self.call
	if left <= 0 then
		join.lean = (join.lean or 0) * (1 - soft)
		return at * CFrame.Angles(0, -join.lean, 0), nil
	end
	local far = PACE * (left - SOFT * (1 - math.exp(-left / SOFT)))
	local lead = Party.spare(self)
	local merge = math.max(4, p.ahead + lead - p.tail - self.sled.size.Z / 2 - 0.4) -- хвост прошёл нос саней, отсюда сворачивает к своему месту
	local function side(back: number): number
		local u = math.clamp(back / merge, 0, 1)
		return px + (p.join.out - px) * u * u * (3 - 2 * u)
	end
	local lean = math.atan((side(far) - side(far + 0.4)) / 0.4)
	join.lean = (join.lean or 0) + (lean - (join.lean or 0)) * soft
	return Path.frame(d + p.ahead + lead - far, side(far), 0) * CFrame.Angles(0, -join.lean, 0), PACE * (1 - math.exp(-left / SOFT))
end

-- Сцена сама ведёт зверя: ставит его и помнит, где у него грудь.
function Party.lead(p: any, dt: number, at: CFrame, mood: Animator.Mood, v: number)
	Animator.step(p.rig, dt, at, mood, v)
	p.neck = chest(p.rig).Position
end

function Party.seatFrame(self: any): CFrame
	return self.frame * CFrame.new(self.seat)
end
function Party.hindFrame(self: any): CFrame
	return self.frame * CFrame.new(self.hind)
end

-- На сколько камера заезда поднята и отодвинута: звери растут с уровнем, и дорогу за ними иначе не видно.
function Party.view(self: any): (number, number)
	local top = 0
	for _, p in self.pets do
		top = math.max(top, p.rig.height)
	end
	local big, long = math.clamp((top - 7) / 7, 0, 1), math.clamp((self.length - 40) / 110, 0, 1)
	return 14 * big + 15 * long, 9 * big + 14 * long
end
function Party.destroy(self: any)
	self.sled:destroy()
	if self.loot then
		self.loot:destroy()
	end
	for _, p in self.pets do
		p.rig:destroy()
		p.rope:Destroy()
		if p.relic then
			p.relic:destroy()
		end
	end
	for _, line in self.lines do
		line:Destroy()
	end
	for _, more in self.rest do
		more[1]:Destroy()
		more[2]:Destroy()
	end
	if self.dome then
		self.dome:destroy()
	end
	if self.half then
		self.half:Destroy()
	end
	self.holder:Destroy()
	self.edge:Destroy()
	self.dust:Destroy()
end

return Party
