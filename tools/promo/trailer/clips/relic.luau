-- Звери наборов в заезде (src/client/Relic.luau). ARG: десятки 0 бык, 1 кобра, 2 трицератопс; единицы 0 бег с камеры игрока, 1 способность сбоку, 2 она же с камеры игрока, 3 стойка, как в лагере: спереди и вокруг к спине.
-- Способность включает сама игра (Sim.beast): запись только ставит сани перед препятствием и жмёт рывок кобре.
local who = ({ [0] = "shatter_bull", "hoop_cobra", "prism_ceratops" })[ARG // 10]
local view = ARG % 10
local party
local Party = mod("Party")
local make = Party.new
Party.new = function(...) party = make(...) return party end
setup(if view == 3 then { who .. ":normal:9000" } else { who .. ":normal:9000", "sun_lion:normal:900", "storm_wolf:normal:900" }, "sled_husky", 1e6)
Balance.perks(State.data.stats, { { s = who } } :: any) -- умение зверя, как его отдаёт сервер
RunView.begin(false, 1, State.data.stats)
roll(2.6)
s.wildNext = 999
local function hold() s.lead, s.ghost = 90, 9 s.v = 105 end
if view == 0 then
	wipe(s.d - 50, s.d + 1500)
	for i = 1, 90 do hold() frame(1 / FPS) end
	for i = 1, 8 * FPS do
		hold()
		press = { steer = math.sin(i / FPS * 1.1) * 0.75 - s.x * 0.03, jump = i == 150 }
		frame(1 / FPS)
		snap()
	end
	return tapeOut()
end
if view == 4 or view == 5 then -- купол перед пропастью: на трамплине он складывается сам. 4 сбоку, 5 с камеры игрока
	local ramp
	for i = 4, 400 do for _, it in Sim.chunk(s, i) do if it.kind == "ramp" and not ramp then ramp = it end end end
	s.d, s.x, s.vx, s.y, s.v = ramp.d - 230, ramp.x, 0, 0, 105
	s.lane = math.round(ramp.x / 18)
	for i = 1, 5.2 * FPS do
		s.lead, s.domeAt = 90, 1e9
		if s.d < ramp.d then s.x, s.vx, s.v = ramp.x, 0, 105 end
		if i == 8 then s.dome = 4.45 end
		press.steer = 0
		frame(1 / FPS)
		if view == 4 then look(34, -30, 12, 20, 1, 7, 58) end
		snap()
	end
	return tapeOut()
end
if view == 3 then
	wipe(s.d - 50, s.d + 900)
	local rig = Party.petRig(who, "normal", 20, 60, nil)
	rig.model.Parent = WS
	local at = mod("Path").frame(s.d + 400, 0, 0) * CFrame.Angles(0, math.pi, 0)
	for i = 1, 7 * FPS do
		hold() s.v, s.d = 0, s.d
		bare() frame(1 / FPS)
		mod("Animator").step(rig, 1 / FPS, at, "idle", 0)
		if i > 2 * FPS then
			local u = math.clamp((i / FPS - 3.2) / 3, 0, 1)
			local turn = 0.55 + 2.75 * u * u * (3 - 2 * u)
			local far = if ARG // 10 == 1 then 44 else 60
			local eye = at * CFrame.Angles(0, turn, 0) * Vector3.new(0, 14, -far)
			WS.CurrentCamera.CFrame = CFrame.lookAt(eye, at.Position + Vector3.new(0, if ARG // 10 == 1 then 10 else 12, 0)) WS.CurrentCamera.FieldOfView = 44
			snap()
		end
	end
	return tapeOut()
end
local item
for i = 4, 20 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and math.abs(it.x) < 9 and not item then item = it end end end
local V = 105
for i = math.floor(item.d / 200) - 3, math.floor(item.d / 200) + 4 do for _, it in Sim.chunk(s, i) do
	if ARG // 10 == 2 and (it.kind == "ramp" or it.kind == "gap") then s.taken[it.id] = true end
	if it.id ~= item.id and it.kind ~= "coin" and it.d < item.d + (if ARG // 10 == 2 then 140 else 260) and it.d > item.d - 300 then s.taken[it.id] = true end
end end
TV.open(item.d - 300, item.d - 20) TV.open(item.d + 20, item.d + 260)
s.d, s.v, s.x, s.vx, s.y, s.air, s.slow, s.energy = item.d - 330, V, item.x, 0, 0, false, 0, 1
s.taken[item.id] = nil
s.lane, s.ramAt, s.domeAt = math.round(item.x / 18), 0, 0
local LAST = if ARG // 10 == 2 then 560 else 190
while s.d < item.d + LAST do
	s.lead, s.x, s.vx = 90, item.x, 0
	if s.nitro <= 0 then s.v = V end
	bare()
	press.steer = 0
	press.nitro = ARG // 10 == 1 and s.d > item.d - 190 and s.d < item.d
	local left = item.d - s.d - 30
	local slow = if view == 1 and math.abs(left) < 9 then 0.3 elseif view == 1 and left <= -9 and left > -26 then 0.55 else 1
	frame(1 / FPS * slow)
	if s.d > item.d - 190 then
		if view == 1 then look(if ARG // 10 == 1 then 36 else 32, if ARG // 10 == 1 then -25 else -31, 8.5, if ARG // 10 == 1 then 33 else 27, 1, if ARG // 10 == 1 then 5 else 7, 52) end
		snap()
	end
end
return tapeOut()
