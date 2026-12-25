-- Хранитель вблизи: guards:<мир>,enter выход из-за ворот десятью кадрами, guards:<мир>,catch бросок и захват (grab: реже, в тяжёлых мирах иначе не помещается в ответ облака), guards:<мир>,run бег рядом с санями.
-- enter,near,1.4: посадка подряд по 1/30 с, с этой секунды выхода.
-- look: куда смотрит, сани на трёх полосах, eye: глазами из саней.
-- Добавка near: своя камера сбоку от хранителя, back: из-за его спины, far: с другой стороны. hand: задок саней крупно, hud: с приборами, few: выход шестью кадрами для тяжёлых миров. Без добавки камера игры.
local Sim, Zones, Guard, Path = require(Shared.Sim), require(Shared.Zones), mod("Guard"), mod("Path")
local Controls = mod("Controls")
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:100", "sun_lion:normal:50" })
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 3000 }))
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local function run(sec) for _ = 1, math.floor(sec * 60 + 0.5) do frame(1 / 60, false) end end
local arg = "--ARG"
local z, what, view, from = string.match(arg, "^(%d+),(%a+),?(%a*),?([%d%.]*)$")
z = tonumber(z)
local cam = WS.CurrentCamera
local tag = "g" .. z .. what .. view .. "_"
local count = 0
local function keep()
	count += 1
	if view ~= "" and view ~= "hud" and view ~= "few" and Guard.rig then
		local r = Guard.rig
		local c = r.root.Position + Vector3.yAxis * r.height * 0.45
		local f = CFrame.new(c) * Path.frame(s.d).Rotation
		local k = r.height
		local from = if view == "near" then CFrame.new(1.9 * k, 0.2 * k, -0.9 * k) elseif view == "far" then CFrame.new(-1.9 * k, 0.2 * k, -0.9 * k) else CFrame.new(0.5 * k, 0.9 * k, 2 * k)
		cam.CFrame, cam.FieldOfView = CFrame.lookAt((f * from).Position, c - Vector3.yAxis * 0.1 * k), 40
	end
	if view == "eye" and Guard.rig then
		cam.CFrame, cam.FieldOfView = CFrame.lookAt((Path.frame(s.d) * CFrame.new(s.x, 9, -4)).Position, Guard.rig.root.Position + Vector3.yAxis * Guard.rig.height * 0.5), 62
	end
	if view == "hand" then -- кисть и задок саней крупно
		local q = Path.frame(s.d) * CFrame.new(s.x, 0, 0)
		cam.CFrame, cam.FieldOfView = CFrame.lookAt((q * CFrame.new(17 * Guard.side, 17, -13)).Position, (q * CFrame.new(0, 4, 6)).Position), 60
	end
	shot(tag .. string.format("%02d", count), if view == "hud" then nil else "3d")
end
RunView.begin(false, 5, State.data.stats)
run(2.6)
s.d, s.zone, s.lead, s.ghost = Zones.list[z].start - 6, math.max(1, z - 1), 120, 60
if z == 1 then s.d = 400 end
if what == "enter" then
	local seen = Guard.rig
	for _ = 1, 400 do
		if Guard.rig ~= seen then break end
		frame(1 / 60, false)
	end
	run(0.05)
	if tonumber(from) then -- вплотную по кадру: с какой секунды выхода
		view = "near"
		run(tonumber(from) :: number)
		for _ = 1, 9 do keep() run(1 / 30) end
	elseif view == "few" or view == "eye" then
		for _ = 1, 6 do keep() run(0.18) end
	else
		for _ = 1, 12 do keep() run(0.09) end
	end
elseif what == "look" then
	-- Куда смотрит на бегу: сани на всех трёх полосах. near сбоку, eye из саней.
	run(4.5)
	for _, lane in { 0, -1, 1 } do
		s.lane = lane
		for _ = 1, 36 do s.lead = 34 frame(1 / 60, false) end
		keep() run(0.1) s.lead = 34 keep()
	end
elseif what == "run" then
	run(4.5)
	for _ = 1, if view == "hud" then 3 else 12 do s.lead = if view == "hud" then 26 else 14 keep() run(if view == "hud" then 0.6 else 0.05) end
else
	run(4.5)
	s.lead = 14 run(0.7)
	s.ghost, s.lead, s.v, s.slow = 0, 0.01, 60, 0.8
	for _ = 1, 30 do if not s.caught then s.lead, s.slow = 0.001, 0.8 frame(1 / 60, false) end end
	local at = 0
	for _, x in if what == "grab" then { 0.2, 0.6, 0.85, 1.1, 2.3 } else { 0.2, 0.4, 0.6, 0.75, 0.85, 0.92, 1.0, 1.1, 1.3, 1.7, 2.3, 3 } do run(x - at) at = x keep() end
end
return done()
