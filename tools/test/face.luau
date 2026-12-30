-- Лица из Face.luau на настоящих головах: каждое свойство пишется и читается обратно, у головы без FaceControls ничего не происходит.
-- RBX_VERSION=$(cat out/draft) bash tools/roblox/run_luau.sh tools/test/face.luau
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra ~= nil then ": " .. tostring(extra) else ""))
end
-- Клиенту нужен игрок: в облаке его подменяет _G.TestEnv.
local WS = game:GetService("Workspace")
local gui, char = Instance.new("Folder"), Instance.new("Model")
gui.Parent = WS
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Anchored = true root.Parent = char
Instance.new("Humanoid", char)
char.Parent = WS
local me = { Name = "Я", DisplayName = "Я", UserId = 1, LocaleId = "en-us", Character = char, GetAttribute = function() return nil end, GetAttributeChangedSignal = function() return Instance.new("BindableEvent").Event end, CharacterAdded = Instance.new("BindableEvent").Event }
_G.TestEnv = { player = me, gui = gui, players = { me }, view = Vector2.new(1280, 720) }
local client = game:GetService("StarterPlayer").StarterPlayerScripts:WaitForChild("Client")
local Face = require(client.Face)
local PARTS = { "JawDrop", "LeftLipCornerPuller", "RightLipCornerPuller", "LeftLipCornerDown", "RightLipCornerDown", "LeftLipStretcher", "RightLipStretcher", "Funneler", "LeftOuterBrowRaiser", "RightOuterBrowRaiser",
	"LeftInnerBrowRaiser", "RightInnerBrowRaiser", "Corrugator", "LeftEyeUpperLidRaiser", "RightEyeUpperLidRaiser", "LeftEyeClosed", "RightEyeClosed", "LeftCheekRaiser", "RightCheekRaiser",
	"EyesLookRight", "EyesLookLeft", "EyesLookUp", "EyesLookDown" }
local function play(name, model)
	local d = { model = model, gone = false }
	local fc = model:FindFirstChild("Head") and model.Head:FindFirstChildOfClass("FaceControls")
	local moods, bad, used, high = 0, nil, {}, 0
	for mood in Face.MOODS do
		moods += 1
		local fine, why = pcall(function()
			Face.set(d :: any, mood, 0.7, -0.6)
			for _ = 1, 40 do Face.update(1 / 60) end
			Face.set(d :: any, mood, -0.7, 0.6)
			for _ = 1, 40 do Face.update(1 / 60) end
		end)
		if not fine then bad = mood .. ": " .. tostring(why) end
		if fc then
			for _, p in PARTS do
				local v = (fc :: any)[p]
				if v ~= v or v < 0 or v > 1 then bad = p .. " = " .. tostring(v) end
				if v > 0.05 then used[p] = true end
				high = math.max(high, v)
			end
		end
	end
	local n = 0
	for _ in used do n += 1 end
	check(name .. ": " .. moods .. " настроений без ошибок", bad == nil, bad)
	return fc, n, high
end
local Players = game:GetService("Players")
for _, rig in { Enum.HumanoidRigType.R15, Enum.HumanoidRigType.R6 } do
	local m = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), rig)
	local fc, n, high = play("обычная голова " .. rig.Name, m)
	check("обычная голова " .. rig.Name .. (if fc then ": свойств сменилось " .. n .. " из " .. #PARTS else ": без FaceControls"), not fc or n >= #PARTS - 2 and high > 0.9, string.format("%.2f", high))
end
local plain = Instance.new("Model")
local head = Instance.new("Part") head.Name = "Head" head.Parent = plain
local before = #head:GetChildren()
play("голова без FaceControls", plain)
check("голова без FaceControls: ничего не добавилось", #head:GetChildren() == before)
play("модель без головы", Instance.new("Model"))
print(table.concat(log, "\n") .. "\nFAIL всего " .. fails)
