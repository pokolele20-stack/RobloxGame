-- Путь новичка по шести шагам на телефоне, настоящий клиент, сервер понарошку. novice:<ru|en>:<часть>[:pc]
-- all: весь путь подряд без склеек, с ходьбой и своим зверем в тренировке, время каждого шага в журнале.
-- Части: start (яйцо, заезд, итог), pet (погладить, верхом к ящику), build (стройка), up (прокачка), end (тренировка, окно), card (переход карточки, каждый второй кадр).
local arg = string.split("--ARG", ":")
local ru, part, pc = arg[1] == "ru", arg[2] or "start", arg[3] == "pc"
local PLOT = tonumber(arg[4] or "") or 1 -- novice:ru:all:phone:2 другая сторона посёлка
env.view = if pc then Vector2.new(1280, 720) else Vector2.new(844, 390)
mod("L10n").locale = if ru then "ru-ru" else "en-us" mod("L10n").pick({})
if not pc then mod("Controls").device = function() return "touch" end end
local Plots, Decor, Yard, Build, Things, Mount, Marks, Rules, Guide, Cargo, Duo = require(Shared.Plots), require(Shared.Decor), mod("Yard"), mod("Build"), mod("YardDecor"), mod("Mount"), require(Shared.Mounts), require(Shared.Yard), mod("Guide"), mod("Cargo"), mod("Duo")
local V3, CF = Vector3.new, CFrame.new
local HIM, WalkS = Rules.name("u2"), require(Shared.Walk)
local now = 1000
Yard.now = function() return now end Mount.now = Yard.now Windows.now = Yard.now mod("Lake").now = Yard.now
-- Кадры идут раз в пятнадцать быстрее настоящих часов: плашка на три секунды висела бы весь путь. Здесь её срок считают кадры.
local timers = {}
mod("Env").later = function(sec, run) table.insert(timers, { now + sec, run }) end
local all = walkPlan(Yard, Yard.now)
local AT = { all = 0, start = 0, card = 0, pet = 2, build = 3, up = 4, ["end"] = 5 }
local from = AT[part]
local pets, t = team({ "snow_markhor:normal:3", "frost_jerboa:normal:40" })
table.remove(t, 2)
if from == 0 then pets.u1 = nil t = {} end
local data = state({ speed = 90, coins = 140, pets = pets, team = t, runs = if from == 0 then 1 else 2, hatched = if from == 0 then 0 else 1, best = 700, settings = {}, nests = if from == 0 then { { egg = "egg_snow", at = os.time() - 5 } } else {} })
data.did = {}
local DID = { { "pet", "ride" }, { "put" }, { "up" }, { "drill" } }
for i = 1, from - 2 do for _, k in DID[i] do data.did[k] = 1 end end
if from >= 2 then data.did.crate = 1 end
State.set(data)
me.FindFirstChild = function() end
me.UserId, me.Parent = 1, true
me.attrs.Plot, me.attrs.Home, me.attrs.Running = PLOT, if from == 0 then nil else "frost_jerboa:normal:1::" .. HIM .. ",snow_markhor:normal:1::" .. Rules.name("u1"), false
me.attrs.Decor, me.attrs.Box, me.attrs.Crate = Decor.pack(Decor.START[1]), if from == 2 or from == 3 then 1 else 0, if from == 2 or from == 3 then true else nil
local function push() local a = me.attrs a.Coins, a.Speed = data.coins, data.speed State.set(data) end
local function did(key) data.did[key] = (data.did[key] or 0) + 1 push() end
-- Сервер понарошку.
local have, list, rev = {}, Decor.unpack(me.attrs.Decor), 0
for _, q in list do have[q.id] = (have[q.id] or 0) + 1 end
answers.Setting = function(key, on) data.settings[key] = on return { ok = true } end
local field, r = Plots.yard(PLOT), nil
local function tick_() return Rules.clock(me.attrs.Yard, now).t end
answers["Yard.Beckon"] = function(uid, yaw)
	local y, p, l = all[me], field:PointToObjectSpace(r.Position), field:VectorToObjectSpace(r.CFrame.LookVector)
	local went = y ~= nil and WalkS.beckon(y.S, Rules.name(uid), p.X, p.Z, yaw or math.atan2(l.X, l.Z), Rules.WAIT, tick_())
	if went then y.fresh = true end
	print(string.format("зов %s в %.1f", tostring(went), now))
	return { ok = true, data = went }
end
answers["Yard.Edit"] = function(q)
	if q.rev == rev then
		if q.op == "buy" or q.op == "put" then
			if q.op == "buy" then have[q.id] = (have[q.id] or 0) + 1 me.attrs.Box -= 1 end
			table.insert(list, { id = q.id, cx = q.cx, cz = q.cz, r = q.r })
			me.attrs.Crate = nil
			data.did.put = 1 push()
		elseif q.op == "move" then list[q.i] = { id = list[q.i].id, cx = q.cx, cz = q.cz, r = q.r } end
		rev += 1
	end
	me.attrs.Decor = Decor.pack(list)
	return { ok = true, data = { rev = rev, L = Decor.pack(list), own = table.clone(have), box = me.attrs.Box } }
end
answers["Tread.Buy"] = function() data.coins -= 500 data.tread += 1 data.rate *= 1.5 did("up") return { ok = true, data = {} } end
answers["Up.Buy"] = function(id) data.coins -= 60 data.up[id] = (data.up[id] or 0) + 1 data.stats = Balance.runStats(data.speed, data.up, Balance.bestSled(data.sleds)) did("up") return { ok = true, data = {} } end
local got
Net.Send = function(name, ...)
	if name == "First.Pet" then did("pet") elseif name == "Yard.Pet" then got = { ... } WalkS.heard(all[me].S, got[2], tick_()) all[me].fresh = true
	elseif name == "Mount.On" then me.attrs.Mount = Marks.write(Marks.key("frost_jerboa", "normal", 2, nil), now, HIM) did("ride")
	elseif name == "Mount.Off" then me.attrs.Mount = nil end
end
-- Тело игрока
local look = Instance.new("HumanoidDescription")
for p, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" } do look[p .. "Color"] = Color3.fromHex(hex) end
local mine = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
local joints = {}
for _, o in mine:GetDescendants() do if o:IsA("AnimationConstraint") then
	local m = Instance.new("Motor6D") m.Name, m.C0, m.C1, m.Part0, m.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent m.Parent = o.Parent o:Destroy()
end end
for _, o in mine:GetDescendants() do if o:IsA("Motor6D") then joints[o] = o.C0 elseif o:IsA("BasePart") then o.Anchored = o.Name == "HumanoidRootPart" end end
local hum r,  hum = mine.HumanoidRootPart, mine:FindFirstChildOfClass("Humanoid")
r.Transparency, mine.Name, mine.Parent = 1, "Me", WS
for _, p in body do p.Transparency = 1 end
char.Parent = nil me.Character = mine root = r
local high = hum.HipHeight + r.Size.Y / 2
local stick = Vector3.zero
Mount.input = function() return stick end
Mount.move = function(_, vx, vz, yaw) r.CFrame = CF(r.Position + V3(vx, 0, vz) / 30) * CFrame.Angles(0, yaw, 0) end
local acts = {} do local real = Ui.button Ui.button = function(p, text, pos, size, color, act, o) local b = real(p, text, pos, size, color, act, o) table.insert(acts, { b, act }) return b end end
Hud.init() Windows.init() Camp.build() Guide.init() Duo.init() Things.init() Yard.init() Build.init() Mount.init()
World.zone(1)
local cam, base = WS.CurrentCamera, Plots.yard(PLOT)
cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
local back, film, frames = V3(0, 0, 1), false, 0
local plain = shot
local function stand(at, to) r.CFrame = CFrame.lookAt(V3(at.X, 0.5 + high, at.Z), V3(to.X, 0.5 + high, to.Z)) end
local Drill, DrillView, drillHud, beat = mod("Drill"), mod("DrillHud"), nil, nil
Drill.beat = function() beat = coroutine.running() return coroutine.yield() end
do local real = DrillView.begin DrillView.begin = function(...) drillHud = real(...) local h, was = drillHud, drillHud.result h.result = function(e, r) e.over = true return was(e, r) end return h end end
local function one()
	now += 1 / 30
	for i = #timers, 1, -1 do if now >= timers[i][1] then table.remove(timers, i)[2]() end end
	if Hud.training then -- лагерь спит, кадр ведёт тренировка
		local c = beat beat = nil
		if c then task.spawn(c, 1 / 30) else task.wait() end
		World.update(1 / 30) mod("Fx").update(1 / 30) Rig.flush()
		return
	end
	Mount.drive(1 / 30)
	for m in joints do m.Transform = CFrame.identity end
	Mount.pose(1 / 30)
	frame(1 / 30, true) Yard.tick(1 / 30) Things.update(1 / 30, true) Build.update(1 / 30) Mount.update(1 / 30) mod("Fx").update(1 / 30) Rig.flush()
	Windows.update() Guide.update(1 / 30) Duo.update(1 / 30)
	for m, c0 in joints do m.C0 = c0 * m.Transform end
	if cam.CameraType == Enum.CameraType.Custom then
		local see = r.Position + V3(0, 1.5, 0) + hum.CameraOffset
		cam.CFrame = CFrame.lookAt(see + back.Unit * 13 + V3(0, 5, 0), see)
		cam.Focus = CF(see)
	end
	frames += 1
end
local function go(sec) for _ = 1, math.floor(sec * 30 + 0.5) do one() if frames % 8 == 0 then task.wait() end end end
local no = 0
local function pic(name, what) no += 1 drawSigns() plain(string.format("nov_%s_%s%02d_%s", arg[1], part, no, name), what) end
local function named(name, near) for i = #acts, 1, -1 do local f = acts[i][1].frame if f.Name == name and f:IsDescendantOf(near or gui) then return f, acts[i][2] end end error("нет кнопки " .. name) end
local function labeled(text) for i = #acts, 1, -1 do local b = acts[i][1] if b.frame:IsDescendantOf(gui) and b.label.Text == text then return b.frame, acts[i][2] end end error("нет кнопки " .. text) end
local L = mod("L10n")
local gate = (base * CF(4, 0, 6)).Position
local deep = (base * CF(0, 0, 50)).Position
back = base:VectorToWorldSpace(V3(0.25, 0, -1))

-- Идёт пешком, как игрок: 16 шагов в секунду, камера сзади.
local function walk(to, near)
	for _ = 1, 30 * 20 do
		local way = (to - r.Position) * V3(1, 0, 1)
		if way.Magnitude < (near or 3) then break end
		back = back:Lerp(-way.Unit, 0.05)
		stand(r.Position + way.Unit * math.min(way.Magnitude, 16 / 30), to) one()
	end
end
local parts, chain = {}, part == "all"
function parts.card() -- печать и смена шага
	stand(State.campSpawn().Position, Plots.nest(PLOT, 1).Position)
	back = (r.Position - Plots.nest(PLOT, 1).Position) * V3(1, 0, 1)
	go(2)
	data.hatched, data.nests = 1, {} push()
	for i = 1, 26 do one() one() pic("s", "gui") end
end
function parts.start()
	stand(State.campSpawn().Position, Plots.nest(PLOT, 1).Position)
	back = (r.Position - Plots.nest(PLOT, 1).Position) * V3(1, 0, 1)
	go(2.5) pic("egg")
	parts.hatch()
end
function parts.hatch()
	data.hatched, data.nests = 1, {} data.pets.u1 = { s = "snow_markhor", m = "normal", x = 0 } data.team = { "u1" } me.attrs.Team = "snow_markhor:normal:1" push()
	go(0.5) pic("done") go(2) pic("ride")
	data.runs = 2 data.did.crate = 1 me.attrs.Crate, me.attrs.Box = true, 1 push()
	Hud.result({ coins = 86, eggs = { "egg_snow" }, distance = 1240, best = true, wild = {}, lost = 0, box = true }, { d = 1240, zone = 1 }) go(0.5) pic("result")
	select(2, labeled(L.t("camp")))() go(0.9) pic("back")
end
function parts.pet()
	if not chain then stand(gate, deep) go(3) end
	for _ = 1, 300 do if Yard.all[me] and Yard.all[me].by[HIM] then break end one() end
	if chain then go(1.2) pic('arrow') walk((base * CF(3, 0, -4)).Position, 2) walk((base * CF(3, 0, 15)).Position, 2) end
	local pet = Yard.all[me].by[HIM]
	local function near() local at = pet.at.Position stand(at + back.Unit * 6, at) end
	local function waits() local a = WalkS.doing(pet.track, pet.c) return a and a.act == "wait" end
	for i = 1, 30 * 14 do one() if i % 45 == 20 and not waits() and (not chain or no < 8) then pic("come") end if waits() and i > 60 then break end end
	local function side_() -- на сколько градусов зверь в стороне от взгляда игрока и от взгляда камеры, и далеко ли
		local w = (pet.at.Position - r.Position) * V3(1, 0, 1)
		local function off(v) v = (v * V3(1, 0, 1)).Unit return math.floor(math.deg(math.acos(math.clamp(v:Dot(w.Unit), -1, 1)))) end
		return string.format("от взгляда %d, от камеры %d, далеко %.1f", off(r.CFrame.LookVector), off(-back), w.Magnitude)
	end
	go(0.6) print("сидит", waits(), side_()) pic("call")
	got = nil Yard.pet(me, pet.role)
	local y = Yard.all[me]
	if got then me.attrs.Yard = y.stop.mark end
	for i = 1, 30 * 14 do
		one()
		if i % 45 == 40 and (chain and i < 90 or no < 5) then pic("stroke") end
		if not Yard.busy() then break end
	end
	local held = Rules.clock(me.attrs.Yard, now).stop
	if held then me.attrs.Yard = Rules.go(held, now) y.stop = nil end
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
	go(0.5) pic("petted")
	go(0.8) pic("stamp") go(1.7) pic("mount")
	for i = 1, 300 do if waits() then break end one() end go(0.5) pic("ready")
	print("сидит", waits(), side_()) Yard.ride("u2") go(1.2) pic("hop") go(2.6) pic("seat")
	local goal = Cargo.spot(PLOT).Position
	for i = 1, 30 * 30 do
		local way = (goal - r.Position) * V3(1, 0, 1)
		if me.attrs.Mount == nil or way.Magnitude < 4 then break end
		stick = if Mount.all[me] and Mount.all[me].phase == "ride" and way.Magnitude > 16 then way.Unit else Vector3.zero
		back = back:Lerp(-way.Unit, 0.06)
		one()
		if i % 30 == 15 and way.Magnitude > 16 and (not chain or i < 60) then pic("run") end
	end
	stick = Vector3.zero go(0.6) pic("off") go(2) pic("next") go(1.2) pic("build")
end
function parts.build()
	if not chain then stand(Cargo.spot(PLOT).Position + back.Unit * 9, Cargo.spot(PLOT).Position) go(3) end
	pic("open")
	Hud.build_() go(3.6) pic("take")
	local function finger(name) local f = named(name) return f.AbsolutePosition + f.AbsoluteSize / 2 end
	local ids = {} for i, a in acts do if a[1].frame.Name == "box" then ids.box = true end end
	local from = finger("box") - gui.Build.AbsolutePosition
	local to = Vector2.new(env.view.X * 0.62, env.view.Y * 0.62)
	Build.press("f", from, true, false) go(0.15)
	for i = 1, 18 do Build.drag("f", from:Lerp(to, i / 18)) one() end
	pic("drag") Build.release("f") go(0.9) pic("put") go(0.7) pic("crate") go(1)
	select(2, named("check"))() go(1.2) pic("exit")
	select(2, named("cross"))() go(1.3) pic("after") go(1.6) pic("stamp") go(1.5) pic("word") go(4) pic("next")
end
function parts.up()
	if not chain then stand(gate, deep) go(2.5) end
	pic("menu")
	Windows.open("upgrades") go(0.5) pic("window")
	local lead = Hud.leadButton
	for i = #acts, 1, -1 do if acts[i][1].frame == lead then acts[i][2]() break end end
	for i = 1, 12 do one() one() one() if not chain or i == 3 then pic("bought") end end go(0.5) pic("why") go(2) pic("gone") go(1.2) pic("train")
end
function parts.finish()
	stand(gate, deep)
	go(2.5) pic("train")
	did("drill") go(0.7) pic("stamp") go(0.6) pic("moments")
end

function parts.all()
	local id, since = nil, now
	local step = Guide.show
	local place
	Guide.show = function(what, at, ...) place = at if what ~= id then print(string.format("%-8s %5.1f с", tostring(id), now - since), tostring(Hud.taught), data.did.put, me.attrs.Crate, no) id, since = what, now end return step(what, at, ...) end
	stand(State.campSpawn().Position, Plots.nest(PLOT, 1).Position)
	back = (r.Position - Plots.nest(PLOT, 1).Position) * V3(1, 0, 1)
	go(1.5) pic("egg") walk(Plots.nest(PLOT, 1).Position, 9) go(0.4)
	parts.hatch()
	me.attrs.Home = "frost_jerboa:normal:1::" .. HIM .. ",snow_markhor:normal:1::" .. Rules.name("u1")
	back = r.Position - gate
	parts.pet() parts.build() parts.up()
	pic("go") walk((base * CF(0, 0, 76)).Position, 4) walk(place, 13) go(0.5) pic("mill")
	answers["Drill.Start"] = function(uid) local p = data.pets[uid] return { ok = true, data = { uid = uid, seed = 7, s = p.s, m = p.m, x = p.x, best = 0 } } end
	local x, meters = data.pets.u1.x, 0
	local boards = require(Shared.Drill).boards(7)
	answers["Drill.Pull"] = function(n, board) local mult = n + (if board > 0 then require(Shared.Drill).mult(0) else 0) x += mult * require(Shared.Drill).xp(1) meters += mult return { ok = true, data = { x = x, meters = meters } } end
	answers["Drill.Stop"] = function() data.pets.u1.x, data.pets.u1.t = x, 1 did("drill") return { ok = true, data = { meters = math.floor(meters), best = 0, flag = false, x = x } } end
	local from = now
	task.spawn(Drill.start, "u1")
	local shown = 0
	for i = 1, 30 * 70 do
		one()
		if not Hud.training then break end
		if drillHud then
			if i % 9 == 0 then Drill.touch(Vector2.new(env.view.X / 2, env.view.Y * 0.6)) end
			for _, b in drillHud.boards do
				if b.state == "hang" and b.age > 0.55 then
					if shown % 2 == 0 then pic("sign") end shown += 1
					local p = b.f.AbsolutePosition + b.f.AbsoluteSize / 2
					Drill.touch(p - drillHud.back.AbsolutePosition) break
				end
			end
			if i == 60 or i == 130 then pic("drill") end
			if drillHud.over then drillHud.over = nil for _ = 1, 45 do one() end pic("result") drillHud.choice = "camp" end
		end
	end
	print(string.format("тренировка %.1f с", now - from))
	go(0.6) pic("camp") go(1.2) pic("stamp") go(1.5) pic("moments") go(2) pic("moments") go(4) pic("moments")
	print(string.format("%-8s %5.1f с", tostring(id), now - since), tostring(Hud.taught), data.did.put, me.attrs.Crate, no)
end
;(parts[if part == "end" then "finish" else part])()
return zipped()
