-- числа хранителя: gnum:<мир>,<enter|catch|run>,<секунды кадров через ;>,<камера side|front|own|top>
local Sim, Zones, Guard, Path = require(Shared.Sim), require(Shared.Zones), mod("Guard"), mod("Path")
local Controls = mod("Controls")
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:100", "sun_lion:normal:50" })
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 3000 }))
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local arg = string.split("--ARG", ",") for i = 1, 9 do if arg[i] == "" then arg[i] = nil end end
local z, what, at, eye = tonumber(arg[1]), arg[2], {}, arg[4] or "own"
for _, x in string.split(arg[3] or "", ";") do if tonumber(x) then table.insert(at, tonumber(x)) end end
local cam = WS.CurrentCamera
local tag = "n" .. z .. what .. eye .. "_"
local count, clock, watch = 0, 0, nil
local line, gd = {}, 0
local ev, prev, feet, sum = {}, {}, {}, { jerk = {}, slide = {}, deep = {}, jump = {}, whip = {} }
local function note(kind, name, v, extra)
	local o = sum[kind][name]
	if not o or v > o[1] then sum[kind][name] = { v, clock, extra } end
end
local function track(rig)
	local rootAt = rig.nodes[1].world
	local f = Path.frame(Guard.d ~= 0 and Guard.d or s.d)
	for _, n in rig.nodes do
		local o = prev[n.name]
		local r, p = n.rot, n.world
		if o and o.rig == rig then
			local _, a = (o.r:Inverse() * r):ToAxisAngle() a = math.deg(math.abs(a))
			if o.a and math.abs(a - o.a) > 14 then note("jerk", n.name, math.abs(a - o.a)) end
			local v = p.Position - o.p.Position
			local q = rootAt:PointToObjectSpace(p.Position) if o.q and (q - o.q).Magnitude > 3 and string.find(n.name, '3') then note('whip', n.name, (q - o.q).Magnitude) end
			if o.v and n.parent == nil then local j = (v - o.v).Magnitude if j > 1.2 then note("jump", n.name, j) end end
			prev[n.name] = { rig = rig, r = r, p = p, a = a, v = v, q = rootAt:PointToObjectSpace(p.Position) }
		else prev[n.name] = { rig = rig, r = r, p = p } end
	end
	for name, points in (rig.ground and rig.ground.low or {}) do
		local i = rig.index[name] if not i then continue end
		local w = rig.nodes[i].world
		local low, tip, who = 1e9, nil, 0
		for qi, q in points do
			local p = w * (Vector3.new(q[1], q[2], q[3]) * rig.scale)
			local g = Path.frame(Path.START_Z - p.Z) local y = p.Y - g.Position.Y
			if math.abs(p.X - g.Position.X) > 27 then y += 2.4 end
			if y < low then low, tip, who = y, p, qi end
		end
		if tip then
			if low < -0.5 then note("deep", name, -low) end
			local o = feet[name]
			if o and o.rig == rig and low < 0.35 and o.low < 0.35 then local q = points[o.who] local p = w * (Vector3.new(q[1], q[2], q[3]) * rig.scale) local d = Vector3.new(p.X - o.p.X, 0, p.Z - o.p.Z).Magnitude if d > 0.6 then note("slide", name, d) end end
			feet[name] = { rig = rig, low = low, p = tip, who = who }
		end
	end
end
local function look()
	local r = Guard.rig
	if eye == "own" or not r then return end
	local c = r.root.Position + Vector3.yAxis * r.height * 0.4
	local f = CFrame.new(c) * Path.frame(s.d).Rotation
	local k = math.max(r.height, r.size.Z * 0.8)
	local from = if eye == "side" then CFrame.new(2.3 * k, 0.25 * k, 0) elseif eye == "left" then CFrame.new(-2.3 * k, 0.25 * k, 0) elseif eye == "front" then CFrame.new(0.4 * k, 0.3 * k, -2.2 * k) elseif eye == "top" then CFrame.new(0.1, 2.4 * k, 0.5 * k) else CFrame.new(1.5 * k, 0.4 * k, -1.6 * k)
	cam.CFrame, cam.FieldOfView = CFrame.lookAt((f * from).Position, c), 48
end
local function step(n) for _ = 1, n do
	clock += 1 / 60 frame(1 / 60, false)
	if Guard.rig then track(Guard.rig) if arg[6] then local a, r = Guard.rig.anim, Guard.rig local w = r.nodes[1].world local l = {} for _, n in { "LegBL3", "LegFL3", "ArmL3", "TentDL3" } do if r.index[n] then local q = w:PointToObjectSpace(r:node(n).Position) table.insert(l, string.format("%s %.0f,%.0f,%.0f", n, q.X, q.Y, q.Z)) end end
		local hb = a.b and a.b.hunt and a.b.hunt.steps.LegBL if hb then table.insert(l, string.format('ph=%.2f on=%s z=%.1f y=%.1f w=%.2f v=%.0f sag=%.1f', a.phase, tostring(hb.on), hb.z, hb.y, hb.w, a.b.hunt.v, a.b.hunt.sag)) end
		table.insert(line, string.format('%.3f ahead=%.1f x=%.1f sd=%.0f v=%.0f l=%.0f %s tau=%s up=%.1f lead=%.0f gd=%.1f fade=%.2f y=%.1f %s', clock, (Path.START_Z - r.root.Position.Z) - s.d + r.size.Z / 2, Guard.x - s.x, s.d, s.v, s.lead, tostring(a.mood), a.tau and string.format("%.2f", a.tau) or "-", a.up or 0, Guard.lead, Guard.d - gd, a.fade or 0, r.root.Position.Y - Path.frame(Path.START_Z - r.root.Position.Z).Position.Y, table.concat(l, " "))) gd = Guard.d end end
	if at[1] and clock >= at[1] - 1e-4 then table.remove(at, 1) look() count += 1 shot(tag .. string.format("%02d", count), "3d") end
end end
local function flat() local o = {} for kind, l in sum do local r = {} for n, v in l do table.insert(r, { n, v[1], v[2] }) end table.sort(r, function(a, b) return a[2] > b[2] end) for i = 1, math.min(9, #r) do r[i] = string.format("%s %.2f@%.2f", r[i][1], r[i][2], r[i][3]) end table.insert(o, kind .. ": " .. table.concat(r, " ", 1, math.min(9, #r))) end return table.concat(o, "\n") end
RunView.begin(false, 5, State.data.stats)
for _ = 1, 156 do frame(1 / 60, false) end
s.d, s.zone, s.lead, s.ghost = Zones.list[z].start - 6, math.max(1, z - 1), 120, 60
if z == 1 then s.d = 400 end
do local b = require(Shared.Balance) local f = b.chasePace(Zones.list[z].start + 300, 30, 0) if z > 1 then s.stats.force = f s.stats.cruise = b.screen(f) s.v = s.stats.cruise end print('сила', f, 'ход', s.stats.cruise) end
if what == "enter" then
	local seen = Guard.rig
	for _ = 1, 400 do if Guard.rig ~= seen then break end frame(1 / 60, false) end
	clock = 0 step(math.floor(60 * tonumber(arg[5] or 3.2)))
elseif what == "run" then
	for _ = 1, 270 do frame(1 / 60, false) end
	s.lead = 14 for _ = 1, 60 do s.lead = 14 frame(1 / 60, false) end
	clock = 0 for _ = 1, 60 * tonumber(arg[5] or 3) do s.lead = 14 step(1) end
else
	for _ = 1, 270 do frame(1 / 60, false) end
	s.lead = 14 for _ = 1, 42 do frame(1 / 60, false) end
	s.ghost, s.lead, s.v, s.slow = 0, 0.01, 60, 0.8
	for _ = 1, 30 do if not s.caught then s.lead, s.slow = 0.001, 0.8 frame(1 / 60, false) end end
	clock = 0 step(math.floor(60 * tonumber(arg[5] or 3.2)))
end
if arg[6] then print(table.concat(line, "\n")) end
print("ЧИСЛА " .. z .. what .. "\n" .. flat())
return done()
