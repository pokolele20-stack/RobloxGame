-- Экран загрузки: 1280×720 и телефон, потом игра снежками подряд. loading, loading:toy
local Loading = require(game:GetService("ReplicatedFirst").First.Loading)
local Toy = require(game:GetService("ReplicatedFirst").First.Toy)
Loading.draw(gui)
local function run(to, from, view, k, tosses) -- проигрывает время кадрами по 1/60, как в игре
	env.view = view
	local s = math.clamp(math.min(view.Y / 720, view.X / 1180), 0.5, 1.6)
	for i = math.floor(from * 60) + 1, math.floor(to * 60) do
		local t = i / 60
		for _, one in tosses do
			if math.floor(one[1] * 60) == i then
				Toy.toss(Vector2.new(one[2], one[3]), t, view / 2 / s, true)
			end
		end
		Loading.paint(t, k, view)
	end
end
if "--ARG" == "toy" then
	local pc, phone = Vector2.new(1280, 720), Vector2.new(844, 390)
	local list = { { 0.5, -110, 60 }, { 1.7, 150, 150 }, { 2.0, -60, 130 }, { 2.3, 60, 20 }, { 2.6, 0, 120 }, { 2.9, -130, 130 }, { 3.2, 90, 100 }, { 3.5, 0, 130 }, { 6.2, -120, -250 }, { 6.5, 500, -100 } }
	local at = 0
	for i, t in { 0.3, 0.55, 0.66, 0.8, 0.97, 1.05, 1.25, 1.6, 2.5, 3.1, 3.98, 4.4, 4.66, 4.74, 4.84, 5.0, 5.2, 5.6, 6.7, 6.85, 7.0 } do
		run(t, at, pc, 0.3 + t / 20, list)
		at = t
		shot("toy" .. string.format("%02d", i), "gui")
	end
	run(8.6, 8.4, phone, 0.7, { { 8.45, -100, 90 } })
	run(9.1, 8.6, phone, 0.7, {})
	shot("toyphone", "gui")
	return done()
end
for i, v in { { 1280, 720, 0.4, 1.15 }, { 1280, 720, 0.07, 1 }, { 1280, 720, 0.62, 3.1 }, { 1280, 720, 1, 5 }, { 844, 390, 0.43, 2.2 }, { 1024, 768, 0.8, 4 }, { 1920, 1080, 0.3, 6 } } do
	run(v[4], v[4] - 0.9, Vector2.new(v[1], v[2]), v[3], {})
	shot("load" .. i, "gui")
end
return done()
