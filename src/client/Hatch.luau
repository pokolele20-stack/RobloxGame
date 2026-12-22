--!strict
-- Открытие яйца: яйцо трясётся всё сильнее, вспышка, появляется питомец с именем и редкостью.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local PetIcon = require(script.Parent.PetIcon)
local Animator = require(script.Parent.Animator)

local Hatch = {}
local layer: Frame? = nil
local busy = false
local queue: { any } = {}
local V2 = Vector2.new

local function play(r: any)
	local parent = layer or Ui.screen("Hatch", 8)
	layer = parent
	local pet = PetData.pets[r.s]
	local rarity = PetData.RARITY[pet.rarity]
	local mutation = PetData.MUTATION[r.m]
	local back = Ui.new("TextButton", { BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.25, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, parent)
	if r.egg and not Env.test then
		local view = PetIcon.egg(back, r.egg, UDim2.fromScale(0.5, 0.48), UDim2.fromOffset(380, 380))
		local t, step = 0, 0
		while t < 1.35 do
			local dt = task.wait()
			t += dt
			view.Rotation = math.sin(t * (14 + t * 16)) * (4 + t * 13)
			view.Size = UDim2.fromOffset(380 + t * 60, 380 + t * 60)
			if math.floor(t * 5) ~= step then
				step = math.floor(t * 5)
				Sound.play("near", 0.8 + t * 0.6)
			end
		end
		view:Destroy()
	end
	Hud.flash(if pet.rarity >= 4 then rarity.color else "FFFFFF")
	Sound.play(if pet.rarity >= 4 then "win" else "hatch")
	local tint = Color3.fromHex(rarity.color)
	local glow = Ui.icon(back, "glow", UDim2.fromScale(0.5, 0.45), UDim2.fromOffset(760, 760))
	glow.ImageColor3 = tint
	local rays = Ui.icon(back, "rays", UDim2.fromScale(0.5, 0.45), UDim2.fromOffset(980, 980))
	rays.ImageColor3 = tint
	rays.ImageTransparency = 0.35
	local view, rig = PetIcon.pet(back, r.s, r.m, UDim2.fromScale(0.5, 0.45), UDim2.fromOffset(460, 460))
	local name = (if r.m ~= "normal" then L.name(mutation) .. " " else "") .. L.name(pet)
	Ui.text(back, name, UDim2.fromScale(0.5, 0.76), UDim2.fromOffset(1000, 66), 58, { anchor = V2(0.5, 0.5) })
	Ui.text(back, L.name(rarity), UDim2.fromScale(0.5, 0.84), UDim2.fromOffset(600, 44), 36, { anchor = V2(0.5, 0.5), color = tint })
	Ui.text(back, `{L.t("power")} {L.num(PetData.power(r.s, r.m))}`, UDim2.fromScale(0.5, 0.9), UDim2.fromOffset(600, 34), 28, { anchor = V2(0.5, 0.5), color = Color3.fromHex("B8FF3D") })
	if r.new then
		local tag = Ui.text(back, L.t("new"), UDim2.new(0.5, 190, 0.24, 0), UDim2.fromOffset(240, 60), 48, { anchor = V2(0.5, 0.5), color = Color3.fromHex("FFE04A") })
		tag.Rotation = 14
	end
	if Env.test then
		return
	end
	local scale = Ui.scale(view, 0.2)
	Ui.tween(scale, 0.45, { Scale = 1 })
	rig.direct = true
	local done, t = false, 0
	back.Activated:Connect(function()
		done = t > 0.35
	end)
	while not done and t < 6 do
		local dt = task.wait()
		t += dt
		rays.Rotation = t * 30
		Animator.step(rig, dt, CFrame.Angles(0, math.sin(t * 1.2) * 0.35, 0), if t < 1.6 then "joy" else "idle", 0)
	end
	back:Destroy()
end

-- Открытия идут по очереди.
function Hatch.show(result: any)
	table.insert(queue, result)
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		play(table.remove(queue, 1))
	end
	busy = false
end

return Hatch
