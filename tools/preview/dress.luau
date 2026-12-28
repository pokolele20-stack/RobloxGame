-- Одетые игроки для роликов окна «Вдвоём»: шапка и шарф, цвета от куртки. Включает DRESS=1 у strip.sh.
local function Dressed(...)
	local look = ...
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(...)
	local blue = look.TorsoColor.B > look.TorsoColor.R
	local cap, trim, scarf = if blue then "E53935" else "17B8A6", if blue then "FFFFFF" else "FFE082", if blue then "FFC928" else "FFFFFF"
	local function wear(spot, size, at, hex, ball)
		local one, h, a = Instance.new("Accessory"), Instance.new("Part"), Instance.new("Attachment")
		h.Name, h.Size, h.Color, h.CanCollide = "Handle", size, Color3.fromHex(hex), false
		if ball then h.Shape = Enum.PartType.Ball end
		a.Name, a.Position = spot, -at
		a.Parent, h.Parent = h, one
		m.Humanoid:AddAccessory(one)
	end
	local V = Vector3.new
	wear("HatAttachment", V(1.36, 0.36, 1.36), V(0, -0.14, 0), trim)
	wear("HatAttachment", V(1.24, 0.42, 1.24), V(0, 0.2, 0), cap)
	wear("HatAttachment", V(0.92, 0.26, 0.92), V(0, 0.5, 0), cap)
	if blue then
		wear("HatAttachment", V(0.56, 0.56, 0.56), V(0, 0.82, 0), trim, true)
	else
		for _, x in { -0.42, 0.42 } do wear("HatAttachment", V(0.36, 0.5, 0.26), V(x, 0.6, 0), trim) end
	end
	wear("NeckAttachment", V(1.5, 0.42, 1.3), V(0, 0.02, 0), scarf)
	wear("NeckAttachment", V(0.42, 1.1, 0.2), V(0.4, -0.6, -0.62), scarf)
	return m
end
