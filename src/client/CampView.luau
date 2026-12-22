--!strict
-- Лагерь: дорога к старту, восемь площадок игроков с дорожками, гнёздами и питомцами, декор, доска рекордов.
-- Всё рисует клиент по атрибутам игроков.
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
local L = require(script.Parent.L10n)
local Fx = require(script.Parent.Fx)

local Camp = {}
local folder = Instance.new("Folder")
folder.Name = "Camp"

type Plot = {
	key: string, folder: Folder, pets: { { rig: Rig.Rig, at: CFrame, treadmill: Rig.Rig? } },
	nests: { { rig: Rig.Rig?, at: CFrame, ready: number, label: TextLabel } }, party: any, partyKey: string,
}
local plots: { [Player]: Plot } = {}
local flames: { Rig.Rig } = {}
local lastX: { [Player]: number } = {}

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end

function Camp.build()
	folder.Parent = Rig.root
	-- Дорога от лагеря к старту и сам старт.
	for i = 0, 17 do
		local z = 176 - i * 20
		local road = Make.part(Vector3.new(44, 0.6, 20), CFrame.new(0, 0.05, z), if i % 2 == 0 then c("FFF4D6") else c("FFE9B8"), folder)
		TrackView.studs(road, road.Color)
		for side = -1, 1, 2 do
			Make.part(Vector3.new(3, 2.2, 20), CFrame.new(side * 23.5, 0.6, z), if i % 2 == 0 then c("FF5C7A") else Color3.new(1, 1, 1), folder)
		end
	end
	Rig.static("gate_arch", 44, CFrame.new(0, 0, Path.START_Z + 70), { Main = "FF5C7A", Second = "FFFFFF" }, folder)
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
	-- Горы вокруг: крупные простые пирамиды со снежными шапками.
	local rand = Track.rng(77)
	for i = 0, 25 do
		local a = i / 26 * math.pi * 2
		do
			local r = 330 + rand() * 90
			local pos = Vector3.new(math.cos(a) * r * 1.05, -10, 20 + math.sin(a) * r)
			if pos.Z > -150 or math.abs(pos.X) > 230 then
				local h, w = 90 + rand() * 110, 90 + rand() * 60
				local turn = CFrame.new(pos) * CFrame.Angles(0, rand() * 6, 0)
				for k = 0, 3 do
					local face = turn * CFrame.Angles(0, k * math.pi / 2, 0)
					Make.wedge(Vector3.new(w, h, w / 2), face * CFrame.new(0, h / 2, w / 4) * CFrame.Angles(0, math.pi, 0), if k % 2 == 0 then c("9CC4F0") else c("86B2E6"), folder).CastShadow = false
				end
				for k = 0, 3 do
					local face = turn * CFrame.new(0, h * 0.62, 0) * CFrame.Angles(0, k * math.pi / 2, 0)
					Make.wedge(Vector3.new(w * 0.4, h * 0.4, w * 0.2), face * CFrame.new(0, h * 0.2, w * 0.1) * CFrame.Angles(0, math.pi, 0), Color3.new(1, 1, 1), folder).CastShadow = false
				end
			end
		end
	end
	-- Деревья, дома, костёр.
	for i = 1, 46 do
		local side = if i % 2 == 0 then 1 else -1
		local x, z = side * (112 + rand() * 130), 190 - rand() * 350
		Rig.static(if i % 5 == 0 then "ice_block" else "pine_snow", 14 + rand() * 20, CFrame.new(x, -0.3, z) * CFrame.Angles(0, rand() * 6, 0), nil, folder)
	end
	for side = -1, 1, 2 do
		Rig.static("cabin", 30, CFrame.new(side * 66, 0, 200) * CFrame.Angles(0, if side < 0 then -0.6 else 0.6, 0), nil, folder)
		for i = 0, 4 do
			Rig.static("lantern", 13, CFrame.new(side * 28, 0, 168 - i * 76) * CFrame.Angles(0, if side < 0 then math.pi else 0, 0), nil, folder)
		end
	end
	local fire = Rig.new("campfire", 8)
	fire:place(CFrame.new(0, 0.3, 196))
	table.insert(flames, fire)
	local spark = Make.anchor(CFrame.new(0, 4, 196), folder)
	Make.emitter(spark, { color = c("FFB347"), color2 = c("FF5A1F"), size = 1.4, life = 1.6, speed = 9, spread = 24, rate = 14, gravity = -4 })
end

-- Дальняя дорога мешает настоящей трассе: на время заезда прячется.
function Camp.far(on: boolean)
	for _, part in folder:GetChildren() do
		if part.Name == "Far" then
			(part :: BasePart).Transparency = if on then 0 else 1
		end
	end
end

local function billboard(parent: BasePart, size: UDim2, offset: Vector3): (BillboardGui, TextLabel)
	local g = Ui.new("BillboardGui", { Size = size, StudsOffsetWorldSpace = offset, AlwaysOnTop = false, MaxDistance = 220, LightInfluence = 0 }, parent)
	local label = Ui.text(g, "", UDim2.new(), UDim2.fromScale(1, 1), 24)
	label.TextScaled = true
	return g, label
end

local function clearPlot(plot: Plot)
	for _, p in plot.pets do
		p.rig:destroy()
		if p.treadmill then
			p.treadmill:destroy()
		end
	end
	for _, n in plot.nests do
		if n.rig then
			n.rig:destroy()
		end
	end
	plot.folder:Destroy()
end

local function makePlot(player: Player, key: string): Plot
	local f = Instance.new("Folder")
	f.Name = "Plot_" .. player.Name
	f.Parent = folder
	local base = State.plotFrame((player:GetAttribute("Plot") :: number?) or 1)
	local tier = Balance.treadmills[(player:GetAttribute("Tread") :: number?) or 1]
	local plot: Plot = { key = key, folder = f, pets = {}, nests = {}, party = nil, partyKey = "" }
	-- Настил с яркой каймой.
	Make.part(Vector3.new(70, 0.8, 72), base * CFrame.new(0, 0.1, 4), c(tier.color):Lerp(Color3.new(1, 1, 1), 0.2), f)
	local top = Make.part(Vector3.new(66, 1, 68), base * CFrame.new(0, 0.3, 4), c("F4FAFF"), f)
	TrackView.studs(top, top.Color)
	-- Питомцы на дорожках: два ряда, крупные сзади.
	local team = Party.parse(player:GetAttribute("Team") :: string?)
	table.sort(team, function(a, b)
		return PetData.pets[a.s].size < PetData.pets[b.s].size
	end)
	local front = math.ceil(#team / 2)
	for i, pet in team do
		local back = i > front
		local count = if back then #team - front else front
		local slot = if back then i - front else i
		local gap = 64 / math.max(count, 1)
		local x = -32 + gap * (slot - 0.5)
		local size = math.min(PetData.pets[pet.s].size, 15, gap / 1.85)
		-- Все бегут к старту трассы, боком к дороге: табло не закрывает питомца.
		local at = CFrame.new((base * CFrame.new(x, 0.8, if back then 24 else -2)).Position)
		local width = math.clamp(size, 6, gap - 0.6)
		local mill = Rig.new("treadmill", 13.988 * width / 10.25, { Main = tier.color, Glow = tier.glow })
		mill:place(at)
		local rig = Party.petRig(pet.s, pet.m, size * 0.95)
		table.insert(plot.pets, { rig = rig, at = at * CFrame.new(0, 2.2 * width / 10.25, 0.6 * width / 10.25), treadmill = mill })
	end
	-- Гнёзда у дороги.
	local slots = (player:GetAttribute("NestSlots") :: number?) or 3
	local list: { { egg: string, at: number } } = {}
	for egg: any, at: any in string.gmatch((player:GetAttribute("Nests") :: string?) or "", "([%w_]+)@(%d+)") do
		table.insert(list, { egg = egg, at = tonumber(at) :: number })
	end
	for i = 1, slots do
		local at = base * CFrame.new((i - (slots + 1) / 2) * 10.5, 0.8, -22)
		Rig.static("nest", 2.6, at, nil, f)
		local row = list[i]
		if row and Eggs.eggs[row.egg] then
			local egg = Eggs.eggs[row.egg]
			local rig = Rig.new("egg", 6, { Main = egg.shell, Accent = egg.spot })
			local anchor = Make.anchor(at * CFrame.new(0, 9.4, 0), f)
			local _, label = billboard(anchor, UDim2.fromScale(8, 2.4), Vector3.zero)
			table.insert(plot.nests, { rig = rig, at = at * CFrame.new(0, 1.2, 0), ready = row.at, label = label })
		end
	end
	-- Табличка владельца.
	local sign = Make.anchor(base * CFrame.new(0, 24, 20), f)
	local _, name = billboard(sign, UDim2.fromScale(30, 5), Vector3.zero)
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	name.Text = (if player:GetAttribute("Pass_Vip") then "[VIP] " else "") .. player.DisplayName .. (if rebirths > 0 then `  ★{rebirths}` else "")
	name.TextColor3 = if player == Env.player then c("FFE04A") else Color3.new(1, 1, 1)
	return plot
end

local function plotKey(player: Player): string
	local keys = {}
	for i, name in { "Plot", "Team", "Nests", "Tread", "NestSlots", "Rebirths", "Pass_Vip" } do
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
		plot.party = Party.new(Party.parse(player:GetAttribute("Team") :: string?), (player:GetAttribute("Runners") :: number?) or 0)
	end
	local d = Path.START_Z - root.Position.Z
	local cx, cy = Track.curve(d)
	local x = root.Position.X - cx
	local before = lastX[player] or x
	lastX[player] = x
	plot.party:update(dt, d, x, math.max(0, root.Position.Y - cy - 5.5), math.max(30, root.AssemblyLinearVelocity.Magnitude), math.clamp((x - before) / math.max(dt, 0.001), -60, 60), "run")
end

function Camp.update(dt: number, inCamp: boolean)
	local seen: { [Player]: boolean } = {}
	local now = Workspace:GetServerTimeNow()
	for _, player in Env.players() do
		if player:GetAttribute("Plot") and player:GetAttribute("Team") then
			seen[player] = true
			local key = plotKey(player)
			local plot = plots[player]
			if not plot or plot.key ~= key then
				if plot then
					clearPlot(plot)
					if plot.party then
						plot.party:destroy()
					end
				end
				plot = makePlot(player, key)
				plots[player] = plot
			end
			if player ~= Env.player then
				other(player, plot, dt)
			end
			if inCamp then
				local away = player:GetAttribute("Running") == true
				for _, p in plot.pets do
					if away then
						-- Питомцы уехали: на площадке остаются пустые дорожки.
						p.rig:place(CFrame.new(0, -500, 0))
					else
						Animator.step(p.rig, dt, p.at, "run", 26)
					end
				end
				for i, n in plot.nests do
					local ready = n.ready <= now
					n.label.Text = if ready then L.t("hatch") .. "!" else L.time(n.ready - now)
					n.label.TextColor3 = if ready then c("B8FF3D") else Color3.new(1, 1, 1)
					local t = os.clock()
					local wobble = if ready then math.sin(t * 18) * 0.16 * math.max(0, math.sin(t * 3 + i)) else math.sin(t * 2 + i) * 0.03
					local hop = if ready then math.abs(math.sin(t * 3 + i)) * 0.8 else 0;
					(n.rig :: Rig.Rig):place(n.at * CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, wobble))
				end
			end
		end
	end
	for player, plot in plots do
		if not seen[player] then
			clearPlot(plot)
			if plot.party then
				plot.party:destroy()
			end
			plots[player] = nil
		end
	end
	if inCamp then
		for _, rig in flames do
			local t = os.clock()
			rig:set("Flame", math.sin(t * 7) * 0.08, t * 1.5, math.cos(t * 9) * 0.08)
			rig:place(CFrame.new(0, 0.3, 196))
		end
	end
	Fx.update(dt)
end

return Camp
