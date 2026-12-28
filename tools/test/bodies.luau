-- Звери лагеря твёрдые: настоящий Bodies, игрок идёт на зверя, зверь на игрока, прыжок через мелкого, стена за спиной.
-- RBX_VERSION=$(cat out/draft) bash tools/roblox/run_luau.sh tools/test/bodies.luau
local WS = game:GetService("Workspace")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra ~= nil then " — " .. tostring(extra) else ""))
end
local char = Instance.new("Model") char.Name = "Me"
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Size = Vector3.new(2, 2, 1) root.Anchored = false root.Parent = char
Instance.new("Humanoid", char).HipHeight = 2 char.Parent = WS
local me = { Name = "Я", Character = char, GetAttribute = function() end }
local gui = Instance.new("Folder") gui.Parent = WS
_G.TestEnv = { player = me, gui = gui, players = { me }, view = Vector2.new(1280, 720) }
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Bodies, Party = require(Client.Bodies), require(Client.Party)
local PetData, Rules = require(game:GetService("ReplicatedStorage").Shared.PetData), require(game:GetService("ReplicatedStorage").Shared.Yard)
local DT = 1 / 60
local function at(x, z, y) root.CFrame = CFrame.new(x, y or 3, z) end
local going = Vector3.zero -- MoveDirection в облаке не меняется: стоящего держит слабее, поэтому идущий проверяется с запасом
for _, id in { "frost_jerboa", "storm_wolf", "sun_lion", "frost_mammoth", "void_tarasque", "crystal_dragon" } do
	local rig = Party.petRig(id, "normal", Party.reach({ s = id, m = "normal", level = 10 } :: any, 6, 0.55))
	local home = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0.6, 0)
	-- Стоит внутри: выходит сам, плавно.
	at(0.2, 0.1) local top, was, n = 0, root.Position, 0
	for i = 1, 240 do Bodies.put(rig, home) Bodies.step(DT, true) local d = (root.Position - was).Magnitude top = math.max(top, d) if d > 1e-4 then n = i end was = root.Position end
	check(id .. ": оказался внутри и вышел без рывка", top <= 22 * DT + 0.01 and n < 90 and (root.Position * Vector3.new(1, 0, 1)).Magnitude > 1, string.format("шаг до %.2f, за %.2f с, вышел на %.1f", top, n * DT, (root.Position * Vector3.new(1, 0, 1)).Magnitude))
	-- Идёт на зверя сбоку шагом 16.
	local side, trunk = home.RightVector, Bodies.trunk(rig)
	local middle = home * Vector3.new(0, 0, (trunk.front + trunk.back) / 2)
	root.CFrame = CFrame.new(middle + side * 14 + Vector3.new(0, 3, 0))
	for _ = 1, 180 do root.CFrame -= side * 16 * DT Bodies.put(rig, home) Bodies.step(DT, true) end
	local far = home:PointToObjectSpace(root.Position)
	check(id .. ": сбоку насквозь не пройти", far.X > 0.3, string.format("%.1f %.1f, полширины %.1f", far.X, far.Z, trunk.wide))
	-- Зверь идёт на игрока шагом 8.
	at(0, -20) top, was = 0, root.Position
	for i = 1, 240 do Bodies.put(rig, CFrame.new(0.4, 0, 10 - 8 * i * DT)) Bodies.step(DT, true) top = math.max(top, (root.Position - was).Magnitude) was = root.Position end
	check(id .. ": отодвигает, а не толкает", top <= 22 * DT + 0.01, string.format("%.2f", top))
	rig:destroy()
end
-- Кнопка «погладить» ловит от середины зверя: с любой стороны туловище должно подпускать ближе.
for id in PetData.pets do
	local rig = Party.petRig(id, "normal", Party.reach({ s = id, m = "normal", level = 10 } :: any, 6, 0.55))
	local trunk = Bodies.trunk(rig)
	if trunk.far + 1.5 > Rules.REACH + 8 then check(id .. ": кнопка достаёт", false, string.format("%.1f из %d", trunk.far, Rules.REACH + 8)) end
	rig:destroy()
end
local rig = Party.petRig("frost_jerboa", "normal", 3)
at(0, 0, 3 + rig.size.Y) Bodies.put(rig, CFrame.identity) Bodies.step(DT, true)
check("через мелкого можно прыгнуть", (root.Position * Vector3.new(1, 0, 1)).Magnitude < 1e-3)
at(0.5, 0) root.Anchored = true Bodies.put(rig, CFrame.identity) Bodies.step(DT, true) root.Anchored = false
check("закреплённого сценой не трогает", math.abs(root.Position.X - 0.5) < 1e-3)
Bodies.put(rig, CFrame.identity) Bodies.step(DT, false) check("в заезде не трогает", math.abs(root.Position.X - 0.5) < 1e-3)
local wall = Instance.new("Part") wall.Anchored = true wall.Size = Vector3.new(1, 20, 40) wall.CFrame = CFrame.new(2.2, 0, 0) wall.Parent = WS
for _ = 1, 60 do Bodies.put(rig, CFrame.identity) Bodies.step(DT, true) end
check("прижатого к стене в стену не вдавливает", root.Position.X < 1.1, root.Position.X)
table.insert(log, "провалов " .. fails)
return table.concat(log, "\n")
