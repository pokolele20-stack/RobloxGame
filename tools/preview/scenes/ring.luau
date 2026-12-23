-- Лагерь по кругу: не торчит ли что из скал. Камера ходит у края и смотрит наружу.
Hud.init() Windows.init()
State.set(state({ speed = 9000, coins = 4000 }))
Camp.build()
for _ = 1, 20 do frame(1 / 20, true) end
for i = 0, 7 do
	local a = i / 8 * 6.283 + 0.2
	World.update(0.03)
	WS.CurrentCamera.FieldOfView = 70
	local from = Vector3.new(math.cos(a) * 90, 22, 60 + math.sin(a) * 90)
	WS.CurrentCamera.CFrame = CFrame.lookAt(from, from + Vector3.new(math.cos(a) * 60, -4, math.sin(a) * 60))
	shot("ring_" .. i, "3d")
end
return done()
