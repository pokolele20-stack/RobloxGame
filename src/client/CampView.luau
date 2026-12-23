--!strict
-- Лагерь: дорога к старту, восемь площадок игроков, площадь у костра с торговцем, санями и пьедесталом, доска следов,
-- пещера спящего йети, замкнутая горами долина. Всё рисует клиент по атрибутам игроков.
-- Здесь же своя беговая дорожка игрока и указатели новичку: готовое яйцо, дорожка, ворота.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Drill = require(Shared:WaitForChild("Drill"))
local Journey = require(Shared:WaitForChild("Journey"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Track = require(Shared:WaitForChild("Track"))
local Plots = require(Shared:WaitForChild("Plots"))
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
local Hatch = require(script.Parent.Hatch)
local L = require(script.Parent.L10n)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Camp = {}
local folder = Instance.new("Folder")
folder.Name = "Camp"

type Runner = { rig: Rig.Rig, at: CFrame, mill: Rig.Rig, block: Part, row: number, reach: number, prompt: ProximityPrompt?, click: ClickDetector? }
type Nest = { rig: Rig.Rig, at: CFrame, ready: number, label: TextLabel, prompt: ProximityPrompt?, click: ClickDetector? }
type Plot = {
	key: string, team: string, members: { Party.Member }, folder: Folder, pets: { Runner },
	eggs: string, nests: { Nest }, party: any, base: CFrame, mill: Rig.Rig, sign: BillboardGui?,
}
type Station = { window: string, at: Vector3, ring: Part, inside: boolean }
local plots: { [Player]: Plot } = {}
local lively: { { rig: Rig.Rig, at: CFrame } } = {} -- костёр, флаги, фонари: у них качаются узлы
local stations: { Station } = {}
local lastX: { [Player]: number } = {}
local yeti: Rig.Rig? = nil
local YETI = CFrame.new(96, 0, -150) * CFrame.Angles(0, 2.5, 0)
local BELT = 1.5 -- шаг планок полотна
local GATE = Path.START_Z + 62 -- ворота на дороге
-- Настил по уровню дорожек. Краски темнее снега: площадку видно с любого конца лагеря.
local DECK = { "A8713F", "4E8A3E", "2F6AA8", "6B4FA0", "C8662A", "B03A38", "CF9A2E", "343063" }
local sites: { Folder } = {} -- свободные площадки: рама на снегу и лес внутри

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end

local function billboard(parent: BasePart, size: UDim2, offset: Vector3): (BillboardGui, TextLabel)
	local g = Ui.new("BillboardGui", { Size = size, StudsOffsetWorldSpace = offset, AlwaysOnTop = false, MaxDistance = 220, LightInfluence = 0 }, parent)
	local label = Ui.text(g, "", UDim2.new(), UDim2.fromScale(1, 1), 24, { over = true })
	label.TextScaled = true
	return g, label
end

local function alive(id: string, at: CFrame)
	local rig = Rig.new(id)
	rig:place(at)
	table.insert(lively, { rig = rig, at = at })
end

-- Невидимая преграда.
local function solid(size: Vector3, at: CFrame, parent: Instance?): Part
	local p = Make.part(size, at, Color3.new(1, 1, 1), parent or folder)
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
	return p
end

-- Постройка, сквозь которую не пройти.
local function house(id: string, at: CFrame)
	local model = Rig.static(id, nil, CFrame.identity, nil, folder)
	local middle, size = model:GetBoundingBox()
	model:PivotTo(at)
	solid(size * Vector3.new(0.8, 1, 0.8), at * middle)
end

-- Круг на снегу: зашёл в него, открылось окно.
local function station(window: string, at: Vector3, color: string)
	local ring = Make.part(Vector3.new(0.5, 13, 13), CFrame.new(at + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), c(color), folder, Enum.Material.Neon, Enum.PartType.Cylinder)
	ring.Transparency = 0.45
	ring.CastShadow = false
	local anchor = Make.anchor(CFrame.new(at + Vector3.new(0, 9, 0)), folder)
	local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(12, 3.4), LightInfluence = 0, MaxDistance = 260 }, anchor)
	local plank = Ui.pic(g, "station", UDim2.new(), UDim2.fromScale(1, 1), Ui.C.timber)
	local label = Ui.text(plank, L.t(window), UDim2.fromScale(0.1, 0.12), UDim2.fromScale(0.8, 0.66), 24, { color = Ui.CREAM })
	label.TextScaled = true
	table.insert(stations, { window = window, at = at, ring = ring, inside = false })
end

local board: Frame
-- Доска «Следы»: кто бегает по нынешней трассе.
local function drawBoard()
	board:ClearAllChildren()
	Ui.text(board, L.t("tracks"), UDim2.fromScale(0, 0.01), UDim2.fromScale(1, 0.14), 62)
	local y = 0.17
	for _, w in Track.wildOf((Workspace:GetAttribute("TrackSeed") :: number?) or 1) do
		if w.pet ~= "" and y < 0.95 then
			local pet = PetData.pets[w.pet]
			Ui.text(board, L.name(pet), UDim2.fromScale(0.03, y), UDim2.fromScale(0.68, 0.11), 44, { align = Enum.TextXAlignment.Left, color = Ui.RANK[pet.rarity] })
			Ui.text(board, L.t("far", L.far(w.d)), UDim2.fromScale(0.7, y), UDim2.fromScale(0.27, 0.11), 44, { align = Enum.TextXAlignment.Right })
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
		spot.label.Text = if row then `{row.name}\n{L.t("far", L.far(row.best))}` else ""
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
	-- Дорога от площади до самого начала трассы.
	for i = 0, 18 do
		local long = if i == 18 then 16 else 20
		local z = 186 - i * 20 - long / 2
		local road = Make.part(Vector3.new(44, 0.6, long), CFrame.new(0, 0.05, z), if i % 2 == 0 then c("CFDDEA") else c("BFD0E1"), folder)
		TrackView.studs(road, road.Color)
		for side = -1, 1, 2 do
			Make.part(Vector3.new(3, 2.2, long), CFrame.new(side * 23.5, 0.6, z), if i % 2 == 0 then c("C8423C") else c("E9EEF3"), folder)
		end
	end
	-- Круглая площадь у костра. Верх у дороги, площади и каймы на разной высоте, иначе они мерцают.
	local plaza = Make.part(Vector3.new(0.6, 124, 124), CFrame.new(0, 0.18, 232) * CFrame.Angles(0, 0, math.pi / 2), c("CBD9E7"), folder, nil, Enum.PartType.Cylinder)
	plaza.CastShadow = false
	Make.part(Vector3.new(0.5, 132, 132), CFrame.new(0, 0, 232) * CFrame.Angles(0, 0, math.pi / 2), c("C8423C"), folder, nil, Enum.PartType.Cylinder).CastShadow = false
	Rig.static("start_gate", nil, CFrame.new(0, 0, GATE), nil, folder)
	for side = -1, 1, 2 do
		solid(Vector3.new(9, 40, 9), CFrame.new(side * 29, 20, GATE))
	end
	-- Старт виден из лагеря: снежная дорога уходит вдаль, по бокам земля до гор.
	for i = 0, 24 do
		local d = i * 20 + 10
		local at = Path.frame(d)
		local road = Make.part(Vector3.new(Balance.TRACK_HALF * 2 + 2, 5, 21.4), at * CFrame.new(0, -2.55, 0), if i % 2 == 0 then c("D3E3F1") else c("C6D9EA"), folder)
		road.Name = "Far"
		for side = -1, 1, 2 do
			Make.part(Vector3.new(3.4, 3.6, 21.2), at * CFrame.new(side * (Balance.TRACK_HALF + 2.2), -0.45, 0), if i % 2 == 0 then c("5FB8FF") else Color3.new(1, 1, 1), folder).Name = "Far"
			Make.part(Vector3.new(150, 6, 23), at * CFrame.new(side * (Balance.TRACK_HALF + 78), -5.45, 0), c("A9D0EE"), folder).Name = "Far"
		end
	end
	for side = -1, 1, 2 do
		Make.part(Vector3.new(480, 6, 520), CFrame.new(side * 380, -6, Path.START_Z - 260), c("A9D0EE"), folder).Name = "Far"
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
	-- Внутри гор игрока держат невидимые стены: точки обходят подножия, прямая между последней и первой перекрывает трассу.
	local EDGE = { { 175, -178 }, { 217, -95 }, { 252, -14 }, { 252, 74 }, { 222, 111 }, { 173, 175 }, { 113, 226 }, { 43, 271 }, { -41, 262 }, { -118, 234 }, { -190, 189 }, { -242, 118 }, { -249, 30 }, { -223, -51 }, { -182, -122 }, { -175, -178 } }
	for i, at in EDGE do
		local from, to = Vector3.new(at[1], 40, at[2]), Vector3.new(EDGE[i % #EDGE + 1][1], 40, EDGE[i % #EDGE + 1][2])
		solid(Vector3.new(4, 100, (to - from).Magnitude + 4), CFrame.lookAt((from + to) / 2, to))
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
	-- Свободная площадка не пустует: рама и деревья, пока не придёт хозяин.
	for i = 1, 8 do
		local site = Instance.new("Folder")
		site.Name = "Site"
		sites[i] = site
		local base = Plots.frame(i)
		for side = -1, 1, 2 do
			Make.part(Vector3.new(69, 0.7, 1.6), base * CFrame.new(0, 0.1, 4 + side * 34), Ui.C.timber, site)
			Make.part(Vector3.new(1.6, 0.7, 69), base * CFrame.new(side * 33.5, 0.1, 4), Ui.C.timber, site)
		end
		for k = 1, 7 do
			local id = TREES[1 + math.floor(rand() * #TREES)]
			local at = base * CFrame.new(-26 + (k - 1) % 4 * 17 + rand() * 6, 0, (if k > 4 then -2 else 22) + rand() * 10)
			Rig.static(id, Rig.tall(id) * (0.6 + rand() * 0.4), CFrame.new(at.Position) * CFrame.Angles(0, rand() * 6.28, 0), nil, site)
		end
	end
	-- Изгородь у края лагеря, под горами и вдоль начала трассы.
	for i = 0, 11 do
		for side = -1, 1, 2 do
			local x = side * (31 + i * 12.5)
			if x < 55 then -- справа край держит пещера
				Rig.static("fence", nil, CFrame.new(x, 0, -174), nil, folder)
			end
		end
	end
	for side = -1, 1, 2 do
		house("cabin", CFrame.new(side * 92, 0, 262) * CFrame.Angles(0, side * 0.9, 0))
		for i = 0, 4 do
			alive("lantern", CFrame.new(side * 27, 0, 168 - i * 76) * CFrame.Angles(0, side * math.pi / 2, 0))
		end
		for i = 0, 6 do
			Rig.static("fence", nil, CFrame.new(side * 106, 0, 158 - i * 44) * CFrame.Angles(0, math.pi / 2, 0), nil, folder)
		end
	end
	-- Площадь.
	house("lodge", CFrame.new(0, 0, 296))
	house("stall", CFrame.new(-44, 0, 236) * CFrame.Angles(0, -math.pi / 2, 0))
	house("garage", CFrame.new(44, 0, 236) * CFrame.Angles(0, math.pi / 2, 0))
	house("podium", CFrame.new(0, 0, 262))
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
	house("board", boardAt)
	local face = Make.part(Vector3.new(17, 11, 0.2), boardAt * CFrame.new(0, 9, -1.4), c("3A2618"), folder)
	face.Transparency = 1
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 50, LightInfluence = 0.2, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, face)
	board = Ui.box(g, UDim2.new(), UDim2.fromScale(1, 1))
	drawBoard()
	Workspace:GetAttributeChangedSignal("TrackSeed"):Connect(drawBoard)
	-- Пещера, в которой спит король йети.
	house("cave", YETI * CFrame.new(0, 0, 10))

	station("trade", Vector3.new(-28, 0, 236), "FFD93D")
	station("garage", Vector3.new(26, 0, 236), "FF6B7A")
	station("top", Vector3.new(0, 0, 244), "C79BFF")
	station("tracks", Vector3.new(-32, 0, -132), "5CD6FF")
	station("go", Vector3.new(0, 0, GATE + 10), "FF6B4A")
end

-- Дальняя дорога мешает настоящей трассе: на время заезда прячется.
function Camp.far(on: boolean)
	for _, part in folder:GetChildren() do
		if part.Name == "Far" then
			(part :: BasePart).Transparency = if on then 0 else 1
		end
	end
end

local function clearPets(plot: Plot)
	for _, p in plot.pets do
		p.rig:destroy()
		p.mill:destroy()
		p.block:Destroy()
	end
	plot.pets = {}
end

local function clearNests(plot: Plot)
	for _, n in plot.nests do
		n.rig:destroy()
	end
	plot.nests = {}
	local old = plot.folder:FindFirstChild("Nests")
	if old then
		old:Destroy()
	end
end

local function clearPlot(plot: Plot)
	clearPets(plot)
	clearNests(plot)
	plot.mill:destroy()
	if plot.party then
		plot.party:destroy()
	end
	plot.folder:Destroy()
end

-- Зверь этого места в упряжке, если его можно тренировать прямо сейчас.
local function trainee(row: number): string?
	local data = State.data
	local uid = data and data.team[row]
	local pet = uid and data.pets[uid]
	return if pet and not Drill.grown(pet) and Drill.rested(pet, (Workspace:GetAttribute("Window") :: number?) or 0) then uid else nil
end

-- Свой зверь зовёт тренироваться так же, как готовое гнездо: клавишей, кнопкой на экране или нажатием на него.
local function invite(p: Runner, name: string)
	p.block.CanQuery = true
	p.prompt = Ui.new("ProximityPrompt", { ActionText = L.t("train"), ObjectText = name, MaxActivationDistance = 16, RequiresLineOfSight = false, Enabled = false }, p.block) :: ProximityPrompt
	p.click = Ui.new("ClickDetector", { MaxActivationDistance = 0 }, p.block) :: ClickDetector
	local function go()
		local uid = trainee(p.row)
		if uid and Hud.train_ then
			Hud.train_(uid)
		end
	end
	(p.prompt :: ProximityPrompt).Triggered:Connect(go);
	(p.click :: ClickDetector).MouseClick:Connect(go)
end

-- Звери на дорожках: самые крупные сзади и по центру, остальные перед ними.
local function fillPets(player: Player, plot: Plot, tread: number)
	clearPets(plot)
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
		local block = solid(Vector3.new(9, 12, 17) * k, at * CFrame.new(0, 6 * k, 0), plot.folder)
		local reach = math.min(Party.reach(pet, 6, 1), gap * 0.95, 24)
		local p: Runner = { rig = Party.petRig(pet.s, pet.m, reach, gap * 1.2), at = at * CFrame.new(0, 2.2 * k, 0.6 * k), mill = mill, block = block, row = row, reach = gap * 0.95 }
		if player == Env.player then
			invite(p, L.name(PetData.pets[pet.s]))
		end
		table.insert(plot.pets, p)
	end
end

-- Надпись, которая всплывает и гаснет.
local function rise(at: CFrame, text: string, color: Color3, height: number)
	local anchor = Make.anchor(at, folder)
	local _, label = billboard(anchor, UDim2.fromScale(height * 4, height), Vector3.zero)
	label.Text, label.TextColor3 = text, color
	Ui.tween(anchor, 1.6, { CFrame = at * CFrame.new(0, 6, 0) }, Enum.EasingStyle.Quad)
	task.delay(1.6, anchor.Destroy, anchor)
end

-- Подрос: та же площадка, новый рост, вспышка и надпись.
local function grow(player: Player, plot: Plot, members: { Party.Member })
	for _, p in plot.pets do
		local pet = members[p.row]
		if pet.level ~= plot.members[p.row].level then
			local old = p.rig
			p.rig = Party.petRig(pet.s, pet.m, math.min(Party.reach(pet, 6, 1), p.reach, 24), p.reach * 1.26)
			old:destroy()
			if player == Env.player and player:GetAttribute("Running") ~= true and not Hud.training then
				Fx.burst(p.at * CFrame.new(0, p.rig.height * 0.5, 0), 22, { color = c("FFC94A"), color2 = c("FFE04A"), size = 2, life = 0.8, speed = 20 })
				rise(p.at * CFrame.new(0, p.rig.height + 3, 0), L.t("age", pet.level), Ui.CREAM, 3)
				Sound.play("level")
			end
		end
	end
	plot.members = members
end

-- Гнёзда у дороги, по три в ряд. Своё готовое яйцо открывается клавишей, кнопкой на экране или нажатием на само яйцо.
local opening = false
local function openNest(slot: number)
	if opening then
		return
	end
	opening = true
	local got = Hud.ask("Nest.Open", slot)
	opening = false
	if got then
		Hatch.show(got)
	end
end

local function fillNests(player: Player, plot: Plot)
	clearNests(plot)
	plot.eggs = (player:GetAttribute("Nests") :: string?) or ""
	local f = Instance.new("Folder")
	f.Name = "Nests"
	f.Parent = plot.folder
	local list: { { egg: string, at: number } } = {}
	for egg: any, at: any in string.gmatch(plot.eggs, "([%w_]+)@(%d+)") do
		table.insert(list, { egg = egg, at = tonumber(at) :: number })
	end
	local side = Plots.side((player:GetAttribute("Plot") :: number?) or 1)
	for i = 1, (player:GetAttribute("NestSlots") :: number?) or 3 do
		local at = plot.base * CFrame.new(side * (7 + (i - 1) % 3 * 10.5), 0.8, -26 + math.floor((i - 1) / 3) * 10)
		Rig.static("nest", nil, at, nil, f)
		local row = list[i]
		if row and Eggs.eggs[row.egg] then
			local _, label = billboard(Make.anchor(at * CFrame.new(0, 9.4, 0), f), UDim2.fromScale(8, 2.4), Vector3.zero)
			local nest: Nest = { rig = Rig.new(row.egg), at = at * CFrame.new(0, 1.2, 0), ready = row.at, label = label }
			if player == Env.player then
				local touch = Make.anchor(at * CFrame.new(0, 4.5, 0), f)
				touch.Size, touch.CanQuery = Vector3.new(8, 9, 8), true
				nest.prompt = Ui.new("ProximityPrompt", { ActionText = L.t("hatch"), ObjectText = L.name(Eggs.eggs[row.egg]), MaxActivationDistance = 16, RequiresLineOfSight = false, Enabled = false }, touch) :: ProximityPrompt
				nest.click = Ui.new("ClickDetector", { MaxActivationDistance = 0 }, touch) :: ClickDetector
				(nest.prompt :: ProximityPrompt).Triggered:Connect(function()
					openNest(i)
				end);
				(nest.click :: ClickDetector).MouseClick:Connect(function()
					openNest(i)
				end)
			end
			table.insert(plot.nests, nest)
		end
	end
end

local function makePlot(player: Player, key: string): Plot
	local f = Instance.new("Folder")
	f.Name = "Plot_" .. player.Name
	f.Parent = folder
	local number = (player:GetAttribute("Plot") :: number?) or 1
	local base = Plots.frame(number)
	local tread = (player:GetAttribute("Tread") :: number?) or 1
	local team = (player:GetAttribute("Team") :: string?) or ""
	local own = player == Env.player
	local mill = Rig.new("mill_" .. math.ceil(tread / 2), Rig.tall("mill_" .. math.ceil(tread / 2)) * Plots.MILL)
	local plot: Plot = { key = key, team = team, members = Party.parse(team), folder = f, pets = {}, eggs = "", nests = {}, party = nil, base = base, mill = mill, sign = nil }
	-- Настил цвета дорожек в деревянной раме.
	Make.part(Vector3.new(70, 1, 72), base * CFrame.new(0, 0.1, 4), Ui.C.timber, f)
	local top = Make.part(Vector3.new(66, 1, 68), base * CFrame.new(0, 0.3, 4), c(DECK[tread]), f)
	TrackView.studs(top, top.Color)
	fillPets(player, plot, tread)
	fillNests(player, plot)
	-- Дорожка для самого игрока. Вывеска только над своей: на чужой не побежишь.
	local spot = Plots.mill(number)
	mill:place(spot)
	solid(Vector3.new(8, Plots.BELT, 14), spot * CFrame.new(0, Plots.BELT / 2, 0), f)
	if own then
		plot.sign = Ui.new("BillboardGui", { Size = UDim2.fromScale(21, 6), LightInfluence = 0, MaxDistance = 300 }, Make.anchor(spot * CFrame.new(0, 17.5, 0), f)) :: BillboardGui
		local plank = Ui.pic(plot.sign, "station", UDim2.new(), UDim2.fromScale(1, 1), Ui.C.red)
		Ui.text(plank, L.t("run_here"), UDim2.fromScale(0.07, 0.07), UDim2.fromScale(0.86, 0.44), 24, { color = Ui.CREAM }).TextScaled = true
		Ui.text(plank, L.t("run_x2"), UDim2.fromScale(0.07, 0.5), UDim2.fromScale(0.86, 0.3), 24, { color = Ui.CREAM }).TextScaled = true
	end
	-- Доска с именем хозяина на столбах позади зверей.
	for side = -1, 1, 2 do
		Make.part(Vector3.new(1.6, 30, 1.6), base * CFrame.new(side * 15, 15, 39), Ui.C.timber, f)
	end
	Make.part(Vector3.new(40, 8, 0.8), base * CFrame.new(0, 26, 38), Ui.C.timber, f)
	local face = Make.part(Vector3.new(38, 6.4, 0.6), base * CFrame.new(0, 26, 37.6), if own then Ui.C.red else c("A9814F"), f)
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 24, LightInfluence = 0.3, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, face)
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local name = Ui.text(g, (if player:GetAttribute("Pass_Vip") then "[VIP] " else "") .. player.DisplayName .. (if rebirths > 0 then `  ★{rebirths}` else ""), UDim2.fromScale(0.04, 0.06), UDim2.fromScale(0.92, 0.88), 120, { color = Ui.CREAM })
	name.TextScaled = true
	return plot
end

local function plotKey(player: Player): string
	local keys = {}
	for i, name in { "Plot", "Tread", "NestSlots", "Rebirths", "Pass_Vip" } do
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
		if plot.eggs ~= ((player:GetAttribute("Nests") :: string?) or "") then
			fillNests(player, plot)
		end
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
				fillPets(player, plot, (player:GetAttribute("Tread") :: number?) or 1)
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

---------------------------------------------------------------------------
-- Игрок на своей дорожке
---------------------------------------------------------------------------
-- fresh: с прошлого раза успел выйти. loose: отпустил клавиши, следующее движение снимет с дорожки.
local gym = { on = false, fresh = true, loose = false, jump = false, since = 0, clock = 0, track = nil :: AnimationTrack?, hum = nil :: Humanoid? }

-- Приходит от пробела, кнопки прыжка на экране и геймпада. Первые полсекунды не в счёт: игрок мог на дорожку запрыгнуть.
UserInputService.JumpRequest:Connect(function()
	gym.jump = gym.on and os.clock() - gym.since > 0.5
end)

-- Бег берётся из стандартного сценария персонажа: у каждого свой, купленный.
local function legs(hum: Humanoid): AnimationTrack?
	local animate = (hum.Parent :: Instance):FindFirstChild("Animate")
	local set = animate and animate:FindFirstChild("run")
	local anim = set and set:FindFirstChildOfClass("Animation")
	local animator = hum:FindFirstChildOfClass("Animator")
	if not anim or not animator then
		return nil
	end
	local track = animator:LoadAnimation(anim)
	track.Priority, track.Looped = Enum.AnimationPriority.Action, true
	return track
end

local function leaveMill()
	if gym.on then
		gym.on = false
		if gym.track then
			gym.track:Stop(0.15)
		end
	end
end

local function train(dt: number, plot: Plot, root: BasePart)
	local number = (Env.player:GetAttribute("Plot") :: number?) or 1
	local hum = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		leaveMill()
		return
	end
	if not gym.on then
		local inside = Plots.onMill(number, root.Position)
		if inside and gym.fresh then
			gym.on, gym.fresh, gym.loose, gym.jump, gym.since, gym.clock = true, false, false, false, os.clock(), 0
			if gym.hum ~= hum then
				gym.hum, gym.track = hum, legs(hum)
			end
			if gym.track then
				gym.track:Play(0.15)
				gym.track:AdjustSpeed(1.25)
			end
			Sound.play("level")
		elseif not inside then
			gym.fresh = true
		end
		return
	end
	local spot = Plots.mill(number)
	local moving = hum.MoveDirection.Magnitude
	gym.loose = gym.loose or moving < 0.1
	if gym.jump then
		-- Прыжок ставит рядом, со стороны дороги.
		root.CFrame = spot * CFrame.new(-Plots.side(number) * 9, 3, 0)
		leaveMill()
	elseif gym.loose and moving > 0.3 then
		leaveMill()
	else
		local hip = if hum.RigType == Enum.HumanoidRigType.R6 then 3 else hum.HipHeight + root.Size.Y / 2
		root.CFrame = spot * CFrame.new(0, Plots.BELT + hip, 1)
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		gym.clock += dt
		if gym.clock > 1 then
			gym.clock -= 1
			rise(spot * CFrame.new(0, Plots.BELT + 6, 0), "+" .. L.num((Env.player:GetAttribute("Rate") :: number?) or 0), c("FFC94A"), 1.6)
		end
	end
end

---------------------------------------------------------------------------
-- Указатели новичку: стрелка над целью и шевроны от ног к ней
---------------------------------------------------------------------------
local arrow: { { part: BasePart, at: CFrame } } = {}
local chevrons: { { Part } } = {}
local shown = true

local function buildGuide()
	local gold = c("FFB81F")
	-- Клин Roblox лежит скатом назад: оси повёрнуты так, чтобы два клина сошлись остриём вниз.
	arrow = { { part = Make.part(Vector3.new(1.8, 3.4, 1.4), CFrame.identity, gold, folder) :: BasePart, at = CFrame.new(0, 4.5, 0) } }
	for side = -1, 1, 2 do
		local wedge = Make.wedge(Vector3.new(1.4, 2.8, 2.4), CFrame.identity, gold, folder)
		table.insert(arrow, { part = wedge :: BasePart, at = CFrame.fromMatrix(Vector3.new(side * 1.2, 1.4, 0), Vector3.new(0, 0, -side), Vector3.new(0, -1, 0), Vector3.new(-side, 0, 0)) })
	end
	for _, piece in arrow do
		piece.part.Material, piece.part.CastShadow = Enum.Material.Neon, false
	end
	for i = 1, 9 do
		chevrons[i] = {}
		for k = 1, 2 do
			chevrons[i][k] = Make.part(Vector3.new(3.4, 0.3, 1.1), CFrame.identity, gold, folder)
			chevrons[i][k].CastShadow = false
		end
	end
end

-- Высота земли под шевроном.
local function floorAt(at: Vector3, base: CFrame): number
	local p = base:PointToObjectSpace(at)
	local x = math.abs(at.X)
	return if math.abs(p.X) < 35 and p.Z > -32 and p.Z < 40 then 0.95 elseif x < 22 then 0.5 elseif x < 25 then 1.85 else 0.15
end

-- Чего новичок ещё не делал: подсказка и место.
local function goal(plot: Plot, now: number): (string, Vector3?)
	local data = State.data
	if not data then
		return "", nil
	end
	if data.hatched < 3 then
		for _, n in plot.nests do
			if n.ready <= now then
				return "hint_nest", n.at.Position + Vector3.new(0, 11, 0)
			end
		end
	end
	local step = Journey.steps[data.journey.Step]
	if step and step.kind == "drill" then
		for _, p in plot.pets do
			if trainee(p.row) then
				return "hint_drill", p.at.Position + Vector3.new(0, p.rig.height + 4, 0)
			end
		end
	end
	if not data.settings.mill then
		return "hint_mill", Plots.mill((Env.player:GetAttribute("Plot") :: number?) or 1).Position + Vector3.new(0, 7, 2)
	end
	return if data.runs < 3 then "hint_gate" else "", if data.runs < 3 then Vector3.new(0, 14, GATE + 10) else nil
end

local function guide(plot: Plot, root: BasePart, now: number, t: number)
	if #arrow == 0 then
		buildGuide()
	end
	local hint, to = goal(plot, now)
	Hud.hint = if gym.on then "hint_off" else hint
	local on = to ~= nil and not gym.on
	if on ~= shown then
		shown = on
		for _, piece in arrow do
			piece.part.Transparency = if on then 0 else 1
		end
		for _, pair in chevrons do
			pair[1].Transparency, pair[2].Transparency = 1, 1
		end
	end
	if not to or not on then
		return
	end
	local at = CFrame.new(to + Vector3.new(0, math.abs(math.sin(t * 3.2)) * 2.4, 0)) * CFrame.Angles(0, t * 1.4, 0)
	for _, piece in arrow do
		piece.part.CFrame = at * piece.at
	end
	local from = Vector3.new(root.Position.X, 0, root.Position.Z)
	local way = Vector3.new(to.X, 0, to.Z) - from
	for i, pair in chevrons do
		local far = 4 + (i - 1 + t * 1.6 % 1) * 5
		local hidden = far > way.Magnitude - 3
		for k, part in pair do
			part.Transparency = if hidden then 1 else math.clamp((far - 36) / 12, 0, 1)
			if not hidden then
				local spot = from + way.Unit * far
				spot += Vector3.new(0, floorAt(spot, plot.base), 0)
				local side = k * 2 - 3
				part.CFrame = CFrame.lookAt(spot, spot + way) * CFrame.new(side * 1.15, 0, 0) * CFrame.Angles(0, -side * 0.75, 0)
			end
		end
	end
end

local slow = 0
local arrived = false
Camp.film = false -- идёт фильм: у него свой йети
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
					if p.prompt and p.click then
						local ready = not away and not gym.on and not opening and trainee(p.row) ~= nil
						p.prompt.Enabled, p.click.MaxActivationDistance = ready, if ready then 90 else 0
					end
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
				local belt = 0
				if player:GetAttribute("Training") or player == Env.player and gym.on then
					belt = t * 24 % (BELT * Plots.MILL)
				end
				plot.mill:shift("Belt", CFrame.new(0, 0, belt))
				plot.mill:place(Plots.mill((player:GetAttribute("Plot") :: number?) or 1))
				if plot.sign then
					plot.sign.Enabled = not gym.on
				end
				for i, n in plot.nests do
					local ready = n.ready <= now
					if n.prompt and n.click then
						n.prompt.Enabled, n.click.MaxActivationDistance = ready and not opening, if ready then 90 else 0
					end
					n.label.Text = if ready then L.t("hatch") else L.time(n.ready - now)
					n.label.TextColor3 = if ready then c("FFC94A") else Color3.new(1, 1, 1)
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
	local char = Env.player.Character
	-- На время фильма персонаж спрятан под землёй: ни указателей, ни кругов, ни возврата домой.
	local root = if Camp.film then nil else char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not inCamp then
		leaveMill()
		arrived = false
		return
	end
	local mine = plots[Env.player]
	if root and mine then
		local home = State.campSpawn()
		-- Провалился сквозь землю: вернуть на место.
		if root.Position.Y < -12 then
			root.CFrame, root.AssemblyLinearVelocity = home, Vector3.zero
		end
		-- Только что поставлен в лагерь: камера сразу смотрит на свою площадку.
		if not arrived and (root.Position - home.Position).Magnitude < 8 then
			arrived = true
			Env.camera().CFrame = CFrame.lookAt((home * CFrame.new(0, 7, 15)).Position, (home * CFrame.new(0, 0, -20)).Position)
		end
		train(dt, mine, root)
		guide(mine, root, now, t)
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
	if yeti and Camp.film then
		yeti:place(CFrame.new(0, -500, 0))
	elseif yeti then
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
		local busy: { [number]: boolean } = {}
		for player in plots do
			busy[(player:GetAttribute("Plot") :: number?) or 0] = true
		end
		for i, site in sites do
			site.Parent = if busy[i] then nil else folder
		end
	end
	if Camp.film then
		slow = 0 -- сразу после фильма площадки вернутся
		for _, site in sites do
			site.Parent = nil -- лес на площадках растёт там, где едет камера
		end
	end
	-- Станции: шаг в круг открывает окно, второй раз только после выхода. Круг у ворот начинает заезд.
	for _, s in stations do
		s.ring.Transparency = 0.45 + 0.2 * math.sin(t * 3)
		if root then
			local inside = (Vector3.new(root.Position.X, 0, root.Position.Z) - s.at).Magnitude < 6.5
			if inside and not s.inside then
				local go, open = Hud.run_, Hud.open
				if s.window == "go" and go then
					task.spawn(go)
				elseif open then
					open(s.window, true)
				end
			end
			s.inside = inside
		end
	end
end

return Camp
