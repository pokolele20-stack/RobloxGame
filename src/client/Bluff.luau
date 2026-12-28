--!strict
-- Уступ за настилом: стройка хозяина у всех на виду. Строится по одной вещи за кадр по атрибутам игрока (Camp, Out, Stove, Spin, Soup, Stand).
-- Садиться на карусель, есть суп, трубить и смотреть в трубу может любой: занятия идут через Place, позы в BluffMan.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Bluff"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local PetData = require(Shared:WaitForChild("PetData"))
local Plots = require(Shared:WaitForChild("Plots"))
local Trek = require(Shared:WaitForChild("Trek"))
local Animator = require(script.Parent.Animator)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hatch = require(script.Parent.Hatch)
local Hud = require(script.Parent.Hud)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.BluffMan)
local Place = require(script.Parent.Place)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local State = require(script.Parent.State)
local TrackView = require(script.Parent.TrackView)

local Bluff = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin, exp = math.clamp, math.max, math.min, math.sin, math.exp
local WHITE, SNOW, WOOD = Color3.new(1, 1, 1), Color3.fromHex("DCEBFA"), Color3.fromHex("8A5A34")
local SOUP = { Color3.fromHex("9BE8FF"), Color3.fromHex("FF9A5C"), Color3.fromHex("8BFFB0") }

local root = Instance.new("Folder")
root.Name = "Bluffs"
type Thing = { stage: number, folder: Folder, at: CFrame, born: number?, drop: number }
export type Site = {
	player: Player, plot: number, folder: Folder, frame: CFrame, camp: string, built: { [string]: number }, things: { [string]: Thing }, todo: { () -> () }, fresh: boolean,
	wheel: Rig.Rig?, turn: number, spin: string, moved: boolean, eggs: string, list: { { egg: string, at: number, spot: CFrame } }, stand: string, statue: Rig.Rig?,
	steam: ParticleEmitter?,
}
local sites: { [Player]: Site } = {}
Bluff.sites = sites
-- Окно походов: ставит Windows. id: постройка, к которой прокрутить.
Bluff.open = nil :: ((id: string?) -> ())?

function Bluff.hear(at: Vector3, name: string, pitch: number?, loud: number?, far: number?)
	local w = 1 - clamp(((at - Env.camera().CFrame.Position).Magnitude - 40) / (far or 90), 0, 1)
	if w > 0.02 then
		Sound.play(name, pitch, (loud or 1) * w)
	end
end
local hear = Bluff.hear
function Bluff.puff(at: CFrame, n: number, size: number, speed: number, spread: number?)
	Fx.burst(at, n, { color = WHITE, color2 = SNOW, size = size, life = 0.8, speed = speed, smoke = true, spread = spread or 70, gravity = 14 })
end

---------------------------------------------------------------------------
-- Постройка
---------------------------------------------------------------------------
local function block(size: Vector3, at: CFrame, parent: Instance, wedge: boolean?): BasePart
	local p: BasePart = if wedge then Make.wedge(size, at, WHITE, parent) else Make.part(size, at, WHITE, parent)
	p.Transparency, p.CastShadow, p.CanCollide, p.Name = 1, false, true, "Firm"
	return p
end
-- Терраса твёрдая целиком: ступени, стена, ровный верх, скат к горам. Верх шире на шаг участков: в щель между соседями не провалиться.
local function ground(s: Site)
	local f, H, S = s.folder, Rules.HIGH, Rules.STAIRS
	Rig.static("bluff", nil, s.frame * CF(0, -H, 0), nil, f)
	block(V3(Plots.WIDE, H, Rules.BACK - S.high), s.frame * CF(0, -H / 2, (Rules.BACK + S.high) / 2), f)
	local side = (Plots.WIDE - S.wide) / 2
	for x = -1, 1, 2 do
		block(V3(side, H, S.high + 16.2), s.frame * CF(x * (S.wide + side) / 2, -H / 2, (S.high - 16.2) / 2), f)
		block(V3(0.9, 5.4, 11.5), s.frame * CF(x * (S.wide / 2 + 0.3), -1.5, -14.6), f) -- перила
	end
	local STEP = (S.high - S.low) / 9
	for i = 0, 8 do
		block(V3(S.wide, i + 1, STEP + 0.1), s.frame * CF(0, -H + (i + 1) / 2, S.low + (i + 0.5) * STEP), f)
	end
	local deep = (Rules.FOOT - Rules.BACK) / 2
	for i, h in { { 9, 3.5 }, { 3.5, 0 } } do
		local z = Rules.BACK + (i - 1) * deep
		local long = h[1] - h[2]
		block(V3(Plots.WIDE, long, deep), s.frame * CF(0, -H + h[2] + long / 2, z + deep / 2) * A(0, math.pi, 0), f, true)
		if h[2] > 0 then
			block(V3(Plots.WIDE, h[2], deep), s.frame * CF(0, -H + h[2] / 2, z + deep / 2), f)
		end
	end
	-- От настила к ступеням, чтобы не прыгать через щель.
	local plank = Make.part(V3(12, 0.7, 3.4), s.frame * CF(0, -H + 0.3, S.low - 1.4), WOOD, f)
	plank.CanCollide = true
	TrackView.studs(plank, WOOD)
end

-- Лепки ступени ещё нет: стоит ближайшая снизу, потом сверху.
local function model(id: string, stage: number): string
	for _, k in { stage, stage - 1, stage + 1, stage + 2, stage - 2 } do
		if Rig.exists(`{id}_{k}`) then
			return `{id}_{k}`
		end
	end
	return "stake"
end
Bluff.model = model

local function place(s: Site, id: string, stage: number)
	local old = s.things[id]
	if old then
		old.folder:Destroy()
		s.things[id] = nil
	end
	local own = s.player == Env.player
	if id == "wheel" and s.wheel then
		s.wheel:destroy()
		s.wheel = nil
	end
	if stage == 0 and not own or stage == 0 and (id == "stand") then
		return
	end
	local f = Instance.new("Folder")
	f.Name = id
	local at = Rules.at(s.plot, id)
	local thing: Thing = { stage = stage, folder = f, at = at, born = if s.fresh then nil else os.clock(), drop = 0 }
	s.things[id] = thing
	if stage == 0 then
		Rig.static("stake", nil, at, nil, f)
	elseif id == "wheel" then
		local rig = Rig.new(model(id, stage))
		s.wheel, s.moved = rig, true
		rig:place(at)
		local wide = Rules.RIM[stage] - (if stage == 3 then 2 else 1.6)
		local p = block(V3(7, wide * 2, wide * 2), CF(at.Position + V3(0, 3.5, 0)) * A(0, 0, math.pi / 2), f) :: Part
		p.Shape = Enum.PartType.Cylinder
	else
		local name = model(id, stage)
		Rig.static(name, nil, at, nil, f)
		Make.support(name, at, 1, f)
	end
	if id == "kettle" and stage > 0 then
		local steam = Make.emitter(Make.anchor(at * CF(0, 7, 0), f), { color = SOUP[stage], color2 = WHITE, size = 1.5, life = 2.4, speed = 4, spread = 16, rate = 6, smoke = true, gravity = -1 })
		steam.Enabled = false
		s.steam = steam
	elseif id == "stove" and stage > 0 then
		Make.emitter(Make.anchor(at * CF(0, ({ 12, 16, 17.5 })[stage], ({ 1, 8, 9.6 })[stage]), f), { color = WHITE, color2 = Color3.fromHex("D6E4F6"), size = 1.4, life = 2.6, speed = 4, spread = 12, rate = 4, smoke = true, gravity = -1 })
	elseif id == "home" and stage > 0 then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromHex("FFC46B"), 18, 1.4
		l.Parent = Make.anchor(at * CF(0, 4, -7), f)
	end
	f.Parent = s.folder
end

-- Яйца на печи: сидят, а готовое подпрыгивает.
local NEST: { { { number } } } = { { { -4.9, 0.75, -2 } }, { { 6.6, 0.9, -4.4 }, { -6.6, 0.9, -4.4 } }, { { -7.6, 0.9, -7 }, { 7.6, 0.9, -7 }, { -11.4, 0.9, -5 }, { 11.4, 0.9, -5 } } }
local nests: { [Site]: { { rig: Rig.Rig, at: CFrame, ready: number, hop: boolean } } } = {}
local function eggs(s: Site)
	for _, n in nests[s] or {} do
		n.rig:destroy()
	end
	nests[s], s.list = {}, {}
	local stage = s.built.stove
	local i = 0
	for egg: any, at: any in string.gmatch(s.eggs, "([%w_]+)@(%d+)") do
		i += 1
		local spot = NEST[stage] and NEST[stage][i]
		if spot and Eggs.eggs[egg] then
			local on = Rules.at(s.plot, "stove") * CF(spot[1] * -Plots.side(s.plot), spot[2], spot[3])
			local rig = Rig.new(egg, 3.2)
			rig:place(on)
			table.insert(nests[s], { rig = rig, at = on, ready = tonumber(at) or 0, hop = false })
			table.insert(s.list, { egg = egg, at = tonumber(at) or 0, spot = on })
		end
	end
end

-- Памятник: первая ступень живых цветов, вторая ледяная, третья золотая.
local COAT = { "", "ice", "gold" }
local function statue(s: Site)
	if s.statue then
		s.statue:destroy()
		s.statue = nil
	end
	local stage = s.built.stand
	local species, mutation = string.match(s.stand, "^([%w_]+):(%w+)")
	if not species then -- фигуру ещё не выбирали: стоит вожак упряжки
		species, mutation = string.match((s.player:GetAttribute("Team") :: string?) or "", "^([%w_]+):(%w+)")
	end
	if stage == 0 or not species or not PetData.pets[species :: string] then
		return
	end
	local coat = if COAT[stage] == "" then mutation else COAT[stage]
	local rig = Rig.new(species :: string, min(7.4, Rig.heightFor(species :: string, 9)), nil, coat, species)
	local at = Rules.at(s.plot, "stand") * CF(0, ({ 5.45, 5.45, 5.45 })[stage], 0) * A(0, -0.5 * Plots.side(s.plot), 0)
	for _ = 1, 12 do
		Animator.step(rig, 1 / 30, at, "idle", 0)
	end
	s.statue = rig
end

local function clear(s: Site)
	for _, n in nests[s] or {} do
		n.rig:destroy()
	end
	nests[s] = nil
	if s.wheel then
		s.wheel:destroy()
	end
	if s.statue then
		s.statue:destroy()
	end
	s.folder:Destroy()
end
local function text(player: Player, name: string): string
	return (player:GetAttribute(name) :: string?) or ""
end
local function sync(player: Player)
	local plot = player:GetAttribute("Plot") :: number?
	local s = sites[player]
	if s and s.plot ~= plot then
		clear(s)
		sites[player] = nil
		s = nil :: any
	end
	if not plot then
		return
	end
	if not s then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "Bluff_" .. player.Name, root
		local new: Site = { player = player, plot = plot, folder = f, frame = Rules.frame(plot), camp = "", built = Trek.read(nil), things = {}, todo = {}, fresh = true, wheel = nil, turn = 0, spin = "", moved = true, eggs = "", list = {}, stand = "", statue = nil, steam = nil }
		sites[player], s = new, new
		table.insert(new.todo, function()
			ground(new)
		end)
	end
	local camp = text(player, "Camp")
	camp = if camp == "" then "1" else camp
	if s.camp ~= camp then
		local was, now = s.built, Trek.read(camp)
		for _, b in Trek.BUILDS do
			if s.camp == "" or was[b.id] ~= now[b.id] then
				table.insert(s.todo, function()
					place(s, b.id, s.built[b.id])
					if b.id == "stand" then
						statue(s)
					elseif b.id == "stove" then
						eggs(s)
					end
				end)
			end
		end
		s.camp, s.built = camp, now
	end
	local list, figure = text(player, "Stove"), text(player, "Stand")
	if s.eggs ~= list then
		s.eggs = list
		table.insert(s.todo, function()
			eggs(s)
		end)
	end
	if s.stand ~= figure then
		s.stand = figure
		table.insert(s.todo, function()
			statue(s)
		end)
	end
end

---------------------------------------------------------------------------
-- Карусель
---------------------------------------------------------------------------
local function spun(s: Site, now: number): (number, number)
	return Rules.turn(Rules.readSpin(text(s.player, "Spin")), now)
end
local function wheel(s: Site, now: number, seen: boolean)
	local rig = s.wheel
	if not rig or not seen then
		return
	end
	local turn, speed = spun(s, now)
	if speed == 0 and turn == s.turn and not s.moved then
		return
	end
	s.turn, s.moved = turn, false
	local stage = s.built.wheel
	local yaw = Rules.yaw(stage, turn)
	rig:set("Spin", 0, yaw, 0)
	if rig:has("Seat1") then
		for k = 0, 5 do
			rig:shift(`Seat{k + 1}`, A(0, yaw, 0) * CF(0, Rules.bob(k, turn), 0))
		end
	end
	rig:place(Rules.at(s.plot, "wheel"))
end

---------------------------------------------------------------------------
-- Занятия
---------------------------------------------------------------------------
local function host(plot: number): Site?
	for _, s in sites do
		if s.plot == plot then
			return s
		end
	end
	return nil
end
local function body(one: Place.One): Man.Body
	return { k = one.doll.k, stand = one.doll.d.stand }
end
local function spot(plot: number, id: string): CFrame -- место у постройки, лицом к ней
	local at = Rules.at(plot, id)
	local p = at * Rules.STAND[id]
	return CFrame.lookAt(p, V3(at.Position.X, p.Y, at.Position.Z))
end
local REST = { s = Stance.REST, o = {} }
local function ride(one: Place.One, m: Place.Mark, t: number, _: number): (CFrame, Stance.Spec, any, string, number?)
	local plot, i = Rules.unpack(m.a)
	local s = host(plot)
	local stage = s and s.built.wheel or 0
	if not s or stage == 0 or i > Trek.SEATS[stage] then
		return one.start, REST.s, REST.o, "none", nil
	end
	local spin = Rules.readSpin(text(s.player, "Spin"))
	local _, speed = Rules.turn(spin, m.at + t)
	local out = Man.wheel(Rules.at(plot, "wheel"), stage, i, function(at)
		return (Rules.turn(spin, at))
	end, m.at, t, m.b, one.start, speed, body(one))
	if Place.once(one, "hop", m.b, t) then
		hear(out.at.Position, "jump", 1.1, 0.5)
	elseif Place.once(one, "sat", m.b + Rules.HOP, t) then
		hear(out.at.Position, "boing", 1.15, 0.45)
		Bluff.puff(out.at * CF(0, 2, 0), 5, 0.9, 8)
	end
	return out.at, out.s, out.o, out.name, out.soft
end
local function off(_: Place.One, m: Place.Mark): CFrame?
	local plot, i = Rules.unpack(m.a)
	local s = host(plot)
	local stage = s and s.built.wheel or 0
	return if s and stage > 0 then Man.off(Rules.at(plot, "wheel"), stage, min(i, Trek.SEATS[stage]), (spun(s, Place.now()))) else nil
end
local bowls: { [Player]: Model } = {}
local function eat(one: Place.One, m: Place.Mark, t: number): (CFrame, Stance.Spec, any, string, number?)
	local out, held = Man.eat(spot(m.a, "kettle"), t, m.b, one.start, body(one))
	one.gap.bowl = held
	if Place.once(one, "dig", m.b + 0.35, t) then
		hear(out.at.Position, "drip", 1.4, 0.35)
	elseif Place.once(one, "gulp", m.b + 1.6, t) then
		hear(out.at.Position, "chomp", 0.8, 0.5)
	elseif Place.once(one, "warm", m.b + 2.55, t) then
		hear(out.at.Position, "steam", 1.4, 0.4)
	end
	return out.at, out.s, out.o, out.name, out.soft
end
local function blow(one: Place.One, m: Place.Mark, t: number): (CFrame, Stance.Spec, any, string, number?)
	local out = Man.blow(spot(m.a, "horn"), t, m.b, one.start, body(one))
	if Place.once(one, "in", m.b + 0.15, t) then
		hear(out.at.Position, "bo_fly", 1.5, 0.3)
	elseif Place.once(one, "horn", m.b + 0.95, t) then
		local s = host(m.a)
		local low = ({ 1.25, 1, 0.8 })[s and s.built.horn or 1] or 1 -- старший рог ниже
		hear(out.at.Position, "bo_hum", 0.62 * low, 1, 700)
		hear(out.at.Position, "roar", 0.5 * low, 0.35, 700)
		local at = Rules.at(m.a, "horn")
		if (at.Position - Env.camera().CFrame.Position).Magnitude < 90 then
			Fx.shake(0.35)
		end
		Bluff.puff(at * CF(0, 11, -5) * A(1.2, 0, 0), 16, 2.4, 26, 24)
		if Bluff.called then
			Bluff.called(m.a)
		end
	end
	return out.at, out.s, out.o, out.name, out.soft
end
Bluff.called = nil :: ((plot: number) -> ())? -- протрубили в рог участка
local function peer(one: Place.One, m: Place.Mark, t: number): (CFrame, Stance.Spec, any, string, number?)
	local out, turn = Man.look(spot(m.a, "scope"), t, m.b, one.start, body(one))
	one.gap.turn = turn
	return out.at, out.s, out.o, out.name, out.soft
end

---------------------------------------------------------------------------
-- Кнопка у постройки. Чужое тоже зовёт: карусель, суп, рог, труба
---------------------------------------------------------------------------
local function taken(plot: number, place: string): number
	local n = 0
	for _, player in Env.players() do
		local kind, a = string.match((player:GetAttribute("Place") :: string?) or "", "^(%w+):%w+:[%d%.]+:(%-?%d+)")
		if kind == place and (if place == "wheel" then (Rules.unpack(tonumber(a) or 1)) else tonumber(a)) == plot then
			n += 1
		end
	end
	return n
end
local opening = false
local function hatch(slot: number)
	if not opening then
		opening = true
		local got = Hud.ask("Stove.Open", slot)
		opening = false
		if got then
			Hatch.show(got)
		end
	end
end
local blown: { [number]: number } = {}
local function offer(from: Vector3): Place.Offer?
	local best: any, close = nil, math.huge
	for _, s in sites do
		local rel = s.frame:PointToObjectSpace(from)
		local own = s.player == Env.player
		if math.abs(rel.X) > 44 or rel.Z < -26 or rel.Z > 50 then
			continue
		end
		local function add(id: string, far: number, high: number, long: number, icon: string, say: string, use: string, press: (() -> ())?)
			local at = Rules.at(s.plot, id)
			local d = ((from - at.Position) * V3(1, 0, 1)).Magnitude
			if d < far and d / far < close then
				close = d / far
				best = { key = `{id}:{s.plot}:{say}`, at = at, high = high, long = long, icon = icon, say = say, use = use, a = s.plot, press = press }
			end
		end
		local b, now = s.built, os.time()
		if b.wheel > 0 and taken(s.plot, "wheel") < Trek.SEATS[b.wheel] then
			add("wheel", Rules.RIM[b.wheel] + 6, 6, 8, "wheel_2", "camp_ride", "sit")
		end
		if b.scope > 0 and taken(s.plot, "scope") == 0 then
			add("scope", Rules.REACH.scope, 5, 4, "scope_2", "camp_look", "look")
		end
		if b.horn > 0 and Place.now() - (blown[s.plot] or -1e9) > Trek.HORN then
			add("horn", Rules.REACH.horn, 5, 4, "horn_2", "camp_blow", "blow")
		end
		if b.kettle > 0 then
			local till = tonumber(string.match(text(s.player, "Soup"), ":(%d+)$")) or 0
			if till > now then
				add("kettle", Rules.REACH.kettle, 5, 5, "kettle_2", "camp_eat", "eat")
			elseif own then
				add("kettle", Rules.REACH.kettle, 5, 5, "kettle_2", "camp_cook", "", function()
					Hud.ask("Trek.Soup")
				end)
			end
		end
		if own then
			for i, n in s.list do
				if n.at <= now then
					local d = ((from - n.spot.Position) * V3(1, 0, 1)).Magnitude
					if d < 9 and d / 14 < close then
						close = d / 14
						best = { key = `stove:{i}`, at = n.spot, high = 3.6, long = 3, icon = n.egg, say = "hatch", use = "", a = i, press = function()
							hatch(i)
						end }
					end
				end
			end
			if Bluff.open then
				local open: any = Bluff.open
				add("trail", Rules.REACH.trail, 6, 4, "pack_full", "camp_trek", "", function()
					open(nil)
				end)
				for _, one in Trek.BUILDS do
					local id, stage = one.id, b[one.id]
					local data = State.data
					local rich = stage < Trek.STAGES and data and data.trek and data.trek.Goods[one.world[stage + 1]] >= one.cost[stage + 1]
					if stage == 0 and id ~= "stand" or rich and (id == "stove" or id == "home") then
						add(id, 10, 4, 4, "stake", "camp_build", "", function()
							open(id)
						end)
					end
				end
			end
		end
	end
	return best
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
local folder: Folder
local function bowl(one: Place.One)
	local held = (one.gap.bowl :: number?) or 0
	local m = bowls[one.player]
	if held <= 0.02 then
		if m then
			m:Destroy()
			bowls[one.player] = nil
		end
		return
	end
	local L, R = Stance.hand(one.doll, "L"), Stance.hand(one.doll, "R")
	if not L or not R then
		return
	end
	if not m then
		m = Instance.new("Model")
		local cup = Make.part(V3(0.9, 1.5, 1.5), CF(), Color3.fromHex("CF8D4E"), m :: Model, nil, Enum.PartType.Cylinder)
		Make.part(V3(0.92, 1.2, 1.2), CF(0.03, 0, 0), SOUP[1], m :: Model, Enum.Material.Neon, Enum.PartType.Cylinder);
		(m :: Model).PrimaryPart = cup;
		(m :: Model).Parent = folder
		bowls[one.player] = m :: Model
	end
	local mid = L.Position:Lerp(R.Position, 0.5)
	local tip = one.shown.UpVector
	local chest = one.doll.man.head
	if chest then -- у рта наклоняется к лицу
		tip = (tip + (chest.Position - mid).Unit * 0.7 * max(0, 1 - (chest.Position - mid).Magnitude / 2)).Unit
	end
	local x = tip
	local z = one.shown.RightVector;
	(m :: Model):PivotTo(CFrame.fromMatrix(mid, x, z:Cross(x).Unit * -1))
end
local function seen(at: Vector3, size: number): number -- 0: нет в кадре, иначе насколько далеко
	local eye = Env.camera().CFrame
	local way = at - eye.Position
	local far = way.Magnitude
	return if far > 420 or far > size and way:Dot(eye.LookVector) < far * 0.35 - size then 0 else far
end
local slow = 0
function Bluff.tick(dt: number)
	if not State.data or not State.data.intro and not Env.test then
		return
	end
	slow -= dt
	if slow <= 0 then
		slow = 0.25
		local here = {}
		for _, player in Env.players() do
			here[player] = true
			sync(player)
		end
		for player, s in sites do
			if not here[player] then
				clear(s)
				sites[player] = nil
			end
		end
	end
	local now, clock = Place.now(), os.clock()
	local built = false
	for _, s in sites do
		if s.todo[1] and not built then
			built = true;
			(table.remove(s.todo, 1) :: () -> ())()
			if not s.todo[1] then
				s.fresh = false
			end
		end
		local far = seen(s.frame.Position, 45)
		wheel(s, now, far > 0)
		if s.steam then
			s.steam.Enabled = far > 0 and far < 260 and (tonumber(string.match(text(s.player, "Soup"), ":(%d+)$")) or 0) > os.time()
		end
		-- Готовое яйцо подпрыгивает раз в пару секунд, как в гнезде у дороги
		if far > 0 and far < 160 then
			for i, n in nests[s] or {} do
				if n.ready <= os.time() then
					local c = (clock + i * 0.7) % 2.2
					local hop = if c < 0.5 then 4 * 0.9 * (c / 0.5) * (1 - c / 0.5) else 0
					if hop > 0 or n.hop then
						n.hop = hop > 0
						n.rig:place(n.at * CF(0, hop, 0) * A(0, 0, 0.12 * sin(c * 25) * clamp(1 - c / 0.9, 0, 1)))
					end
				end
			end
		end
		-- Новая ступень падает с неба на своё место: удар, снег кругом, дрожь
		for _, thing in s.things do
			local born = thing.born
			if born then
				local t = clock - born
				local fall = 0.42
				local up = if t < fall then 26 * (1 - (t / fall) ^ 2) else 1.6 * max(0, sin((t - fall) * 11)) * exp(-(t - fall) * 6)
				local step = CF(0, up - thing.drop, 0)
				thing.drop = up
				for _, p in thing.folder:GetDescendants() do
					if p:IsA("BasePart") and p.Name ~= "Firm" then
						p.CFrame = step * p.CFrame
					end
				end
				if t >= fall and t - dt < fall then
					hear(thing.at.Position, "land", 0.7, 1)
					hear(thing.at.Position, "snow_hit", 0.8, 0.8)
					for k = 0, 5 do
						Bluff.puff(thing.at * A(0, k * math.pi / 3, 0) * CF(0, 0.6, -6) * A(0.5, 0, 0), 6, 2, 16, 40)
					end
					if seen(thing.at.Position, 20) > 0 and (thing.at.Position - Env.camera().CFrame.Position).Magnitude < 120 then
						Fx.shake(0.5)
					end
				end
				if t > 1.6 then
					thing.born = nil
				end
			end
		end
	end
end
local function after(_: number, _: number)
	for _, one in Place.all do
		local m = one.mark
		if m and m.place == "kettle" then
			bowl(one)
		elseif bowls[one.player] then
			one.gap.bowl = 0
			bowl(one)
		end
		if m and m.place == "horn" then
			blown[m.a] = m.at
		end
	end
	for player, m in bowls do
		if not Place.all[player] then
			m:Destroy()
			bowls[player] = nil
		end
	end
end
local function none(_: Vector3): Place.Offer?
	return nil
end
function Bluff.init()
	root.Parent = Rig.root
	local MID, FAR = V3(0, 8, 30), 700
	local function build(parent: Folder)
		folder = parent
	end
	local function stay(_: Place.One, _: Place.Mark, _: number): string?
		return "stay"
	end
	local function still(_: Place.Mark, _: number): boolean
		return false
	end
	Place.add("wheel", { at = MID, far = FAR, build = build, pose = ride, leave = off, offer = offer })
	Place.add("scope", { at = MID, far = FAR, build = build, pose = peer, offer = none })
	Place.add("kettle", { at = MID, far = FAR, build = build, pose = eat, jump = stay, roam = still, offer = none, after = after })
	Place.add("horn", { at = MID, far = FAR, build = build, pose = blow, jump = stay, roam = still, offer = none })
end
return Bluff
