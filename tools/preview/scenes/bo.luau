-- Большой Бо в настоящем движке. bo: спереди, сзади, лицо, рядом хранитель и сани. bo:face три лица, bo:act рёв, приветствие и скачок, bo:fly птицы и рябина после удара, bo:icon лицо для кнопки, bo:world Бо на трассе в снегу, лаве и космосе.
local Rig, Animator, Bo = mod("Rig"), mod("Animator"), mod("Bo")
local arg = "--ARG"
if arg == "world" then
	local Sim, Zones, Path = require(Shared.Sim), require(Shared.Zones), mod("Path")
	local s
	local old = Sim.new
	Sim.new = function(...) s = old(...) return s end
	Hud.init()
	local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300" })
	State.set(state({ speed = 9000, pets = pets, team = t, best = 2400, runs = 1, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky" }))
	RunView.begin(false, 977, State.data.stats)
	local bo = Bo.new(48)
	bo.happy = 0.5
	for _, i in { 1, 3, 6, 8 } do
		s.d, s.v, s.stats.cruise = Zones.list[i].start + 700, 170, 170
		for _ = 1, 45 do
			s.lead = 150
			frame(1 / 30)
		end
		for _ = 1, 40 do
			Animator.step(bo.rig, 1 / 30, Path.frame(s.d + 70, 0, 0) * CFrame.Angles(0, math.pi, 0), "idle", 0)
			bo.rig.anim.next = 1e9
			Bo.step(bo, 1 / 30)
		end
		Rig.flush()
		WS.CurrentCamera.CFrame = CFrame.lookAt(Path.frame(s.d - 26, 14, 12).Position, Path.frame(s.d + 70, 0, 25).Position)
		WS.CurrentCamera.FieldOfView = 52
		shot("bow" .. i, "3d")
	end
	return done()
end
Lighting.ClockTime = 14
env.view = Vector2.new(1200, 800)
char:Destroy()
local cam, V3 = WS.CurrentCamera, Vector3.new
local floor = Instance.new("Part") floor.Size = V3(400, 1, 400) floor.Anchored = true floor.CFrame = CFrame.new(0, -0.5, 0) floor.Color = Color3.fromHex("DDEDFA") floor.Parent = WS
local bo = Bo.new(48)
local function run(n, at)
	for i = 1, n do
		Animator.step(bo.rig, 1 / 30, at and at(i / n) or CFrame.identity, "idle", 0)
		bo.rig.anim.next = 1e9 -- без случайных жестов покоя: кадр должен повторяться
		Bo.step(bo, 1 / 30)
	end
	Rig.flush()
end
local function look(name, from, to, fov) cam.CFrame, cam.FieldOfView = CFrame.lookAt(from, to), fov shot(name, "3d") end
if arg == "face" then
	for _, f in { { "calm", 0, 0, 0 }, { "happy", 0, 1, 0 }, { "stern", 1, 0, 0 }, { "roar", 1, 0, 1 } } do
		bo.stern, bo.happy, bo.open = f[2], f[3], f[4]
		run(40)
		look("bo_" .. f[1], V3(-14, 38, -58), V3(0, 38, -4), 32)
	end
elseif arg == "act" then
	-- Свои позы по времени: вдох и рёв, приветствие, скачок на месте.
	bo.act = "roar"
	for i = 1, 3 do run(11) look("bo_roar" .. i, V3(-44, 24, -118), V3(0, 28, 0), 38) end
	bo.act = nil run(50)
	bo.act = "wave"
	for i = 1, 6 do run(13) look("bo_wave" .. i, V3(-14, 34, -120), V3(4, 30, 0), 40) end
	bo.act = nil run(60)
	bo.act, bo.pace = "run", 60
	run(30)
	for i = 1, 8 do run(4) look("bo_run" .. i, V3(-120, 32, -26), V3(0, 24, 0), 40) end
elseif arg == "icon" then
	-- Лицо на прозрачном: одна и та же модель на чёрном и на белом, tools/preview/icon.py вычитает фон.
	env.view = Vector2.new(1024, 512)
	bo.happy = 0.6
	run(40)
	local screen = Instance.new("ScreenGui") screen.Parent = gui
	for i = 0, 1 do
		local back = Instance.new("Frame") back.Size, back.Position = UDim2.fromOffset(512, 512), UDim2.fromOffset(512 * i, 0) back.BackgroundColor3 = Color3.new(i, i, i) back.BorderSizePixel = 0 back.Parent = screen
		local view = Instance.new("ViewportFrame") view.Size = UDim2.fromScale(1, 1) view.BackgroundTransparency = 1 view.Parent = back
		bo.rig.model:Clone().Parent = view
		local eye = Instance.new("Camera") eye.FieldOfView = 23 eye.CFrame = CFrame.lookAt(V3(-16, 38, -84), V3(-3.5, 38.5, -2)) eye.Parent = view
		view.CurrentCamera = eye
	end
	shot("bo_icon", "gui")
elseif arg == "fly" then
	bo.fly = true
	run(16)
	look("bo_up", V3(-30, 30, -110), V3(0, 34, 0), 46)
	-- Рывок вперёд и стоп: дерево догоняет плечо.
	run(8, function(u) return CFrame.new(0, 0, -30 * u * u) end)
	run(4, function() return CFrame.new(0, 0, -30) end)
	look("bo_sway", V3(-70, 34, -100), V3(0, 30, -30), 46)
	bo.fly = false
	run(60, function() return CFrame.new(0, 0, -30) end)
	look("bo_back2", V3(-30, 30, -140), V3(0, 34, -30), 46)
else
	local dragon = Rig.new("inferno_dragon", 36, nil, "normal", "inferno_dragon")
	Rig.static("sled_husky", nil, CFrame.new(0, 0, -44))
	for _ = 1, 90 do
		Animator.step(dragon, 1 / 30, CFrame.new(-60, 0, 0), "idle", 0)
	end
	run(90)
	look("bo_front", V3(18, 24, -124), V3(-14, 26, 0), 40)
	look("bo_back", V3(50, 40, 96), V3(-10, 24, 0), 40)
	look("bo_face", V3(-14, 38, -58), V3(0, 38, -4), 32)
end
return done()
