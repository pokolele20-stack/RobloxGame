-- Тело с аватара владельца игры вместо стандартного: пропорции настоящие, цвета сцены. Дописывается перед head.luau (OWN=1).
local function OwnBody(look, rig)
	local P = game:GetService("Players")
	if rig ~= Enum.HumanoidRigType.R15 then return P:CreateHumanoidModelFromDescription(look, rig) end
	local d = P:GetHumanoidDescriptionFromUserId(game.CreatorId)
	d.Shirt, d.Pants, d.GraphicTShirt = 0, 0, 0
	for _, part in { "Head", "LeftArm", "RightArm", "Torso", "LeftLeg", "RightLeg" } do d[part .. "Color"] = look[part .. "Color"] end
	local m = P:CreateHumanoidModelFromDescription(d, rig)
	for _, o in m:GetDescendants() do if o:IsA("BasePart") and (o.Name == "Handle" or o.Name == "Head") then o.Color = if o.Name == "Head" then look.HeadColor else Color3.fromHex("8A4B1E") end end
	return m
end
