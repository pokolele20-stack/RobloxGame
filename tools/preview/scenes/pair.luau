-- Сани на двоих, идёт настоящий код PairView: SCENE=pair strip.sh <что>_<мир>_<сани>. Кадров 30 в секунду.
-- hop: друг сам прыгает на хранителя, его глазами, с _me глазами каюра. bail_<мир>_<сани>[_two|_near|_guest]: каюр спрыгивает: один, с другом, хранитель рядом, глазами друга.
-- Ещё в имени: _side, _right, _near, _top это камера сбоку, с другого бока, вплотную к другу и сверху; _f24, _f60 столько шагов в секунду.
-- foe_<мир>_<сани>_<face|wide|miss|late>[_me]: хранитель кидает глыбу, друг отбивает точно, вбок, рано и никак. Ещё _side, _right сбоку, _near вплотную.
-- trio_<мир>_<сани>_<me|rear|tail>_<start|ride|bump|chase|catch|bo|hill|gone|trip|miss|leap>[_side|_close]: третий на ватрушке глазами каюра, друга сзади и его самого. Монеты ловит сам, bump: налетает на препятствия.
-- turn_<мир>_<сани>_<good|late>[_left][_num][_side|_top|_near|_back]: крутой поворот с двумя друзьями. good: нажал вовремя, late: проспал. _left: первый изгиб влево, _phone: экран телефона.
-- ask_<мир>_<сани>_<heap|egg|woe>[_left][_side|_near|_face|_low|_top][_a2]: дорога с вопросом: гора монет, счастливое яйцо, пух. _a2: запись со второй секунды после въезда.
-- _tall, _low, _old (R6), _anim (AnimationConstraint), _gear (шляпа и рюкзак): тело обоих.
-- _big: в упряжке самые крупные. _dome: вожаком трицератопс-купол, купол встаёт через 0,6 с после начала записи и дальше раз в 6 с (_dome2: через 2 с, _domeon: стоит всё время).
-- _lag40: дорога 0,40 с в одну сторону.
-- bail_..._roll, _belly, _back: какой из трёх уходов. _x20, _x-20: сани у края дороги.
-- drive: сцена и старт у каюра. film: сцена у пассажира. shots: броски. stun: пятый удар подряд. catch: поимка и Бо. wild: дикий зверь впереди. seat: сани сбоку.
local arg = string.split("--ARG", "_")
if not snap then local Sim = require(game.ReplicatedStorage.Shared.Sim) local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local FPS, cut, snap, tapeOut = FPS or 30, cut or function() end, snap or function() end, tapeOut or done -- gui рисует shoot.sh, без записи плёнки
local what, zone, sled = arg[1], tonumber(arg[2] or "1"), "sled_" .. (if arg[1] == "seats" then "start" else arg[3] or "start")
local PairView, Double, Guard, Path3 = mod("PairView"), mod("Double"), mod("Guard"), mod("Path")
local V3 = Vector3.new
local cam = WS.CurrentCamera
local on, wire = {}, {}
Net.On = function(name, f) on[name] = f end
local clock = 0
Net.Send = function(name, ...) table.insert(wire, { t = clock, name = name, ... }) end
-- Чужое сложение: слово <каюр>+<друг> в имени, например tall+r6. motor: шарниры Motor6D, как у старых персонажей (новые приходят на AnimationConstraint), gear: волосы, крылья и плащ.
local BUILD = { block = {}, motor = {}, gear = {}, r6 = {}, tall = { BodyTypeScale = 1, ProportionScale = 1, HeightScale = 1.05 }, wide = { HeightScale = 0.9, WidthScale = 1, HeadScale = 1 } }
mod("Yard").plan = function() return nil end -- у человека съёмки нет двора
local builds = { "block", "block" }
for _, a in arg do local o, n = string.match(a, "^(%w+)%+(%w+)$") if o then builds = { o, n } end end
local function human(shirt, skin, legs, build)
	local look = Instance.new("HumanoidDescription")
	for k, v in BUILD[build] do look[k] = v end
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local function has(x) return table.find(arg, x) ~= nil end
	if has("tall") then look.BodyTypeScale, look.ProportionScale, look.HeightScale = 1, 1, 1.05 end
	if has("low") then look.HeightScale, look.WidthScale = 0.9, 1 end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if build == "r6" or what ~= "swap" and has("old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
	if has("anim") then -- шарниры как у новых персонажей
		for _, j in m:GetDescendants() do if j:IsA("Motor6D") then
			local a, b, k = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("AnimationConstraint")
			a.CFrame, b.CFrame, a.Parent, b.Parent = j.C0, j.C1, j.Part0, j.Part1
			k.Name, k.Attachment0, k.Attachment1, k.Parent = j.Name, a, b, j.Parent
			j:Destroy()
		end end
	end
	if has("gear") then -- шляпа и рюкзак
		for spot, size in { HatAttachment = V3(2, 1.1, 2), BodyBackAttachment = V3(1.8, 2, 0.8) } do
			local one, h, at = Instance.new("Accessory"), Instance.new("Part"), Instance.new("Attachment")
			h.Name, h.Size, h.Color, h.CanCollide, h.Parent = "Handle", size, Color3.fromHex(if spot == "HatAttachment" then "C0392B" else "7A4B2A"), false, one
			at.Name, at.Parent = spot, h -- за неё Roblox вешает вещь на тело
			at.Position = if spot == "HatAttachment" then V3(0, 0.15 - size.Y / 2, 0) else V3(0, 0, -size.Z / 2)
			one.Name = spot m.Humanoid:AddAccessory(one)
		end
	end
	if build == "motor" then
		for _, o in m:GetDescendants() do
			if o:IsA("AnimationConstraint") then
				local j = Instance.new("Motor6D") j.Name, j.C0, j.C1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame
				j.Part0, j.Part1, j.Parent = o.Attachment0.Parent, o.Attachment1.Parent, o.Attachment1.Parent
				o:Destroy()
			end
		end
	elseif build == "gear" then
		for _, g in { { "HairAttachment", V3(1.7, 1.5, 1.7), V3(0, -0.2, 0.15), legs }, { "BodyBackAttachment", V3(5, 2.6, 0.3), V3(0, 0.6, -0.3), "FFFFFF" }, { "BodyBackAttachment", V3(2.2, 3.4, 0.2), V3(0, 1.4, -0.1), "C22F3A" } } do
			local a, h, at = Instance.new("Accessory"), Instance.new("Part"), Instance.new("Attachment")
			h.Name, h.Size, h.Color, h.Parent = "Handle", g[2], Color3.fromHex(g[4]), a
			at.Name, at.Position, at.Parent = g[1], g[3], h
			m.Humanoid:AddAccessory(a)
		end
	end
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
if real then real:Destroy() end
local mine, other = human("1D74D8", "F5CD30", "2B2B4A", builds[1]), human("E0489D", "FFD8A8", "3A2B5A", builds[2])
local pal = person("Olaf", {}, other) pal.UserId = 22
me.Character, me.UserId, me.DisplayName = mine, 11, "Me"
root = mine.HumanoidRootPart
env.players = { me, pal }
local crew = if (what == "trio" or what == "turn") and not table.find(arg, "solo") then person("Mika", {}, human("3FA34D", "C68642", "2B2B4A", "block")) else nil
if crew then
	crew.UserId = 33
	table.insert(env.players, crew)
	crew.Character.HumanoidRootPart.CFrame = CFrame.new(0, -700, 0)
end
other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
if table.find(arg, "ru") then mod("L10n").ru = true end
if table.find(arg, "phone") then env.view = Vector2.new(844, 390) end
local tapSwap = nil
do local Ui = mod("Ui") local old = Ui.button Ui.button = function(...) local b, click = old(...), select(6, ...) if (...) and (...).Name == "SwapBox" then tapSwap = click end return b end end
Hud.init() Windows.init() PairView.init() Camp.build() Camp.far(false) mod("DuelHud").init()
local group = tonumber(string.match("--ARG", "_g(%d)")) -- _g3: третья шестёрка из всех зверей, _grown: взрослые
local six = {}
for i, id in require(game.ReplicatedStorage.Shared.PetData).order do if group and math.ceil(i / 6) == group then table.insert(six, id .. ":normal:" .. (if table.find(arg, "grown") then 9000 else 5)) end end
local pets, t = team(if group then six elseif string.find("--ARG", "_dome") then { "prism_ceratops:normal:9000", "storm_wolf:normal:200", "snow_markhor:normal:120" } elseif table.find(arg, "big") then { "inferno_dragon:normal:9000", "void_tarasque:normal:9000", "yeti_king:normal:9000" } else { "storm_wolf:normal:200", "snow_markhor:normal:120" })
State.set(state({ speed = math.max(9000, 2 * require(game.ReplicatedStorage.Shared.Zones).list[zone].need), pets = pets, team = t, runs = 9, sled = sled, sleds = { sled_start = true, [sled] = true }, best = 90000, settings = SEEN }))
for k, name in { "roll", "belly", "back" } do if table.find(arg, name) then me.attrs.Bails, pal.attrs.Bails = 2 + k, 2 + k end end -- каким уходом спрыгивает: Bail
local stats = State.data.stats
local domed = if string.find("--ARG", "_dome2") then 2 elseif string.find("--ARG", "_dome") then 0.6 else nil
if domed then require(Shared.Balance).perks(stats, { { s = "prism_ceratops" } } :: any) end
mod("Controls").device = function() return "touch" end -- кнопка сама целится в середину зверя
local hold -- держит отрыв
local Sim9 = require(Shared.Sim)
local Hop, Chunks = mod("Hop"), mod("SnowMan")
local act: any -- кто прыгает
local side = table.find(arg, "side") ~= nil
for _, a in arg do FPS = tonumber(string.match(a, "^f(%d+)$")) or FPS end
-- Чужая камера: контакт лапы и друга не виден ни каюру, ни пассажиру.
local reel, bared
local party3 do local old, last = PairView.step, nil PairView.step = function(dt, s2, party, ...) last = party return old(dt, s2, party, ...) end party3 = function() return last end end
do local old = mod("PairFilm").new mod("PairFilm").new = function(...) reel = old(...) return reel end end
-- Пометки для чисел (pairnum.py): время сцены, где друг, где сани.
do local old = _G.Mark if old then _G.Mark = function(f, ids)
	old(f, ids)
	local pal = PairView.friend()
	if not reel or not pal then return end
	f.p = { reel.t, reel.land, reel.kick, reel.down, reel.over }
	f.o2 = { reel.home:GetComponents() }
	f.j = {}
	for _, o in pal.model:GetDescendants() do if o:IsA("BasePart") and o.Transparency < 1 then table.insert(f.j, { o.Name, { o.CFrame:GetComponents() }, { o.Size.X, o.Size.Y, o.Size.Z } }) end end
	f.root = { pal.root.CFrame:GetComponents() }
end end end
local function aside()
	local f = reel if not f then return end
	local pal = PairView.friend()
	local at = pal and f.home:PointToObjectSpace(pal.root.Position) or V3(0, 5, 15)
	local eye, to, fov
	if table.find(arg, "side") or table.find(arg, "right") then
		local x = if table.find(arg, "side") then -1 else 1
		eye, to, fov = V3(52 * x, 13, 22), V3(0, 13, 22), 52
		if not bared then -- ворота и ограда со стороны камеры закрывали бы сцену
			bared = true
			for _, p in WS:GetDescendants() do
				if p:IsA("BasePart") and f.home:PointToObjectSpace(p.Position).X * x > 19 and p.Position.Y > 0.6 and not (Guard.rig and p:IsDescendantOf(Guard.rig.model)) then p.Transparency = 1 end
			end
		end
	elseif table.find(arg, "near") then eye, to, fov = at + V3(-17, 2, 0), at, 48
	elseif table.find(arg, "top") then eye, to, fov = V3(-6, 44, 14), V3(0, 0, 13), 52 else return end
	cam.CFrame, cam.FieldOfView = CFrame.lookAt(f.home * eye, f.home * to), fov
end
local row = if table.find(arg, "laneL") then -1 elseif table.find(arg, "laneR") then 1 elseif table.find(arg, "laneC") then 0 else nil -- каюр держится этой полосы
local tidy = table.find(arg, "tidy") ~= nil -- дорога чистая: запись для окна «Вдвоём» (tools/ui/duotape.py). Дорога прямая, на горке остаётся только высота самой горки
if tidy then
	local Track = require(Shared.Track)
	Path3.curve = function(d, plain) return 0, if what == "swap" then select(2, Track.curve(d, plain)) - select(2, Track.curve(d, true)) else 0, d end
end
local function step(rec)
	local dt = 1 / FPS
	clock += dt
	if domed and s then
		s.domeAt = 1e9 -- сам не встаёт: съёмке он нужен в срок
		if table.find(arg, "domeon") then
			if not s.caught and s.dome < 1.2 and clock > 3 then s.dome = 4 end
		elseif rec then
			domed -= dt
			if domed <= 0 and not s.caught then domed = 6 s.dome = Sim9.DOME.time + Sim9.DOME.rise end
		end
	end
	if row and s then s.lane, s.x, s.vx = row, row * 18, 0 end
	if tidy and s then wipe(s.d - 40, s.d + 700) end
	if hold and s then s.lead = hold if what == "foe" or what == "rush" then s.held = 1e9 else s.ghost = 9 end end
	frame(dt, false)
	if what ~= "hop" and what ~= "bail" then aside() end
	Chunks.update(dt)
	if what == "foe" and rec then
		local b = Path3.frame(s.d, s.x, 0)
		local eye, to, fov
		if table.find(arg, "near") then eye, to, fov = V3(-12, 10.5, 7), V3(0, 9.3, 4.6), 50
		elseif table.find(arg, "front") then eye, to, fov = V3(4, 10, 16), V3(0, 9.3, 4), 50
		elseif side or table.find(arg, "right") then local k = side and -1 or 1 eye, to, fov = V3(46 * k, 17, 24), V3(0, 16, 24), 62 end
		if eye then cam.CFrame, cam.FieldOfView = CFrame.lookAt(b * eye, b * to), fov end
	end
	if rec and crew and table.find(arg, "num") then -- num.sh: где сани, ватрушка, камера и хранитель
		local tube, party = Rig.root:FindFirstChild("hill_tube2"), party3()
		if tube and party and math.floor(clock * FPS + 0.5) % 6 == 0 then
			local a, b = party.frame.Position, tube:GetPivot().Position
			print(string.format("%.2f d %.0f v %.0f x %.1f y %.1f | сани %.1f | ватрушка %.1f %.1f %.1f | камера %.1f %.1f | хранитель x %.1f d %.1f бок %d рост %.0f | камера x %.1f | отрыв %.0f %s", clock, s.d, s.v, s.x, a.Y, Path3.START_Z - a.Z - s.d, a.Z - b.Z, b.X - a.X, b.Y - Path3.frame(Path3.START_Z - b.Z, 0).Y, a.Z - cam.CFrame.Z, cam.CFrame.Y - a.Y, Guard.x - s.x, Guard.d - s.d, Guard.side, Guard.rig and Guard.rig.height or 0, cam.CFrame.X - a.X, Guard.lead, if s.caught then "пойман" else ""))
		end
	end
	if rec then
		if what == "trio" and (side or table.find(arg, "close")) then
			local tube = Rig.root:FindFirstChild("hill_tube2")
			if tube then
				local at = tube:GetPivot().Position
				local b = Path3.frame(Path3.START_Z - at.Z, Path3.frame(Path3.START_Z - at.Z):PointToObjectSpace(at).X, 0)
				local eye, to = V3(24, 13, 14), V3(0, 3, -9)
				if table.find(arg, "close") then eye, to = V3(9, 6, -7), V3(0, 3.4, 0) end
				cam.CFrame, cam.FieldOfView = CFrame.lookAt(b * eye, b * to), 55
			end
		end
		if side and act then
			-- Сбоку, на уровне того, кто прыгает: видно зазоры, ноги и дугу.
			local p = act.who.root.Position
			local d = Path3.START_Z - p.Z
			cam.FieldOfView = 55
			cam.CFrame = CFrame.lookAt(Path3.frame(d + (if act.kind == "leap" then 17 else 2.2), Path3.frame(d, 0):PointToObjectSpace(p).X + (if act.kind == "leap" then 30 else 16), math.max(5, 0.6 * (p.Y - Path3.frame(d, 0).Y) + 3)).Position, p)
		end
		snap()
	end
end
local n = 0
local function go(sec, rec, each) for i = 1, math.floor(sec * FPS + 0.5) do if each then each(i / FPS) end step(rec) n += 1 if n % 12 == 0 then task.wait() end end end
local function begin(drive, tail)
	mine.Head.Transparency = 0
	RunView.begin(false, 5, stats, nil, nil, zone, nil, nil, nil, { drive = drive, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled,
		tow = if crew then (if tail then { id = 11, name = "Me" } else { id = 33, name = "Mika" }) else nil, rear = if tail then 33 else nil, pal = if tail then "Mika" else nil })
	mine.Head.Transparency = 1 -- рисовальщик не знает, что голова настоящего каюра спрятана
	go(0.2) PairView.go(1)
end
-- Замер касания (touch.js): тело того, кто прыгает, высота дороги под ним, секунды от начала сцены и от удара.
do
	local play, mark, seen = Hop.play, _G.Mark, 0
	Hop.play = function(o)
		act = { who = o.who, at = clock, kind = o.kind }
		local a, struck = act, o.hit
		if o.kind == "leap" then o.hit = function() a.hit = clock if struck then struck() end end end
		play(o)
	end
	_G.Mark = function(f, ids)
		if mark then mark(f, ids) end
		if not act or act.who.gone then return end
		local list = {}
		for _, p in act.who.model:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not p:FindFirstAncestorWhichIsA("Accessory") then
				local x = { p.CFrame:GetComponents() }
				for i = 1, 12 do x[i] = math.floor(x[i] * 1000 + 0.5) / 1000 end
				list[#list + 1] = { p.Name, x, { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) } }
			end
		end
		local at = act.who.root.Position
		f.p = { list = list, root = { r3(at.X), r3(at.Y), r3(at.Z) }, road = Path3.frame(Path3.START_Z - at.Z, 0).Y, t = clock - act.at, hit = act.hit and clock - act.hit, kind = act.kind, foe = Guard.d, foeX = Guard.x, lead = r3(Guard.lead), real = r3(s.lead), v = r3(s.v), aid = r3(s.aid), head = Guard.rig and { Guard.rig:node("Head").X, Guard.rig:node("Head").Y, Guard.rig:node("Head").Z, Guard.rig.root.Position.X, Guard.rig.root.Position.Z }, fov = workspace.CurrentCamera.FieldOfView, cam = { workspace.CurrentCamera.CFrame:GetComponents() }, sledge = party3() and { party3().frame.X, party3().frame.Y, party3().frame.Z } }
		local sled = party3()
		if sled and act.kind == "drop" then f.p.sled = { sled.frame:GetComponents() } f.p.clock, f.p.miss = mod("Bail").clock(), mod("Bail").miss() end -- для bailnum.py
	end
end
-- Глыба: тело друга, каюр, сковорода, сани и глыба для pannum.py.
if what == "foe" then
	local Pan, mark = mod("Pan"), _G.Mark
	local function cf(c) local x = { c:GetComponents() } for i = 1, 12 do x[i] = math.floor(x[i] * 1e4 + 0.5) / 1e4 end return x end
	_G.Mark = function(f, ids)
		if mark then mark(f, ids) end
		local pal, o = PairView.friend(), Pan.probe()
		if not pal or not o then return end
		local base = party3().frame
		local function list(d) local out = {} for _, p in d.model:GetDescendants() do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not p:FindFirstAncestorWhichIsA("Accessory") then out[p.Name] = { cf(base:ToObjectSpace(p.CFrame)), { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) } } end end return out end
		-- Насколько суставы разошлись, и что надето.
		local tear, gear = 0, {}
		for _, j in pal.model:GetDescendants() do
			if j:IsA("Motor6D") and j.Part0 and j.Part1 then tear = math.max(tear, ((j.Part0.CFrame * j.C0).Position - (j.Part1.CFrame * j.C1).Position).Magnitude)
			elseif j:IsA("Accessory") then gear[j.Name] = { cf(base:ToObjectSpace(j.Handle.CFrame)), { r3(j.Handle.Size.X), r3(j.Handle.Size.Y), r3(j.Handle.Size.Z) } } end
		end
		local face = Pan.face()
		local held = {}
		for limb, h in o.held or {} do local st = o.limbs and o.limbs[limb] held[limb] = { cf(base:ToObjectSpace(CFrame.new(h.at))), st and st.w or 0, st and st.step or 0 } end
		local mate, rig = PairView.mate(), Guard.rig
		-- Насколько глыба близко к своим зверям.
		local gap = 99
		if o.rock[3] > 0 and o.c.q > 0 then
			for _, one in party3().pets do for _, p in one.rig.model:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					local l, h = p.CFrame:PointToObjectSpace(o.rock[1]), p.Size / 2
					gap = math.min(gap, V3(math.max(0, math.abs(l.X) - h.X), math.max(0, math.abs(l.Y) - h.Y), math.max(0, math.abs(l.Z) - h.Z)).Magnitude - o.rock[3] / 2)
				end
			end end
		end
		f.foe = { gap = r3(gap), arm = mod("DiveKit").arm(pal, "LH"), tear = r3(tear), gear = gear, stand = pal.stand, face = cf(base:ToObjectSpace(CFrame.new(face))), over = o.c.over and { r3(o.c.over.Y), r3(o.c.over.Z) }, q = o.c.q, w = o.c.w, a = o.c.a, kind = o.c.kind, pan = cf(base:ToObjectSpace(o.pan)), pal = list(pal), mate = mate and list(mate.d), held = held, rock = { cf(base:ToObjectSpace(CFrame.new(o.rock[1]) * o.rock[4])), o.rock[2], o.rock[3] }, guard = rig and cf(base:ToObjectSpace(Path3.frame(Guard.d, Guard.x))), hand = rig and rig:has("ArmL3") and cf(base:ToObjectSpace(rig:node("ArmL3"))), base = cf(base), clock = clock }
	end
end
cut("go")
if what == "seats" then
	-- shoot.sh pair:seats_1_1 pair:seats_1_5 pair:seats_1_9: двое на четырёх санях с этого номера, сбоку и сзади.
	for i, item in require(game.ReplicatedStorage.Shared.Balance).sledList do
		local first = tonumber(arg[3]) :: number
		if i < first or i > first + 3 then continue end
		sled = item.id
		State.data.sled, State.data.sleds[sled] = sled, true
		me.attrs.Sled = sled
		begin(true) hold = 60 go(8)
		root.CFrame = CFrame.new(0, -500, 0) -- shot рисует у root ещё одного человечка
		local f = mod("Path").frame(s.d, s.x, 0)
		cam.FieldOfView = 46
		cam.CFrame = CFrame.lookAt((f * CFrame.new(16, 6, 9)).Position, (f * CFrame.new(0, 4, 1)).Position) shot(`seat{i}a`, "3d")
		cam.CFrame = CFrame.lookAt((f * CFrame.new(-6, 7, 14)).Position, (f * CFrame.new(0, 4, 1)).Position) shot(`seat{i}b`, "3d")
		RunView.leave() task.wait()
	end
	return done()
elseif what == "beside" then
	-- shoot.sh pair:beside_1: чужие сани на двоих с обочины. Пассажир сам стоит у себя в лагере, рисуется только дублёр.
	local third = person("Mika", { Running = true, Rides = 22, Plot = 3, Team = "frost_narwhal:normal:12", Sled = "sled_start" }, human("3FA34D", "C68642", "2B2B4A")) third.UserId = 33
	table.insert(env.players, third)
	for k, v in { Running = true, Pal = 33, Team = "storm_wolf:normal:25,snow_markhor:normal:25", Sled = "sled_husky", Plot = 2 } do pal.attrs[k] = v end
	root.CFrame = CFrame.new(0, -600, 0)
	local Way = mod("Path")
	for i = 1, 60 do
		local f = Way.frame(300 + i * 3, 4, 0)
		if i == 30 then -- поменялись местами: сани и упряжка прежние, люди на других местах
			third.attrs.Rides, third.attrs.Pal, third.attrs.Ride = nil, 22, `22|{pal.attrs.Team}|{pal.attrs.Sled}`
			pal.attrs.Rides, pal.attrs.Pal = 33, nil
		end
		(if i < 30 then other else third.Character).HumanoidRootPart.CFrame = f * CFrame.new(0, 5.5, 0)
		cam.CFrame = CFrame.lookAt((f * CFrame.new(20, 9, 12)).Position, (f * CFrame.new(0, 4, 0)).Position)
		frame(1 / 30, true)
		if i % 20 == 0 then shot(`beside{i // 20}`, "3d") end
	end
	return done()
elseif what == "bye" then
	-- bye_1_start: чужие сани с обочины. На второй секунде друг прыгает на хранителя, на четвёртой спрыгивает каюр: дуги, комья, пустые сани.
	local third = person("Mika", { Running = true, Rides = 22, Plot = 3, Team = "frost_narwhal:normal:12", Sled = "sled_start" }, human("3FA34D", "C68642", "2B2B4A", "block")) third.UserId = 33
	table.insert(env.players, third)
	for k, v in { Running = true, Pal = 33, Bails = 0, Team = "storm_wolf:normal:25,snow_markhor:normal:25", Sled = sled, Plot = 2 } do pal.attrs[k] = v end
	root.CFrame = CFrame.new(0, -600, 0)
	local Way = mod("Path")
	local function seen(char, want, note) local n = char.HumanoidRootPart.Parent:FindFirstChildWhichIsA("BasePart").LocalTransparencyModifier print((if n == want then "ok   " else "FAIL ") .. note, n) end
	for i = 1, 210 do
		if i == 130 then seen(other, 1, "каюр летит, тела на дороге нет") seen(third.Character, 1, "друг спрыгнул, тела нет") end
		if i == 200 then other.HumanoidRootPart.CFrame = CFrame.new(0, 8, Way.START_Z + 120) end
		if i == 205 then seen(other, 0, "каюр в лагере снова виден") end
		if i == 60 then pal.attrs.Pal, third.attrs.Rides, third.attrs.Running = nil, nil, false end
		if i == 120 then pal.attrs.Running, pal.attrs.Bails = false, 1 end
		local d = 300 + math.min(i, 120) * 2
		if i < 120 then other.HumanoidRootPart.CFrame = Way.frame(d, 4, 0) * CFrame.new(0, 5.5, 0) end
		if i < 60 then third.Character.HumanoidRootPart.CFrame = Way.frame(d - 3, 4, 0) * CFrame.new(0, 5.5, 0) end
		local f = Way.frame(d + (if i > 120 then 26 else 0), 4, 0)
		cam.CFrame, cam.FieldOfView = CFrame.lookAt((f * CFrame.new(-34, 16, -26)).Position, (f * CFrame.new(6, 5, 4)).Position), 60
		frame(1 / 30, true)
		snap()
		if i % 12 == 0 then task.wait() end
	end
elseif what == "glow" then
	-- glow_1_start: белый контур друга у каюра снимается при любом исходе. Печатает ok и FAIL.
	local function lines() local n = 0 for _, o in game:GetDescendants() do local good, is = pcall(o.IsA, o, "Highlight") if good and is then n += 1 end end return n end
	local before, bad = lines(), 0
	local function check(name, cond, note) if not cond then bad += 1 end print((if cond then "ok   " else "FAIL ") .. name, note or "") end
	local ends = {
		{ "сцена доиграна", function() go(7) end },
		{ "друг вышел", function() PairView.gone() go(0.1) end },
		{ "каюр ушёл в лагерь", function() RunView.leave() end },
		{ "заезд кончился", function() RunView.stop() end },
		{ "вторая сцена поверх первой", function() Hop.clear() end },
		{ "каюр спрыгнул следом", function() Hud.bail_() go(0.2) Hud.bail_() go(9) end },
	}
	for _, e in ends do
		begin(true) hold = 60 go(8) hold = nil
		local ok = RunView.hop()
		go(1.6)
		check(e[1] .. ": во время прыжка контур один", ok and lines() == before + 1, `{lines() - before} hop={ok} on={Hop.on()}`)
		e[2]()
		check(e[1] .. ": контура нет", lines() == before, lines() - before)
		pcall(RunView.leave) task.wait(1.5)
	end
	check("итого", bad == 0, `ошибок {bad}`)
	return done()
elseif what == "quiet" then
	-- quiet_1_start: пока друг прыгает на хранителя, обочина и въезд молчат, а у ворот и во время въезда прыжок не начинается. ok и FAIL.
	local Arrive, Roadside, List = mod("Arrive"), mod("Roadside"), require(Shared.Zones).list
	local bad, one = 0, step
	local function check(name, cond, note) if not cond then bad += 1 end print((if cond then "ok   " else "FAIL ") .. name, note or "") end
	do local old = Arrive.prepare Arrive.prepare = function(s2, dt) return old(s2, dt, 0) end end
	local gate = List[zone + 1].start
	hold = 60
	-- Ленты каюра на стенде нет: у друга сани везу сам.
	local driven = true
	local base = 0
	local function step() if not driven then base += 55 / FPS s.v, s.d = 55, base s.t += 1 / FPS end one() end
	do local tape = mod("PairTape") tape.step = function(_, s2) if not driven then s2.v, s2.d = 55, base end end end
	-- Обочина: сценка уже стоит впереди, завязки ещё не было.
	for _, drive in { true, false } do
		local who = if drive then "каюр" else "друг"
		stats = Balance.runStats(List[zone].need * 1.3 + 40, {}, Balance.sledList[2]) -- на тихом ходу мест для сценки больше
		begin(drive) go(8)
		driven, base = drive, 0
		local k = 0
		while k < 3600 and not (Roadside.scene and Roadside.scene.shown and Roadside.scene.q < 0 and Roadside.scene.near < 420) do k += 1 s.ghost = 99 step() if k % 12 == 0 then task.wait() end end
		local c = Roadside.scene
		local was = if c then `{c.id} до неё {math.floor(c.near)}` else `нет, проехали {math.floor(s.d)}, скорость {math.floor(s.v)}, мир {s.zone}`
		local ok = RunView.hop()
		check(who .. ": сценка была, прыжок начался", c ~= nil and ok, was)
		local loud, fresh, least = false, false, 1e9
		while Hop.on() do step() k += 1 if k % 12 == 0 then task.wait() end
			local now = Roadside.scene
			if now then least = math.min(least, now.near) end
			if now and now ~= c then fresh = true elseif now and now.id ~= "scope" and now.q >= 0 then loud = true end
			if k > 5000 then break end
		end
		check(who .. ": сценка не началась, новая не встала", not loud and not fresh, `началась {loud}, новая {fresh}, сани подошли на {math.floor(least)}`)
		pcall(RunView.leave) task.wait(1.5)
	end
	-- Ворота: близко прыгать нельзя, во время въезда нельзя, после можно.
	driven = true
	begin(true) go(8)
	s.d = gate - 3 * s.v
	step()
	check("до ворот 3 с: прыжка нет", not RunView.hop())
	local k = 0
	while not Arrive.on and k < 600 do k += 1 step() if k % 12 == 0 then task.wait() end end
	check("въезд начался", Arrive.on, `полный {Arrive.full}`)
	go(0.5)
	check("идёт въезд: прыжка нет", Arrive.on and not RunView.hop())
	k = 0
	while Arrive.on and k < 600 do k += 1 step() if k % 12 == 0 then task.wait() end end
	go(1)
	check("после въезда прыжок есть", RunView.hop())
	pcall(RunView.leave) task.wait(1.5)
	-- Прыжок начат так, что ворота придутся на самый его конец.
	for _, drive in { true, false } do
		local who = if drive then "каюр" else "друг"
		begin(drive) go(8)
		driven = drive
		s.v = math.max(s.v, 55) s.d = gate - 4.8 * s.v base = s.d
		step()
		local ok = RunView.hop()
		local t0, first, full, slow = clock, nil, false, 1
		k = 0
		while Hop.on() and k < 600 do
			k += 1 step() if k % 12 == 0 then task.wait() end
			if Arrive.on then first = first or clock - t0 full = full or Arrive.full slow = math.min(slow, Arrive.rate(s, 0)) end
		end
		check(who .. ": до ворот 4,8 с, камера и ход саней въезду не отданы", ok and not full and slow == 1, `прыжок {ok}, въезд через {first}, полный {full}`)
		pcall(RunView.leave) task.wait(1.5)
	end
	check("итого", bad == 0, `ошибок {bad}`)
	return done()
elseif what == "bail" then
	_G.Tint = true
	-- Каюр спрыгивает с саней.
	local tape, i = {}, 1
	local near, guest = table.find(arg, "near") ~= nil, table.find(arg, "guest") ~= nil
	local function ride(drive)
		if drive == nil then
			mine.Head.Transparency = 0
			RunView.begin(false, 5, stats, nil, nil, zone)
			mine.Head.Transparency = 1
		else
			begin(drive)
		end
	end
	local function feed() while tape[i] and tape[i].t + 0.1 <= clock do if tape[i].name == "Pair.Drive" then on["Pair.Tape"](tape[i][1], tape[i][2]) end i += 1 end end
	hold = if near then 14 else 70
	ride(if guest or table.find(arg, "two") then true else nil)
	-- Рядом с воротами, обрывом и великаном спрыгнуть нельзя: ждёт, когда можно.
	local X = nil for _, a in arg do X = tonumber(string.match(a, "^x(%-?%d+)$")) or X end
	local function till() for k = 1, 900 do if Hop.on() then break end if X then s.x = X end feed() if not tape[1] then Hud.bail_() end step() if k % 12 == 0 then task.wait() end end end
	go(9)
	if table.find(arg, "gui") then
		-- shoot.sh pair:bail_1_start_gui[_phone][_ru]: кнопка на экране заезда и она же с вопросом.
		local tail = (if table.find(arg, "phone") then "_phone" else "") .. (if table.find(arg, "ru") then "_ru" else "")
		mod("Controls").device = function() return if table.find(arg, "phone") then "touch" else "keys" end
		go(0.5) shot("bail_ride" .. tail)
		local b = env.gui.Ride:FindFirstChild("Bail", true)
		b:FindFirstChildWhichIsA("TextLabel", true).Text = mod("L10n").t("jump_sure")
		shot("bail_sure" .. tail, "gui")
		return done()
	end
	till()
	if guest then
		go(4) tape = wire wire = {} task.wait(2.5) clock = 0 act = nil -- итог и затемнение идут по настоящим часам
		ride(false) go(6, false, feed) till()
	end
	go(3.4, true, feed)
elseif what == "swap" then
	_G.Tint = true
	-- swap_<мир>_<сани>_old|new[_hill2][_out|_foe]: смена мест глазами того, кто рулил, и того, кто сел за руль. _out: со стороны, _foe: хранитель сбоку. Проходов три: каюр пишет ленту, друг
	-- доезжает по ней и пишет свою, каюр едет ещё раз и смотрит ленту друга. Сервер здесь простой: оба согласны, лента одного идёт другому через 0,1 с.
	local Hills = require(game.ReplicatedStorage.Shared.Hills)
	local hill = Hills.list[zone * 2 - (if table.find(arg, "hill2") then 0 else 1)]
	local new, out = table.find(arg, "new") ~= nil, table.find(arg, "out") ~= nil
	do local Sim = require(game.ReplicatedStorage.Shared.Sim) local old = Sim.new Sim.new = function(...) local r = old(...) r.d = hill.from - 2.6 * r.v r.from = r.d - 200 r.giantNext = 0 s = r return r end end
	-- На горке автопилот руля не трогает. _lane: перескочил на соседнюю полосу у самого края.
	do local Con = mod("Controls") local read, turned = Con.read, nil Con.read = function()
		local input = read()
		if s and s.d > hill.a then
			local now = table.find(arg, "lane") ~= nil and s.d > hill.crest - 0.25 * s.v and turned ~= s
			input.steer = if now then 1 else 0
			if now then turned = s end
		end
		return input
	end end
	-- Замер (swapnum.py): тела обоих, сани, концы поводьев, время сцены.
	do
		local mark, Swap = _G.Mark, mod("Swap")
		_G.Mark = function(f, ids)
			if mark then mark(f, ids) end
			local t = Swap.clock()
			local rest = (table.find(arg, "sit") or table.find(arg, "pre") and not t) and party3() -- обычная езда (seatnum.py), pre: последние кадры перед сценой
			if not t and not rest then return end
			local function five(c) local x = { c:GetComponents() } for i = 1, 12 do x[i] = math.floor(x[i] * 1e5 + 0.5) / 1e5 end return x end
			local p = { t = t or s.d - hill.lip, sled = five(if rest then rest.frame else Swap.sled()), climb = rest and rest.climb, y = s.y, who = {}, tips = {}, lens = five(cam.CFrame) }
			local cast = if rest then { 0, PairView.friend().model } else Swap.cast()
			if rest then for _, m in Rig.root:GetChildren() do if m.Name == "Double" and m ~= cast[2] then cast[1] = m end end end
			for n, m in cast do
				local list = {}
				for _, part in m:GetChildren() do if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then list[part.Name] = { five(part.CFrame), { r3(part.Size.X), r3(part.Size.Y), r3(part.Size.Z) } } end end
				p.who[n] = list
			end
			for n, at in if rest then {} else Swap.tips() do p.tips[n] = { at.X, at.Y, at.Z } end
			-- Хранитель: фаза и время прыжка, место, повороты костей, концы лап (chasenum.py).
			local T, g, d, pull, up, arc = mod("SwapGuard").clock()
			local rig = mod("Guard").rig
			if T and rig then
				local b = { T = T, g = g, d = d, pull = pull, y = up, arc = arc, h = rig.height, at = five(rig.root), turn = {}, tip = {}, slow = r3(mod("Rescue").rate or 1) }
				for name, i in rig.index do
					local n = rig.nodes[i]
					local x, y, z = (n.rot or n.put or CFrame.identity):ToEulerAnglesXYZ()
					b.turn[name] = { r3(x), r3(y), r3(z) }
					local q = n.world.Position
					b.tip[name] = { r3(q.X), r3(q.Y), r3(q.Z) }
				end
				p.foe = b
			end
			f.p = p
		end
	end
	local function pass(drive, feed, rec)
		local own, i, said = {}, 1, false
		clock = 0 wire = own
		begin(drive) hold = 60
		local t0, land, left = clock, nil, false
		for k = 1, 60 * FPS do
			while feed and feed[i] and feed[i].t + 0.1 <= clock do if feed[i].name == "Pair.Drive" then on["Pair.Tape"](feed[i][1], feed[i][2]) end i += 1 end
			local h = Hills.at(s.d)
			if h and s.d > h.a + 10 and not said and not table.find(arg, "sit") then said = true on["Pair.Swap"](false) end
			if h and said == true and s.d > h.a + (h.crest - h.a) * 0.45 then said = 2 on["Pair.Swap"](true) end
			local see = rec and s.d > hill.crest - 1.1 * s.v
			if table.find(arg, "sit") then see = rec and k % 4 == 0 and s.d > hill.a - 60 if s.d > hill.lip then break end end
			if table.find(arg, "pre") then see = rec and s.d > hill.lip - 2 * s.v if mod("Swap").clock() then break end end
			-- _f60 не проходит по размеру целиком: _a до середины полёта, _b после.
			local late = (mod("Swap").clock() or (if s.hands > 0 then 9 else -9)) > 0.35
			see = see and not (table.find(arg, "a") and late or table.find(arg, "b") and not late)
			if table.find(arg, "gone") then see = rec and land and land > 1.6 end
			if table.find(arg, "tail") then see = rec and land and land > 0.8 end -- первые секунды после сцены
			-- caught: хранитель ловит сразу после смены мест.
			if table.find(arg, "caught") then
				see = rec and land
				if see and land > 0.2 and not s.caught and s.revives == 0 then hold = nil s.ghost = 0 s.lead = -1 end
			end
			step(see)
			if k % 10 == 0 then task.wait() end
			if s.hands > 0 then land = (land or 0) + 1 / FPS end
			-- gone: друг сменил каюра и вышел, хозяин перелезает на козлы сам.
			if table.find(arg, "gone") and rec and land then
				if land > 1.8 and not left then left = true PairView.gone() mod("RunView").wheel(mod("PairTape").part(PairView.reel)) end
				if land > 4.2 then break end
			elseif table.find(arg, "caught") and rec then
				if land and land > 6 then break end
			elseif land and land > (if table.find(arg, "tail") then 3.6 elseif rec then 1.5 else 2.5) then break end
		end
		RunView.leave() clock = 0
		return own
	end
	if table.find(arg, "gui") then
		-- shoot.sh pair:swap_1_start_gui[_new][_phone][_ru]: кнопка на горке. Предлагает, зовёт друг, позвал сам. new: у пассажира.
		local tail = (if new then "_new" else "") .. (if table.find(arg, "phone") then "_phone" else "") .. (if table.find(arg, "ru") then "_ru" else "")
		mod("Controls").device = function() return if table.find(arg, "phone") then "touch" else "keys" end
		local feed, i = {}, 1
		local function ride(sec) go(sec, false, function() while feed[i] and feed[i].t + 0.1 <= clock do if feed[i].name == "Pair.Drive" then on["Pair.Tape"](feed[i][1], feed[i][2]) end i += 1 end end) end
		if new then begin(true) hold = 60 go(6) feed = wire wire = {} RunView.leave() clock = 0 end
		begin(not new) hold = 60
		for _ = 1, 600 do local h = Hills.at(s.d) if h and s.d > h.a + 10 then break end ride(1 / FPS) end
		ride(0.35) shot("swap_go" .. tail)
		on["Pair.Swap"](false) ride(0.3) shot("swap_call" .. tail, "gui")
		tapSwap() ride(0.25) shot("swap_wait" .. tail, "gui")
		return done()
	end
	if out then
		aside = function()
			if not s then return end
			local f = mod("Path").frame(s.d, s.x, s.y)
			local look = V3(f.LookVector.X, 0, f.LookVector.Z)
			local base = CFrame.lookAt(f.Position, f.Position + look)
			cam.CFrame, cam.FieldOfView = CFrame.lookAt(base * V3(17, 6, 1), base * V3(0, 6.5, 1)), 52
		end
	end
	if table.find(arg, "foe") then -- хранитель сбоку: камера едет рядом с ним
		aside = function()
			local rig, T = mod("Guard").rig, mod("SwapGuard").clock()
			if not rig or not T then return end
			local body = rig:node("Body").Position
			cam.CFrame, cam.FieldOfView = CFrame.lookAt(body + V3(-2.1, 0.12, -1.5) * rig.height, body + V3(0, 0, -0.1) * rig.height), 50
			-- Обочина между камерой и хранителем прячется.
			local eye, dir = cam.CFrame.Position, body - cam.CFrame.Position
			bared = (bared or 0) + 1
			if bared % 8 ~= 1 then return end
			local road = mod("Path").frame(s.d, 0)
			for _, p in WS:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 and p.Size.Magnitude < 130 and not p:IsDescendantOf(rig.model) and road:PointToObjectSpace(p.Position).X < -21 then
					local k = (p.Position - eye):Dot(dir) / dir:Dot(dir)
					if k > -0.2 and k < 0.9 and (p.Position - eye - dir * k).Magnitude < 12 + 1.8 * rig.height * k + p.Size.Magnitude / 2 then p.Transparency = 1 end
				end
			end
		end
	end
	local one = pass(true, nil, false)
	local two = pass(false, one, new)
	if not new then pass(true, two, true) end
elseif what == "drive" then
	begin(true) go(5.4, true)
elseif what == "film" then
	-- Сначала едет каюр, его лента пишется. Потом тот же заезд смотрит пассажир.
	begin(true) go(9)
	local tape = wire wire = {}
	RunView.leave() clock = 0
	begin(false)
	local i = 1
	go(tonumber(arg[4] or "7.5"), true, function() while tape[i] and tape[i].t + 0.1 <= clock do if tape[i].name == "Pair.Drive" then on["Pair.Tape"](tape[i][1], tape[i][2]) end i += 1 end end)
else
	-- Тот же заезд дважды: каюр пишет ленту, пассажир смотрит. catch и wild случаются у обоих на одном месте.
	local tape, i, lag = {}, 1, 0.1
	local function feed() while tape[i] and tape[i].t + lag <= clock do if tape[i].name == "Pair.Drive" then on["Pair.Tape"](tape[i][1], tape[i][2]) end i += 1 end end
	local since, called = 0, false
	local function trap()
		if (what == "catch" or what == "bo") and (if zone == 1 then s.d > 450 else clock > 10.8) and not s.caught and s.revives == 0 then hold = nil s.ghost = 0 s.lead = -1 end
		-- bo: через секунду после поимки каюр зовёт Бо.
		if what == "bo" and s.caught then since += 1 / FPS if since > 2.6 and not called then called = true if tape[1] then task.wait(2.2) end RunView.revive() end end
	end
	local driver = arg[4] == "me" -- смотрит каюр
	if what == "foe" then
		-- Глыба: первый проход пишет ленту вместе с ответом друга, второй смотрит друг и бьёт сам.
		local Foe, Pan = require(game.ReplicatedStorage.Shared.Foe), mod("Pan")
		local how = arg[4]
		_G.Tint = true -- крашеные комья своим цветом
		local kind = if how == "face" then 8 elseif how == "wide" then 7 else nil
		local at = tonumber(string.match("--ARG", "at(%d+)") or "1050")
		driver = table.find(arg, "me") ~= nil
		local function wait_() for k = 1, 3600 do if s.foe then return end feed() step() if k % 12 == 0 then task.wait() end end error(`глыбы нет: d {s.d} место {s.foeAt} {s.foeSet} ход {s.stats.cruise} дикий {s.wild ~= nil} великан {s.giant ~= nil} призрак {s.ghost}`) end
		local answered = false
		-- lag40: дорога в одну сторону 0,40 с. Ответ друга приходит каюру после запаса ленты и двух дорог.
		lag = (tonumber(string.match("--ARG", "lag(%d+)") or "10") :: number) / 100
		-- От упавшей глыбы каюр уходит сам, один раз.
		local Con, dodged = mod("Controls"), false
		local read = Con.read
		Con.read = function()
			local input = read()
			local f = s and s.foe
			if f and f.rock and f.t > Foe.END + 0.4 then input.steer = if dodged then 0 elseif s.lane > 0 then -1 else 1 dodged = true end
			return input
		end
		local function answer() if kind and not answered and s.foe and s.foe.t > Foe.HIT - Foe.SWING + 0.42 + 2 * lag then answered = true on["Pair.Help"](kind) end end
		begin(true) hold = 75 at = math.max(at, s.d + 500) s.foeId, s.foeAt, s.foeSet = 2, at, false
		wait_()
		-- grab<t>: на такой секунде замаха (сотые доли) хранитель ловит сани.
		local grab = tonumber(string.match("--ARG", "grab(%d+)"))
		if driver then go(7, true, function() answer() if grab and s.foe and s.foe.t >= grab / 100 and not s.caught and s.revives == 0 then hold = nil s.ghost, s.held, s.lead = 0, 0, -1 end end) return tapeOut() end
		go(9, false, answer)
		tape = wire wire = {} RunView.leave() clock = 0
		begin(false) hold = 75 s.foeId, s.foeAt, s.foeSet = 2, at, false
		wait_()
		if table.find(arg, "gui") then -- shoot.sh pair:foe_1_start_face_gui_phone[_ru]: кнопка и подсказка друга перед ударом
			for k = 1, 600 do if Pan.q() and Pan.q() > -0.35 then break end feed() step() end
			shot("foe_gui" .. (if table.find(arg, "phone") then "_phone" else "") .. (if table.find(arg, "ru") then "_ru" else ""))
			return done()
		end
		local press = if how == "face" then -Foe.SWING elseif how == "wide" then -Foe.SWING + 0.13 elseif how == "miss" then -0.45 else 99
		if table.find(arg, "dents") then for _ = 1, 3 do Pan.dent() end end -- сковорода после трёх отбитых
		go(6.6, true, function() feed() if Pan.q() and Pan.q() >= press and Pan.ready() then PairView.throw() end end)
		return tapeOut()
	end
	if what == "ask" then
		local Sim, Track, Fork, Con, Ask, View = require(game.ReplicatedStorage.Shared.Sim), require(game.ReplicatedStorage.Shared.Track), require(game.ReplicatedStorage.Shared.Fork), mod("Controls"), require(game.ReplicatedStorage.Shared.Ask), mod("AskView")
		Fork.ASK, Fork.EACH = true, 1
		for i in Fork.WORLDS do Fork.WORLDS[i] = true end
		mod("TrackView").small = table.find(arg, "phone") ~= nil
		local how = arg[4]
		local seed, f = 5, nil
		for try = 5, 300 do
			for _, one in Track.forksOf(try) do
				if one.zone == zone and one.ask == (if table.find(arg, "left") then -1 else 1) and one.from > Zones.list[zone].start + 900 then seed, f = try, one break end
			end
			if f then break end
		end
		local pace = Balance.paceAt(f.from)
		stats.cruise = pace
		do local old = Sim.new Sim.new = function(...) local r = old(...) r.d = f.from - 5.2 * pace r.from = r.d - 200 r.giantNext, r.wildNext = 0, 99 s = r return r end end
		local press, waited, bed, held3 = false, 0, 0, 0
		local lazy = table.find(arg, "lazy") ~= nil -- лес: каюр не оттаскивает
		Con.read = function()
			local steer = 0
			if s and s.d > f.from + 0.55 * pace and s.d < f.at - 6 and s.lane ~= f.ask then steer = f.ask end
			if s and s.ask and s.ask.pull then held3 += 1 if held3 == (if s.ask.tug == 2 then 60 else 30) and not lazy then steer = -s.ask.pull end else held3 = 0 end -- оттаскивает: по второму разу дольше думал
			local j = press press = false
			return { steer = steer, jump = j, nitro = false }
		end
		if table.find(arg, "phone") then Con.device = function() return "touch" end end
		local look = nil
		for _, v in { "side", "top", "near", "face", "low", "mug", "seat" } do if table.find(arg, v) then look = v end end
		do local old = snap snap = function(...)
			local party = party3()
			if look and party then
				local b, eye, to, fov = party.frame, nil, nil, 58
				if look == "side" then eye, to, fov = V3(-34, 13, 4), V3(0, 4, -12), 62
				elseif look == "near" then eye, to = V3(-9, 11, 17), V3(0, 4, 0)
				elseif look == "face" then eye, to = V3(-13, 10, -26), V3(0, 4, -2)
				elseif look == "seat" then eye, to, fov = V3(-13, 9, -10), V3(0, 5, 1), 44 -- лица каюра и друга
				elseif look == "mug" then local q = party.pets[#party.pets].ahead eye, to, fov = V3(-15, 12, -q - 30), V3(5, 5, -q * 0.75), 60
				elseif look == "low" then eye, to = V3(-16, 5, 22), V3(0, 4, -8)
				else eye, to, fov = V3(0, 70, 14), V3(0, 0, -8), 60 end
				local mid = Path3.frame(s.d, s.x, 0)
				cam.CFrame, cam.FieldOfView = CFrame.lookAt(mid * eye, mid * to), fov
			end
			old(...)
		end end
		local solo = table.find(arg, "solo") ~= nil -- едет один
		RunView.begin(false, seed, stats, nil, nil, zone, nil, nil, nil, if solo then nil else { drive = true, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled })
		mine.Head.Transparency = 1
		go(0.2) if not solo then PairView.go(1) end
		for i = 1, 2000 do step() s.lead = 84 if s.d > f.from - 0.15 * pace then break end if i % 12 == 0 then task.wait() end end
		local n, out, last = 0, nil, nil
		local from5, upto5 = tonumber(string.match("--ARG", "_n(%d+)")) or 0, tonumber(string.match("--ARG", "_u(%d+)")) or 1e9 -- _n0_u200: шаги, которые попадут в запись
		local jumps = if how == "woe" and zone == 1 then { 1.7, 3.3, 4.9 } else {}
		local spun: any = nil
		while n < 1500 do
			if s.ask and not s.ask.what then
				waited += 1
				if waited == 8 then View.told(nil, ({ heap = Ask.HEAP, egg = Ask.EGG, woe = Ask.WOE })[how]) end
			end
			if s.ask and s.ask.what == Ask.WOE and s.d > s.ask.out and s.d < s.ask.bed then
				bed += 1 / FPS
				if jumps[1] and bed > jumps[1] then press = true table.remove(jumps, 1) end
			end
			last = last or s.ask and s.ask.what and (if s.ask.what == Ask.WOE then s.ask.bed elseif s.ask.what == Ask.EGG then Ask.nest(s.ask) else Ask.row(s.ask, Ask.PILE.rows) + 10)
			if last and s.d > last then out = (out or 0) + 1 end
			if how == "woe" and zone == 1 and out == 56 then press = true end
			if out and out > (if how == "woe" then 170 elseif how == "egg" then 156 else 96) then break end
			local held4 = s.lead
			if table.find(arg, "gui") and how == "woe" and zone == 2 then -- shoot.sh pair:ask_2_husky_woe_gui[_phone][_ru]: подсказка, пока звери тянут
				if s.ask and s.ask.pull and held3 > 20 then env.far = 1e9 shot("pull_tip" .. (if table.find(arg, "phone") then "_phone" else "") .. (if table.find(arg, "ru") then "_ru" else "")) return done() end
			elseif table.find(arg, "gui") and s.d > f.at - 0.45 * pace then shot("ask_sign" .. (if table.find(arg, "phone") then "_phone" else "")) return done() end
			local from4 = f.at + pace * (tonumber(string.match("--ARG", "_a([%d%.]+)")) or -9)
			local each4 = tonumber(string.match("--ARG", "_e(%d+)")) or 1 -- _e12: каждый двенадцатый кадр, для листа
			step(s.d > from4 and n >= from5 and n < upto5 and n % each4 == 0) n += 1
			if last then if out and out > 60 then s.lead = held4 end else s.lead = 84 if s.ask then s.ask.lead = 84 end end
			if how == "heap" then -- сундук не должен проходить сквозь людей и зверей: точки его короба против каждой их детали
				local box = workspace:FindFirstChild(if zone == 2 then "ask2_chest" else "ask1_chest", true) box = box and box:FindFirstChildWhichIsA("BasePart")
				local party = party3()
				if box and party and party.prize then
					local worst, who = 99, "-"
					local function test(model, name)
						for _, part in model:GetDescendants() do
							if part:IsA("BasePart") and part.Transparency < 1 then
								for i = -2, 2 do for j = -2, 2 do for k = -2, 2 do
									local p = part.CFrame:PointToObjectSpace((box.CFrame * CFrame.new(box.Size * V3(i, j, k) / 4)).Position)
									local h = part.Size / 2
									local far = math.max(math.abs(p.X) - h.X, math.abs(p.Y) - h.Y, math.abs(p.Z) - h.Z)
									if far < worst then worst, who = far, name .. ":" .. part.Name end
								end end end
							end
						end
					end
					for i, m in View.riders() do test(m, if i == 1 then "каюр" else "друг") end
					for i, p in party.pets do test(p.rig.model, "зверь" .. i) end
					print(string.format("сундук %d t %.2f зазор %.2f %s", n, party.prize, worst, who))
				end
			end
			local party = party3()
			if how == "woe" and party then -- поворот за шаг: рывок поз виден числом
				local function yaw(cf) return math.deg(math.atan2(-cf.LookVector.X, -cf.LookVector.Z)) end
				local all = { yaw(party.frame) }
				for _, p in party.pets do table.insert(all, yaw(p.rig.root)) end
				if spun then
					local top, who = 0, 0
					for i, a in all do local q = math.abs((a - spun[i] + 180) % 360 - 180) if q > top then top, who = q, i - 1 end end
					if top > 3 then print(string.format("поворот %d за шаг %.1f кто %d", n, top, who)) end
				end
				spun = all
				if f.zone == 2 and n % 5 == 0 then -- где бок зверя: кусты начинаются с 23,5
					local far = {}
					for i, p in party.pets do local x = Path3.frame(s.d + p.ahead, 0, 0, nil, f.ask):PointToObjectSpace(p.rig.root.Position).X table.insert(far, string.format("%.1f+%.1f", x, p.body.half)) end
					print(string.format("бок %d сани %.1f звери %s", n, s.x, table.concat(far, " ")))
				end
			end
			if n % 40 == 0 then -- нагрузка: видимые сетки и треугольники не считаются, только детали, тени и источники частиц
				local all, seen, shade, dust = 0, 0, 0, 0
				for _, p in WS:GetDescendants() do
					if p:IsA("BasePart") then all += 1 if p.Transparency < 1 then seen += 1 if p.CastShadow then shade += 1 end end
					elseif p:IsA("ParticleEmitter") then dust += 1 end
				end
				print(string.format("нагрузка %d: деталей %d видно %d с тенью %d источников %d", n, all, seen, shade, dust))
			end
			if n % 6 == 0 then print(string.format("%d d %.0f v %.0f y %.1f отрыв %.0f хранитель %.0f", n, s.d - f.at, s.v, s.y, s.lead, Guard.lead)) end
			if n % 6 == 0 then task.wait() end
		end
		return tapeOut()
	end
	if what == "turn" then
		local Sim, Track, Fork, Con = require(game.ReplicatedStorage.Shared.Sim), require(game.ReplicatedStorage.Shared.Track), require(game.ReplicatedStorage.Shared.Fork), mod("Controls")
		Fork.SHARP = true
		mod("TrackView").small = table.find(arg, "phone") ~= nil -- украшений столько, сколько на телефоне
		-- Трасса, где в этом мире есть поворот в нужную сторону.
		local seed, t = 5, nil
		for try = 5, 300 do
			for _, one in Track.turnsOf(try) do
				if one.zone == zone and one.side == (if table.find(arg, "left") then -1 else 1) and one.from > Zones.list[zone].start + 900 then seed, t = try, one break end
			end
			if t then break end
		end
		local pace = Balance.paceAt(t.from)
		stats.cruise = pace
		do local old = Sim.new Sim.new = function(...) local r = old(...) r.d = t.from - 6.4 * pace r.from = r.d - 200 r.giantNext, r.wildNext = 0, 99 s = r return r end end
		local good, done1 = arg[4] == "good", {}
		local tail = (if table.find(arg, "phone") then "_phone" else "") .. (if table.find(arg, "ru") then "_ru" else "")
		if table.find(arg, "gui") then Con.device = function() return if table.find(arg, "phone") then "touch" else "keys" end end
		Con.read = function()
			local w = s and s.drift
			local steer = 0
			if w and good and not w.ok and not done1[w.at] and s.d > w.at + s.v * 0.1 then steer, done1[w.at] = w.side, true
			elseif not w and s and s.lane ~= 0 and (s.d > t.to + 0.5 * pace or s.d < t.from - pace) then steer = -s.lane end
			return { steer = steer, jump = false, nitro = false }
		end
		local Run, look = RunView, nil
		for _, v in { "side", "top", "near", "back", "map", "all", "face" } do if table.find(arg, v) then look = v end end
		local function mine2()
			local party = party3() if not look or not party then return end
			local f = Path3.frame(s.d, 0, 0)
			local eye, to, fov
			if look == "side" then eye, to, fov = f * V3(-26, 12, 16), f * V3(0, 3, 4), 60
			elseif look == "all" then -- вблизи все трое: сани и ватрушка целиком
				local p, q = party.frame.Position, Rig.root:FindFirstChild("hill_tube2")
				local mid = Path3.frame(s.d - 9, s.x * 0.8, 0)
				eye, to, fov = mid * V3(-19, 13, 17), mid * V3(1, 2.5, 0), 62
			elseif look == "face" then local mid = Path3.frame(s.d - 9, s.x * 0.8, 0) eye, to, fov = mid * V3(-13, 7, -27), mid * V3(0, 3, 0), 60
			elseif look == "near" then eye, to, fov = party.frame * V3(-5, 9, 17), party.frame * V3(0, 4, 0), 58
			elseif look == "back" then eye, to, fov = f * V3(6, 12, -40), f * V3(0, 4, 10), 55
			elseif look == "map" then local a = Path3.frame((t.from + t.to) / 2, 0, 0).Position eye, to, fov = a + V3(0, 420, 40), a, 60
			else eye, to, fov = f * V3(0, 62, 14), f * V3(0, 0, 4), 60 end
			cam.CFrame, cam.FieldOfView = CFrame.lookAt(eye, to), fov
		end
		do local old = snap snap = function() mine2() old() end end
		RunView.begin(false, seed, stats, nil, nil, zone, nil, nil, nil, { drive = true, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled, tow = { id = 33, name = "Mika" } })
		mine.Head.Transparency = 1
		go(0.2) PairView.go(1)
		for i = 1, 2000 do step() s.lead = 150 if s.d > t.from - (if table.find(arg, "bo") then 3.2 else 1.45) * pace then break end if i % 12 == 0 then task.wait() end end
		local n, held3 = 0, nil
		while s.d < t.to + (if table.find(arg, "foe") then 5 else 2.3) * pace and n < 1500 do
			local was = s.lead
			if n % 15 == 0 and wipe then wipe(t.to, t.to + 5 * pace) wipe(t.from - 3 * pace, t.from) end
			-- foe: глыба летит с самого раннего места, на пологом конце поворота.
			local late = table.find(arg, "foe") and t.to - 0.4 * pace + 1
			-- stop: хранитель ловит сразу за дугой, раньше Sim не даёт.
			local stop = table.find(arg, "stop") and s.d > t.to - 10
			if stop then s.lead, s.ghost = -1, 0 end
			step(if late then s.d > late - 0.4 * pace elseif table.find(arg, "stop") then stop else not table.find(arg, "bo") or (held3 or 0) > 66) n += 1 -- вся поимка в запись не влезает
			if not late then s.foeAt = nil elseif s.d < late - 20 then s.foeId, s.foeAt, s.foeSet = 2, late, true end
			-- bo: хранитель ловит прямо перед поворотом, и Большой Бо выезжает уже в нём.
			if s.revives > 0 then held3 += 1 if held3 > 330 then break end end
			if table.find(arg, "bo") and s.revives == 0 then
				if s.caught then held3 = (held3 or 0) + 1 if held3 == 80 then RunView.revive() end
				elseif s.d > t.from - 2.6 * s.v then s.lead, s.ghost = -1, 0 else s.lead = 40 end
			elseif stop then if s.caught then held3 = (held3 or 0) + 1 if held3 > 110 then break end end
			else s.lead = 150 end
			-- gui: shoot.sh pair:turn_1_husky_good_gui[_phone][_ru]: подсказка перед поворотом.
			if table.find(arg, "gui") and s.d > t.from - 0.5 * pace then shot("turn_tip" .. tail) return done() end
			if table.find(arg, "log") then
				local party, tube = party3(), Rig.root:FindFirstChild("hill_tube2")
				local _, py = party.frame:ToEulerAnglesYXZ()
				local _, cy, cr = cam.CFrame:ToEulerAnglesYXZ()
				local hook, at = party.frame * V3(0, 2.2, 6.5), tube:GetPivot().Position
				local _, ty = tube:GetPivot():ToEulerAnglesYXZ()
				local _, ry = Path3.frame(s.d, 0, 0):ToEulerAnglesYXZ()
				print(string.format("LOG %d %.4f %.3f %.2f %.4f %.4f %.4f %.3f %.3f %.3f %.3f %.4f %.4f %.3f", n, s.t, s.d - t.from, s.v, py, cy, cr, hook.X, hook.Z, at.X, at.Z, ty, ry, party.slide) .. string.format(" %.3f %.3f %.3f %.4f", party.frame.X, party.frame.Y, party.frame.Z, select(3, party.frame:ToEulerAnglesYXZ())))
			end
			if n % 5 == 0 then
				local party, tube = party3(), Rig.root:FindFirstChild("hill_tube2")
				local cx, cy = cam.CFrame.LookVector.X, cam.CFrame.Position.Y
				local at = tube and Path3.frame(Path3.near(tube:GetPivot().Position)):PointToObjectSpace(tube:GetPivot().Position) or V3(0, 0, 0)
				print(string.format("%d d %.0f v %.0f x %.1f lane %d юз %.2f круто %.2f ватрушка x %.1f y %.1f", n, s.d - t.from, s.v, s.x, s.lane, party.slide, Path3.steep(s.d), at.X, at.Y))
			end
			if table.find(arg, "num") and n % 30 == 1 then -- цена: сколько деталей в кадре впереди саней
				local all, seen = 0, 0
				for _, p in WS:GetDescendants() do
					if p:IsA("BasePart") and p.Transparency < 1 then
						all += 1
						local v, on = cam:WorldToViewportPoint(p.Position)
						if v.Z > 0 and v.Z < 900 and on then seen += 1 end
					end
				end
				print(string.format("цена %d d %.0f: деталей %d, в кадре %d", n, s.d - t.from, all, seen))
			end
			if n % 10 == 0 then task.wait() end
		end
		return tapeOut()
	end
	if what == "trio" then
		local Tube, Sim, how, who, Con = mod("Tube"), require(game.ReplicatedStorage.Shared.Sim), arg[5], arg[4], mod("Controls")
		local lane, at, read, first = 0, 0, Con.read, true
		-- Третий: идёт к ближайшей монете, bump: к ближайшему препятствию.
		local function pilot()
			if clock < at or not s or s.d < 60 then return end
			at = clock + 0.45
			local want, near = nil, 1e9
			for index = math.max(0, (s.d - 25) // 200), (s.d + 60) // 200 do
				for _, item in Sim.chunk(s, index) do
					local good = if how == "bump" then item.kind == "block" and s.v > 0 else item.kind == "coin"
					if good and not s.taken[item.id] and (how == "bump" or math.abs(Sim.itemX(item, s.t) - s.x) > 9) and item.d > s.d + 2 and item.d < near and item.d < s.d + 70 then want, near = math.clamp(math.round(Sim.itemX(item, s.t) / 18), -1, 1), item.d end
				end
			end
			want = want or (if clock % 5 < 2.5 then 1 else -1)
			if want and want ~= lane then
				lane += math.sign(want - lane)
				Tube.aim(lane)
			end
		end
		do local old = Tube.steer Tube.steer = function(way) if who ~= "tail" then old(way) end end end
		if how == "chase" then hold = 24 end
		local Hills = require(game.ReplicatedStorage.Shared.Hills)
		local hill = Hills.list[zone * 2 - 1]
		if how == "hill" then local old = Sim.new Sim.new = function(...) local r = old(...) r.d = hill.from - 2.6 * r.v r.from = r.d - 200 r.giantNext = 0 s = r return r end end
		what = if how == "catch" or how == "bo" then how else what
		local function each() if not first then feed() end trap() pilot() if how == "gone" and clock > 9 and Tube.on() and not first then on["Tow.Off"]() end end
		local lead = if how == "chase" then 22 else 75
		local before, long = if how == "start" then 0 else 7, if how == "start" then 7 elseif how == "hill" then 11 elseif how == "bo" then 13 else 8
		-- trip: подсечка через 0,6 с после начала записи, miss: хранитель перешагнул. Дорога впереди ровная и пустая от сцен.
		local Tow, Track = require(game.ReplicatedStorage.Shared.Tow), require(game.ReplicatedStorage.Shared.Track)
		local clean = table.find(arg, "clean") ~= nil -- для ролика: на дороге одни монеты, запись на секунду длиннее
		if clean then
			local chunk = Track.chunk
			Track.chunk = function(...) local list = chunk(...) for i = #list, 1, -1 do if list[i].kind ~= "coin" then table.remove(list, i) end end return list end
			mod("TrackView").quake = function() return nil end -- и глыбы рядом не падают
		end
		local function bare() -- и без препятствий у камеры
				for i = s.d // Track.CHUNK, (s.d + 330) // Track.CHUNK do for _, item in Sim.chunk(s, i) do if item.kind ~= "coin" and item.d > s.d + 120 and item.d < s.d + 330 then return false end end end
				return true
			end
		local function hunt(rec, tail)
			for k = 1, 60 * FPS do if Tow.open(s) and s.d > 900 and (k > 40 * FPS or bare()) and not Hills.over(s.d - 60, s.d + 700) and not Track.turnOver(s.seed, s.d - 60, s.d + 700) and not Track.forkOver(s.seed, s.d, s.d + 700) then break end each() step() if k % 12 == 0 then task.wait() end end
			local gap = tonumber(string.match("--ARG", "lead(%d+)") or "34")
			local hit, sent, told = how == "trip", false, false
			go(1.6, false, function(q) each() hold = 75 - (75 - gap) * math.min(1, q / 1.4) end)
			go(if clean then 5 else 4, rec, function(q)
				each()
				if q > 0.6 and not sent then
					sent = true
					if tail then Tube.charge = 36 PairView.trip() else on["Tow.Tripped"](hit) end
				end
				if q > 0.8 and not told then told = true if tail then on["Tow.Tripped"](hit, 24) elseif hit and not rec then on["Pair.Help"](Sim.TRIP) end end
				if hit and q > 1 then hold = gap + 10 * math.min(1, q - 1) end
				if rec and table.find(arg, "num") then
					local rig, t, tube, b = Guard.rig, mod("Trip").tube(), Rig.root:FindFirstChild("hill_tube2"), party3().frame.Position
					local function at(p) return string.format("%.2f,%.2f,%.2f", p.X - Path3.frame(Path3.START_Z - p.Z, 0).X, p.Y - Path3.frame(Path3.START_Z - p.Z, 0).Y, p.Z - b.Z) end
					local list = {} for name in rig.index do local c = rig:node(name) table.insert(list, name .. "=" .. at(c.Position)) end
					print("NUM", string.format("%.3f", q), "sled", at(b), "v", string.format("%.1f", s.v), "tube", at(tube:GetPivot().Position), "snare", if t then string.format("%.3f %.2f %.2f %s %s", t.t, t.px, t.pz, tostring(t.held), tostring(t.slip)) else "-", table.concat(list, " "))
				end
			end)
		end
		local function pass(rec, drive, tail)
			mine.Head.Transparency = 0
			if how == "start" then
				RunView.begin(false, 5, stats, nil, nil, zone, nil, nil, nil, { drive = drive, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled,
					tow = if tail then { id = 11, name = "Me" } else { id = 33, name = "Mika" }, rear = if tail then 33 else nil, pal = if tail then "Mika" else nil })
				mine.Head.Transparency = 1
				go(long, rec, function(q) each() if q > 0.2 and q < 0.25 then PairView.go(1) end end)
				return
			end
			begin(drive, tail) hold = if how == "chase" then 70 else lead
			go(before, false, each)
			if how == "trip" or how == "miss" then hunt(rec, tail) return end
			if how == "leap" then -- друг прыгает на хранителя, пока никто не пойман
				if not table.find(arg, "far") then go(4, false, function(q) each() hold = lead - (lead - 30) * math.min(1, q / 2) end) end -- far: хранитель ещё далеко
				go(0.4, rec, each) print("прыжок", RunView.hop()) go(6, rec, each)
				return
			end
			if how == "chase" then go(1, rec, function(q) each() hold = 70 - 48 * math.min(1, q) end) end
			if how == "catch" or how == "bo" then
				for k = 1, 900 do each() if s.caught or s.lead < 6 and zone == 1 then break end step() if k % 12 == 0 then task.wait() end end
			end
			go(long, rec, each)
		end
		if who == "me" then first = false pass(true, true, false) return tapeOut() end
		if how == "gui" then
			-- shoot.sh pair:trio_1_start_tail_gui[_phone][_ru]: экран третьего, полоска приглашения с кнопкой «+1», ожидание, итог.
			local tail, Dh = (if table.find(arg, "phone") then "_phone" else "") .. (if table.find(arg, "ru") then "_ru" else ""), mod("DuelHud")
			Con.device = function() return if table.find(arg, "phone") then "touch" else "keys" end
			first = false
			begin(false, true) hold = 75 go(9, false, each) shot("trio_ride" .. tail)
			Tube.charge, Tube.count = 7, 7 go(0.4, false, each) shot("trio_low" .. tail) -- подсечка копится, потом заряжена и хранитель рядом
			go(1.6, false, function(q) each() hold = 75 - 41 * math.min(1, q / 1.4) end) Tube.charge, Tube.count = 14, 14 go(0.6, false, each) shot("trio_trip" .. tail)
			RunView.leave() Hud.show(true) root.CFrame = State.campSpawn()
			for _ = 1, 20 do frame(1 / FPS, true) end
			cam.CFrame = CFrame.lookAt(V3(-6, 15, 178), V3(-84, 4, 128))
			Dh.strip(22, "Olaf", "to_ask", 9, function() end, function() end) shot("trio_ask" .. tail, "gui")
			Dh.strip(22, "Olaf", "to_third", 8) shot("trio_wait" .. tail, "gui") Dh.closeStrip()
			Dh.rode({ name = "Olaf", id = 22, distance = 1840, hits = 0, heads = 0, coins = 2350, grabs = 37 }) shot("trio_end" .. tail, "gui")
			return done()
		end
		pass(false, true, false)
		if how == "bo" or how == "catch" then go(6, false, each) task.wait(4) end
		tape, wire = wire, {} RunView.leave() clock, since, called, lane, at, first = 0, 0, false, 0, 0, false
		pass(true, false, who == "tail")
		return tapeOut()
	end
	if what == "rush" then
		-- rush_<мир>_<сани>_<win|lost>[_me][_side]: хранитель бросается на сани. win: друг выбивает три мишени.
		local Foe, Rush = require(game.ReplicatedStorage.Shared.Foe), mod("Rush")
		local win, sent, at = arg[4] == "win", 0, 1050
		driver = table.find(arg, "me") ~= nil
		local function wait_() for k = 1, 3600 do if s.foe then return end feed() step() if k % 12 == 0 then task.wait() end end error("броска нет") end
		local function helps() if win and s.foe and s.foe.rush and sent < 3 and s.foe.t > 2.6 + 1.1 * sent then sent += 1 on["Pair.Help"](2) end end
		begin(true) hold = 62 at = math.max(at, s.d + 500) s.foeId, s.foeAt, s.foeSet = 1, at, false
		wait_() hold = nil s.lead = 62
		local far = if win then 9 else 10
		if side then bared, aside = nil, function()
			local rig = Guard.rig local b = Path3.frame(Guard.d, 0, 0)
			cam.CFrame, cam.FieldOfView = CFrame.lookAt(b * V3(-62, 20, -14), b * V3(0, 12, -6)), 58
		end end
		if driver then go(far, true, function() s.ghost = 3 helps() end) return tapeOut() end
		go(far + 1, false, function() helps() end)
		tape = wire wire = {} RunView.leave() clock = 0
		begin(false) hold = 62 s.foeId, s.foeAt, s.foeSet = 1, at, false
		wait_() hold = nil s.lead = 62
		go(far, true, function()
			feed()
			local rig = Guard.rig
			local spot = rig and Rush.mark(rig, rig:node("Body").Position)
			if win and spot then
				local v = cam.CFrame:PointToObjectSpace(spot) local f = env.view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -v.Z
				PairView.point(Vector2.new(env.view.X / 2 + v.X * f, env.view.Y / 2 - v.Y * f))
				PairView.throw()
			end
		end)
		return tapeOut()
	end
	begin(true) hold = 60
	if not driver then
		go(if what == "wild" then 40 elseif what == "catch" then 14 elseif what == "bo" then 24 else 14, false, trap)
		tape = wire wire = {}
		if what == "bo" or what == "catch" then task.wait(4) end -- окно поимки первого прохода открывается по настоящим часам, за ним итог
		RunView.leave() clock = 0 since, called = 0, false
		begin(false) hold = 60
	end
	go(6.5, false, feed)
	for _, e in wire do if e.name == "Pair.Hit" then on["Pair.Help"](e[1]) end end
	if what == "hop" then
		hold = tonumber(string.match("--ARG", "lead(%d+)") or "60")
		go(1.5, false, feed) hold = nil RunView.hop()
		go(if driver then 4 else 6.4, true, feed)
	elseif what == "shots" then
		if driver then
			go(1.6, true, function(q) if q > 0.2 and q < 0.24 then PairView.thrown(1, 0.1, 0) end end)
		else
			go(3.2, true, function(q) feed() if q > 0.2 then PairView.throw() end end)
		end
	elseif what == "stun" and tidy then
		-- Три снежка в морду, третий сбивает хранителя с шага. До и после ровный бег: в нём ищется стык круга.
		hold = tonumber(string.match("--ARG", "lead(%d+)") or "40")
		local Rush, sent, last = mod("Rush"), 0, 0
		Rush.mark = function(rig) return rig:node("Head").Position, rig.height * 0.25, "Head" end -- мишень всегда на морде
		go(2.5, false, feed)
		go(9, true, function(q)
			feed()
			local rig = Guard.rig
			local spot = rig and Rush.mark(rig, rig:node("Body").Position)
			if not spot then return end
			local v = cam.CFrame:PointToObjectSpace(spot) local f = env.view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -v.Z
			PairView.point(Vector2.new(env.view.X / 2 + v.X * f, env.view.Y / 2 - v.Y * f))
			if q > 2.2 and sent < 3 and q - last > 0.66 then PairView.throw() sent += 1 last = q end
		end)
	elseif what == "stun" then
		for _ = 1, 4 do go(0.75, false, feed) PairView.throw() end
		go(2.4, true, function(q) feed() if q > 0.1 and q < 0.2 then PairView.throw() end end)
	elseif what == "catch" or what == "bo" then
		for k = 1, 900 do feed() trap() if s.caught or s.lead < 6 and zone == 1 then break end step() if k % 12 == 0 then task.wait() end end
		if what == "bo" then go(2.3, false, function() feed() trap() end) end
		go(if what == "bo" then 9 else 3, true, function() feed() trap() end)
	elseif what == "gui" then
		-- shoot.sh pair:gui_1_start[_phone][_ru]: экран пассажира, карточка игрока, приглашение, итог.
		local tail = (if table.find(arg, "phone") then "_phone" else "") .. (if table.find(arg, "ru") then "_ru" else "")
		local Dh, Hits = mod("DuelHud"), mod("Controls")
		Hits.device = function() return if table.find(arg, "phone") then "touch" else "keys" end
		go(0.5, false, feed) shot("pr_ride" .. tail)
		PairView.throw() go(0.5, false, feed) shot("pr_throw" .. tail, "gui")
		RunView.leave() Hud.show(true)
		root.CFrame = State.campSpawn()
		for _ = 1, 20 do frame(1 / FPS, true) end
		cam.CFrame = CFrame.lookAt(V3(-6, 15, 178), V3(-84, 4, 128))
		pal.attrs.Wins = 3
		Dh.card(pal, 22, function() end, function() end) Dh.cardState("ask") shot("pr_card" .. tail) Dh.cardState("wait") shot("pr_wait" .. tail, "gui") Dh.closeCard()
		Dh.invite({ id = 22, name = "Olaf", world = 1, ride = true }, function() end) shot("pr_invite" .. tail, "gui") Dh.closeInvite()
		Dh.rode({ name = "Olaf", id = 22, distance = 1840, hits = 14, heads = 5, coins = 2350 }) shot("pr_end" .. tail)
		return done()
	elseif what == "wild" then
		for k = 1, 1200 do feed() if s.wild then break end step() if k % 12 == 0 then task.wait() end end
		go(3, true, function(q) feed() if q > 0.7 then PairView.throw() end end)
	end
end
return tapeOut()
