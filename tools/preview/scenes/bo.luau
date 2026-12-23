-- Большой Бо в настоящем движке: спереди и сзади, рядом хранитель и сани.
local Rig, Animator = mod("Rig"), mod("Animator")
Lighting.ClockTime = 14
env.view = Vector2.new(1200, 800)
char:Destroy()
local cam, V3 = WS.CurrentCamera, Vector3.new
local floor = Instance.new("Part") floor.Size = V3(400, 1, 400) floor.Anchored = true floor.CFrame = CFrame.new(0, -0.5, 0) floor.Color = Color3.fromHex("DDEDFA") floor.Parent = WS
local rig = Rig.new("big_bo", 48)
local dragon = Rig.new("inferno_dragon", 36, nil, "normal", "inferno_dragon")
Rig.static("sled_husky", nil, CFrame.new(0, 0, -44))
for _ = 1, 90 do
	Animator.step(rig, 1 / 30, CFrame.identity, "idle", 0)
	Animator.step(dragon, 1 / 30, CFrame.new(-52, 0, 0), "idle", 0)
end
Rig.flush()
local function look(name, from, to, fov) cam.CFrame, cam.FieldOfView = CFrame.lookAt(from, to), fov shot(name, "3d") end
look("bo_front", V3(18, 24, -120), V3(-14, 24, 0), 40)
look("bo_back", V3(50, 40, 96), V3(-10, 24, 0), 40)
look("bo_face", V3(-14, 38, -58), V3(0, 38, -4), 32)
return done()
