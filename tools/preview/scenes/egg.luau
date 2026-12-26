-- Горячее яйцо, идёт настоящий код PairView и EggRide: SCENE=egg strip.sh <что>_<мир>_<сани>[_me][_out][_right][_f24].
-- grab: катится и подхват. carry: круг в руках. catch1..catch4: выбило и поймал одним из четырёх способов. miss: не поймал, ответ хранителя. by: проехали мимо. hatch: конец пути и вылупление.
-- Обычно глазами друга. _me: глазами каюра. _out: камера сбоку вплотную, _right: с другого бока. _s2: яйцо с другой стороны.
local arg = string.split("--ARG", "_")
if not snap then local Sim = require(game.ReplicatedStorage.Shared.Sim) local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local FPS, cut, snap, tapeOut = FPS or 30, cut or function() end, snap or function() end, tapeOut or done
for _, a in arg do FPS = tonumber(string.match(a, "^f(%d+)$")) or FPS end
local function has(name) return table.find(arg, name) ~= nil end
local what, zone, sled = arg[1], tonumber(arg[2] or "1"), "sled_" .. (arg[3] or "start")
local how = tonumber(string.match(what, "%d")) or (if what == "miss" then 1 + zone % 4 else 0)
local PairView, Double, Guard, Path3, Rules, SimM = mod("PairView"), mod("Double"), mod("Guard"), mod("Path"), require(game.ReplicatedStorage.Shared.Egg3), require(game.ReplicatedStorage.Shared.Sim)
local V3 = Vector3.new
local cam = WS.CurrentCamera
local on, wire, clock = {}, {}, 0
Net.On = function(name, f) on[name] = f end
Net.Send = function(name, ...) table.insert(wire, { t = clock, name = name, ... }) end
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = skin, RightArm = skin, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
if real then real:Destroy() end
local mine, other = human("1D74D8", "F5CD30", "2B2B4A"), human("E0489D", "FFD8A8", "3A2B5A")
local pal = person("Olaf", {}, other) pal.UserId = 22
me.Character, me.UserId, me.DisplayName = mine, 11, "Me"
root = mine.HumanoidRootPart
env.players = { me, pal }
other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
if has("ru") then mod("L10n").ru = true end
if has("phone") then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() PairView.init() Camp.build() mod("DuelHud").init()
local pets, t = team(if has("big") then { "candy_baku:normal:200", "crystal_dragon:normal:200", "storm_wolf:normal:200" } else { "storm_wolf:normal:200", "snow_markhor:normal:120" })
local Zones = require(game.ReplicatedStorage.Shared.Zones)
State.set(state({ speed = math.max(9000, 2 * Zones.list[zone].need), pets = pets, team = t, runs = 9, sled = sled, sleds = { sled_start = true, [sled] = true }, best = 90000, settings = SEEN }))
local stats = State.data.stats
mod("Controls").device = function() return "touch" end
-- Руль каюра: что сказано, то и нажато.
local turn = 0
mod("Controls").read = function() local x = turn turn = 0 return { steer = x, jump = false, duck = false, nitro = false } end
local lane = if has("l1") then -1 elseif has("l3") then 1 else 0
local seen = {} -- какие события яйца уже были и когда
do local old = PairView.egg PairView.egg = function(kind, ...) seen[kind] = clock old(kind, ...) end end
local spec
local function begin(drive)
	mine.Head.Transparency = 0
	local from = Zones.list[zone].start
	if not spec then
		local at = math.floor(math.max(from, 0) + stats.cruise * 3.2 + 60)
		while how > 0 and Rules.how({ spec = { at = at }, outs = 1 }) ~= how do at += 1 end
		local long = if what == "hatch" then 18 elseif what == "carry" then 14 else 22
		spec = { zone = zone, lane = lane, side = if has("s2") then -1 else 1, at = at, goal = at + stats.cruise * (Rules.ROLL + long), gate = false }
	end
	RunView.begin(false, 5, stats, nil, nil, zone, nil, nil, nil, { drive = drive, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled, egg = table.clone(spec) })
	mine.Head.Transparency = 1
	table.clear(seen)
end
local bared
local function aside()
	local x = if has("out") then -1 elseif has("right") then 1 else 0
	local d = PairView.friend()
	if x == 0 or not d then return end
	local p = d.root.Position
	local f = Path3.frame(Path3.START_Z - p.Z, 0)
	local at = CFrame.new(p) * f.Rotation
	if what == "miss" and s.egg3 == nil then
		local g = Guard.rig
		cam.FieldOfView = 50
		cam.CFrame = CFrame.lookAt((Path3.frame(Guard.d + 6, Guard.x) * CFrame.new(42 * x, 15, -12)).Position, (Path3.frame(Guard.d + 6, Guard.x) * CFrame.new(0, 13, 0)).Position)
		return
	end
	if has("near") then -- вплотную: видно ладони и скорлупу
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt((at * CFrame.new(5 * x, 2.4, 6.5)).Position, (at * CFrame.new(0, 0.6, 0.9)).Position)
		return
	end
	cam.FieldOfView = 46
	cam.CFrame = CFrame.lookAt((at * CFrame.new(13 * x, 2.5, 6)).Position, (at * CFrame.new(0, 1, 0.8)).Position)
end
-- Замер: насколько глубже скорлупы ушли кисти, руки, голова и тело, и как далеко от неё ладони. С _num в конце кадров нет, ответ текстом.
local eggAt, lines, worst = nil, {}, {}
local Shell = mod("EggShell")
do local old = Shell.put Shell.put = function(e, at, ...) eggAt = at old(e, at, ...) end end
local function measure()
	local d = PairView.friend()
	if not d or not eggAt then return end
	local row, palm = {}, 9
	for _, p in d.model:GetDescendants() do
		if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" or p:FindFirstAncestorWhichIsA("Accessory") then continue end
		local deep, far = 0, 9
		for x = -1, 1, 0.5 do for y = -1, 1, 0.5 do for z = -1, 1, 0.5 do
			if math.max(math.abs(x), math.abs(y), math.abs(z)) < 1 then continue end
			local q = eggAt:PointToObjectSpace(p.CFrame * (p.Size / 2 * V3(x, y, z)))
			local f = math.sqrt((q.X / Shell.R) ^ 2 + (q.Y / Shell.H) ^ 2 + (q.Z / Shell.R) ^ 2)
			local gap = q.Magnitude * (1 - 1 / math.max(f, 1e-3))
			deep, far = math.max(deep, -gap), math.min(far, gap)
		end end end
		if string.find(p.Name, "Hand") then palm = math.min(palm, far) end
		if deep > 0.12 then table.insert(row, string.format("%s %.2f", p.Name, deep)) end
		if deep > (worst[p.Name] or 0) then worst[p.Name] = deep end
	end
	local r = d.root.CFrame:PointToObjectSpace(eggAt.Position)
	table.insert(lines, string.format("%.2f egg %.2f %.2f %.2f palm %.2f | %s", clock, r.X, r.Y, r.Z, palm, table.concat(row, ", ")))
end
local function step(rec)
	local dt = 1 / FPS
	clock += dt
	if s then
		s.lead = if what == "miss" then 44 else 58
		s.ghost = if s.egg3at and s.d > s.egg3at.at - 80 then 0 else 9
	end
	frame(dt, false)
	aside()
	mod("SnowMan").update(dt)
	if rec then if has("num") then measure() else snap() end end
end
local n = 0
local function go(sec, rec, each) for i = 1, math.floor(sec * FPS + 0.5) do if each then each(i / FPS) end step(rec) n += 1 if n % 12 == 0 then task.wait() end end end
local tape, i = {}, 1
local function feed() while tape[i] and tape[i].t + 0.1 <= clock do if tape[i].name == "Pair.Drive" then on["Pair.Tape"](tape[i][1], tape[i][2]) end i += 1 end end
-- Каюр рвёт руль два раза подряд и выбивает яйцо. Ответ друга приходит через столько, сколько он шёл бы на самом деле.
local swing = -1
local wayTurn = if has("left") then -1 else 1
local function drive()
	if seen.egg_got and how > 0 and swing < 0 and clock - seen.egg_got > 2.4 then swing = clock turn = wayTurn end
	if swing > 0 and swing < 1e8 and clock - swing > 0.45 and s.egg3 and s.egg3.mode == "hold" and s.egg3.shake > 0.2 then turn = -wayTurn swing = 1e9 end
	if seen.egg_out and not seen.told and clock - seen.egg_out > 2.2 then seen.told = clock on["Pair.Help"](if what == "miss" then 6 else 5) end
	if what == "by" and s.egg3 and s.egg3.mode == "roll" and s.egg3.t > 2 and not seen.away then seen.away = clock turn = 1 end
	if seen.egg_hatch and not seen.pet and clock - seen.egg_hatch > 0.3 then seen.pet = clock on["Pair.Pet"]({ s = ({ "snow_markhor", "storm_wolf", "crystal_nautilus", "dune_secretary", "candy_hippocampus", "lava_babirusa", "shroom_armadillo", "toxic_angler" })[zone], m = "normal", new = true }) end
end
local function guest()
	feed()
	if seen.egg_out and not seen.press and what ~= "miss" and clock - seen.egg_out > 1.2 then seen.press = clock PairView.throw(true) end
	if seen.egg_hatch and not seen.pet and clock - seen.egg_hatch > 0.2 then seen.pet = clock on["Pair.Pet"]({ s = ({ "snow_markhor", "storm_wolf", "crystal_nautilus", "dune_secretary", "candy_hippocampus", "lava_babirusa", "shroom_armadillo", "toxic_angler" })[zone], m = "normal", new = true }) end
end
cut("go")
local from = if what == "grab" then "egg_roll" elseif what == "by" then "egg_roll" elseif what == "carry" then "egg_got" elseif what == "hatch" then "egg_hatch" else "egg_out"
local long = tonumber(string.match("--ARG", "t(%d+)")) or ({ grab = 6.2, by = 7.5, carry = 9, hatch = 5.6, miss = 6.5 })[what] or 4.2
begin(true) go(0.2) PairView.go(1)
local function till(each) for k = 1, 2400 do each() if seen[from] then break end step() n += 1 if n % 12 == 0 then task.wait() end end end
if has("me") then
	till(drive)
	go(long, true, drive)
else
	till(drive) go(long + 1.5, false, drive)
	tape = wire wire = {}
	RunView.leave() clock = 0 swing = -1
	begin(false) go(0.2) PairView.go(1)
	till(guest)
	if has("late") then go(tonumber(string.match("--ARG", "late(%d+)")) or 3, false, guest) end
	go(long, true, guest)
end
if has("gui") then shot("egg_" .. what) return done() end
if has("num") then
	local top = {}
	for name, v in worst do table.insert(top, string.format("%s %.2f", name, v)) end
	table.sort(top)
	return table.concat(top, ", ") .. "\n" .. table.concat(lines, "\n")
end
return tapeOut()
