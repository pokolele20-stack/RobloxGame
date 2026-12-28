-- Сценка у обочины: SCENE=roadside STEP=2 strip.sh side_<сценка>[_close][_was][_phone][_f24][_f60][_len<с>][_lead<studs>: хранитель не дальше][_world<n>][_seed<n>]. close: камера рядом со сценкой, was: без сценок.
local arg = string.split("--ARG", "_")
local has = function(x) return table.find(arg, x) ~= nil end
local function num(key) for _, a in arg do local n = string.match(a, "^" .. key .. "(%-?[%d%.]+)$") if n then return tonumber(n) end end return nil end
local world = num("world") or 1
local Guard, Way, Sim, Controls, Roadside, Rig = mod("Guard"), mod("Path"), require(Shared.Sim), mod("Controls"), mod("Roadside"), mod("Rig")
FPS = num("f") or 30
if has("phone") then env.view = Vector2.new(844, 390) end
Roadside.only = arg[2]
local s
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local party
do local old = mod("Party").new mod("Party").new = function(...) party = old(...) return party end end
Hud.init()
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300", "frost_jerboa:normal:100" })
State.set(state({ speed = Zones.list[world].need * 1.3 + 40, world = world, pets = pets, team = t, best = 99999, runs = 9, sled = "sled_husky", settings = SEEN }))
local stats = Balance.runStats(State.data.speed, {}, Balance.sledList[2])
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local function cf(c) local x = { c:GetComponents() } for i = 1, 12 do x[i] = math.floor(x[i] * 1e4 + 0.5) / 1e4 end return x end
-- Для чисел: каждый зверь сценки, его кости, высота вершин считается потом по сетке (sidenum.py).
do local old = _G.Mark _G.Mark = function(f, ids)
	old(f, ids)
	local c = Roadside.scene
	local h: any = { d = r3(s.d), v = r3(s.v), guard = r3(Guard.d), actors = {} }
	if c and not has("was") then
		h.road = cf(Roadside.at(c.d, 0))
		h.items = {}
		local T = require(Shared.Track)
		for i = c.d // T.CHUNK - 2, c.d // T.CHUNK + 2 do -- препятствия рядом: видно, не катится ли что сквозь сценку
			for _, it in T.chunk(s.seed, i, false, s.stop) do if it.kind ~= "coin" and math.abs(it.d - c.d) < 300 then table.insert(h.items, { it.kind, r3(it.d - c.d), r3(it.x), it.move or 0 }) end end
		end
		h.id, h.q, h.near = c.id, r3(c.q), c.near and r3(c.near) or 999
		for _, a in c.cast do
			local bones = {}
			for i, n in a.rig.nodes do bones[n.name] = { cf(a.rig:node(n.name)), n.parent and a.rig.nodes[n.parent].name or "" } end
			table.insert(h.actors, { id = a.id, k = a.k, base = cf(Roadside.at(a.d, a.x)), bones = bones })
		end
	end
	f.side = h
end end
local function step(rec)
	if num("lead") then s.lead = math.min(s.lead, num("lead")) end
	if has("gone") then s.lead = 150 end -- хранитель далеко: своя развязка
	if has("left") then Guard.side = 1 end
	local ok, why = xpcall(frame, function(e) return tostring(e) .. "\n" .. debug.traceback() end, 1 / FPS, false)
	if not ok then error(why, 0) end
	if not rec then return end
	local c = Roadside.scene
	if has("back") then -- экран пассажира: из-за плеча назад, на хранителя
		local base = Way.frame(s.d, s.x, 0)
		local eye = base * Vector3.new(-4.2, 13, -6)
		local to = (base * Vector3.new(0, 9, math.max(s.lead, 20) + 4)) - eye
		Workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, eye + to)
		Workspace.CurrentCamera.FieldOfView = 68
	end
	if has("close") and c then
		local cam = Workspace.CurrentCamera
		local mid, far = Vector3.zero, 0
		for _, a in c.cast do mid += Roadside.at(a.d, a.x).Position / #c.cast end
		for _, a in c.cast do far = math.max(far, (Roadside.at(a.d, a.x).Position - mid).Magnitude) end
		if #c.cast == 1 then far = 14 end
		local base = Way.frame(Way.START_Z - mid.Z, 0, 0, true)
		local off = base.RightVector * -c.side * (22 + far * 0.8) - base.LookVector * (17 + far * 0.5) + Vector3.new(0, 13 + far * 0.2, 0)
		off *= num("wide") or 1
		cam.CFrame = CFrame.lookAt(mid + off, mid + Vector3.new(0, 4.5 * (num("wide") or 1) ^ 2, 0))
		cam.FieldOfView = 50
	end
	snap()
end
RunView.begin(false, num("seed") or 977, stats, nil, nil, world, world)
for i = 1, 2.6 * FPS do step() if i % 12 == 0 then task.wait() end end
s.ghost = 99
if world > 1 then s.d = Zones.list[world].start + 600 end
local found
for i = 1, 150 * FPS do
	s.ghost = 99
	step()
	if i % 12 == 0 then task.wait() end
	local c = Roadside.scene
	if c and c.near and c.near < (num("from") or 230) then found = true break end
end
if not found then error("сценка не пришла: " .. s.d) end
if has("was") then for i, a in Roadside.scene.cast do a.rig:place(CFrame.new(0, -900, 0)) end Roadside.OFF = true end
for i = 1, (num("len") or 6.5) * FPS do s.ghost = 99 step(true) end
return tapeOut()
