-- Герои ролика: игрок (attr Who = me) в жёлтой куртке и друг (Who = pal) в зелёной. Дописывается первым, вместо CreateHumanoidModelFromDescription (reel/rec.sh).
-- Внешность как у обычного аватара: куртка, варежки, ботинки, причёска, у друга ушанка с очками. Шапку с шарфом игроку даёт сама игра (IntroKit).
local function Dressed(...)
	local look = ...
	local pal = look.TorsoColor.R > look.TorsoColor.B
	if REEL_SWAP then pal = not pal end -- запись глазами друга: сам игрок тогда и есть друг
	local C = if pal then { coat = "7ED321", trim = "2F6B1F", skin = "C98A5E", legs = "4A3A8C", mitt = "FF8A1F", boot = "3A2A5E" } else { coat = "FFC21F", trim = "FFF3D6", skin = "FFD3A6", legs = "2C3E7A", mitt = "E8414F", boot = "5A3A2A" }
	for part, hex in { Head = C.skin, LeftArm = C.coat, RightArm = C.coat, Torso = C.coat, LeftLeg = C.legs, RightLeg = C.legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(...)
	m:SetAttribute("Who", if pal then "pal" else "me")
	local V = Vector3.new
	local function wear(on, name, size, at, hex)
		local base = m:FindFirstChild(on)
		if not base then return end
		local h, a, w = Instance.new("Part"), Instance.new("Accessory"), Instance.new("Weld")
		a.Name, h.Name, h.Size, h.Color, h.CanCollide, h.Massless = name, "Handle", size, Color3.fromHex(hex), false, true
		h.CFrame = base.CFrame * at
		w.Part0, w.Part1, w.C0, w.Parent = base, h, at, h
		h.Parent = a a.Parent = m
	end
	for _, side in { "Left", "Right" } do
		for part, hex in { Hand = C.mitt, Foot = C.boot } do local p = m:FindFirstChild(side .. part) if p then p.Color = Color3.fromHex(hex) end end
		local arm, leg = m:FindFirstChild(side .. "LowerArm"), m:FindFirstChild(side .. "LowerLeg")
		if arm then wear(side .. "LowerArm", "r_cuff", V(arm.Size.X + 0.12, 0.26, arm.Size.Z + 0.12), CFrame.new(0, -arm.Size.Y / 2 + 0.12, 0), C.trim) end
		if leg then wear(side .. "LowerLeg", "r_cuff", V(leg.Size.X + 0.1, 0.34, leg.Size.Z + 0.1), CFrame.new(0, -leg.Size.Y / 2 + 0.14, 0), C.boot) end
	end
	local up = m:FindFirstChild("UpperTorso")
	if up then
		wear("UpperTorso", "r_zip", V(0.16, up.Size.Y * 0.98, 0.06), CFrame.new(0, 0, -up.Size.Z / 2 - 0.01), C.trim)
		for _, y in { -0.3, 0.22 } do wear("UpperTorso", "r_seam", V(up.Size.X + 0.03, 0.07, up.Size.Z + 0.03), CFrame.new(0, up.Size.Y * y, 0), if pal then "5FB012" else "F0A800") end
	end
	local head = m.Head
	local k = head.Size.Y / 1.2 -- сетки причёсок лепились под голову ростом 1,2
	wear("Head", if pal then "r_hair_pal" else "r_hair_me", V(k, k, k), CFrame.identity, if pal then "3B2417" else "7A4A26")
	if pal then wear("Head", "r_hat_pal", V(k, k, k), CFrame.identity, "FF7A1A") end
	if not head:FindFirstChildOfClass("FaceControls") then pcall(function() Instance.new("FaceControls", head) end) end
	return m
end
