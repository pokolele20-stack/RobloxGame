-- Начало игры, сцена 4: капля на нос, глаз йети, лапа, рёв. Весь дубль подряд.
local Intro = mod("Intro")
Hud.init() Windows.init() Camp.build()
State.set(state({ intro = false, runs = 0 }))
Hud.show(false)
World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
Intro.build()
Intro.jump(4)
cut("eye")
while Intro.at() == 4 do
	Intro.update(1 / FPS) frame(1 / FPS, true)
	snap()
	if #tape % 15 == 0 then task.wait() end
end
return tapeOut()
