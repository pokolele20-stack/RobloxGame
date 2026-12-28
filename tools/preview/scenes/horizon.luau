-- Даль за воротами: с дороги у площадок, от самых ворот, с площади и как видит бегущий к старту
local V3 = Vector3.new
Hud.init() Windows.init() Camp.build()
World.zone(1)
State.set(state({ speed = 900, best = 4000 }))
root.CFrame = CFrame.new(0, 3.4, 40)
local cam = WS.CurrentCamera
for name, v in { mid = { V3(4, 12, 60), V3(0, 9, -60), 70 }, gate = { V3(6, 8, -104), V3(0, 9, -200), 70 }, plaza = { V3(-6, 12, 190), V3(0, 10, 0), 70 }, past = { V3(0, 9, -150), V3(0, 12, -300), 70 }, side = { V3(-70, 14, -90), V3(60, 12, -300), 70 } } do
	cam.FieldOfView = v[3] cam.CFrame = CFrame.lookAt(v[1], v[2])
	for _ = 1, 12 do frame(1 / 30, true) end
	cam.CFrame = CFrame.lookAt(v[1], v[2])
	shot(name, "3d")
end
return done()
