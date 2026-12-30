--!strict
-- Уступ за настилом: стройка хозяина у всех на виду и его шар. Строится по одной вещи за кадр по атрибутам игрока (Camp, Fly, Down, Stove, Spin, Soup, Curios).
-- Садиться на карусель, есть суп, трубить и смотреть в трубу может любой: занятия идут через Place, позы в BluffMan.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Bluff"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local PetData = require(Shared:WaitForChild("PetData"))
local Plots = require(Shared:WaitForChild("Plots"))
local Trek = require(Shared:WaitForChild("Trek"))
local Animator = require(script.Parent.Animator)
local Balloon = require(script.Parent.Balloon)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hatch = require(script.Parent.Hatch)
local Hud = require(script.Parent.Hud)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.BluffMan)
local Place = require(script.Parent.Place)
local Rig = require(script.Parent.Rig)
local LuckyEgg = require(script.Parent.LuckyEgg)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local State = require(script.Parent.State)
local TrackView = require(script.Parent.TrackView)
local Ui = require(script.Parent.Ui)

local Bluff = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin, exp = math.clamp, math.max, math.min, math.sin, math.exp
local WHITE, SNOW, WOOD = Color3.new(1, 1, 1), Color3.fromHex("DCEBFA"), Color3.fromHex("8A5A34")
local SOUP = { Color3.fromHex("9BE8FF"), Color3.fromHex("FF9A5C"), Color3.fromHex("8BFFB0") }

local root = Instance.new("Folder")
root.Name = "Bluffs"
type Thing = { stage: number, folder: Folder, at: CFrame, drop: number }
export type Site = {
	player: Player, plot: number, folder: Folder, frame: CFrame, step: number, stones: number, built: { [string]: number }, things: { [string]: Thing }, todo: { () -> () },
	air: Balloon.Air?, host: Balloon.Host?, finds: string, found: Folder?,
	wheel: Rig.Rig?, turn: number, spin: string, moved: boolean, eggs: string, list: { { egg: string, at: number, spot: CFrame } }, stand: string, statue: Rig.Rig?, pose: CFrame?,
	steam: ParticleEmitter?, heap: number, -- heap: на сколько камни подняли памятник
}
local sites: { [Player]: Site } = {}
Bluff.sites = sites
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
	-- Снежный помост под тканью шара: она длиннее ровного места и висела бы над скатом.
	local mound = Make.part(V3(H, 31, 31), Rules.at(s.plot, "balloon") * CF(0, -0.17 - H / 2, 22.5) * A(0, 0, math.pi / 2), WHITE, f, nil, Enum.PartType.Cylinder)
	mound.CanCollide = true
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
	return "stand_2"
end
Bluff.model = model

-- Камни под памятником: первые двенадцать видно, дальше растёт число на табличке.
local STONE, SLAB = { Color3.fromHex("8C9ABA"), Color3.fromHex("9DABC9"), Color3.fromHex("7C8AAC") }, 0.62
local function heap(s: Site, at: CFrame, f: Folder)
	local n = min(s.stones, Trek.STONES)
	for i = 1, n do
		local wide = 12.6 - 0.18 * (n - i) - 0.5 * ((i * 7) % 3)
		local slab = Make.part(V3(wide, SLAB, wide - 0.6), at * CF(0.25 * sin(i * 2.1), (n - i + 0.5) * SLAB, 0.25 * sin(i * 3.7)) * A(0, i * 1.9 % 0.5 - 0.25, 0), STONE[i % 3 + 1], f)
		slab.Name = "Slab"
	end
	if n > 0 then
		block(V3(12, n * SLAB, 12), at * CF(0, n * SLAB / 2, 0), f)
		local plate = Make.part(V3(4.4, 1.9, 0.3), at * CF(0, n * SLAB + 1.1, -5.95), WOOD, f)
		local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0.4, MaxDistance = 200 }, plate)
		Ui.text(g, tostring(s.stones), UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.9), 60).TextScaled = true
	end
end

local function place(s: Site, id: string, stage: number)
	local old = s.things[id]
	if old then
		old.folder:Destroy()
		s.things[id] = nil
	end
	if id == "wheel" and s.wheel then
		s.wheel:destroy()
		s.wheel = nil
	end
	if stage == 0 then
		return
	end
	local f = Instance.new("Folder")
	f.Name = id
	local at = Rules.at(s.plot, id)
	s.things[id] = { stage = stage, folder = f, at = at, drop = 0 }
	if id == "wheel" then
		local rig = Rig.new(model(id, stage))
		s.wheel, s.moved = rig, true
		rig:place(at)
		local wide = Rules.RIM[stage] - (if stage == 3 then 2 else 1.6)
		local p = block(V3(7, wide * 2, wide * 2), CF(at.Position + V3(0, 3.5, 0)) * A(0, 0, math.pi / 2), f) :: Part
		p.Shape = Enum.PartType.Cylinder
	else
		local name = model(id, stage)
		local k = Balloon.size(name)
		if id == "stand" then
			heap(s, at, f)
			s.heap = min(s.stones, Trek.STONES) * SLAB
			at *= CF(0, s.heap, 0)
		end
		Rig.static(name, Rig.tall(name) * k, at, nil, f)
		Make.support(name, at, k, f)
	end
	if id == "kettle" and stage > 0 then
		local steam = Make.emitter(Make.anchor(at * CF(0, 5.4, 0), f), { color = SOUP[stage], color2 = WHITE, size = 1.5, life = 2.4, speed = 4, spread = 16, rate = 6, smoke = true, gravity = -1 })
		steam.Enabled = false
		s.steam = steam
	elseif id == "stove" and stage > 0 then
		Make.emitter(Make.anchor(at * CF(0, ({ 12, 16, 17.6 })[stage], ({ 1, 7.6, 7.5 })[stage]), f), { color = WHITE, color2 = Color3.fromHex("D6E4F6"), size = 1.4, life = 2.6, speed = 4, spread = 12, rate = 4, smoke = true, gravity = -1 })
	elseif id == "home" and stage > 0 then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromHex("FFC46B"), 18, 1.4
		l.Parent = Make.anchor(at * CF(0, 3.4, -5.6), f)
	end
	f.Parent = s.folder
end

-- Яйца на печи: сидят, а готовое подпрыгивает.
local NEST: { { { number } } } = { { { -4.9, 0.75, -2 } }, { { 6.6, 0.9, -4.4 }, { -6.6, 0.9, -4.4 } }, { { -5.7, 0.7, -5.3 }, { 5.7, 0.7, -5.3 }, { -8.8, 0.7, -3.8 }, { 8.8, 0.7, -3.8 } } }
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
			local kind = Eggs.eggs[egg]
			local rig = Rig.new(egg, 3.2 * Rig.tall(egg) / Rig.tall(kind.base)) -- у счастливого в рост входят ноги
			if kind.luck > 1 then
				LuckyEgg.seat(rig)
			end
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
	if stage == 0 or not species or not PetData.pets[species :: string] then
		return
	end
	local coat = if COAT[stage] == "" then mutation else COAT[stage]
	local rig = Rig.new(species :: string, min(7.4, Rig.heightFor(species :: string, 9)), nil, coat, species)
	local at = Rules.at(s.plot, "stand") * CF(0, 5.45 + s.heap, 0) * A(0, -0.5 * Plots.side(s.plot), 0)
	for _ = 1, 12 do
		Animator.step(rig, 1 / 30, at, "idle", 0)
	end
	s.statue = rig
	s.pose = at
end

-- Находки из мешка стоят в ряд по кромке. Последняя сначала лежит там, куда скатилась.
local function finds(s: Site)
	if s.found then
		s.found:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Finds"
	local c, m = Rules.CURIO, -Plots.side(s.plot)
	for k = 1, #s.finds do
		local w = tonumber(string.sub(s.finds, k, k)) or 1
		local id = Balloon.FIND[w]
		if Rig.exists(id) then
			Rig.static(id, Rig.tall(id) * 0.8, s.frame * CF((c[1] + (w - 1) * c[3]) * m, 0.1, c[2]) * A(0, 0.4 * sin(w * 2.7), 0), nil, f)
		end
	end
	f.Parent = s.folder
	s.found = f
end

-- Стоящее вдавлено в снег на y: под упавшим мешком.
local function lower(s: Site, id: string, y: number)
	local thing = s.things[id]
	if not thing or thing.drop == y then
		return
	end
	local step = V3(0, y - thing.drop, 0)
	thing.drop = y
	for _, p in thing.folder:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Firm" then
			p.CFrame += step
		end
	end
	if id == "wheel" then
		s.moved = true
	elseif id == "stand" and s.statue and s.pose then
		s.statue:place(s.pose + V3(0, y, 0))
	elseif id == "stove" then
		for _, n in nests[s] or {} do
			n.rig:place(n.at + V3(0, y, 0))
		end
	end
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
	if s.air then
		Balloon.destroy(s.air)
	end
	s.folder:Destroy()
end
local function text(player: Player, name: string): string
	return (player:GetAttribute(name) :: string?) or ""
end
-- Пока шар несёт мешок, на уступе стоит прежнее: новое появляется там, где мешок раскрылся.
local function settle(s: Site, now: number)
	local step, _, stones = Trek.read(text(s.player, "Camp"))
	local land = Trek.readDown(text(s.player, "Down"))
	if land then
		local next = Trek.next(land.step)
		if now < land.at + (if next.id == "stand" then Balloon.HIT + 0.05 else Balloon.SHOWN) then
			step, stones = land.step, land.stones
		end
	end
	if s.step == step and s.stones == stones then
		return
	end
	local was, all = s.built, s.step < 0
	local pile = s.stones ~= stones
	s.step, s.stones, s.built = step, stones, Trek.built(step)
	for _, id in Trek.IDS do
		if all or was[id] ~= s.built[id] or id == "stand" and pile then
			table.insert(s.todo, function()
				place(s, id, s.built[id])
				if id == "stand" then
					statue(s)
				elseif id == "stove" then
					eggs(s)
				end
			end)
		end
	end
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
		local new: Site = { player = player, plot = plot, folder = f, frame = Rules.frame(plot), step = -1, stones = 0, built = Trek.built(0), things = {}, todo = {}, wheel = nil, turn = 0, spin = "", moved = true, eggs = "", list = {}, stand = "", statue = nil, steam = nil, air = nil, host = nil, finds = "", found = nil, heap = 0, pose = nil }
		sites[player], s = new, new
		table.insert(new.todo, function()
			ground(new)
		end)
		table.insert(new.todo, function()
			local h: Balloon.Host = { player = player, plot = plot, own = player == Env.player, folder = f, step = 0, stones = 0, busy = false, name = model, hear = hear, lower = function(id: string, y: number)
				lower(new, id, y)
			end }
			new.host, new.air = h, Balloon.new(h)
		end)
	end
	settle(s, Place.now())
	local got = text(player, "Curios")
	if s.finds ~= got and text(player, "Down") == "" or s.finds == "" and got ~= "" and not s.found and s.step >= 0 and not s.todo[1] and not (s.air and s.air.find) then
		s.finds = got
		table.insert(s.todo, function()
			finds(s)
		end)
	end
	local list, figure = text(player, "Stove"), string.match(text(player, "Team"), "^[%w_]+:%w+") or "" -- на памятнике вожак упряжки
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
	local thing = s.things.wheel :: Thing?
	rig:place(Rules.at(s.plot, "wheel") + V3(0, if thing then thing.drop else 0, 0))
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
	local at, p = Rules.at(plot, id), Rules.spot(plot, id)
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
		hear(out.at.Position, "giant_caterpillar.roar", 1, 1, 700) -- запись морской раковины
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

-- У шара: провожает и встречает. Камеру сцены держит Place, пока игрок не сошёл с места.
local function watch(one: Place.One, m: Place.Mark, t: number): (CFrame, Stance.Spec, any, string, number?)
	local s = host(m.a)
	local air = s and s.air
	if not s or not air then
		return one.start, REST.s, REST.o, "none", nil
	end
	local stand = Rules.spot(m.a, "balloon")
	local face = air.at.Position
	local up = air.head.mouth() + V3(0, 5, 0)
	if m.kind == "call" and air.land then
		local id = Trek.next(air.land.step).id
		face = Rules.at(m.a, id).Position
		up = if t < 2.4 then up elseif t < 4.4 then face + V3(0, 7, 0) else Balloon.busy(air, t) or face + V3(0, 11, 0)
	end
	local at = CFrame.lookAt(stand, V3(face.X, stand.Y, face.Z))
	local out = if m.kind == "call" then Man.meet(at, t, m.b, one.start, body(one), up) else Man.send(at, t, m.b, one.start, body(one), up)
	return out.at, out.s, out.o, out.name, out.soft
end
local function film(_: Place.One, m: Place.Mark, t: number): (CFrame?, number)
	local s = host(m.a)
	if s and s.air then
		local at, fov = Balloon.view(s.air, m.kind, t)
		Env.film = at ~= nil
		return at, fov
	end
	return nil, 70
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
local calling = false
local function sail(name: string)
	if not calling then
		calling = true
		if Hud.ask(name) then
			Sound.play("click")
		end
		calling = false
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
			-- Одна кнопка у шара: на снегу «Отправить», в небе «Позвать», когда в мешке есть хоть один ящик.
			local state = s.air and Balloon.state(s.air, Place.now())
			if state == "rest" then
				add("balloon", Rules.REACH.balloon, 5, 6, "yeti_balloon", "sky_send", "", function()
					sail("Balloon.Send")
				end)
			elseif s.air and state == "sky" and Balloon.loaded(s.air) then
				add("balloon", Rules.REACH.balloon, 2, 4, "haul_snow", "sky_call", "", function()
					sail("Balloon.Call")
				end)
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
	local one = Place.all[Env.player]
	if Env.film and not (one and one.mark and one.mark.place == "balloon") then
		Env.film = false
	end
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
		local air, h = s.air, s.host
		if air and h then
			h.step, h.stones, h.busy = s.step, s.stones, s.todo[1] ~= nil
			if air.mode == "home" then -- шар садится: смену постройки ждём покадрово
				settle(s, now)
			end
			local up = seen(air.at.Position + V3(0, 26, 0), 48)
			Balloon.step(air, dt, now, max(far, up))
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
	Place.add("balloon", { at = MID, far = FAR, build = build, pose = watch, view = film, swift = 0.4, jump = stay, roam = function(m: Place.Mark, t: number): boolean
		return t > 2.5
	end, offer = none })
	Place.add("horn", { at = MID, far = FAR, build = build, pose = blow, jump = stay, roam = still, offer = none })
end
return Bluff
