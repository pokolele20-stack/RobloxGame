--!strict
-- Лагерь: дорога к старту, восемь участков игроков, площадь у костра с торговцем, санями и пьедесталом, доска следов,
-- пещера спящего йети, замкнутая горами долина. Всё рисует клиент по атрибутам игроков.
-- Здесь же своя беговая дорожка игрока и указатели новичку: готовое яйцо, дорожка, ворота.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Mounts = require(Shared:WaitForChild("Mounts"))
local Drill = require(Shared:WaitForChild("Drill"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Track = require(Shared:WaitForChild("Track"))
local Plots = require(Shared:WaitForChild("Plots"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local LuckyEgg = require(script.Parent.LuckyEgg)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Land = require(script.Parent.CampLand)
local Cargo = require(script.Parent.Cargo)
local Guide = require(script.Parent.Guide)
local Novice = require(script.Parent.Novice)
local Path = require(script.Parent.Path)
local Yard = require(script.Parent.Yard)
local Turn = require(script.Parent.Turn)
local Animator = require(script.Parent.Animator)
local Double = require(script.Parent.Double)
local Sway = require(script.Parent.Sway)
local Bye = require(script.Parent.Bye)
local PairFilm = require(script.Parent.PairFilm)
local CampBo = require(script.Parent.CampBo)
local TrackView = require(script.Parent.TrackView)
local Alive = require(script.Parent.Alive)
local Bodies = require(script.Parent.Bodies)
local Bluff = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Bluff"))
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Hatch = require(script.Parent.Hatch)
local Zones = require(Shared:WaitForChild("Zones"))
local HatchWorld = require(script.Parent.HatchWorld)
local L = require(script.Parent.L10n)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Camp = { places = {} :: { () -> () }, yeti = nil :: Rig.Rig?, doze = false, drums = false } -- places: что бросить, когда игрок уходит из лагеря в заезд или на тренировку. yeti и doze: король у пещеры и ведёт ли его Doze. drums: в костре огонёк
local folder = Instance.new("Folder")
folder.Name = "Camp"

type Runner = { rig: Rig.Rig, at: CFrame, mill: Rig.Rig, base: CFrame, block: Part, row: number, gap: number, lane: number, faint: number, wide: number, owed: number, out: any, under: boolean?, prompt: ProximityPrompt?, click: ClickDetector? } -- under: на нём едут, дорожка пустая
type Nest = { rig: Rig.Rig, at: CFrame, ready: number, label: TextLabel, left: number?, prompt: ProximityPrompt?, click: ClickDetector? }
type Plot = { -- base: середина настила
	key: string, team: string, built: number, members: { Party.Member }, folder: Folder, pets: { Runner },
	eggs: string, nests: { Nest }, party: any, raced: number, number: number, base: CFrame,
	owed: number, late: number, still: number, gone: boolean, -- сколько не считались позы зверей площадки и упряжки на трассе, сколько упряжка не двигалась; звери уехали
	pal: Double.Double?, palId: number?, -- друг на задке саней
	buried: boolean, -- упряжка спрятана под снегом
	bails: number?, was: { number }?, -- сколько раз хозяин спрыгивал; где, на какой полосе и как быстро его сани ехали в прошлом кадре
	todo: { () -> () }, -- какие звери ещё не построены: по одному за кадр
}
type Station = { window: string, at: Vector3, ring: Part, sign: BillboardGui?, inside: boolean }
local plots: { [Player]: Plot } = {}
type Thin = { model: Model, at: CFrame, faint: number, spark: ParticleEmitter? }
local thin: { Thin } = {} -- фонари, флаги, указатель, костёр: гаснут между камерой и игроком
local stations: { Station } = {}
local lastX: { [Player]: number } = {}
local yeti: Rig.Rig? = nil
local YETI = require(Shared:WaitForChild("Doze")).AT
local TOWER, LAKE = require(Shared:WaitForChild("Tower")), require(Shared:WaitForChild("Lake")).AT
local HILL, SPRING = require(Shared:WaitForChild("Hill")).AT, require(Shared:WaitForChild("Spring")).AT
local BELT = 1.5 -- шаг планок полотна
local GATE = Path.START_Z + 62 -- ворота на дороге
-- Настил по уровню дорожек. Краски темнее снега: площадку видно с любого конца лагеря.
local DECK = { "A8713F", "4E8A3E", "2F6AA8", "6B4FA0", "C8662A", "B03A38", "CF9A2E", "343063" }
local sites: { Folder } = {} -- свободные площадки: рама на снегу и лес внутри

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
local WOOD = c("5B4030")

local function billboard(parent: BasePart, size: UDim2, offset: Vector3): (BillboardGui, TextLabel)
	local g = Ui.new("BillboardGui", { Size = size, StudsOffsetWorldSpace = offset, AlwaysOnTop = false, MaxDistance = 220, LightInfluence = 0 }, parent)
	local label = Ui.text(g, "", UDim2.new(), UDim2.fromScale(1, 1), 24, { over = true })
	label.TextScaled = true
	return g, label
end

local function lone(id: string, at: CFrame, height: number?): Thin
	local item: Thin = { model = Rig.static(id, height, at, nil, folder), at = at, faint = 0 }
	table.insert(thin, item)
	return item
end

-- Невидимая преграда.
local function solid(size: Vector3, at: CFrame, parent: Instance?): Part
	local p = Make.part(size, at, Color3.new(1, 1, 1), parent or folder)
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
	return p
end

-- Круглая преграда: ствол, столб, гнездо.
local function post(radius: number, height: number, at: CFrame, parent: Instance?)
	solid(Vector3.new(height, radius * 2, radius * 2), CFrame.new(at.Position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), parent).Shape = Enum.PartType.Cylinder
end

-- Ствол и гущу веток не пройти, края веток можно задеть. k: рост относительно модели.
local function tree(id: string, k: number, at: CFrame, parent: Instance)
	local size = Rig.static(id, Rig.tall(id) * k, at, nil, parent):GetAttribute("Size") :: Vector3
	if id == "snow_b" then -- скала с ёлками, а не ёлка
		return Make.support(id, at, k, parent)
	end
	post(math.min(size.X, size.Z) * k * 0.3, size.Y * k, at, parent)
end

local function fence(at: CFrame)
	Rig.static("fence", nil, at, nil, folder)
	solid(Vector3.new(10, 4.6, 1.2), at * CFrame.new(0, 2.3, 0))
end

-- По этому ходят: настил, дорога, бордюр. Общий пол лежит ниже, и без опоры ноги уходили в доски по щиколотку.
-- Ступень не выше 1,3: на неё персонаж поднимается сам, без прыжка.
local function firm(p: Part): Part
	p.CanCollide = true
	return p
end

-- Постройка, сквозь которую не пройти.
local function house(id: string, at: CFrame)
	Rig.static(id, nil, at, nil, folder)
	Make.support(id, at, 1, folder)
end

-- Дым из трубы.
local function smoke(at: CFrame, size: number)
	Make.emitter(Make.anchor(at, folder), { color = c("E9EEF5"), color2 = c("C9D3E0"), size = size, life = 5, speed = 5, spread = 9, rate = 5, smoke = true, gravity = -1.2 })
end

-- Круг на снегу: зашёл в него, открылось окно.
local SIGN = { trade = "stall", garage = "garage", top = "podium", tracks = "sign", go = "sled_husky" }
-- plain: круг без вывески, над ним и так стоит тот, к кому подошли.
local function station(window: string, at: Vector3, color: string, plain: boolean?)
	local ring = Make.part(Vector3.new(0.5, 13, 13), CFrame.new(at + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), c(color), folder, Enum.Material.Neon, Enum.PartType.Cylinder)
	ring.Transparency = 0.45
	ring.CastShadow = false
	if plain then
		table.insert(stations, { window = window, at = at, ring = ring, sign = nil, inside = false })
		return
	end
	local anchor = Make.anchor(CFrame.new(at + Vector3.new(0, 9, 0)), folder)
	local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(15.5, 6), LightInfluence = 0, MaxDistance = 260 }, anchor)
	local plate = Ui.panel(g, UDim2.fromScale(0.12, 0.2), UDim2.fromScale(0.88, 0.68), c(color), nil, "world")
	Ui.text(plate, L.t(window), UDim2.fromScale(0.27, 0.16), UDim2.fromScale(0.67, 0.58), 24).TextScaled = true
	Ui.sticker(g, SIGN[window], UDim2.fromScale(0.19, 0.5), UDim2.fromScale(0.39, 1))
	table.insert(stations, { window = window, at = at, ring = ring, sign = g, inside = false })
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
			Ui.text(board, L.name(pet), UDim2.fromScale(0.03, y), UDim2.fromScale(0.68, 0.11), 44, { align = Enum.TextXAlignment.Left, color = Ui.RANK[pet.rarity]:Lerp(Ui.WHITE, 0.4) })
			Ui.text(board, L.t("far", L.far(w.d)), UDim2.fromScale(0.7, y), UDim2.fromScale(0.27, 0.11), 44, { align = Enum.TextXAlignment.Right })
			y += 0.115
		end
	end
end

local podium: { { rig: Rig.Rig?, key: string, at: CFrame, label: TextLabel, owed: number } } = {}
-- Пьедестал: первые трое из таблицы рекордов и их сильнейшие звери (сервер, Podium.luau). Строит не больше одного за раз и тогда отвечает true.
local function drawPodium(): boolean
	local rows: { { name: string, best: number, pet: Party.Member? } } = {}
	for best, pet, name in string.gmatch((Workspace:GetAttribute("Podium") :: string?) or "", "(%d+)|([^|\n]*)|([^\n]*)") do
		table.insert(rows, { name = name :: string, best = tonumber(best) :: number, pet = Party.parse(pet)[1] })
	end
	for i, spot in podium do
		local row = rows[i]
		local pet = row and row.pet
		local key = if pet then `{pet.s}:{pet.m}:{pet.g}` else ""
		spot.label.Text = if row then `{row.name}\n{L.t("far", L.far(row.best))}` else ""
		if key ~= spot.key then
			spot.key = key
			if spot.rig then
				spot.rig:destroy()
				spot.rig = nil
			end
			if pet then
				spot.rig = Party.petRig(pet.s, pet.m, 10 - i, 11, pet.g)
				spot.owed = -1
				return true
			end
		end
	end
	return false
end

local vista = Instance.new("Folder") -- даль за воротами
vista.Name = "Vista"
function Camp.build()
	folder.Parent = Rig.root
	vista.Parent = folder
	-- Лагерь строится по частям: на телефоне экран загрузки иначе замирал на треть секунды.
	local since = os.clock()
	local function breath()
		if os.clock() - since > 0.008 then
			task.wait()
			since = os.clock()
		end
	end
	-- Дорога от площади до самого начала трассы.
	for i = 0, 18 do
		local long = if i == 18 then 16 else 20
		local z = 186 - i * 20 - long / 2
		local road = firm(Make.part(Vector3.new(44, 0.6, long), CFrame.new(0, 0.05, z), TrackView.tone(c("C7D7E6"), z, 3), folder))
		TrackView.studs(road, road.Color)
		for side = -1, 1, 2 do
			firm(Make.part(Vector3.new(3, 2.2, long), CFrame.new(side * 23.5, 0.15, z), if i % 2 == 0 then c("C8423C") else c("E9EEF3"), folder))
		end
		breath()
	end
	-- Круглая площадь у костра. Верх у дороги, площади и каймы на разной высоте, иначе они мерцают.
	local plaza = firm(Make.part(Vector3.new(0.6, 124, 124), CFrame.new(0, 0.18, 232) * CFrame.Angles(0, 0, math.pi / 2), c("CBD9E7"), folder, nil, Enum.PartType.Cylinder))
	plaza.CastShadow = false
	firm(Make.part(Vector3.new(0.5, 132, 132), CFrame.new(0, 0, 232) * CFrame.Angles(0, 0, math.pi / 2), c("C8423C"), folder, nil, Enum.PartType.Cylinder)).CastShadow = false
	Rig.static("start_gate", nil, CFrame.new(0, 0, GATE), nil, folder)
	for side = -1, 1, 2 do
		solid(Vector3.new(9, 40, 9), CFrame.new(side * 29, 20, GATE))
	end
	-- Старт виден из лагеря: снежная дорога уходит вдаль, по бокам земля до гор.
	for i = 0, 24 do
		local d = i * 20 + 10
		local at = Path.frame(d)
		local road = Make.part(Vector3.new(Balance.TRACK_HALF * 2 + 2, 5, 21.4), at * CFrame.new(0, -2.55, 0), TrackView.tone(c("D3E3F1"), d, 0), folder)
		road.Name = "Far"
		for side = -1, 1, 2 do
			Make.part(Vector3.new(3.4, 3.6, 21.2), at * CFrame.new(side * (Balance.TRACK_HALF + 2.2), -0.45, 0), if i % 2 == 0 then c("5FB8FF") else Color3.new(1, 1, 1), folder).Name = "Far"
			Make.part(Vector3.new(150, 6, 23), at * CFrame.new(side * (Balance.TRACK_HALF + 78), -5.45, 0), c("A9D0EE"), folder).Name = "Far"
		end
		breath()
	end
	for side = -1, 1, 2 do
		Make.part(Vector3.new(480, 6, 520), CFrame.new(side * 380, -6, Path.START_Z - 260), c("A9D0EE"), folder).Name = "Far"
	end
	-- За концом дороги склон: дорога петляет вверх и уходит в ворота следующего мира между горами. Без теней и опор, на заезд убирается целиком.
	do
		local from = Path.frame(500)
		local base = CFrame.new(0, from.Position.Y, from.Position.Z)
		local LONG, HIGH = 460, 84
		local pitch = math.atan2(HIGH, LONG)
		local function far(id: string, k: number, x: number, z: number, y: number, turn: number)
			for _, p in Rig.static(id, Rig.tall(id) * k, base * CFrame.new(x, y, -z) * CFrame.Angles(0, turn, 0), nil, vista):GetDescendants() do
				if p:IsA("BasePart") then
					p.CastShadow = false
				end
			end
		end
		local function bend(t: number): number
			return from.Position.X + 62 * math.sin(t * 6.6) * math.min(1, t * 2.5) * (1 - 0.6 * t)
		end
		local slope = base * CFrame.Angles(pitch, 0, 0)
		Make.part(Vector3.new(1500, 8, LONG / math.cos(pitch) + 40), slope * CFrame.new(0, -6.6, -LONG / math.cos(pitch) / 2), c("C3DDF0"), vista).CastShadow = false
		local n = 22
		for i = 0, n - 1 do
			local a, b = i / n, (i + 1) / n
			local p = slope * Vector3.new(bend(a), 0, -a * LONG / math.cos(pitch))
			local q = slope * Vector3.new(bend(b), 0, -b * LONG / math.cos(pitch))
			local at = CFrame.lookAt((p + q) / 2, q, slope.UpVector)
			local long = (q - p).Magnitude + 5
			Make.part(Vector3.new(Balance.TRACK_HALF * 2 + 2, 5, long), at * CFrame.new(0, -2.55, 0), TrackView.tone(c("D3E3F1"), 500 + a * LONG, 0), vista).CastShadow = false
			for side = -1, 1, 2 do
				Make.part(Vector3.new(3.4, 3.6, long), at * CFrame.new(side * (Balance.TRACK_HALF + 2.2), -0.45, 0), if i % 2 == 0 then c("5FB8FF") else Color3.new(1, 1, 1), vista).CastShadow = false
			end
			breath()
		end
		far("pine_gate", 1.35, bend(1), LONG - 4, HIGH, 0)
		for _, m in { { "mount_b", 1.5, -250, 520, 30, 0.3 }, { "mount_a", 1.7, 235, 500, 34, 2.9 }, { "mount_a", 1.5, -420, 330, 4, 1.2 }, { "mount_b", 1.35, 430, 350, 6, 5.2 }, { "mount_b", 2, -70, 760, 60, 4 }, { "mount_b", 1.8, 160, 800, 60, 1 } } :: { { any } } do
			far(m[1], m[2], m[3], m[4], m[5], m[6])
			breath()
		end
		-- Лес у подножия и по склону: ёлки по краям, середина открыта.
		local r = Track.rng(41)
		for i = 1, 44 do
			local side = if i % 2 == 0 then 1 else -1
			local t = r()
			local z = -430 + t * 860
			local up = math.max(0, z / LONG)
			local near = if z > 0 then math.abs(bend(math.min(1, up))) + 52 else 50
			far(if i % 5 == 0 then "snow_b" else "snow_a", 1 + r() * 0.7, side * (near + r() ^ 1.4 * 190), z, if z > 0 then up * HIGH - 3 else -3.2, r() * 6.28)
			breath()
		end
	end
	-- Горы стоят кольцом в два ряда, проём только там, где уходит трасса.
	local rand = Track.rng(77)
	for i = 0, 33 do
		breath()
		local a = i / 34 * math.pi * 2
		local far = i % 2 == 0
		local r = (if far then 400 else 320) + rand() * 40 + Land.push(a)
		local pos = Vector3.new(math.cos(a) * r, -8, 30 + math.sin(a) * r)
		if pos.Z > -120 or math.abs(pos.X) > 190 then
			local id = if far then "mount_b" else "mount_a"
			Rig.static(id, Rig.tall(id) * (0.8 + rand() * 0.5) * Land.TALL, CFrame.new(pos) * CFrame.Angles(0, rand() * 6.28, 0), nil, folder)
		end
	end
	-- Внутри гор игрока держат невидимые стены.
	for i, at in Land.EDGE do
		local to2 = Land.EDGE[i % #Land.EDGE + 1]
		local from, to = Vector3.new(at[1], 40, at[2]), Vector3.new(to2[1], 40, to2[2])
		solid(Vector3.new(4, 100, (to - from).Magnitude + 4), CFrame.lookAt((from + to) / 2, to))
	end
	Rig.static("snow_big", nil, Land.CASTLE, nil, folder)
	local clear = Land.clear
	-- Лес на месте настила стоит, пока у участка нет хозяина.
	for i = 1, 8 do
		sites[i] = Instance.new("Folder")
		sites[i].Name = "Site"
	end
	local function wood(x: number, z: number, room: number): Instance
		for i, site in sites do
			local p = Plots.frame(i):PointToObjectSpace(Vector3.new(x, 0, z))
			if math.abs(p.X) < Plots.WIDE / 2 + room and p.Z > Plots.FRONT and p.Z < Bluff.Z + Bluff.FOOT + room then -- за настилом уступ со стройкой
				return site
			end
		end
		return folder
	end
	local TREES = { "snow_a", "snow_b", "snow_a", "snow_a", "snow_c", "snow_a" }
	for i = 1, 92 do
		breath()
		local side = if i % 2 == 0 then 1 else -1
		local x, z = 0, 0
		for _ = 1, 30 do
			x, z = side * (142 + rand() * 200), 330 - rand() * 480
			if clear(x, z, 13) then
				break
			end
		end
		-- x от 142, не ближе: камера за спиной игрока у края площадки попадала внутрь дерева
		local id = TREES[1 + math.floor(rand() * #TREES)]
		if clear(x, z, 13) and (Vector3.new(x, 0, z) - YETI.Position).Magnitude > 48 then
			tree(id, 0.8 + rand() * 0.5, CFrame.new(x, -0.3, z) * CFrame.Angles(0, rand() * 6.28, 0), wood(x, z, 6))
		end
	end
	for i = 1, 56 do
		breath()
		local side = if i % 2 == 0 then 1 else -1
		local id = if rand() < 0.5 then "snow_bit1" else "snow_bit2"
		local x, z = side * (104 + rand() * 170), 310 - rand() * 450
		if clear(x, z, 3) then
			local k, at, parent = 0.8 + rand() * 0.8, CFrame.new(x, 0, z) * CFrame.Angles(0, rand() * 6.28, 0), wood(x, z, 7)
			Rig.static(id, Rig.tall(id) * k, at, nil, parent)
			Make.support(id, at, k, parent)
		end
	end
	-- Свободный участок не пустует: рама и деревья, пока не придёт хозяин.
	for i = 1, 8 do
		local site = sites[i]
		local base = Plots.yard(i)
		local lamp = base * CFrame.new(0, 0, -5)
		Rig.static("lantern", nil, lamp, nil, site)
		post(1, 11, lamp, site)
		Make.support("lantern", lamp, 1, site)
		for side = -1, 1, 2 do
			firm(Make.part(Vector3.new(63, 0.7, 1.6), base * CFrame.new(0, 0.1, 49 + side * 48), WOOD, site))
			firm(Make.part(Vector3.new(1.6, 0.7, 98), base * CFrame.new(side * 30.7, 0.1, 49), WOOD, site))
		end
		for k = 1, 7 do
			local id = TREES[1 + math.floor(rand() * #TREES)]
			local at = base * CFrame.new(-24 + (k - 1) % 4 * 14 + rand() * 6, 0, (if k > 4 then 16 else 58) + rand() * 24)
			local size, turn = 0.6 + rand() * 0.4, rand() * 6.28
			if (at.Position - CampBo.AT.Position).Magnitude > 75 then -- перед Бо пусто: ёлка закрывала бы его от того, кто подошёл
				tree(id, size, CFrame.new(at.Position) * CFrame.Angles(0, turn, 0), site)
			end
			breath()
		end
	end
	-- Изгородь у края лагеря, под горами и вдоль начала трассы.
	for i = 0, 11 do
		for side = -1, 1, 2 do
			local x = side * (31 + i * 12.5)
			if x < 55 then -- справа край держит пещера
				fence(CFrame.new(x, 0, -174))
			end
			breath()
		end
	end
	for side = -1, 1, 2 do
		local at = CFrame.new(side * 92, 0, 262) * CFrame.Angles(0, side * 0.9, 0)
		house("cabin", at)
		smoke(at * CFrame.new(-6.6, 27, 3.4), 3)
	end
	-- Площадь.
	house("lodge", CFrame.new(0, 0, 296))
	breath()
	smoke(CFrame.new(-9, 45, 301), 4.6)
	house("stall", CFrame.new(-44, 0, 236) * CFrame.Angles(0, -math.pi / 2, 0))
	local shed = CFrame.new(44, 0, 236) * CFrame.Angles(0, math.pi / 2, 0)
	house("garage", shed)
	Rig.static("sled_crystal", nil, shed * CFrame.new(0.8, 1.4, 0), nil, folder)
	lone("sign", CFrame.new(27, 0, 196) * CFrame.Angles(0, 0.35, 0), 12)
	post(1, 12, CFrame.new(27, 0, 196))
	Make.support("sign", CFrame.new(27, 0, 196) * CFrame.Angles(0, 0.35, 0), 12 / Rig.tall("sign"), folder)
	house("podium", CFrame.new(0, 0, 262))
	breath()
	for i, spot in { { 0, 6 }, { 8.6, 4.2 }, { -8.6, 3 } } do
		local at = CFrame.new(spot[1], spot[2], 262)
		local _, label = billboard(Make.anchor(at * CFrame.new(0, 14, 0), folder), UDim2.fromScale(8.4, 3.4), Vector3.zero)
		label.TextColor3 = c(({ "FFE04A", "E6F0FF", "FFB27A" })[i])
		label.AutoLocalize = false
		podium[i] = { rig = nil, key = "", at = at, label = label, owed = -1 }
	end
	local fire = lone("campfire", CFrame.new(0, 0.3, 222))
	post(4.2, 10, CFrame.new(0, 0, 222)) -- выше прыжка: в огонь не запрыгнуть
	fire.spark = Make.emitter(Make.anchor(CFrame.new(0, 4, 222), folder), { color = c("FFB347"), color2 = c("FF5A1F"), size = 1.4, life = 1.6, speed = 9, spread = 24, rate = 14, gravity = -4 })
	for side = -1, 1, 2 do
		local at = CFrame.new(side * 30, 0, 186)
		lone("flag", at)
		post(0.8, 12, at)
	end
	-- Доска следов у ворот.
	local boardAt = CFrame.new(-50, 0, -165) * CFrame.Angles(0, -2.6, 0)
	house("board", boardAt)
	local face = Make.part(Vector3.new(17, 11, 0.2), boardAt * CFrame.new(0, 9, -1.4), c("3A2618"), folder)
	face.Transparency = 1
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 50, LightInfluence = 0.2, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, face)
	board = Ui.box(g, UDim2.new(), UDim2.fromScale(1, 1))
	drawBoard()
	Workspace:GetAttributeChangedSignal("TrackSeed"):Connect(drawBoard)
	-- Места лагеря: полы и ступени у них свои, здесь то, сквозь что ещё можно было пройти.
	local places: { [string]: CFrame } = { hill_body = HILL, spring_pool = SPRING, tower_body = TOWER.AT, tower_end = TOWER.AT * CFrame.new(0, 0, -TOWER.LONG - 7.5), lake_bank = CFrame.new(LAKE) }
	for id, at in places do
		Make.support(id, at, 1, folder)
	end
	-- Пещера, в которой спит король йети.
	house("cave", YETI * CFrame.new(0, 0, 10))
	breath()
	for _, model in folder:GetDescendants() do
		if model:IsA("Model") then
			Alive.add(model)
		end
	end
	solid(Vector3.new(36, 30, 16), YETI * CFrame.new(0, 15, -5.4)) -- до края бороды и лап: под спящего не зайти

	breath()
	CampBo.build(folder)

	station("trade", Vector3.new(-28, 0, 236), "FF9A1F")
	station("garage", Vector3.new(26, 0, 236), "FF4D5E")
	station("top", Vector3.new(0, 0, 244), "8A4DFF")
	station("tracks", Vector3.new(-41, 0, -152), "2EC4F0") -- дальше площадки 7: от её места появления вывеска уходила под список игроков справа
	station("go", Vector3.new(0, 0, GATE + 10), "3FDC5A")
end

function Camp.ring(window: string, at: Vector3, color: string)
	station(window, at, color, true)
end
-- Круг прячут на время сцены у него: иначе он накрывает ступни.
function Camp.dim(window: string, off: boolean)
	for _, s in stations do
		if s.window == window then
			s.ring.Transparency = if off then 1 else 0.45
		end
	end
end

-- Дальняя дорога мешает настоящей трассе: на время заезда прячется.
function Camp.far(on: boolean)
	vista.Parent = if on then folder else nil
	for _, part in folder:GetChildren() do
		if part.Name == "Far" then
			(part :: BasePart).Transparency = if on then 0 else 1
		end
	end
end

local function drop(p: Runner)
	p.rig:destroy()
	p.mill:destroy()
	p.block:Destroy()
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

-- keep: звери остаются до тех пор, пока на их место не построены новые.
local function clearPlot(plot: Plot, keep: boolean?)
	if not keep then
		for _, p in plot.pets do
			drop(p)
		end
	end
	clearNests(plot)
	if plot.party then
		plot.party:destroy()
	end
	if plot.pal then
		Double.destroy(plot.pal)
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
	-- Считается от середины дорожки: у большой до торца дальше, чем у гнезда до края.
	p.prompt = Ui.new("ProximityPrompt", { ActionText = L.t("train"), ObjectText = name, MaxActivationDistance = p.block.Size.Magnitude / 2 + 5, RequiresLineOfSight = false, Enabled = false }, p.block) :: ProximityPrompt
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

-- Верхом ездят на одном: первая дорожка с таким же зверем пустеет.
local function saddle(player: Player, plot: Plot)
	local ride = Mounts.away[player]
	local found = false
	for _, p in plot.pets do
		local pet = plot.members[p.row]
		local under = ride ~= nil and not found and pet ~= nil and Mounts.key(pet.s, pet.m, pet.level, pet.g) == ride.key
		found = found or under
		if under and not p.under then
			p.rig:place(CFrame.new(0, -500, 0))
		end
		p.under = under
	end
	if ride then
		ride.mill = found
	end
end
-- Дорожки игрока: кто на них и где (Mount).
function Camp.runners(player: Player): { { at: CFrame, pet: Party.Member, height: number, long: number } }
	local out = {}
	local plot = plots[player]
	for _, p in if plot then plot.pets else {} do
		local pet = plot.members[p.row]
		if pet and not p.out then
			table.insert(out, { at = p.at, pet = pet, height = p.rig.height, long = p.rig.size.Z / 2 })
		end
	end
	return out
end

-- Насколько зверь с дорожкой и своей тенью выступает от своей точки: дальше края экрана его не считают.
local function span(p: Runner): number
	local body = p.rig.full or p.rig.size
	return math.max(math.max(body.X, body.Z) / 2, 11 * p.mill.scale) + math.max(p.rig.height, body.Y) * 1.5
end

-- Зверь на дорожке не длиннее места до соседней арки и лишь немного шире своего ряда. Возвращает его и расстояние до морды.
local function runner(pet: Party.Member, gap: number, lane: number): (Rig.Rig, number)
	-- Рост считается до постройки: собирать зверя дважды дорого.
	local reach = math.min(Party.reach(pet, 6, 1), 24)
	local high = Rig.heightFor(pet.s, reach, lane * 1.25)
	local nose, tail = Party.ends({ size = Vector3.new(0, high, 0) } :: any, pet.s)
	local k = math.min((gap - 3) / (nose + tail), 1)
	return Party.petRig(pet.s, pet.m, reach * high * k / Rig.heightFor(pet.s, reach), nil, pet.g), nose * k
end

-- Звери на дорожках: самые крупные сзади, по одному или по двое в ряд. Дорожки стоят вдоль ряда, друг за другом, и не заходят одна на другую.
-- Прежний зверь стоит, пока на его место не построен новый. now: построить всех сразу.
local function fillPets(player: Player, plot: Plot, tread: number, now: boolean?)
	plot.todo = {}
	local order = {}
	for i in plot.members do
		order[i] = i
	end
	table.sort(order, function(a: number, b: number): boolean
		return Party.reach(plot.members[a], 6, 1) > Party.reach(plot.members[b], 6, 1)
	end)
	local rows = if #order > 4 then 3 else 2
	local lane = 62 / rows -- у входа с прохода остаётся полоса, чтобы пройти
	local millId = "mill_" .. math.ceil(tread / 2)
	local i = 0
	for line = 1, rows do
		local count = (#order + line - 1) // rows
		local gap = 68 / math.max(count, 1)
		for slot = 1, count do
			i += 1
			local place, row = i, order[i]
			local pet = plot.members[row]
			table.insert(plot.todo, function()
				-- Все бегут к старту трассы, боком к дороге: табло не закрывает зверя.
				local at = CFrame.new((plot.base * CFrame.new(-34 + gap * (slot - 0.5), 0.8, 34 - lane * (line - 0.5))).Position)
				local k = math.clamp(Party.reach(pet, 6, 1) * 0.08, 0.6, math.min((gap - 1) / 19.4, (lane - 1) / 10.5))
				local mill = Rig.new(millId, Rig.tall(millId) * k)
				mill:place(at)
				local block = solid(Vector3.new(9, 12, 17) * k, at * CFrame.new(0, 6 * k, 0), plot.folder)
				local rig, nose = runner(pet, gap, lane)
				-- Морда рослого зверя держится за аркой, насколько хватает полотна под задними лапами.
				local spot = at * CFrame.new(0, 2.2 * k, math.clamp(nose - 5.4 * k, 0.6 * k, 2.4 * k))
				rig.deck = { high = 2.2 * k, half = 5.3 * k, tail = 8.5 * k - spot.Position.Z + at.Position.Z }
				rig:place(spot) -- пока площадки нет в кадре, зверь ждёт на своём месте
				local p: Runner = { rig = rig, at = spot, mill = mill, base = at, block = block, row = row, gap = gap, lane = lane, faint = 0, wide = 0, owed = 0 }
				p.wide = span(p)
				if player == Env.player then
					invite(p, L.name(PetData.pets[pet.s]))
				end
				if plot.pets[place] then
					drop(plot.pets[place])
				end
				plot.pets[place], plot.gone = p, false
			end)
		end
	end
	for k = #plot.pets, i + 1, -1 do
		drop(table.remove(plot.pets, k) :: Runner)
	end
	if now then
		for _, build in plot.todo do
			build()
		end
		plot.todo = {}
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
			table.insert(plot.todo, function()
				local old = p.rig
				p.rig = runner(pet, p.gap, p.lane)
				p.rig.deck = old.deck
				p.faint = math.min(p.faint, 0.99) -- новый зверь ещё виден: со следующего кадра погаснет или проявится вместе с дорожкой
				old:destroy()
				p.rig:place(p.at)
				p.wide, plot.gone = span(p), false
				if player == Env.player and player:GetAttribute("Running") ~= true and not Hud.training then
					Fx.burst(p.at * CFrame.new(0, p.rig.height * 0.5, 0), 22, { color = c("FFC94A"), color2 = c("FFE04A"), size = 2, life = 0.8, speed = 20 })
					rise(p.at * CFrame.new(0, p.rig.height + 3, 0), L.t("age", pet.level), Ui.C.yellow, 3)
					Sound.play("level")
				end
			end)
		end
	end
	plot.members = members
end

-- Гнёзда у дороги. Своё готовое яйцо открывается клавишей, кнопкой на экране или нажатием на само яйцо.
local opening = false
local function openNest(slot: number)
	if opening then
		return
	end
	opening = true
	local first = State.data ~= nil and State.data.hatched == 0
	local got = Hud.ask("Nest.Open", slot)
	opening = false
	if got then
		Hatch.show(got) -- сцена прячет все экраны: строка ждёт её конца
		if first then
			Hud.toast(L.t("intro_aim"))
		end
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
	for i = 1, (player:GetAttribute("NestSlots") :: number?) or 3 do
		local at = Plots.nest(plot.number, i)
		Rig.static("nest", nil, at, nil, f)
		post(3.2, 2.8, at, f)
		local row = list[i]
		if row and Eggs.eggs[row.egg] then
			post(2.2, 9, at, f) -- яйцо: в гнездо не запрыгнуть
			local _, label = billboard(Make.anchor(at * CFrame.new(0, 9.4, 0), f), UDim2.fromScale(7.4, 2.2), Vector3.zero)
			if player == Env.player then
				Hatch.warm(row.egg)
			end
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
			if Eggs.eggs[row.egg].luck > 1 then
				nest.rig.anim.lucky = LuckyEgg.seat(nest.rig)
			end
			nest.rig:place(nest.at)
			table.insert(plot.nests, nest)
		end
	end
end

-- Чей лагерь: лицо и имя, повёрнуты к игроку. Висят над аркой у дороги и над ступенями к стройке.
local names: { { gui: BillboardGui, at: Vector3, far: number } } = {}
local function owner(player: Player, at: CFrame, far: number, parent: Instance)
	local own = player == Env.player
	local g = Ui.new("BillboardGui", { Name = "Owner", Size = UDim2.fromScale(20, 6.4), LightInfluence = 0, MaxDistance = far }, Make.anchor(at, parent))
	local plate = Ui.panel(g, UDim2.new(), UDim2.fromScale(1, 1), if own then Ui.C.red else Ui.C.blue, nil, "world")
	local pic = Ui.new("ImageLabel", { BackgroundColor3 = Ui.C.slate, BorderSizePixel = 0, Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.05, 0.47), Size = UDim2.fromScale(0.232, 0.725) }, plate)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.24, 0) }, pic)
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local tail = if rebirths > 0 then `  ★{rebirths}` else ""
	local name = Ui.text(plate, if own then L.t("camp_yours") else (if player:GetAttribute("Pass_Vip") then "[VIP] " else "") .. player.DisplayName .. tail, UDim2.fromScale(0.31, 0.2), UDim2.fromScale(0.64, 0.54), 24, { raw = not own })
	name.TextScaled = true
	table.insert(names, { gui = g :: BillboardGui, at = at.Position, far = far })
end
-- Вплотную табличка закрыла бы экран, издалека она крупнее.
local function sizes()
	local eye = Env.camera().CFrame.Position
	for i = #names, 1, -1 do
		local n = names[i]
		if not n.gui.Parent then
			table.remove(names, i)
			continue
		end
		local d = (n.at - eye).Magnitude
		n.gui.Enabled = d > 14 and d < n.far and not Env.stage
		if n.gui.Enabled then
			local k = math.clamp(d / 90, 1, 2)
			n.gui.Size = UDim2.fromScale(20 * k, 6.4 * k)
		end
	end
end

-- old: звери прежней площадки. Без них своя строится сразу целиком.
local function makePlot(player: Player, key: string, old: { Runner }?): Plot
	local f = Instance.new("Folder")
	f.Name = "Plot_" .. player.Name
	f.Parent = folder
	local number = (player:GetAttribute("Plot") :: number?) or 1
	local base, frame, side = Plots.deck(number), Plots.frame(number), Plots.side(number)
	local tread = (player:GetAttribute("Tread") :: number?) or 1
	local team = (player:GetAttribute("Team") :: string?) or ""
	local own = player == Env.player
	local plot: Plot = { key = key, team = team, built = -math.huge, members = Party.parse(team), folder = f, pets = old or {}, todo = {}, eggs = "", nests = {}, party = nil, raced = -math.huge, buried = false, number = number, base = base, owed = 0, late = 0, still = 0, gone = false }
	-- Настил цвета дорожек в деревянной раме.
	local function deck(wide: number, long: number, high: number, at: CFrame)
		firm(Make.part(Vector3.new(wide, 1, long), at * CFrame.new(0, high - 0.7, 0), WOOD, f))
		local top = firm(Make.part(Vector3.new(wide - 2, 1, long - 2), at * CFrame.new(0, high - 0.5, 0), c(DECK[tread]), f))
		TrackView.studs(top, top.Color)
	end
	deck(72, 70, 0.8, base)
	-- Прямой проход от дороги к настилу и помост под гнёздами.
	deck(9.4, 105.6, 0.5, frame * CFrame.new(-side * Plots.AISLE, 0, 12.2))
	local many = (player:GetAttribute("NestSlots") :: number?) or 3
	deck(10.5 * many - 1.5, 7.6, 0.8, Plots.nest(number, (many + 1) / 2) * CFrame.new(0, -0.8, 0))
	fillPets(player, plot, tread, own and not old)
	fillNests(player, plot)
	-- Арка с табличкой хозяина над проходом. Отдельной моделью: поглаживание во дворе убирает её из кадра.
	local board = Instance.new("Model")
	board.Name, board.Parent = "Board", f
	Yard.boards[player] = board
	local arch = frame * CFrame.new(-side * Plots.AISLE, 0, Plots.FRONT)
	for x = -1, 1, 2 do
		firm(Make.part(Vector3.new(1.2, 17, 1.2), arch * CFrame.new(x * 5.6, 8.5, 0), WOOD, board))
	end
	Make.part(Vector3.new(14, 1.4, 1.4), arch * CFrame.new(0, 16.4, 0), WOOD, board)
	owner(player, arch * CFrame.new(0, 20.6, 0), 420, board)
	owner(player, Bluff.frame(number) * CFrame.new(0, 15, Bluff.STAIRS.high), 260, f)
	return plot
end

local function plotKey(player: Player): string
	local keys = {}
	for i, name in { "Plot", "Tread", "NestSlots", "Rebirths", "Pass_Vip" } do
		keys[i] = tostring(player:GetAttribute(name))
	end
	return table.concat(keys, "|")
end

-- На полном сервере до сорока зверей, и каждый считается по костям. Возвращает, раз в сколько кадров двигать то, что стоит в at:
-- рядом каждый кадр, вдали реже, а то, чего нет в кадре, 0. size: насколько оно выступает от своей точки.
local function every(at: Vector3, size: number, near: number): number
	local cam, view = Env.camera(), Env.view()
	local p = cam.CFrame:PointToObjectSpace(at)
	local tall = math.rad(cam.FieldOfView / 2)
	local wide = math.atan(math.tan(tall) * view.X / view.Y)
	if p.Z > size or math.abs(p.X) * math.cos(wide) + p.Z * math.sin(wide) > size or math.abs(p.Y) * math.cos(tall) + p.Z * math.sin(tall) > size then
		return 0
	end
	return if p.Magnitude < near then 1 elseif p.Magnitude < near * 2 then 2 else 3
end

-- Гасит то, что закрыло бы собой весь экран, и возвращает обратно. Отдаёт, насколько оно уже погасло.
local function fade(model: Model, now: number, want: number, dt: number): number
	if now ~= want then
		now += math.clamp(want - now, -dt * 7, dt * 7)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = now
			end
		end
	end
	return now
end

-- Проходит ли отрезок через коробку: стоит она на точке at, half: её половины.
local function crosses(at: CFrame, half: Vector3, from: Vector3, to: Vector3): boolean
	local a = at:PointToObjectSpace(from) - Vector3.new(0, half.Y, 0)
	local way = at:VectorToObjectSpace(to - from)
	local one, two = (-half - a) / way, (half - a) / way
	local low, high = one:Min(two), one:Max(two)
	return math.max(low.X, low.Y, low.Z, 0) <= math.min(high.X, high.Y, high.Z, 1)
end

local frames = 0
local built = 0 -- в каком кадре построена последняя чужая упряжка: две за кадр это рывок
local SEEN = 900 -- дальше чужих саней не видно
-- Дублёр уже летит дугой, а настоящий игрок до затемнения остаётся на трассе: его не видно, пока он не вернулся в лагерь или не поехал снова.
local shy: { [Player]: { char: Model, at: number } } = {}
local function veil(id: number?)
	for _, player in Env.players() do
		local char = player.Character
		if player.UserId == id and char then
			shy[player] = { char = char, at = os.clock() }
			Sway.hide(1, char)
		end
	end
end
local function unveil()
	for player, s in shy do
		local root = s.char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or root.Position.Z > Path.START_Z + 40 or os.clock() - s.at > 1 and player:GetAttribute("Running") == true then -- секунда: атрибуты пары приходят не разом
			shy[player] = nil
			Sway.hide(0, s.char)
		end
	end
end

-- Кто едет, у того над головой ничего нет, а пока еду я, ни у кого. Тело прячется, если сервер всё ещё держит его в лагере:
-- пассажира и того, кто едет на ватрушке, рисуют чужие сани, а сам он висел бы у своего места в позе седока.
local cloaks: { [Player]: { char: Model, body: boolean } } = {}
local function cloak(player: Player)
	local char, was = player.Character, cloaks[player]
	local rides = player:GetAttribute("Running") == true
	if was and (was.char ~= char or not rides and Env.player:GetAttribute("Running") ~= true) then
		cloaks[player] = nil
		if was.char == char and not shy[player] then
			Sway.hide(0, was.char)
		end
		return
	elseif not char or not rides and Env.player:GetAttribute("Running") ~= true then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local body = rides and (player:GetAttribute("Rides") ~= nil or root ~= nil and root.Position.Z > Path.START_Z + 40)
	if was and was.body and not body and not shy[player] then
		Sway.hide(0, char)
	end
	cloaks[player] = { char = char, body = body }
	if body then
		Sway.hide(1, char)
	else
		Sway.bare(char)
	end
end

-- Друг на задке чужих саней: дублёр сидит лицом назад и машет руками в такт дороге.
local function passenger(player: Player, plot: Plot)
	local id = if plot.party and not plot.buried then player:GetAttribute("Pal") :: number? else nil
	if plot.palId ~= id then
		if plot.pal then
			local was = plot.was
			if not id and was and plot.party and not plot.buried and player:GetAttribute("Running") == true then
				veil(plot.palId)
				Bye.throw(plot.pal, plot.pal.root.CFrame, was[3], if was[2] < 0 then -1 else 1) -- прыгнул на хранителя: того сосед не видит, только дугу и ком
			else
				Double.destroy(plot.pal)
			end
			plot.pal = nil
		end
		plot.palId = id
		for _, other in if id then Env.players() else {} do
			if other.UserId == id and other ~= Env.player then
				plot.pal = Double.cast(other.Character)
			end
		end
	end
	local d = plot.pal
	if d then
		local t = os.clock()
		Double.act(d, CFrame.identity, { hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 0.8, 1.25 + 0.15 * math.sin(t * 3) }, fold = 0.7, folds = { 0.7, 1.35 }, lean = 0.04 * math.sin(t * 2.1), neck = 0.03, splay = 0.25 })
		d.root.CFrame = plot.party:hindFrame() * CFrame.Angles(0, math.pi, 0)
	end
end

-- Чужие сани на трассе. Где он, сосед решает сам: место сужается до возможного, а невозможное и слишком близкое прячется,
-- иначе чужие звери встали бы перед моей камерой. near: где на трассе еду я.
local function other(player: Player, plot: Plot, dt: number, near: number?)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local at = root and root.Position
	local far = if at then (at - Env.camera().CFrame.Position).Magnitude else 0
	if player:GetAttribute("Rides") then
		root = nil -- едет у друга на задке: рисуется вместе с его санями
	elseif player.UserId == Env.player:GetAttribute("Rides") then
		root = nil -- я сижу у него на задке: эти сани уже рисует заезд, вторые ехали бы рядом с опозданием
	end
	if player:GetAttribute("Running") ~= true or far > SEEN + 100 and far < 1e5 then
		lastX[player] = nil
		if plot.party then
			local was = plot.was
			if was and char and not plot.buried and ((player:GetAttribute("Bails") :: number?) or 0) > (plot.bails or 0) and (plot.party.frame.Position - Env.camera().CFrame.Position).Magnitude < 500 then
				-- Спрыгнул сам: вместо пропавших саней прыжок, ком у дороги и пустые сани вдаль.
				local side = if was[2] < 0 then -1 else 1
				local who = Double.cast(char)
				if who then
					Bye.throw(who, plot.party.frame * CFrame.new(plot.party.seat) * CFrame.new(0, 1.2, -1.5), was[3], side)
				end
				veil(player.UserId)
				if plot.pal then
					veil(plot.palId)
					Bye.throw(plot.pal, plot.pal.root.CFrame, was[3], -side)
					plot.pal = nil
				end
				Bye.roll(plot.party, was[1], was[2], was[3])
			else
				plot.party:destroy()
			end
			plot.party, plot.was = nil, nil
		end
		passenger(player, plot)
		return
	end
	if not root or not at or not (at.Z <= Path.START_Z + 40 and at.Magnitude < 1e5) then -- с NaN любое сравнение ложно
		lastX[player] = nil
		if plot.party and not plot.buried then
			plot.party:update(dt, 0, 0, -500, 30, 0, "run")
			plot.buried = true
		end
		passenger(player, plot)
		return
	end
	local d = Path.near(at)
	local function close(): boolean
		return near ~= nil and plot.party ~= nil and math.abs(d - near) < 60 + plot.party.length
	end
	-- В кадре упряжка едет каждый кадр, иначе сани дёргаются, а хозяин съезжает с сиденья. Вдали реже считаются только позы зверей.
	-- За кадром она движется редко, но движется: иначе пружины хвостов рванули бы, когда она вернётся в кадр.
	-- Спрятать или показать надо сразу, без очереди.
	local rare = every(at, 60, 120)
	plot.late, plot.still = math.min(plot.late + dt, 0.2), math.min(plot.still + dt, 0.2)
	local turn = (frames + ((player:GetAttribute("Plot") :: number?) or 0)) % (if rare == 0 then 6 else rare) == 0
	if not turn and (not plot.party or close() == plot.buried and (plot.buried or rare == 0)) then
		return
	end
	local bones = if turn then plot.late else 0
	dt, plot.still = plot.still, 0
	if turn then
		plot.late = 0
	end
	if not plot.party then
		-- Поменялись местами: упряжка и сани те же, только хозяин теперь на задке.
		for who, p in plots do
			if p.party and who:GetAttribute("Rides") == player.UserId then
				plot.party, p.party = p.party, nil
				passenger(who, p)
			end
		end
	end
	if not plot.party then
		-- Собрать зверей долго: частые «выехал, приехал» тормозили бы всех соседей.
		if far > SEEN or built == frames or os.clock() - plot.raced < 2 then
			return
		end
		built, plot.raced = frames, os.clock()
		local lent = string.split((player:GetAttribute("Ride") :: string?) or "", "|") -- рулит чужими санями: чьи, упряжка, сани, след
		plot.party = Party.new(Party.parse(lent[2] or player:GetAttribute("Team") :: string?), lent[3] or (player:GetAttribute("Sled") :: string?) or "sled_start", nil, lent[4] or player:GetAttribute("Flair") :: string?)
	end
	plot.buried = close()
	Path.hold = if at.X > (Path.curve(d, nil, 0)) then 1 else -1 -- на развилке соседи едут каждый по своей дороге
	local cx, cy = Path.curve(d)
	local wide = Balance.TRACK_HALF + Path.room(d)
	local x = math.clamp(at.X - cx, -wide, wide)
	local before = lastX[player] or x
	lastX[player] = x
	local speed = root.AssemblyLinearVelocity.Magnitude
	local y = if plot.buried then -500 else math.clamp(at.Y - cy - 5.5, 0, 30)
	local v = if speed < 1000 then math.max(30, speed) else 30
	plot.bails, plot.was = (player:GetAttribute("Bails") :: number?) or 0, { d, x, v }
	plot.party:update(dt, d, x, y, v, math.clamp((x - before) / math.max(dt, 0.001), -60, 60), "run", nil, nil, bones)
	Path.hold = nil
	passenger(player, plot)
end

-- Ничего не изменилось, кроме уровней: звери подрастают на месте.
local function sync(player: Player): Plot
	local plot = plots[player]
	if plot and (plot.todo[1] or player ~= Env.player and (frames + ((player:GetAttribute("Plot") :: number?) or 0)) % 8 ~= 0) then
		return plot -- ещё строится, а чужие новости подождут восьмую долю секунды
	end
	local key = plotKey(player)
	local team = (player:GetAttribute("Team") :: string?) or ""
	if plot and plot.key == key then
		if plot.eggs ~= ((player:GetAttribute("Nests") :: string?) or "") then
			fillNests(player, plot)
		end
		-- Чужая упряжка перестраивается не чаще раза в 2 секунды: частые смены тормозили бы всех соседей.
		if plot.team ~= team and (player == Env.player or os.clock() - plot.built >= 2) then
			plot.built = os.clock()
			local members = Party.parse(team)
			local same = #members == #plot.members
			for i, pet in plot.members do
				same = same and members[i] ~= nil and members[i].s == pet.s and members[i].m == pet.m and members[i].g == pet.g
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
		clearPlot(plot, true)
	end
	plot = makePlot(player, key, plot and plot.pets)
	plots[player] = plot
	return plot
end

-- Уходит из лагеря или занят другим: сцены двора и мест кончаются.
function Camp.leave()
	Yard.quit()
	for _, quit in Camp.places do
		quit()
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
local function floorAt(at: Vector3): number
	local x = math.abs(at.X)
	return if x < 22 then 0.5 elseif x < 25 then 1.4 elseif x < 33 or x > 66 + Plots.BACK then 0.95 else 0.65
end

-- Куда идти сначала: настил за двором, к нему ведёт проход. Из двора ближе через калитку.
local function via(plot: Plot, from: Vector3, to: Vector3): Vector3
	local frame = Plots.frame(plot.number)
	local a, b = frame:PointToObjectSpace(from), frame:PointToObjectSpace(to)
	local x = -Plots.side(plot.number) * Plots.AISLE
	if b.Z < Plots.BACK or a.Z > Plots.BACK - 4 then
		return to
	elseif math.abs(a.X - x) < 5 then
		return frame * Vector3.new(x, 0, Plots.BACK + 2)
	end
	return frame * (if a.Z > Plots.FRONT + 14 and math.abs(a.X) < Plots.WIDE / 2 then Vector3.new(Plots.side(plot.number) * 5.5, 0, Plots.BACK) else Vector3.new(x, 0, Plots.FRONT - 4))
end

-- Место шага обучения. nil: показать негде или сейчас нечего делать.
local function spotOf(plot: Plot, step: string, now: number): Vector3?
	if step == "g_nest" then
		local soon: Nest? = nil
		for _, n in plot.nests do
			if n.ready <= now or State.data.hatched == 0 and not soon then
				soon = n
			end
		end
		return if soon then soon.at.Position + Vector3.new(0, 11, 0) else nil
	elseif step == "g_drill" then
		for _, p in plot.pets do
			if trainee(p.row) then
				return p.at.Position + Vector3.new(0, p.rig.height + 4, 0)
			end
		end
	end
	return nil
end
local PLACES = { g_nest = true, g_drill = true } -- их место знает площадка, остальные Novice

-- Шаг обучения и его место. После обучения остаётся одна подсказка: новичку о готовом яйце.
local function goal(plot: Plot, now: number): (string?, Vector3?, boolean)
	local data = State.data
	if not data then
		return nil, nil, false
	end
	local step = Guide.now(data, function(id: string): boolean
		return not PLACES[id] or spotOf(plot, id, now) ~= nil
	end)
	if not step then
		return nil, if data.hatched < 3 then spotOf(plot, "g_nest", now) else nil, false
	elseif PLACES[step] then
		return step, spotOf(plot, step, now), true
	end
	return step, Novice.place(step, data)
end

-- Дорога, которую просит показать не обучение, а событие лагеря (морж-почтальон). Новичку свои стрелки важнее.
Camp.lead = nil :: ((Vector3) -> (Vector3?, string?))?
Camp.leading = false

-- Со своего участка на дорогу, по дороге к площади, оттуда прямо. Сквозь двор и заборы стрелки не идут.
local PLAZA = Vector3.new(-14, 0, 173)
local function out(plot: Plot, from: Vector3, to: Vector3): Vector3
	local frame, side = Plots.frame(plot.number), Plots.side(plot.number)
	local a, x = frame:PointToObjectSpace(from), -side * Plots.AISLE
	if math.abs(a.X) < Plots.WIDE / 2 and a.Z > Plots.FRONT - 6 then
		if math.abs(a.X - x) < 5 then
			return frame * Vector3.new(x, 0, Plots.FRONT - 17)
		elseif a.Z > Plots.BACK - 2 then
			return frame * Vector3.new(x, 0, Plots.BACK + 3)
		elseif a.Z > Plots.FRONT then
			return frame * Vector3.new(side * 5.5, 0, Plots.BACK + 1)
		end
		return frame * Vector3.new(x, 0, Plots.FRONT - 17)
	end
	return if from.Z < PLAZA.Z - 8 then Vector3.new(math.clamp(from.X, -14, 14), 0, PLAZA.Z) else to
end

local function guide(plot: Plot, root: BasePart, now: number, t: number, dt: number)
	if #arrow == 0 then
		buildGuide()
	end
	local step, to, fix = goal(plot, now)
	local ready = Guide.show(step, to, dt, fix)
	if step and not ready then
		to = nil -- карточка ещё закрывает прошлый шаг
	end
	Hud.hint = if not step and to and ready then "hint_nest" else ""
	Camp.leading = false
	if not step and not to and Camp.lead and not Hud.learning then
		local spot, hint = Camp.lead(root.Position)
		if spot then
			to, Camp.leading, Hud.hint = spot, true, hint or ""
		end
	end
	local on = to ~= nil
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
	local way = ((if Camp.leading then out else via)(plot, from, to) - from) * Vector3.new(1, 0, 1)
	for i, pair in chevrons do
		local far = 4 + (i - 1 + t * 1.6 % 1) * 5
		local hidden = far > way.Magnitude - 3
		for k, part in pair do
			part.Transparency = if hidden then 1 else math.clamp((far - 36) / 12, 0, 1)
			if not hidden then
				local spot = from + way.Unit * far
				spot += Vector3.new(0, floorAt(spot), 0)
				local side = k * 2 - 3
				part.CFrame = CFrame.lookAt(spot, spot + way) * CFrame.new(side * 1.15, 0, 0) * CFrame.Angles(0, -side * 0.75, 0)
			end
		end
	end
end

local slow = 0
local slept, hidden = 0, true -- сколько не считался спящий йети; его надо поставить, даже если его не видно
local arrived = false
local tongue = L.ru
Camp.film = false -- идёт фильм: у него свой йети
-- Первое гнездо площадки.
function Camp.hearth(plot: number): CFrame
	return Plots.nest(plot, 1)
end
-- Яйцо уже лежит в гнезде.
function Camp.nested(): boolean
	local plot = plots[Env.player]
	return plot ~= nil and #plot.nests > 0
end

function Camp.update(dt: number, inCamp: boolean)
	local seen: { [Player]: boolean } = {}
	local busy = false -- за кадр строится один зверь на весь лагерь
	frames += 1
	if inCamp then
		Cargo.camp(dt)
	else
		Cargo.away()
	end
	Turn.frame()
	if frames % 6 == 0 then
		sizes()
	end
	Bye.update(dt)
	unveil()
	local now = Workspace:GetServerTimeNow()
	local t = os.clock()
	local me = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local near = if me and not inCamp then Path.near(me.Position) else nil
	-- От камеры почти до головы игрока. До самой головы нельзя: зверь пропадал бы, стоит подойти к нему вплотную.
	local eye = Env.camera().CFrame.Position
	local head = if me then eye:Lerp(me.Position + Vector3.new(0, 1.5, 0), 0.75) else eye
	if tongue ~= L.ru then -- язык сменили: надписи пишутся заново
		tongue = L.ru
		for _, plot in plots do
			for _, n in plot.nests do
				n.left = nil
			end
		end
	end
	for _, player in Env.players() do
		if player:GetAttribute("Plot") and player:GetAttribute("Team") then
			seen[player] = true
			local plot = sync(player)
			if player ~= Env.player then
				other(player, plot, dt, near)
				if (frames + ((player:GetAttribute("Plot") :: number?) or 0)) % 8 == 0 then
					cloak(player)
				end
			end
			local rare = if inCamp then every(plot.base.Position, 52, 200) else 0
			if player == Env.player then
				rare = math.min(rare, 1) -- свои звери всегда плавно, как бы далеко ни стояла камера
			end
			plot.owed = math.min(plot.owed + dt, 0.1)
			if plot.todo[1] and not busy then
				busy = true
				(table.remove(plot.todo, 1) :: () -> ())()
			end
			saddle(player, plot)
			busy = Yard.update(player, Plots.yard(plot.number), dt, inCamp, frames, every, busy, plot.pets, player:GetAttribute("Running") == true or #plot.todo > 0 or player == Env.player and (opening or Hud.training == true))
			if inCamp and not plot.gone and me and (plot.base.Position - me.Position).Magnitude < 62 then
				for _, p in plot.pets do
					if not p.out and not p.under then
						Bodies.put(p.rig, p.at)
					end
				end
			end
			if rare > 0 and (frames + ((player:GetAttribute("Plot") :: number?) or 0)) % rare == 0 then
				local away = player:GetAttribute("Running") == true
				local dt = plot.owed
				plot.owed = 0
				for i, p in plot.pets do
					p.owed = math.min(p.owed + dt, 0.2)
					if p.prompt and p.click then
						local ready = not away and not opening and not p.under and trainee(p.row) ~= nil
						p.prompt.Enabled, p.click.MaxActivationDistance = ready, if ready then 90 else 0
					end
					if p.out or p.under then -- гуляет во дворе или под седлом: дорожка стоит
						p.owed = 0
						continue
					end
					if Env.film and not away and (p.at.Position - eye).Magnitude < 60 then -- камера шара летит над настилом: бегуны ей не мешают
						p.owed = 0
						fade(p.mill.model, p.faint, 1, dt)
						p.faint = fade(p.rig.model, p.faint, 1, dt)
						continue
					end
					if away then
						-- Звери уехали: на площадке остаются пустые дорожки.
						if not plot.gone then
							p.rig:place(CFrame.new(0, -500, 0))
						end
					else
						if every(p.at.Position, p.wide, math.huge) == 0 then
							continue -- площадка в кадре, а этого зверя не видно
						end
						-- Тело за краем кадра, видна разве что тень: такой шагает раз в шесть кадров. Остальные по очереди (Turn).
						local seen = Env.camera().CFrame:PointToObjectSpace(p.at.Position)
						local whole = p.rig.full or p.rig.size
						local gone = seen.Z > 4 or every(p.at.Position + Vector3.new(0, whole.Y / 2, 0), whole.Magnitude * 0.55, math.huge) == 0
						if if gone then (frames + i) % 6 ~= 0 else not Turn.due(p.owed, seen.Magnitude, false) then
							continue
						end
						local dt, since = p.owed, os.clock()
						-- Темп по росту: на общей быстрой ленте коротконогие частили и дёргались.
						local pace = math.clamp(p.rig.height * 2, 12, 24)
						Animator.step(p.rig, dt, p.at, "run", pace)
						-- Полотно едет под лапами: сдвиг на шаг планки незаметен.
						p.mill:shift("Belt", CFrame.new(0, 0, (t * pace % (BELT * p.mill.scale))))
						p.mill:place(p.base)
						Turn.done(since)
					end
					p.owed = 0
					-- Игрок ходит между дорожками. Зверь или щит дорожки между ним и камерой закрыл бы его целиком: такой исчезает.
					local k, body = p.mill.scale, p.rig.full or p.rig.size
					local within = crosses(p.base, Vector3.new(5.3, 7, 9.7) * k, eye, head) or not away and crosses(p.at, Vector3.new(body.X, p.rig.size.Y, body.Z) / 2, eye, head)
					fade(p.mill.model, p.faint, if within then 1 else 0, dt)
					p.faint = fade(p.rig.model, p.faint, if within then 1 else 0, dt)
				end
				plot.gone = away
			end
			if inCamp and (player == Env.player or every(Plots.nest(plot.number, 2).Position, 24, math.huge) > 0) then -- гнёзда у дороги видны и без настила
				for i, n in plot.nests do
					local ready = n.ready <= now
					if n.prompt and n.click then
						n.prompt.Enabled, n.click.MaxActivationDistance = ready and not opening, if ready then 90 else 0
					end
					local left = if ready then 0 else math.ceil(n.ready - now)
					if left ~= n.left then
						n.left = left
						n.label.Text = if ready then L.t("hatch") else L.time(left)
						n.label.TextColor3 = if ready then c("FFC94A") else Color3.new(1, 1, 1)
					end
					Alive.nest(n.rig, n.at, ready, i)
				end
			end
		end
	end
	for player, plot in plots do
		if not seen[player] then
			clearPlot(plot)
			plots[player], cloaks[player] = nil, nil
			Yard.drop(player)
		end
	end
	Fx.update(dt)
	local char = Env.player.Character
	-- На время фильма персонаж спрятан под землёй: ни указателей, ни кругов, ни возврата домой.
	local root = if Camp.film then nil else char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not inCamp then
		Guide.show(nil, nil, dt)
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
		local spot = State.at or home
		if not arrived and (root.Position - spot.Position).Magnitude < 8 then
			arrived = true
			home = spot
			Env.camera().CFrame = CFrame.lookAt((home * CFrame.new(0, 7, 15)).Position, (home * CFrame.new(0, 0, -20)).Position)
		end
		guide(mine, root, now, t, dt)
	end
	eye *= Vector3.new(1, 0, 1)
	for _, item in thin do
		-- Фонарь между камерой и игроком закрыл бы весь экран: такой исчезает.
		local faint = 0
		if root then
			local way = root.Position * Vector3.new(1, 0, 1) - eye
			local base = item.at.Position * Vector3.new(1, 0, 1)
			local u = math.clamp((base - eye):Dot(way) / math.max(way:Dot(way), 0.01), 0, 0.75)
			faint = if (eye + way * u - base).Magnitude < 4.5 then 1 else 0
		end
		if Camp.drums and item.spark then -- за барабанами костёр прячет не камера, а огонёк (Drums)
			faint = 0
		end
		item.faint = fade(item.model, item.faint, faint, dt)
		if item.spark and item.spark.Enabled == (item.faint > 0.3) then -- искры растаявшего костра летели поверх игрока
			item.spark.Enabled = item.faint <= 0.3
			item.spark:Clear()
		end
	end
	-- Йети спит, пока его не разбудят.
	local event = ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > now
	if not yeti and Rig.exists("yeti_king") then
		yeti = Rig.new("yeti_king", Rig.heightFor("yeti_king", 26), nil, "normal", "yeti_king")
		Camp.yeti = yeti
	end
	slept = math.min(slept + dt, 0.1)
	if yeti and Camp.film then
		yeti:place(CFrame.new(0, -500, 0))
		hidden = true
	elseif yeti and not Camp.doze and (hidden or every(YETI.Position, 70, math.huge) > 0) then
		Animator.step(yeti, slept, YETI, if event then "roar" else "sleep", 0)
		slept, hidden = 0, false
	end
	CampBo.update(dt, every(CampBo.AT.Position, 60, 150), frames, Camp.film)
	for _, spot in podium do
		-- owed < 0: только что построен и ещё не поставлен.
		if spot.rig and (spot.owed < 0 or every(spot.at.Position, 25, math.huge) > 0) then
			Animator.step(spot.rig, math.min(math.max(spot.owed, 0) + dt, 0.1), spot.at, "idle", 0)
			spot.owed = 0
		else
			spot.owed = math.min(math.max(spot.owed, 0) + dt, 0.1)
		end
	end
	slow -= dt
	if slow <= 0 then
		slow = if drawPodium() then 0 else 1
		local taken: { [number]: boolean } = {}
		for player in plots do
			taken[(player:GetAttribute("Plot") :: number?) or 0] = true
		end
		for i, site in sites do
			site.Parent = if taken[i] then nil else folder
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
		-- У самой камеры вывеска заняла бы весь экран, а в круге и так откроется окно.
		if s.sign then
			s.sign.Enabled = (eye - s.at * Vector3.new(1, 0, 1)).Magnitude > 20
		end
		if root then
			local inside = (Vector3.new(root.Position.X, 0, root.Position.Z) - s.at).Magnitude < 6.5
			if inside and not s.inside then
				local go, open = Hud.run_, Hud.open
				if s.window == "go" and go then
					task.spawn(Hud.race)
				elseif open then
					open(s.window, true)
				end
			end
			s.inside = inside
		end
	end
end

return Camp
