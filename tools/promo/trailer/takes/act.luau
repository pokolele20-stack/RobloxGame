-- Звери играют телом по ролям: тот же Acting, что в появлениях из яйца, поэтому стопы стоят на месте и переступают сами. Пустой помост в (0, 1000, 0), нос к -Z.
-- act:сцена. Роль: { вид, рост, path = места Acting.path, pose = ключи, moves = { { имя, секунда, сколько, сила, сторона } } }. Сцены роликов берут их отсюда через echo (puppet.js).
local Animator, Acting = mod("Animator"), mod("Acting")
_G.Soft, _G.Near = true, 2000
setup({ "frost_jerboa:normal:100" }, "sled_start")
root.CFrame = CFrame.new(0, -300, 0)
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 1006, -24), Vector3.new(0, 1003, 0))
math.randomseed(11)
local SCENES = {
	-- small: мамонт сдвигает зайчика плечом, упряжка срывается и уезжает
	small1 = { time = 6.2, list = {
		{ "frost_mammoth", 10.5, path = { { 0, -5.6, 0.6, yaw = 0 }, { 1.45, -5.6, 0.6, yaw = 0 }, { 2.0, -2.5, 0.2, yaw = 0 }, { 3.35, -2.5, 0.2, yaw = 0 }, { 4.2, -2.5, -15, yaw = 0, how = "run" }, { 6.6, -2.5, -150, yaw = 0, how = "run" } },
			pose = { { 0, {} }, { 0.55, {} }, { 0.85, { look = -0.55, neck = -0.32, head = -0.2 } }, { 1.4, { look = -0.6, neck = -0.34, head = -0.22, tilt = 0.12 } }, { 1.6, { look = -0.2, neck = -0.1, roll = -0.05, jaw = -0.3 } }, { 2.0, { neck = 0.12, head = 0.1, ears = 0.3 } }, { 2.5, { neck = 0.1, head = 0.14 } }, { 3.1, {} } }, moves = { { "shake", 2.05, 0.8, 0.5, 1 } } },
		{ "sun_lion", 8.6, path = { { 0, 5.4, 0, yaw = 0 }, { 1.7, 5.4, 0, yaw = 0 }, { 2.3, 4.6, 0, yaw = 0 }, { 3.3, 4.6, 0, yaw = 0 }, { 4.15, 4.6, -15, yaw = 0, how = "run" }, { 6.55, 4.6, -150, yaw = 0, how = "run" } },
			pose = { { 0, { look = 0.5, neck = -0.2, head = -0.12 } }, { 0.7, { look = 0.55, neck = -0.24, head = -0.14, tilt = -0.15 } }, { 1.2, { look = 0.1 } }, { 1.8, { look = 0.4, neck = 0.05 } }, { 2.4, { look = 0.4, jaw = -0.35 } }, { 3.0, {} } } },
		{ "storm_wolf", 8, path = { { 0, 1, -34, yaw = 0 }, { 3.25, 1, -34, yaw = 0 }, { 4.1, 1, -49, yaw = 0, how = "run" }, { 6.5, 1, -184, yaw = 0, how = "run" } } },
	} },
	-- small: все расступаются перед зайчиком
	small2 = { time = 6, list = {
		{ "frost_mammoth", 10.5, path = { { 0, -2.6, 0.6, yaw = 0 }, { 0.55, -2.6, 0.6, yaw = 0 }, { 1.25, -6.6, 1.2, yaw = 0.25 }, { 6, -6.6, 1.2, yaw = 0.25 } }, moves = { { "bow", 1.35, 1.5, 1.0, 1 } },
			pose = { { 0, {} }, { 0.3, { neck = -0.2, head = -0.12, look = 0.1 } }, { 0.55, { neck = -0.1, head = -0.1, jaw = -0.4, ears = -0.3 } }, { 1.2, { look = -0.3 } }, { 2.8, { look = -0.2, neck = -0.1 } }, { 3.4, { look = -0.45, neck = -0.26, head = -0.2 } }, { 6, { look = -0.5, neck = -0.28, head = -0.2, tilt = 0.1 } } } },
		{ "sun_lion", 8.6, path = { { 0, 4.2, 0, yaw = 0 }, { 0.75, 4.2, 0, yaw = 0 }, { 1.4, 6.6, 0.4, yaw = -0.25 }, { 6, 6.6, 0.4, yaw = -0.25 } }, moves = { { "bow", 1.55, 1.4, 1.0, 1 } },
			pose = { { 0, {} }, { 0.4, { neck = -0.15, head = -0.1 } }, { 0.7, { jaw = -0.4, ears = -0.3 } }, { 1.4, { look = 0.3 } }, { 2.9, { look = 0.2 } }, { 3.5, { look = 0.5, neck = -0.2, head = -0.12 } }, { 6, { look = 0.5, neck = -0.2, head = -0.12, tilt = -0.12 } } } },
		{ "storm_wolf", 8, path = { { 0, 0.6, 9, yaw = 0 }, { 0.9, 0.6, 9, yaw = 0 }, { 1.6, 3.6, 10, yaw = -0.1 }, { 6, 3.6, 10, yaw = -0.1 } }, moves = { { "bow", 1.7, 1.4, 1, 1 } } },
	} },
	-- wild: хранитель заносит лапу над санями, олень прыгает между ними и встаёт на дыбы, волк отшатывается и уходит. Сани в нуле носом к -Z.
	wild1 = { time = 8, list = {
		{ "storm_wolf", 26, path = { { 0, 4, 34, yaw = 0 }, { 0.9, 2, 22.5, yaw = 0 }, { 2.55, 2, 22.5, yaw = 0 }, { 3.1, 2.5, 30, yaw = 0.05, how = "back" }, { 3.9, 2.5, 30, yaw = 0.05 }, { 4.7, 5, 35, yaw = 0.15, how = "back" }, { 4.9, 5, 35, yaw = 0.15 }, { 5.7, 22, 60, yaw = -2.4 }, { 7, 50, 110, yaw = -2.4, how = "run" } },
			pose = { { 0, { neck = -0.2, head = -0.1 } }, { 0.9, { neck = -0.3, head = -0.2, jaw = -0.2 } }, { 1.2, { neck = -0.2, head = -0.3, jaw = -0.3, FR = { 0.3, 0.1, -0.5 }, pitch = 0.02 } }, { 1.65, { neck = -0.08, head = -0.45, jaw = -0.6, FR = { 0.92, -0.55, 1.0 }, pitch = 0.16, roll = -0.04 } }, { 2.4, { neck = -0.06, head = -0.48, jaw = -0.65, FR = { 0.98, -0.6, 1.1 }, pitch = 0.18, roll = -0.05 } }, { 2.7, { neck = 0.0, head = -0.3, jaw = -0.5, FR = { 0.75, -0.1, 0.3 }, pitch = 0.14 } }, { 2.95, { neck = 0.2, head = 0.0, jaw = -0.2, FR = { 0.45, -0.2, 0.2 }, pitch = 0.1, shut = 1 } }, { 3.3, { neck = 0.35, head = 0.1, shut = 1, look = 0.5, ears = -0.6 } }, { 4.4, { neck = -0.1, head = -0.1, shut = 0, ears = -0.7, look = 0.1 } }, { 5.4, { neck = -0.2, head = -0.2, ears = -0.8 } }, { 6.2, {} } } },
		{ "spirit_stag", 13.8, path = { { 0, -46, 4, yaw = -1.2 }, { 1.75, -46, 4, yaw = -1.2 }, { 2.45, -12, 12.4, yaw = -1.9, how = "run" }, { 2.8, 0, 12.8, yaw = -2.9, how = "run" }, { 4.9, 0, 12.8, yaw = -3.14 }, { 5.75, 0.3, 15.2, yaw = -6.2 }, { 8, 0.3, 15.2, yaw = -6.2 } }, moves = { { "rear", 2.85, 1.7, 1.0, 1 }, { "tilt", 6.6, 0.7, 0.6, 1 } },
			pose = { { 0, {} }, { 2.5, { neck = 0.1 } }, { 4.6, { neck = 0.05, head = -0.1 } }, { 5.6, { neck = -0.1 } }, { 6.3, { neck = -0.6, head = 0.15, ears = 0.2 } }, { 8, { neck = -0.66, head = 0.15, ears = 0.2 } } } },
	} },
	-- wild: олень вышел из тумана и сам смотрит на человека: наклонил голову, шагнул ближе, повернул и оглянулся.
	wild3 = { time = 6, list = {
		{ "spirit_stag", 13.8, path = { { 0, -5, -44, yaw = 2.6 }, { 0.3, -5, -44, yaw = 2.6 }, { 1.7, -4, -37, yaw = 2.95 }, { 3.1, -4, -37, yaw = 2.95 }, { 3.7, -4.5, -38, yaw = 1.2 }, { 4.2, -9, -42, yaw = 0.8 }, { 6, -22, -62, yaw = 0.6, how = "run" } }, moves = { { "tilt", 1.9, 1.0, 1.0, 1 } },
			pose = { { 0, { neck = 0.1 } }, { 1.6, { neck = 0.05 } }, { 2.2, { neck = -0.2, head = 0.05, ears = 0.3 } }, { 3.1, { neck = -0.15, ears = 0.3 } }, { 3.7, { look = 0.7, neck = 0.1 } }, { 4.4, { look = 0.6, neck = 0.1 } }, { 4.9, {} } } },
	} },
	-- wild: рассвет в лагере. Олень подходит сзади и кладёт морду на плечо; рядом спит козёл.
	wild2 = { time = 7, list = {
		{ "spirit_stag", 10.5, path = { { 0, 7.5, 13, yaw = 0.2 }, { 0.4, 7.5, 13, yaw = 0.2 }, { 2.4, 2.5, 5.2, yaw = 0.12 }, { 7, 2.5, 5.2, yaw = 0.12 } }, moves = { { "tilt", 2.5, 0.7, 0.7, 1 } },
			pose = { { 0, {} }, { 2.2, { neck = -0.1 } }, { 3.1, { neck = -0.4, chest = -0.05, head = 0.25 } }, { 3.8, { neck = -0.64, chest = -0.1, head = 0.5 } }, { 4.5, { neck = -0.76, chest = -0.12, head = 0.5, tilt = 0.1, shut = 1, ears = -0.25 } }, { 7, { neck = -0.76, chest = -0.12, head = 0.5, tilt = 0.12, shut = 1, ears = -0.3 } } } },
		{ "snow_markhor", 7, path = { { 0, -4.4, 10, yaw = -0.15 }, { 7, -4.4, 10, yaw = -0.15 } }, pose = { { 0, { look = -0.4 } }, { 3, { look = -0.5, neck = -0.1 } }, { 4.2, { look = -0.5, tilt = 0.2 } } } },
	} },
	-- reborn: лев и дракон у горы монет, скучают вместе с хозяином; потом замечают свет.
	reb1 = { time = 5, list = {
		{ "sun_lion", 8.6, path = { { 0, 9.4, 3.5, yaw = 0.15 }, { 5, 9.4, 3.5, yaw = 0.15 } }, pose = { { 0, { neck = -0.25, head = -0.2, ears = -0.3 } }, { 0.9, { neck = -0.3, head = -0.25, ears = -0.4, look = 0.25 } }, { 1.5, { neck = -0.3, head = -0.2, ears = -0.3 } }, { 2.0, { neck = 0.15, ears = 0.4, look = -0.45 } }, { 5, { neck = 0.15, ears = 0.4, look = -0.5 } } } },
		{ "inferno_dragon", 9, path = { { 0, -10, 4, yaw = -0.2 }, { 5, -10, 4, yaw = -0.2 } }, pose = { { 0, { neck = -0.15, head = -0.15 } }, { 0.7, { neck = -0.2, head = -0.2, look = -0.4 } }, { 1.5, { neck = -0.2, head = -0.2, look = -0.3 } }, { 2.1, { neck = 0.15, look = 0.35 } }, { 5, { neck = 0.15, look = 0.4 } } } },
	} },
	-- reborn: монет больше нет. Лев смотрит на хозяина и опускает голову, дракон отворачивается.
	reb2 = { time = 5, list = {
		{ "sun_lion", 8.6, path = { { 0, 7.6, 6, yaw = 0.35 }, { 5, 7.6, 6, yaw = 0.35 } }, moves = { { "tilt", 0.5, 0.9, 0.9, 1 } }, pose = { { 0, { look = 0.3 } }, { 1.6, { look = 0.3, neck = -0.1 } }, { 2.4, { neck = -0.45, head = -0.35, shut = 1, ears = -0.5 } }, { 2.8, { neck = -0.45, head = -0.35, shut = 1, ears = -0.5, look = 0.2 } }, { 3.1, { neck = -0.45, head = -0.35, shut = 1, ears = -0.5, look = -0.2 } }, { 5, { neck = -0.45, head = -0.35, shut = 1, ears = -0.5 } } } },
		{ "inferno_dragon", 9, path = { { 0, -14, 9, yaw = -0.4 }, { 5, -14, 9, yaw = -0.4 } }, pose = { { 0, { look = -0.35 } }, { 1.8, { look = -0.35 } }, { 2.6, { look = 0.55, neck = 0.1 } }, { 5, { look = 0.6, neck = 0.1 } } } },
	} },
	-- reborn: у вторых ворот. Лев и дракон переглянулись и поплелись к кругу за хозяином.
	reb3 = { time = 5, list = {
		{ "sun_lion", 8.6, path = { { 0, 6.5, 9, yaw = 0.2 }, { 1.6, 6.5, 9, yaw = 0.2 }, { 4, 5, 3, yaw = 0.3 }, { 5, 5, 3, yaw = 0.3 } }, pose = { { 0, { look = 0.1 } }, { 0.8, { look = 0.5 } }, { 1.4, { look = 0.5, tilt = 0.15 } }, { 2, {} } } },
		{ "inferno_dragon", 9, path = { { 0, -6.5, 10, yaw = -0.2 }, { 5, -6.5, 10, yaw = -0.2 } }, pose = { { 0, { look = -0.1 } }, { 0.7, { look = -0.5 } }, { 1.4, { look = -0.5, tilt = -0.15 } }, { 2.2, { neck = 0.1 } } } },
	} },
}
local S = SCENES[ARG]
local all = {}
for i, a in S.list do
	local rig = PartyT.petRig(a[1], "normal", a[2])
	local body = Acting.new(CFrame.identity)
	body.keys = a.pose or {}
	for _, m in a.moves or {} do Acting.add(body, m[1], m[2], m[3], m[4], m[5]) end
	rig.anim.act = body
	table.insert(all, { rig = rig, body = body, where = Acting.path(a.path) })
end
local t = -1.5
while t < S.time do
	t += 1 / HZ
	tapeClock += 1 / HZ
	for _, z in all do
		z.body.t = math.max(t, 0)
		local at, mood, speed = Acting.follow(z.body, z.rig.anim, z.where(math.max(t, 0)))
		Animator.step(z.rig, 1 / HZ, CFrame.new(0, 1000, 0) * at, mood, speed)
	end
	Rig.flush() FxRec.update(1 / HZ)
	if t >= 0 then snap() end
	if math.floor(t * 4) ~= math.floor((t - 1 / HZ) * 4) then task.wait() end
end
return tapeOut()
