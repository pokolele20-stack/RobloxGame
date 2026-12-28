-- Въезд в мир движением: SCENE=arrive STEP=2 strip.sh arrive_<мир>[_again][_x18][_two][_phone][_f24][_f60][_tap<секунд>][_was][_len<с>][_skip<с>: сколько не снимать]. Глазами друга: _pal.
-- again: у ворот игрок уже бывал. tap: нажал через столько секунд после ворот. was: прежний въезд. side: дальше едем вдоль обочины.
local arg = string.split("--ARG", "_")
local has = function(x) return table.find(arg, x) ~= nil end
local function num(key) for _, a in arg do local n = string.match(a, "^" .. key .. "(%-?[%d%.]+)$") if n then return tonumber(n) end end return nil end
local world = tonumber(arg[2])
local PairView, Guard, Way, Sim, Controls = mod("PairView"), mod("Guard"), mod("Path"), require(Shared.Sim), mod("Controls")
local okA, Arrive = pcall(mod, "Arrive")
if not okA then Arrive = nil end
if has("was") and Arrive then Arrive.OFF = true end
if has("was") then pcall(function() mod("Roadside").OFF = true end) end
FPS = num("f") or 30
if has("phone") then env.view = Vector2.new(844, 390) end
local s
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local party
do local old = mod("Party").new mod("Party").new = function(...) party = old(...) return party end end
-- Вдвоём: two глазами каюра, pal глазами друга.
local two, pal = has("two") or has("pal"), nil
if two then
	local function human(shirt, skin, legs)
		local look = Instance.new("HumanoidDescription")
		for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
		local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
		m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
		return m
	end
	if real then real:Destroy() end
	local mine, other = human("1D74D8", "F5CD30", "2B2B4A"), human("E0489D", "FFD8A8", "3A2B5A")
	pal = person("Olaf", {}, other) pal.UserId = 22
	me.Character, me.UserId, me.DisplayName = mine, 11, "Me"
	root = mine.HumanoidRootPart env.players = { me, pal } other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
	if Arrive then local old = Arrive.prepare Arrive.prepare = function(s2, dt) return old(s2, dt, if has("again") then 1e9 else 0) end end -- рекорд каюра на стенде взять неоткуда
end
Hud.init()
if two then Windows.init() Camp.build() mod("DuelHud").init() mod("Controls").device = function() return "touch" end end
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300", "night_panther:gold:200", "frost_jerboa:normal:100" })
local start = Zones.list[world].start
State.set(state({ speed = Zones.list[world].need * 1.3, world = world - 1, pets = pets, team = t, best = if has("again") then start + 3000 else Zones.list[world - 1].start + 900, runs = 9, sled = "sled_husky", settings = SEEN }))
local stats = Balance.runStats(State.data.speed, {}, Balance.sledList[2])
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local function cf(c) local x = { c:GetComponents() } for i = 1, 12 do x[i] = math.floor(x[i] * 1e4 + 0.5) / 1e4 end return x end
local clock, mark = 0, nil
-- Для чисел: сани, ворота, камера, хранитель и его опоры, кости.
do local old = _G.Mark _G.Mark = function(f, ids)
	old(f, ids)
	local h = { t = if mark then clock - mark else -1, d = r3(s.d), v = r3(s.v), x = r3(s.x), lead = r3(s.lead), sled = cf(party.frame), film = Arrive and Arrive.on and r3(Arrive.t) or -1 }
	local rig = Guard.rig or Arrive and Arrive.rig
	if rig and rig.anim and rig.anim.b then
		h.bones, h.feet = {}, {}
		for i, n in rig.nodes do h.bones[n.name] = { cf(rig:node(n.name)), n.parent and rig.nodes[n.parent].name or "" } end
		for _, l in rig.anim.b.legs do
			local bone = rig:node(if l.bones[3] ~= "" then l.bones[3] else l.bones[2])
			local low = 1e9
			for _, q in l.sole or {} do local w = bone * q low = math.min(low, w.Y - Way.frame(Way.START_Z - w.Z, 0).Y) end
			h.feet[l.name] = { cf(bone), r3(low) }
		end
	end
	-- Следы хранителя: крупные отпечатки, что легли на дорогу.
	h.prints = {}
	local box = WS:FindFirstChild("Trace", true)
	if box then for _, p in box:GetDescendants() do if p:IsA("MeshPart") and p.Position.Y > -300 and p.Parent.Name ~= "Trace" and not string.find(p.Parent.Name, "rut") and not string.find(p.Parent.Name, "skid") and not string.find(p.Parent.Name, "tip") and not string.find(p.Parent.Name, "grow") and not string.find(p.Parent.Name, "taper") and not string.find(p.Parent.Name, "dent") and math.max(p.Size.X, p.Size.Z) > 3 then
		table.insert(h.prints, { r3(Way.START_Z - p.Position.Z - Way.fore), r3(p.Position.X), r3(p.Position.Y - Way.frame(Way.START_Z - p.Position.Z, 0).Y), r3(math.max(p.Size.X, p.Size.Z)) })
	end end end
	f.arrive = h
end end
local wire, feed, on, played = {}, nil, {}, 1
if two then
	Net.On = function(name, f) on[name] = f end PairView.init()
	Net.Send = function(name, ...) if name == "Pair.Drive" then table.insert(wire, { t = clock, ... }) end end
end
local function step(rec)
	clock += 1 / FPS
	while feed and feed[played] and feed[played].t + 0.1 <= clock do on["Pair.Tape"](feed[played][1], feed[played][2]) played += 1 end
	local ok, why = xpcall(frame, function(e) return tostring(e) .. "\n" .. debug.traceback() end, 1 / FPS, false)
	if not ok then error(why, 0) end
	if rec then snap() end
end
local x = num("x") or 0
-- Едет от старта до ворот, потом rec секунд. Вдвоём: оба переносятся к воротам в первый кадр езды, поэтому лента каюра годится другу.
local function go(drive, rec)
	clock, mark, played, _G.tapped = 0, nil, 1, nil
	RunView.begin(false, num("seed") or 977, stats, nil, nil, world - 1, world, nil, nil, if two then { drive = drive, id = 22, name = "Olaf", team = me.attrs.Team, sled = "sled_husky" } else nil)
	if two then for i = 1, 0.2 * FPS do step() end PairView.go(1) end
	for i = 1, 14 * FPS do step() if i % 12 == 0 then task.wait() end if s.t > 0 then break end end
	if two then PairView.reel.real = nil end -- лента помнит прежнее место саней
	s.d, s.lead, s.v, s.x, s.lane, s.ghost = start - 700, 60, stats.cruise, x, math.sign(x), 99
	for i = 1, 60 * FPS do
		s.lead = 60 -- прежний хранитель не наезжает в объектив пассажира
		step()
		if i % 12 == 0 then task.wait() end
		if s.d > start - 100 then break end
		if i == 60 * FPS then error(`до ворот не доехали: d {s.d}, лента {feed and #feed}, сыграно {played}`) end
	end
	for i = 1, (num("len") or 8) * FPS do
		if not mark and s.zone == world then mark = clock end
		if num("tap") and mark and clock - mark >= num("tap") and not _G.tapped then _G.tapped = true Controls.tap = true end
		step(rec and i > (num("skip") or 0) * FPS)
		if i % 12 == 0 then task.wait() end
	end
end
if has("pal") then
	go(true, false)
	for i = 1, FPS do step() end
	feed, wire = wire, {}
	RunView.leave() task.wait(2.5) -- итог и затемнение идут по настоящим часам
end
go(has("two") or not two, true)
return tapeOut()
