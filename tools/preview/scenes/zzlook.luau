local id, view = string.match("--ARG", "^(.+)_(%a+)$")
local V3 = Vector3.new
World.init() Hud.init() Windows.init() World.zone(1) char:Destroy()
local Rig = mod("Rig")
local p = Instance.new("Part") p.Anchored = true p.Size = V3(900, 2, 900) p.CFrame = CFrame.new(4000, -1, 4000) p.Color = Color3.fromHex("E6EFFA") p.Parent = WS
local rig = mod("Party").petRig(id, "normal", Rig.core(id).Y, nil, nil)
print(rig.scale, rig.height, rig.size)
local at = CFrame.new(4000, 0, 4000)
rig:place(at) Rig.flush()
for i = -20, 20, 5 do for _, q in { { V3(0.15, 0.15, 60), V3(i, 0.05, 0) }, { V3(60, 0.15, 0.15), V3(0, 0.05, i) } } do local b = Instance.new("Part") b.Anchored = true b.Size = q[1] b.CFrame = at * CFrame.new(q[2]) b.Color = Color3.fromHex(if i == 0 then "FF4040" else "9FB4D8") b.Parent = WS end end
local cam = WS.CurrentCamera cam.CameraType = Enum.CameraType.Scriptable cam.FieldOfView = 25
for _, v in { V3(70, 10, 0), V3(-40, 20, -60), V3(0, 10, -75), V3(0, 85, 1), V3(40, 25, 60), V3(0, 25, 75) } do
	cam.CFrame = CFrame.lookAt(at * (v), at * V3(0, 11, 2))
	snap("x") 
end
snap("x")
return tapeOut()
