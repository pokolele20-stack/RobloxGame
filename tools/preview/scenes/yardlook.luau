-- Мерки зверей рядом с игроком R15: рост во дворе, где у них голова, спина и живот.
local arg = "--ARG"
local Animator, Party = mod("Animator"), mod("Party")
env.view = Vector2.new(1500, 700)
char:Destroy() for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
local floor = Instance.new("Part") floor.Size = Vector3.new(400, 2, 400) floor.CFrame = CFrame.new(0, -1, 0) floor.Anchored = true floor.Color = Color3.fromHex("DCE8F2") floor.Parent = WS
local look = Instance.new("HumanoidDescription")
for part, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" } do look[part .. "Color"] = Color3.fromHex(hex) end
local out = {}
for i, id in string.split(arg, ",") do
	local x = (i - 2) * 22
	local rig = Party.petRig(id, "normal", Party.reach({ s = id, m = "normal", level = 10 } :: any, 6, 0.55))
	for _ = 1, 40 do Animator.step(rig, 1 / 60, CFrame.new(x, 0, 0) * CFrame.Angles(0, 1.9, 0), "idle", 0) end
	out[#out + 1] = `{id} рост {r3(rig.height)} масштаб {r3(rig.scale)} размер {rig.size} голова {rig:node("Head").Position - Vector3.new(x, 0, 0)}`
	local r = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	r.Parent = WS r.HumanoidRootPart.Anchored = true r:PivotTo(CFrame.new(x + 8, 3, 3) * CFrame.Angles(0, 1.2, 0))
	for _, n in { "UpperArm", "LowerArm", "Hand" } do out[#out + 1] = `{n} {r["Right" .. n].Size}` end
end
Rig.flush()
local cam = WS.CurrentCamera
cam.CFrame = CFrame.lookAt(Vector3.new(4, 12, 46), Vector3.new(4, 5, 0)) cam.FieldOfView = 50
shot("yardlook", "3d")
warn(table.concat(out, "\n")) print(table.concat(out, "\n"))
return done()
