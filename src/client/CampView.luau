--!strict
-- Лагерь: дорога к старту, восемь площадок игроков, площадь у костра с торговцем, санями и пьедесталом, доска следов,
-- пещера спящего йети, замкнутая горами долина. Всё рисует клиент по атрибутам игроков.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Track = require(Shared:WaitForChild("Track"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Path = require(script.Parent.Path)
local Animator = require(script.Parent.Animator)
local TrackView = require(script.Parent.TrackView)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Camp = {}
local folder = Instance.new("Folder")
folder.Name = "Camp"

type Runner = { rig: Rig.Rig, at: CFrame, mill: Rig.Rig, row: number, reach: number }
type Plot = {
	key: string, team: string, members: { Party.Member }, folder: Folder, pets: { Runner },
	nests: { { rig: Rig.Rig, at: CFrame, ready: number, label: TextLabel } }, party: any, base: CFrame,
}
type Station = { window: string, at: Vector3, ring: Part, inside: boolean }
local plots: { [Player]: Plot } = {}
local lively: { { rig: Rig.Rig, at: CFrame } } = {} -- костёр, флаги, фонари: у них качаются узлы
local stations: { Station } = {}
local lastX: { [Player]: number } = {}
local yeti: Rig.Rig? = nil
local YETI = CFrame.new(96, 0, -150) * CFrame.Angles(0, 2.5, 0)
local BELT = 1.5 -- шаг планок полотна

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end

local function billboard(parent: BasePart, size: UDim2, offset: Vector3): (BillboardGui, TextLabel)
	local g = Ui.new("BillboardGui", { Size = size, StudsOffsetWorldSpace = offset, AlwaysOnTop = false, MaxDistance = 220, LightInfluence = 0 }, parent)
	local label = Ui.text(g, "", UDim2.new(), UDim2.fromScale(1, 1), 24)
	label.TextScaled = true
	return g, label
end

local function alive(id: string, at: CFrame)
	local rig = Rig.new(id)
	rig:place(at)
	table.insert(lively, { rig = rig, at = at })
end

-- Круг на снегу: зашёл в него, открылось окно.
local function station(window: string, icon: string, at: Vector3, color: string)
	local ring = Make.part(Vector3.new(0.5, 13, 13), CFrame.new(at + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), c(color), folder, Enum.Material.Neon, Enum.PartType.Cylinder)
	ring.Transparency = 0.45
	ring.CastShadow = false
	local anchor = Make.anchor(CFrame.new(at + Vector3.new(0, 9, 0)), folder)
	local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(9, 9), LightInfluence = 0, MaxDistance = 260 }, anchor)
	Ui.icon(g, icon, UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.72, 0.72))
	local label = Ui.text(g, L.t(window), UDim2.fromScale(0, 0.7), UDim2.fromScale(1, 0.28), 24)
	label.TextScaled = true
	table.insert(stations, { window = window, at = at, ring = ring, inside = false })
end

local board: Frame
-- Доска «Следы»: кто бегает по нынешней трассе.
local function drawBoard()
	board:ClearAllChildren()
	Ui.text(board, L.t("tracks"), UDim2.fromScale(0, 0.01), UDim2.fromScale(1, 0.14), 62, { color = c("FFE04A") })
	local y = 0.17
	for _, w in Track.wildOf((Workspace:GetAttribute("TrackSeed") :: number?) or 1) do
		if w.pet ~= "" and y < 0.95 then
			local pet = PetData.pets[w.pet]
			local rarity = PetData.RARITY[pet.rarity]
			Ui.text(board, L.name(pet), UDim2.fromScale(0.03, y), UDim2.fromScale(0.68, 0.11), 44, { align = Enum.TextXAlignment.Left, color = c(rarity.color) })
			Ui.text(board, `{L.num(w.d)} {L.t("m")}`, UDim2.fromScale(0.7, y), UDim2.fromScale(0.27, 0.11), 44, { align = Enum.TextXAlignment.Right })
			y += 0.115
		end
	end
end

local podium: { { rig: Rig.Rig?, key: string, at: CFrame, label: TextLabel } } = {}
-- Пьедестал: трое с лучшим рекордом на сервере и их сильнейшие звери.
local function drawPodium()
	local rows: { { name: string, best: number, pet: Party.Member } } = {}
	for _, player in Env.players() do
		local best = (player:GetAttribute("Best") :: number?) or 0
		local team = Party.parse(player:GetAttribute("Team") :: string?)
		if best > 0 and #team > 0 then
			table.sort(team, function(a, b)
				return PetData.power(a.s, a.m) > PetData.power(b.s, b.m)
			end)
			table.insert(rows, { name = player.DisplayName, best = best, pet = team[1] })
		end
	end
	table.sort(rows, function(a: any, b: any): boolean
		return a.best > b.best
	end)
	for i, spot in podium do
		local row = rows[i]
		local key = if row then `{row.pet.s}:{row.pet.m}` else ""
		spot.label.Text = if row then `{i}. {row.name}\n{L.num(row.best)} {L.t("m")}` else ""
		if key ~= spot.key then
			spot.key = key
			if spot.rig then
				spot.rig:destroy()
				spot.rig = nil
			end
			if row then
				spot.rig = Party.petRig(row.pet.s, row.pet.m, 10 - i, 11)
			end
		end
	end
end

function Camp.build()
	folder.Parent = Rig.root
	-- Дорога от площади к старту.
	for i = 0, 17 do
		local z = 176 - i * 20
		local road = Make.part(Vector3.new(44, 0.6, 20), CFrame.new(0, 0.05, z), if i % 2 == 0 then c("FFF4D6") else c("FFE9B8"), folder)
		TrackView.studs(road, road.Color)
		for side = -1, 1, 2 do
			Make.part(Vector3.new(3, 2.2, 20), CFrame.new(side * 23.5, 0.6, z), if i % 2 == 0 then c("FF5C7A") else Color3.new(1, 1, 1), folder)
		end
	end
	-- Круглая площадь у костра.
	local plaza = Make.part(Vector3.new(0.6, 124, 124), CFrame.new(0, 0.06, 232) * CFrame.Angles(0, 0, math.pi / 2), c("FFF4D6"), folder, nil, Enum.PartType.Cylinder)
	plaza.CastShadow = false
	Make.part(Vector3.new(0.5, 132, 132), CFrame.new(0, 0.04, 232) * CFrame.Angles(0, 0, math.pi / 2), c("FF5C7A"), folder, nil, Enum.PartType.Cylinder).CastShadow = false
	Rig.static("start_gate", nil, CFrame.new(0, 0, Path.START_Z + 62), nil, folder)
	-- Старт виден из лагеря: снежная дорога уходит вдаль.
	for i = 0, 24 do
		local d = i * 20 + 10
		local at = Path.frame(d)
		local road = Make.part(Vector3.new(Balance.TRACK_HALF * 2 + 2, 5, 21.4), at * CFrame.new(0, -2.55, 0), if i % 2 == 0 then c("EAF6FF") else c("DDEDFA"), folder)
		road.Name = "Far"
		for side = -1, 1, 2 do
			Make.part(Vector3.new(3.4, 3.6, 21.2), at * CFrame.new(side * (Balance.TRACK_HALF + 2.2), -0.45, 0), if i % 2 == 0 then c("5FB8FF") else Color3.new(1, 1, 1), folder).Name = "Far"
			Make.part(Vector3.new(150, 6, 23), at * CFrame.new(side * (Balance.TRACK_HALF + 78), -5.45, 0), c("BFE4FF"), folder).Name = "Far"
		end
	end
	-- Горы стоят кольцом в два ряда, проём только там, где уходит трасса.
	local rand = Track.rng(77)
	for i = 0, 33 do
		local a = i / 34 * math.pi * 2
		local far = i % 2 == 0
		local r = (if far then 400 else 320) + rand() * 40
		local pos = Vector3.new(math.cos(a) * r, -8, 30 + math.sin(a) * r)
		if pos.Z > -120 or math.abs(pos.X) > 190 then
			local id = if far then "mount_b" else "mount_a"
			Rig.static(id, Rig.tall(id) * (0.8 + rand() * 0.5), CFrame.new(pos) * CFrame.Angles(0, rand() * 6.28, 0), nil, folder)
		end
	end
	Rig.static("snow_big", nil, CFrame.new(-210, -4, 250) * CFrame.Angles(0, -2.2, 0), nil, folder)
	-- Лес по склонам и мелочь.
	local TREES = { "pine_a", "pine_b", "snow_a", "pine_a", "snow_b", "pine_c", "snow_c" }
	for i = 1, 64 do
		local side = if i % 2 == 0 then 1 else -1
		local x, z = side * (116 + rand() * 150), 300 - rand() * 440
		local id = TREES[1 + math.floor(rand() * #TREES)]
		if (Vector3.new(x, 0, z) - YETI.Position).Magnitude > 48 then
			Rig.static(id, Rig.tall(id) * (0.8 + rand() * 0.5), CFrame.new(x, -0.3, z) * CFrame.Angles(0, rand() * 6.28, 0), nil, folder)
		end
	end
	for i = 1, 40 do
		local side = if i % 2 == 0 then 1 else -1
		local id = if rand() < 0.5 then "snow_bit1" else "snow_bit2"
		Rig.static(id, Rig.tall(id) * (0.8 + rand() * 0.8), CFrame.new(side * (104 + rand() * 60), 0, 290 - rand() * 420) * CFrame.Angles(0, rand() * 6.28, 0), nil, folder)
	end
	for side = -1, 1, 2 do
		Rig.static("cabin", nil, CFrame.new(side * 92, 0, 262) * CFrame.Angles(0, side * 0.9, 0), nil, folder)
		for i = 0, 4 do
			alive("lantern", CFrame.new(side * 27, 0, 168 - i * 76) * CFrame.Angles(0, side * math.pi / 2, 0))
		end
		for i = 0, 6 do
			Rig.static("fence", nil, CFrame.new(side * 106, 0, 158 - i * 44) * CFrame.Angles(0, math.pi / 2, 0), nil, folder)
		end
	end
	-- Площадь.
	Rig.static("lodge", nil, CFrame.new(0, 0, 296), nil, folder)
	Rig.static("stall", nil, CFrame.new(-44, 0, 236) * CFrame.Angles(0, -math.pi / 2, 0), nil, folder)
	Rig.static("garage", nil, CFrame.new(44, 0, 236) * CFrame.Angles(0, math.pi / 2, 0), nil, folder)
	Rig.static("podium", nil, CFrame.new(0, 0, 262), nil, folder)
	for i, spot in { { 0, 6 }, { -8.6, 4.2 }, { 8.6, 3 } } do
		local at = CFrame.new(spot[1], spot[2], 262)
		local _, label = billboard(Make.anchor(at * CFrame.new(0, 12, 0), folder), UDim2.fromScale(9, 3.6), Vector3.zero)
		label.TextColor3 = c(({ "FFE04A", "E6F0FF", "FFB27A" })[i])
		podium[i] = { rig = nil, key = "", at = at, label = label }
	end
	alive("campfire", CFrame.new(0, 0.3, 222))
	Make.emitter(Make.anchor(CFrame.new(0, 4, 222), folder), { color = c("FFB347"), color2 = c("FF5A1F"), size = 1.4, life = 1.6, speed = 9, spread = 24, rate = 14, gravity = -4 })
	for i = 1, 4 do
		alive("flag", CFrame.new((if i % 2 == 0 then 1 else -1) * 30, 0, if i > 2 then 186 else -112))
	end
	-- Доска следов у ворот.
	local boardAt = CFrame.new(-42, 0, -146) * CFrame.Angles(0, -2.6, 0)
	Rig.static("board", nil, boardAt, nil, folder)
	local face = Make.part(Vector3.new(17, 11, 0.2), boardAt * CFrame.new(0, 9, -1.4), c("3A2618"), folder)
	face.Transparency = 1
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 50, LightInfluence = 0.2, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, face)
	board = Ui.box(g, UDim2.new(), UDim2.fromScale(1, 1))
	drawBoard()
	Workspace:GetAttributeChangedSignal("TrackSeed"):Connect(drawBoard)
	-- Пещера, в которой спит король йети.
	Rig.static("cave", nil, YETI * CFrame.new(0, 0, 10), nil, folder)

	station("trade", "coin", Vector3.new(-28, 0, 236), "FFD93D")
	station("garage", "vip", Vector3.new(26, 0, 236), "FF6B7A")
	station("top", "crown", Vector3.new(0, 0, 244), "C79BFF")
	station("tracks", "paw", Vector3.new(-32, 0, -132), "5CD6FF")
end

-- Дальняя дорога мешает настоящей трассе: на время заезда прячется.
function Camp.far(on: boolean)
	for _, part in folder:GetChildren() do
		if part.Name == "Far" then
			(part :: BasePart).Transparency = if on then 0 else 1
		end
	end
end

local function clearPlot(plot: Plot)
	for _, p in plot.pets do
		p.rig:destroy()
		p.mill:destroy()
	end
	for _, n in plot.nests do
		n.rig:destroy()
	end
	if plot.party then
		plot.party:destroy()
	end
	plot.folder:Destroy()
end

-- Звери на дорожках: самые крупные сзади и по центру, остальные перед ними.
local function fillPets(plot: Plot, tread: number)
	for _, p in plot.pets do
		p.rig:destroy()
		p.mill:destroy()
	end
	plot.pets = {}
	local order = {}
	for i in plot.members do
		order[i] = i
	end
	table.sort(order, function(a: number, b: number): boolean
		return Party.reach(plot.members[a], 6, 1) > Party.reach(plot.members[b], 6, 1)
	end)
	local back = math.ceil(#order / 4)
	local millId = "mill_" .. math.ceil(tread / 2)
	for i, row in order do
		local pet = plot.members[row]
		local rear = i <= back
		local count = if rear then back else #order - back
		local slot = if rear then i else i - back
		local gap = 66 / math.max(count, 1)
		-- Все бегут к старту трассы, боком к дороге: табло не закрывает зверя.
		local at = CFrame.new((plot.base * CFrame.new(-33 + gap * (slot - 0.5), 0.8, if rear then 22 else -4)).Position)
		local width = math.clamp(Party.reach(pet, 6, 1) * 0.8, 6, gap - 0.8)
		local k = width / 10
		local mill = Rig.new(millId, Rig.tall(millId) * k)
		mill:place(at)
		local reach = math.min(Party.reach(pet, 6, 1), gap * 0.95, 24)
		table.insert(plot.pets, { rig = Party.petRig(pet.s, pet.m, reach, gap * 1.2), at = at * CFrame.new(0, 2.2 * k, 0.6 * k), mill = mill, row = row, reach = gap * 0.95 })
	end
end

-- Подрос: та же площадка, новый рост, вспышка и надпись.
local function grow(player: Player, plot: Plot, members: { Party.Member })
	for _, p in plot.pets do
		local pet = members[p.row]
		if pet.level ~= plot.members[p.row].level then
			local old = p.rig
			p.rig = Party.petRig(pet.s, pet.m, math.min(Party.reach(pet, 6, 1), p.reach, 24), p.reach * 1.26)
			old:destroy()
			if player == Env.player and player:GetAttribute("Running") ~= true then
				Fx.burst(p.at * CFrame.new(0, p.rig.height * 0.5, 0), 22, { color = c("B8FF3D"), color2 = c("FFE04A"), size = 2, life = 0.8, speed = 20 })
				local anchor = Make.anchor(p.at * CFrame.new(0, p.rig.height + 3, 0), plot.folder)
				local _, label = billboard(anchor, UDim2.fromScale(12, 3), Vector3.zero)
				label.Text, label.TextColor3 = L.t("age", pet.level) .. "!", c("B8FF3D")
				Sound.play("level")
				Ui.tween(anchor, 1.6, { CFrame = anchor.CFrame * CFrame.new(0, 6, 0) }, Enum.EasingStyle.Quad)
				task.delay(1.7, anchor.Destroy, anchor)
			end
		end
	end
	plot.members = members
end

local function makePlot(player: Player, key: string): Plot
	local f = Instance.new("Folder")
	f.Name = "Plot_" .. player.Name
	f.Parent = folder
	local base = State.plotFrame((player:GetAttribute("Plot") :: number?) or 1)
	local tread = (player:GetAttribute("Tread") :: number?) or 1
	local tier = Balance.treadmills[tread]
	local team = (player:GetAttribute("Team") :: string?) or ""
	local plot: Plot = { key = key, team = team, members = Party.parse(team), folder = f, pets = {}, nests = {}, party = nil, base = base }
	-- Настил с яркой каймой цвета дорожек.
	Make.part(Vector3.new(70, 0.8, 72), base * CFrame.new(0, 0.1, 4), c(tier.color):Lerp(Color3.new(1, 1, 1), 0.2), f)
	local top = Make.part(Vector3.new(66, 1, 68), base * CFrame.new(0, 0.3, 4), c("F4FAFF"), f)
	TrackView.studs(top, top.Color)
	fillPets(plot, tread)
	-- Гнёзда у дороги.
	local slots = (player:GetAttribute("NestSlots") :: number?) or 3
	local list: { { egg: string, at: number } } = {}
	for egg: any, at: any in string.gmatch((player:GetAttribute("Nests") :: string?) or "", "([%w_]+)@(%d+)") do
		table.insert(list, { egg = egg, at = tonumber(at) :: number })
	end
	for i = 1, slots do
		local at = base * CFrame.new((i - (slots + 1) / 2) * 10.5, 0.8, -23)
		Rig.static("nest", nil, at, nil, f)
		local row = list[i]
		if row and Eggs.eggs[row.egg] then
			local _, label = billboard(Make.anchor(at * CFrame.new(0, 9.4, 0), f), UDim2.fromScale(8, 2.4), Vector3.zero)
			table.insert(plot.nests, { rig = Rig.new(row.egg), at = at * CFrame.new(0, 1.2, 0), ready = row.at, label = label })
		end
	end
	-- Табличка владельца.
	local sign = Make.anchor(base * CFrame.new(0, 28, 20), f)
	local _, name = billboard(sign, UDim2.fromScale(30, 5), Vector3.zero)
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	name.Text = (if player:GetAttribute("Pass_Vip") then "[VIP] " else "") .. player.DisplayName .. (if rebirths > 0 then `  ★{rebirths}` else "")
	name.TextColor3 = if player == Env.player then c("FFE04A") else Color3.new(1, 1, 1)
	return plot
end

local function plotKey(player: Player): string
	local keys = {}
	for i, name in { "Plot", "Nests", "Tread", "NestSlots", "Rebirths", "Pass_Vip" } do
		keys[i] = tostring(player:GetAttribute(name))
	end
	return table.concat(keys, "|")
end

-- Чужие сани на трассе.
local function other(player: Player, plot: Plot, dt: number)
	local running = player:GetAttribute("Running") == true
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not running or not root or root.Position.Z > Path.START_Z + 40 then
		if plot.party then
			plot.party:destroy()
			plot.party = nil
		end
		return
	end
	if not plot.party then
		plot.party = Party.new(Party.parse(player:GetAttribute("Team") :: string?), (player:GetAttribute("Sled") :: string?) or "sled_start")
	end
	local d = Path.START_Z - root.Position.Z
	local cx, cy = Track.curve(d)
	local x = root.Position.X - cx
	local before = lastX[player] or x
	lastX[player] = x
	plot.party:update(dt, d, x, math.max(0, root.Position.Y - cy - 5.5), math.max(30, root.AssemblyLinearVelocity.Magnitude), math.clamp((x - before) / math.max(dt, 0.001), -60, 60), "run")
end

-- Ничего не изменилось, кроме уровней: звери подрастают на месте.
local function sync(player: Player): Plot
	local key = plotKey(player)
	local team = (player:GetAttribute("Team") :: string?) or ""
	local plot = plots[player]
	if plot and plot.key == key then
		if plot.team ~= team then
			local members = Party.parse(team)
			local same = #members == #plot.members
			for i, pet in plot.members do
				same = same and members[i] ~= nil and members[i].s == pet.s and members[i].m == pet.m
			end
			plot.team = team
			if same then
				grow(player, plot, members)
			else
				plot.members = members
				fillPets(plot, (player:GetAttribute("Tread") :: number?) or 1)
			end
		end
		return plot
	end
	if plot then
		clearPlot(plot)
	end
	plot = makePlot(player, key)
	plots[player] = plot
	return plot
end

local slow = 0
function Camp.update(dt: number, inCamp: boolean)
	local seen: { [Player]: boolean } = {}
	local now = Workspace:GetServerTimeNow()
	local t = os.clock()
	for _, player in Env.players() do
		if player:GetAttribute("Plot") and player:GetAttribute("Team") then
			seen[player] = true
			local plot = sync(player)
			if player ~= Env.player then
				other(player, plot, dt)
			end
			if inCamp then
				local away = player:GetAttribute("Running") == true
				for _, p in plot.pets do
					if away then
						-- Звери уехали: на площадке остаются пустые дорожки.
						p.rig:place(CFrame.new(0, -500, 0))
					else
						Animator.step(p.rig, dt, p.at, "run", 26)
						-- Полотно едет под лапами: сдвиг на шаг планки незаметен.
						p.mill:shift("Belt", CFrame.new(0, 0, (t * 26 % (BELT * p.mill.scale))))
						p.mill:place(p.at * CFrame.new(0, -2.2 * p.mill.scale, -0.6 * p.mill.scale))
					end
				end
				for i, n in plot.nests do
					local ready = n.ready <= now
					n.label.Text = if ready then L.t("hatch") .. "!" else L.time(n.ready - now)
					n.label.TextColor3 = if ready then c("B8FF3D") else Color3.new(1, 1, 1)
					local wobble = if ready then math.sin(t * 18) * 0.16 * math.max(0, math.sin(t * 3 + i)) else math.sin(t * 2 + i) * 0.03
					local hop = if ready then math.abs(math.sin(t * 3 + i)) * 0.8 else 0
					n.rig:place(n.at * CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, wobble))
				end
			end
		end
	end
	for player, plot in plots do
		if not seen[player] then
			clearPlot(plot)
			plots[player] = nil
		end
	end
	Fx.update(dt)
	if not inCamp then
		return
	end
	for i, item in lively do
		item.rig:set("Flame", math.sin(t * 7) * 0.08, t * 1.5, math.cos(t * 9) * 0.08)
		item.rig:set("Flag", 0, math.sin(t * 2.6 + i) * 0.3 + math.sin(t * 7 + i) * 0.08)
		item.rig:set("Lamp", math.sin(t * 1.9 + i) * 0.07, 0, math.sin(t * 2.3 + i * 2) * 0.09)
		item.rig:place(item.at)
	end
	-- Йети спит, пока его не разбудят.
	local event = ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > now
	if not yeti and Rig.exists("yeti_king") then
		yeti = Rig.new("yeti_king", Rig.heightFor("yeti_king", 26), nil, "normal", "yeti_king")
	end
	if yeti then
		Animator.step(yeti, dt, YETI, if event then "roar" else "sleep", 0)
	end
	for _, spot in podium do
		if spot.rig then
			Animator.step(spot.rig, dt, spot.at, "idle", 0)
		end
	end
	slow -= dt
	if slow <= 0 then
		slow = 1
		drawPodium()
	end
	-- Станции: шаг в круг открывает окно, второй раз только после выхода.
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, s in stations do
		s.ring.Transparency = 0.45 + 0.2 * math.sin(t * 3)
		if root then
			local inside = (Vector3.new(root.Position.X, 0, root.Position.Z) - s.at).Magnitude < 6.5
			local open = Hud.open
			if inside and not s.inside and open then
				open(s.window)
			end
			s.inside = inside
		end
	end
end

return Camp
