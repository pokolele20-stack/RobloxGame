-- Горячее яйцо, идёт настоящий код PairView и EggRide: SCENE=egg strip.sh <что>_<мир>_<сани>[_me][_out][_right][_f24].
-- grab: катится и подхват. carry: круг в руках. catch1..catch4: выбило и поймал одним из четырёх способов. miss: не поймал, ответ хранителя. by: проехали мимо. hatch: конец пути и вылупление. held: хранитель догнал, пока друг держит яйцо, heldair: пока оно в воздухе, heldroll: пока катится, heldgo_..._go: и после спасения.
-- Тела обоих: _tall высокое худое, _wide низкое широкое, _r6, _motor шарниры Motor6D (обычное тело на AnimationConstraint), _hat шапка и рюкзак.
-- _trio: втроём, яйцо у третьего на ватрушке: его глазами, _rear глазами друга, _me каюра. _out и _right: сбоку от ватрушки, _front: лицом к нему. _close: хранитель рядом, ватрушка прижата к саням. catch1 нырок, catch2 навзничь, catch3 над головой, catch4 на подошвы.
-- _pre: ловля вместе с тем, что было до толчка. Обычно глазами друга. _me: глазами каюра. _out: камера сбоку вплотную, _right: с другого бока. _s2: яйцо с другой стороны.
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
-- Шапка с помпоном и рюкзак на своих креплениях: висят на теле так же, как вещи из магазина.
local function dress(m)
	for _, a in { { "HatAttachment", V3(1.5, 0.9, 1.5), V3(0, 0.35, 0), "2FA84F", "Head" }, { "BodyBackAttachment", V3(1.3, 1.5, 0.7), V3(0, 0, 0.35), "8A4B2A", "UpperTorso" } } do
		local torso = m:FindFirstChild(a[5]) or m.Torso
		local spot = torso:FindFirstChild(a[1])
		local h = Instance.new("Part")
		h.Name, h.Size, h.Color, h.CanCollide, h.Massless = "Handle", a[2], Color3.fromHex(a[4]), false, true
		h.CFrame = torso.CFrame * (if spot then spot.CFrame else CFrame.new(0, 0, 0.5)) * CFrame.new(a[3])
		local w = Instance.new("Weld")
		w.Name, w.Part0, w.Part1, w.C0 = "AccessoryWeld", torso, h, torso.CFrame:ToObjectSpace(h.CFrame)
		w.Parent = h
		local acc = Instance.new("Accessory") h.Parent = acc acc.Parent = m
	end
end
-- Старые персонажи: вместо AnimationConstraint шарниры Motor6D.
local function rigid(m)
	for _, o in m:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local a, b, w = o.Attachment0, o.Attachment1, Instance.new("Motor6D")
			w.Name, w.C0, w.C1, w.Part0, w.Part1, w.Parent = o.Name, a.CFrame, b.CFrame, a.Parent, b.Parent, o.Parent
			o:Destroy()
		end
	end
end
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = skin, RightArm = skin, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	if has("tall") then look.BodyTypeScale, look.ProportionScale, look.HeightScale = 1, 1, 1.05 end
	if has("wide") then look.BodyTypeScale, look.ProportionScale, look.HeightScale, look.WidthScale, look.DepthScale = 0, 0, 0.9, 1, 1 end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if has("r6") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
	if has("hat") then dress(m) end
	if has("motor") then rigid(m) end
	local n = {} for _, o in m:GetDescendants() do n[o.ClassName] = (n[o.ClassName] or 0) + 1 end
	print("тело", m.Humanoid.RigType, m.Humanoid.HipHeight, m.HumanoidRootPart.Size, "Motor6D", n.Motor6D or 0, "AnimationConstraint", n.AnimationConstraint or 0)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
if real then real:Destroy() end
local mine, other = human("1D74D8", "F5CD30", "2B2B4A"), human("E0489D", "FFD8A8", "3A2B5A")
local pal = person("Olaf", {}, other) pal.UserId = 22
me.Character, me.UserId, me.DisplayName = mine, 11, "Me"
root = mine.HumanoidRootPart
env.players = { me, pal }
local trio = has("trio")
local crew = if trio then person("Mika", {}, human("3FA34D", "C68642", "2B2B4A")) else nil
if crew then
	crew.UserId = 33
	table.insert(env.players, crew)
	crew.Character.HumanoidRootPart.CFrame = CFrame.new(0, -700, 0)
	mod("EggTow").pick = function(t) t.how = math.max(1, how) end
end
local Tube = mod("Tube")
local function hero() if trio then return (Tube.rider()) end return PairView.friend() end -- кто везёт яйцо
for _, x in arg do local n = string.match(x, "^take(%d)$") if n then mod("Halt").take = tonumber(n) end end -- _take2: какую концовку поимки показать
other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
if has("ru") then mod("L10n").ru = true end
if has("phone") then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() PairView.init() Camp.build() Camp.far(false) mod("DuelHud").init()
local pets, t = team(if has("big") then { "candy_baku:normal:200", "crystal_dragon:normal:200", "storm_wolf:normal:200" } else { "storm_wolf:normal:200", "snow_markhor:normal:120" })
local Zones = require(game.ReplicatedStorage.Shared.Zones)
State.set(state({ speed = math.max(9000, 2 * Zones.list[zone].need), pets = pets, team = t, runs = 9, sled = sled, sleds = { sled_start = true, [sled] = true }, best = 90000, settings = SEEN }))
local stats = State.data.stats
mod("Controls").device = function() return "touch" end
-- Руль каюра: что сказано, то и нажато.
local turn, leap = 0, false
mod("Controls").read = function() local x, j = turn, leap turn, leap = 0, false return { steer = x, jump = j, duck = false, nitro = false } end
local lane = if has("l1") then -1 elseif has("l3") then 1 else 0
local shove = Vector3.zero -- насколько конечности сдвинули тело в этом кадре
local seen = {} -- какие события яйца уже были и когда
do local old = PairView.egg PairView.egg = function(kind, ...) seen[kind] = clock old(kind, ...) end end
local spec
local function begin(drive, tail)
	mine.Head.Transparency = 0
	local from = Zones.list[zone].start
	if not spec then
		local at = math.floor(math.max(from, 0) + stats.cruise * 3.2 + 60)
		while how > 0 and Rules.how({ spec = { at = at }, outs = 1 }) ~= how do at += 1 end
		local long = if what == "hatch" then 18 elseif what == "carry" then 14 else 22
		spec = { zone = zone, lane = lane, side = if has("s2") then -1 else 1, at = at, goal = at + stats.cruise * (Rules.ROLL + long), gate = false, tow = if trio then true else nil }
	end
	RunView.begin(false, 5, stats, nil, nil, zone, nil, nil, nil, { drive = drive, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled, egg = table.clone(spec),
		tow = if crew then (if tail then { id = 11, name = "Me" } else { id = 33, name = "Mika" }) else nil, rear = if tail then 33 else nil, pal = if tail then "Mika" else nil })
	mine.Head.Transparency = 1
	table.clear(seen)
end
local bared
local function aside()
	local x = if has("out") then -1 elseif has("right") then 1 else 0
	local d = hero()
	if x == 0 and not has("front") or not d then return end
	local p = if trio then Rig.root:FindFirstChild("hill_tube2"):GetPivot().Position + V3(0, 1.8, 0) else d.root.Position
	local f = Path3.frame(Path3.START_Z - p.Z, 0)
	local at = CFrame.new(p) * f.Rotation
	if what == "miss" and s.egg3 == nil then
		local g = Guard.rig
		cam.FieldOfView = 50
		cam.CFrame = CFrame.lookAt((Path3.frame(Guard.d + 6, Guard.x) * CFrame.new(42 * x, 15, -12)).Position, (Path3.frame(Guard.d + 6, Guard.x) * CFrame.new(0, 13, 0)).Position)
		return
	end
	if trio then
		local side = if has("s2") then -1 else 1
		local tall = string.find(what, "catch") ~= nil
		local eye = if has("front") then V3((if tall then 15 else 11) * side, 2.2, -2) elseif x * side > 0 then V3(7 * x, 3, if tall then 13 else 9) else V3(4 * x, 4, if tall then -14 else -10)
		cam.FieldOfView = 46
		cam.CFrame = CFrame.lookAt((at * CFrame.new(eye)).Position, (at * CFrame.new(1.2 * side, if tall then 2.6 else 0.6, 0)).Position)
		return
	end
	if has("near") then -- вплотную: видно ладони и скорлупу
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt((at * CFrame.new(5 * x, 2.4, 6.5)).Position, (at * CFrame.new(0, 0.6, 0.9)).Position)
		return
	end
	local high = string.find(what, "catch") ~= nil -- яйцо взлетает на восемь стадов
	cam.FieldOfView = if high then 54 else 46
	cam.CFrame = CFrame.lookAt((at * CFrame.new((if high then 15 else 13) * x, 2.5, 6)).Position, (at * CFrame.new(0, if high then 4.6 else 1, 0.8)).Position)
end
-- Пометки для замера (tools/preview/eggnum.py): где чьи части, чем друг держится, что по замыслу происходит.
local Egg, Shell = mod("EggRide"), mod("EggShell")
_G.Mark = function(f, ids)
	local d, m = hero(), Egg.spy()
	if not d or not m then return end
	local body, hold = {}, {}
	for _, p in d.model:GetDescendants() do if p:IsA("BasePart") and ids[p] then body[p.Name] = ids[p] end end
	for limb, st in m.c.mark.limbs or {} do if st.w >= 1 and st.step >= 1 then hold[limb] = st.key end end
	local function flat(cf) local x = { cf:GetComponents() } for i = 1, 12 do x[i] = math.floor(x[i] * 1e4 + 0.5) / 1e4 end return x end
	f.q = { t = clock, mode = m.mode, u = m.t, k = m.k, arc = m.arc, pop = m.pop ~= nil, body = body, hold = hold, seat = flat(m.seat or CFrame.identity), egg = flat(CFrame.new(m.at) * m.turn), road = flat(Path3.frame(s.d, 0)), v = s.v, zone = zone, shove = { shove.X, shove.Y, shove.Z }, put = m.put, goal = m.pose, nest = m.nest, legs = m.legs, drawn = { m.drawn.X, m.drawn.Y, m.drawn.Z }, bodyat = if m.tow then m.tow.body else m.body, tow = trio, lead = Guard.lead }
end
do local Kit = mod("DiveKit") local old = Kit.limbs Kit.limbs = function(c, root) local to = old(c, root) shove = to.Position - root.Position return to end end
-- Слой жара (Highlight) рисовальщик не знает: показываю его цветом деталей.
do local old = Shell.step Shell.step = function(e, ...)
	old(e, ...)
	for _, b in e.bits do if string.find(b.part.Name, "Skin") then b.part.Color = Color3.new(1, 1, 1):Lerp(e.glow.FillColor, 1 - e.glow.FillTransparency) end end
end end
local function step(rec)
	local dt = 1 / FPS
	clock += dt
	if s then
		s.wildNext = 99 -- зверь в кадре не нужен: место яйца в игре выбирают вдали от него
		s.lead = if has("close") then 34 elseif what == "miss" then 44 else if trio then 70 else 58
		s.ghost = if s.egg3at and s.d > s.egg3at.at - 80 then 0 else 9
		if string.find(what, "^held") and not s.caught then
			local key = if what == "heldair" then "egg_out" elseif what == "heldroll" then "egg_roll" else "egg_got"
			if seen[key] and clock - seen[key] > (if what == "heldair" then 0.6 elseif what == "heldroll" then 1.6 else 3.4) then s.ghost, s.lead = 0, -1 end
		end
	end
	frame(dt, false)
	aside()
	mod("SnowMan").update(dt)
	if rec then snap() end
end
local n = 0
local function go(sec, rec, each) for i = 1, math.floor(sec * FPS + 0.5) do if each then each(i / FPS) end step(rec) n += 1 if n % 12 == 0 then task.wait() end end end
local tape, i = {}, 1
local function feed() while tape[i] and tape[i].t + 0.1 <= clock do if tape[i].name == "Pair.Drive" then on["Pair.Tape"](tape[i][1], tape[i][2]) end i += 1 end end
-- Каюр рвёт руль два раза подряд и выбивает яйцо. Ответ друга приходит через столько, сколько он шёл бы на самом деле.
local swing = -1
local wayTurn = if has("left") then -1 else 1
local function drive()
	if seen.egg_got and (how > 0 or what == "heldair") and swing < 0 and clock - seen.egg_got > 2.4 then swing = clock turn = wayTurn if trio and how > 2 then turn, leap, swing = 0, true, 1e9 end end
	if swing > 0 and swing < 1e8 and clock - swing > 0.45 and s.egg3 and s.egg3.mode == "hold" and s.egg3.shake > 0.2 then turn = -wayTurn swing = 1e9 end
	if seen.egg_out and not seen.told and clock - seen.egg_out > 2.2 then seen.told = clock on["Pair.Help"](if what == "miss" then 6 else 5) end
	if what == "by" and s.egg3 and s.egg3.mode == "roll" and s.egg3.t > 2 and not seen.away then seen.away = clock turn = 1 end
	if seen.egg_hatch and not seen.pet and clock - seen.egg_hatch > 0.3 then seen.pet = clock on["Pair.Pet"]({ s = ({ "snow_markhor", "moss_shoebill", "crystal_nautilus", "sand_moloch", "candy_hippocampus", "lava_babirusa", "shroom_armadillo", "moon_moth" })[zone], m = "normal", new = true }) end
end
local function guest()
	feed()
	if has("go") and s.caught then
		seen.fell = seen.fell or clock
		if clock - seen.fell > 2.4 and not seen.bo then seen.bo = clock task.wait(2.2) RunView.revive() end -- каюр позвал Бо
	end
	if seen.egg_out and not seen.press and what ~= "miss" and clock - seen.egg_out > 1.2 then seen.press = clock if trio then PairView.trip() else PairView.throw() end end
	if trio and has("rear") and seen.egg_got and clock % 0.8 < 1 / FPS then PairView.throw() end
	if seen.egg_hatch and not seen.pet and clock - seen.egg_hatch > 0.2 then seen.pet = clock on["Pair.Pet"]({ s = ({ "snow_markhor", "moss_shoebill", "crystal_nautilus", "sand_moloch", "candy_hippocampus", "lava_babirusa", "shroom_armadillo", "moon_moth" })[zone], m = "normal", new = true }) end
end
cut("go")
local wait = 0
local from = if what == "grab" then "egg_roll" elseif what == "by" or what == "heldroll" then "egg_roll" elseif what == "held" or what == "heldgo" then "egg_got" elseif what == "carry" then "egg_got" elseif what == "hatch" then "egg_hatch" else "egg_out"
local long = tonumber(string.match("--ARG", "t(%d+)")) or ({ grab = 6.2, by = 7.5, carry = 9, hatch = 5.6, miss = 6.5, held = 7, heldair = 4.6, heldroll = 5.6, heldgo = 15 })[what] or 4.2
if has("pre") then from, wait, long = "egg_got", 1.4, 6.6 end -- вместе с тем, как выбило
begin(true) go(0.2) PairView.go(1)
local function till(each) for k = 1, 2400 do each() if seen[from] and clock - seen[from] >= wait then break end step() n += 1 if n % 12 == 0 then task.wait() end end end
if has("me") then
	till(drive)
	go(long, true, drive)
else
	till(drive) go(long + 1.5, false, drive)
	tape = wire wire = {}
	RunView.leave() clock = 0 swing = -1
	begin(false, trio and not has("rear")) go(0.2) PairView.go(1)
	till(guest)
	if has("late") then go(tonumber(string.match("--ARG", "late(%d+)")) or 3, false, guest) end
	go(long, true, guest)
end
if has("gui") then shot("egg_" .. what) return done() end
return tapeOut()
