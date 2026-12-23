-- Экран загрузки: 1280×720 и телефон. loading
local Loading = require(game:GetService("ReplicatedFirst").First.Loading)
Loading.draw(gui)
for i, v in { { 1280, 720, 0.07, 1 }, { 1280, 720, 0.62, 3.1 }, { 1280, 720, 1, 5 }, { 844, 390, 0.43, 2.2 }, { 1024, 768, 0.8, 4 }, { 1920, 1080, 0.3, 6 } } do
	env.view = Vector2.new(v[1], v[2])
	Loading.paint(v[4], v[3], env.view)
	shot("load" .. i, "gui")
end
return done()
