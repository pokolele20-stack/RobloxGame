--!strict
-- Запуск клиента: состояние, экран, лагерь, цикл кадра, первая погоня.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Products = require(Shared:WaitForChild("Products"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Windows = require(script.Parent.Windows)
local World = require(script.Parent.World)
local Camp = require(script.Parent.CampView)
local RunView = require(script.Parent.RunView)
local Controls = require(script.Parent.Controls)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local L = require(script.Parent.L10n)

local player = Env.player
World.init()
Controls.init()
Camp.build()
Hud.init()
Windows.init()
Hud.show(false)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local starting = false
local function startRun()
	if starting or RunView.active then
		return
	end
	starting = true
	Windows.close()
	local r = Net.Request("Run.Start")
	if r.ok then
		if not r.data.intro then
			Hud.fade(function()
				Camp.far(false)
				RunView.begin(false, r.data.seed, r.data.stats)
			end)
		else
			Camp.far(false)
			RunView.begin(true, r.data.seed, r.data.stats)
		end
	else
		Hud.toast(L.t("failed"), "FF8A7A")
	end
	starting = false
end
Hud.run_ = startRun

Net.On("Run.Revive", RunView.revive)
Net.On("Announce", function(info: any)
	if info.kind == "yeti" then
		Hud.toast(if info.name then L.t("event_by", info.name) else L.t("event_on"), "FF8A7A")
		Sound.play("roar")
	elseif info.kind == "hatch" then
		local pet = PetData.pets[info.s]
		local name = (if info.m ~= "normal" then L.name(PetData.MUTATION[info.m]) .. " " else "") .. L.name(pet)
		Hud.toast(L.t("hatched_by", info.name, name), PetData.RARITY[pet.rarity].color)
	end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, bought: boolean)
	if userId == player.UserId and productId == Products.products.Revive.id and not bought then
		Hud.closeRevive()
		RunView.giveUp()
	end
end)

local wasActive = false
local slowTick = 0
RunService.RenderStepped:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	World.update(dt)
	RunView.update(dt)
	if wasActive ~= RunView.active then
		wasActive = RunView.active
		if not wasActive then
			Camp.far(true)
			local cam = Env.camera()
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = 70
		end
	end
	Camp.update(dt, not RunView.active)
	if not RunView.active then
		Hud.campUpdate(dt)
		Windows.update()
	end
	Rig.flush()
	slowTick -= dt
	if slowTick <= 0 then
		slowTick = 1
		Hud.dot("gifts", Windows.giftReady())
		Ui.fit()
	end
end)

State.changed:Connect(function(data: any)
	Sound.mute(data.settings.sound == true, data.settings.music == true)
end)
State.load()
task.spawn(Windows.loadDaily)

if not player.Character then
	player.CharacterAdded:Wait()
end
local char = player.Character :: Model
char:WaitForChild("HumanoidRootPart")
char:WaitForChild("Humanoid")
if State.data.intro then
	-- Вернувшийся игрок появляется у своей площадки.
	while not player:GetAttribute("Plot") do
		task.wait()
	end
	task.wait(0.2);
	(char :: any).HumanoidRootPart.CFrame = State.campSpawn()
	Hud.show(true)
	Sound.music("camp")
	if ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > Workspace:GetServerTimeNow() then
		Hud.toast(L.t("event_on"), "FF8A7A")
	end
else
	-- Новый игрок с первой секунды в погоне.
	startRun()
end
