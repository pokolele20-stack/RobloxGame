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
		-- Скорлупа трескается от нажатий. Свет из трещин с каждым ударом поднимается по цветам редкости.
		local light = Ui.icon(back, "rays", UDim2.fromScale(0.5, 0.48), UDim2.fromOffset(500, 500))
		light.ImageTransparency = 1
		local view = PetIcon.thing(back, r.egg, UDim2.fromScale(0.5, 0.48), UDim2.fromOffset(380, 380))
		local hint = Ui.text(back, L.t("crack"), UDim2.fromScale(0.5, 0.86), UDim2.fromOffset(800, 60), 44, { anchor = V2(0.5, 0.5) })
		local hits, need, idle, kick, t = 0, math.max(2, pet.rarity), 0, 0, 0
		local function hit()
			hits += 1
			idle, kick = 0, 1
			local step = PetData.RARITY[math.min(hits, pet.rarity)]
			light.ImageColor3 = Color3.fromHex(step.color)
			light.ImageTransparency = 0.75 - 0.6 * hits / need
			light.Size = UDim2.fromOffset(460 + 420 * hits / need, 460 + 420 * hits / need)
			hint.TextColor3 = Color3.fromHex(step.color)
			Sound.play("crack", 0.85 + hits * 0.12)
			Hud.flash(step.color)
		end
		local tap = back.Activated:Connect(hit)
		while hits < need or kick > 0.55 do
			local dt = task.wait()
			t += dt
			idle += dt
			kick *= math.exp(-dt * 5)
			-- Не нажимают: яйцо трескается само.
			if idle > (if hits == 0 then 1.8 else 0.9) then
				hit()
			end
			local grow = 380 + 70 * hits / need + 90 * kick
			view.Rotation = math.sin(t * 34) * 22 * kick + math.sin(t * 5) * 3
			view.Size = UDim2.fromOffset(grow, grow)
			light.Rotation = t * 40
		end
		tap:Disconnect()
		light:Destroy()
		view:Destroy()
		hint:Destroy()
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
	Ui.text(back, `{L.t("power")} {L.num(PetData.power(r.s, r.m, r.x))}`, UDim2.fromScale(0.5, 0.9), UDim2.fromOffset(600, 34), 28, { anchor = V2(0.5, 0.5), color = Color3.fromHex("B8FF3D") })
	if r.wild then
		Ui.text(back, L.t("caught_wild"), UDim2.fromScale(0.5, 0.12), UDim2.fromOffset(800, 70), 56, { anchor = V2(0.5, 0.5), color = Color3.fromHex("B8FF3D") })
	end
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
