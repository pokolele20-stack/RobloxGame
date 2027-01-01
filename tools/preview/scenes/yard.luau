-- Двор, настоящий код Yard внутри лагеря: SCENE=yard strip.sh wide_10_20 (вид, с какой секунды дня, по какую), pet_chief (поглаживание целиком, камера игры). _hz24, _hz60 другая частота.
local arg = "--ARG"
local view, one, two = string.match(arg, "^(%a+)_(%w+)_?(%d*)")
local hz = tonumber(string.match(arg, "hz(%d+)") or "") or 30
local Yard, Rules, Plots, Cuddle = mod("Yard"), require(Shared.Yard), require(Shared.Plots), mod("Cuddle")
local V3 = Vector3.new
_G.Near = 130
env.view = Vector2.new(1500, 700)
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
local now = 0
do -- физики в записи нет: корень ведём сами, ноги ставит походка игры
	local Lake, Walk, Gait = mod("Lake"), mod("Walk"), mod("Gait")
	local one, vel = nil, V3()
	local joints, led = {}, false
	-- Походка пишет Transform, а в запись идут места деталей: на кадр поворот ложится в сам шарнир, перед следующим шагом снимается.
	for _, o in real:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local m = Instance.new("Motor6D")
			m.Name, m.C0, m.C1, m.Part0, m.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
			m.Parent = o.Parent o:Destroy()
		end
	end
	for _, o in real:GetDescendants() do if o:IsA("Motor6D") then joints[o] = o.C0 end end
	_G.Bare = function() for m, c0 in joints do m.C0 = c0 end led = false end
	_G.Posed = function(dt) -- никто не ведёт: стоит и переминается своей стойкой, как в игре
		if not led and one then vel = vel:Lerp(V3(), 1 - math.exp(-dt * 16)) local at = one.g and real.HumanoidRootPart.CFrame Walk.put(one.parts, Gait.step(one.g, dt, at, vel, at.Y - one.body.stand, nil), 1) end
		for m, c0 in joints do m.C0 = c0 * m.Transform end
	end
	Lake.input = function() return V3() end
	Lake.move = function(o, vx, vz, yaw)
		one = one or assert(Walk.measure(real))
		led = true
		local h = 1 / hz / 2
		for _ = 1, 2 do
			vel = vel:Lerp(V3(vx, 0, vz), 1 - math.exp(-h * 16))
			local at = CFrame.new(o.root.Position + vel * h) * CFrame.Angles(0, yaw, 0)
			o.root.CFrame = at
			Walk.put(one.parts, Gait.step(one.g, h, at, vel, at.Y - one.body.stand, nil), 1)
		end
	end
end
Yard.now = function() return now end
-- _d2: готовый двор номер 2 (0 пусто, 4 случайный густой), _s5: другой случай
local Decor, Things = require(Shared.Decor), mod("YardDecor")
local field = tonumber(string.match(arg, "_d(%d)") or "") or 2
local seed = tonumber(string.match(arg, "_s(%d+)") or "") or 7
local plans = walkPlan(Yard, function() return now end, seed)
local function at(clock) now = 1000 + clock end
if view == "pet" then at(3) else at((tonumber(one) or 0) - 1.2) end
local level = tonumber(string.match(arg, "_l(%d)") or "") or 2
if string.find(arg, "_five") then pets, t = team({ "sun_lion:normal:60", "snow_markhor:normal:40", "leaf_pangolin:normal:30", "frost_narwhal:normal:40", "grove_tortoise:normal:30" }) end
local BEST, REB = ({ 0, 40000, 4e6 })[level], ({ 0, 1, 4 })[level]
local who = string.match(arg, "_t([%a%-]+)") -- _tsnow-markhor: в упряжке только он, по нему и прогулка. _solo: во дворе больше никого
local pets, t = team(if who then { `{string.gsub(who, "-", "_")}:normal:{string.match(arg, "_a(%d+)") or 20}` } else { "sun_lion:normal:600", "snow_markhor:normal:80" })
State.set(state({ speed = 9e6, best = BEST, rebirths = REB, pets = pets, team = t, tread = 4, runs = 20, hatched = 20, settings = { mill = true } }))
me.attrs.Best, me.attrs.Rebirths, me.attrs.Home = BEST, REB, "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10"
if string.find(arg, "_solo") then me.attrs.Home = "" end
local others = string.match(arg, "_g(%w+)") -- _gNM: во дворе живут другие, по букве на вид
if others then
	local names = { t = "prism_ceratops", b = "shatter_bull", c = "hoop_cobra", N = "frost_narwhal", M = "frost_mammoth", K = "snow_markhor", P = "leaf_pangolin", T = "grove_tortoise", S = "spirit_stag", J = "frost_jerboa", W = "storm_wolf", B = "moss_shoebill", L = "sun_lion", D = "night_panther", Q = "celestial_qilin", A = "dune_ammit", U = "candy_baku", Y = "yeti_king", R = "lava_babirusa", E = "ember_tarsier", O = "sand_moloch", I = "crystal_dimetrodon", V = "void_tarasque", H = "magma_therizino", C = "dune_secretary", Z = "shroom_armadillo", X = "phoenix", G = "nebula_quetzal", F = "inferno_dragon", ["1"] = "toxic_hydra", ["2"] = "astral_leviathan", ["3"] = "prism_mantis", ["4"] = "star_anomalocaris", ["5"] = "crystal_nautilus", ["6"] = "candy_glaucus", ["7"] = "candy_hippocampus", ["8"] = "candy_kraken", ["9"] = "toxic_angler", ["0"] = "moon_moth", a = "crystal_dragon" }
	me.attrs.Home = string.gsub(others, "%w", function(c) return names[c] .. `:normal:{string.match(arg, "_m(%d+)") or 10},` end) -- _m20: все двадцатого уровня
end
local road = view == "back" or view == "dash" -- back_<eye|side>: упряжка вернулась и бежит домой, dash_: срывается из двора в заезд. _gWKJ: кто в упряжке, _n2: чей крупный план, _p2: план участка
if road then
	local letter = string.match(arg, "_g(%u%w*)") or "WKJLT"
	local names = { N = "frost_narwhal", M = "frost_mammoth", K = "snow_markhor", P = "leaf_pangolin", T = "grove_tortoise", S = "spirit_stag", J = "frost_jerboa", W = "storm_wolf", B = "moss_shoebill", L = "sun_lion", D = "crystal_dragon", Y = "yeti_king", R = "dune_secretary", F = "phoenix", H = "toxic_hydra", V = "void_tarasque", C = "crystal_nautilus", A = "candy_kraken", E = "astral_leviathan", U = "hoop_cobra" }
	local list, home, crew = {}, {}, {}
	for c in string.gmatch(letter, ".") do list[#list + 1] = names[c] .. ":normal:20" end
	pets, t = team(list)
	for _, u in t do home[#home + 1] = `{pets[u].s}:normal:10::{Rules.name(u)}` crew[#crew + 1] = Rules.name(u) end
	State.set(state({ speed = 9e6, best = BEST, rebirths = REB, pets = pets, team = t, tread = 4, runs = 20, hatched = 20, sled = "sled_husky", settings = { mill = true } }))
	me.attrs.Home, me.attrs.Team, me.attrs.Sled, _G.Crew = table.concat(home, ","), table.concat(list, ","), "sled_husky", crew
end
me.UserId = 1
local mill = view == "mill" -- mill_call_gWKJ: первый из них зовут на общую дорожку, вид игры. mill_self: бежит размяться сам, mill_off: сходит после тренировки. _side: камера сбоку от зверя, _m20: уровень
if mill then
	local i = 0
	me.attrs.Home = string.gsub(me.attrs.Home, "([%w_]+:normal:%d+),", function(c) i += 1 return `{c}::{Rules.name("u" .. i)},` end)
	me.attrs.Tread = 7
	_G.Lead = Rules.name("u1")
end
local function thick() local r, list = Random.new(seed), {} for _ = 1, 400 do if #list < 40 then local t = { id = Decor.order[r:NextInteger(1, #Decor.order)], cx = r:NextInteger(0, 17), cz = r:NextInteger(0, 27), r = r:NextInteger(0, 3) } if Decor.free(list, t) then table.insert(list, t) end end end return Decor.pack(list) end
me.attrs.Decor = if field == 0 then "" elseif field == 4 then thick() else Decor.pack(Decor.START[field])
local hero = me -- _next: всё то же у соседа на участке 2, мы смотрим
if mill and string.find(arg, "_next") then
	hero = person("Mia", { Plot = 2, Team = "", Home = me.attrs.Home, Decor = me.attrs.Decor, Tread = 7, Rebirths = REB, Best = BEST })
	table.insert(env.players, hero)
end
World.init() Hud.init() Windows.init() Camp.build() Things.init() Yard.init()
World.zone(1)
char:Destroy()
real.Name = "Me" real.Parent = WS me.Character = real
local base = Plots.yard(if hero == me then 1 else 2)
real:PivotTo(base * CFrame.new(if view == "chase" then -12 else 3, 3.4, 6) * CFrame.Angles(0, math.pi, 0))
real.HumanoidRootPart.Anchored = true
local cam = WS.CurrentCamera
local VIEW = { roof = { V3(70, 78, 24), V3(0, 0, 82), 62 }, deep = { V3(3, 7, 30), V3(-2, 2.5, 90), 70 }, mat = { V3(-14, 9, 128), V3(4, 3, 158), 70 }, far = { V3(6, 15, -42), V3(-2, 5, 52), 60 }, eye = { V3(1.5, 6.5, 1), V3(-3, 5.2, 54), 74 }, over = { V3(30, 27, 12), V3(-7, 0, 59), 72 }, air = { V3(4, 30, -16), V3(-2, 0, 46), 66 }, stop = { V3(1, 10, -2), V3(1, 3.5, 36), 60 }, wide = { V3(8, 17, 11), V3(-3, 2.5, 52), 72 }, fire = { V3(-6, 8, 15), V3(12, 5, 44), 55 }, hill = { V3(-2, 7, 44), V3(18, 9, 80), 58 }, jump = { V3(-24, 13, 36), V3(4, 6, -16), 68 }, trip = { V3(-6, 9, 19), V3(18, 4, 54), 64 }, side = { V3(33, 11, 18), V3(-6, 4, 44), 60 }, top = { V3(0, 95, 53), V3(0, 0, 54), 50 }, gate = { V3(3, 9.5, -6), V3(0, 6, 36), 70 } }
local ready = false
local function lens()
	if view == "pet" and ready then return end
	if road then
		local y = Yard.all[me]
		local pet = y and (y.by[_G.Crew[tonumber(string.match(arg, "_n(%d)") or "") or 1]] or _G.Him)
		_G.Him = pet or _G.Him
		cam.CameraType = Enum.CameraType.Scriptable
		if one == "side" and pet and pet.c > -1e8 then
			local p, h = base:PointToObjectSpace(pet.at.Position), math.max(pet.rig.height, pet.rig.size.Z)
			_G.Eye = if _G.Eye then _G.Eye:Lerp(p, 0.22) else p
			local r = base:VectorToObjectSpace(pet.at.RightVector) * (if string.find(arg, "_left") then -1 else 1)
			_G.Side = if _G.Side then _G.Side:Lerp(r, 0.07) else r
			local o = _G.Eye + V3(0, 0.45 * pet.rig.height - 0.2 * p.Y, 0)
			cam.CFrame, cam.FieldOfView = base * CFrame.lookAt(o + (_G.Side :: Vector3).Unit * 2 * h + V3(0, 0.25 * h, 0), o), 45
		elseif string.find(arg, "_far") then
			cam.CFrame, cam.FieldOfView = base * CFrame.lookAt(V3(-62, 9, 6), V3(0, 2, 2)), 50
		elseif view == "dash" then
			cam.CFrame, cam.FieldOfView = base * CFrame.lookAt(V3(14, 11, -24), V3(-2, 3, 30)), 70
		else
			local at = real:GetPivot()
			cam.CFrame, cam.FieldOfView = CFrame.lookAt(at * V3(0, 7, 15), at * V3(0, 1, -12)), 70
		end
		return
	end
	if mill and _G.Shot then
		local pet = Yard.all[hero].run or Yard.all[hero].by[_G.Lead]
		cam.CameraType = Enum.CameraType.Scriptable
		if string.find(arg, "_side") and pet and pet.c > -1e8 then
			local p, h = base:PointToObjectSpace(pet.at.Position), math.max(pet.rig.height, pet.rig.size.Z * 0.9)
			_G.Eye = if _G.Eye then _G.Eye:Lerp(p, 0.3) else p
			local r = base:VectorToObjectSpace(pet.at.RightVector) * (if string.find(arg, "_left") then -1 else 1)
			_G.Side = if _G.Side then _G.Side:Lerp(r, 0.1) else r
			local o = _G.Eye + V3(0, 0.45 * pet.rig.height, 0)
			cam.CFrame, cam.FieldOfView = base * CFrame.lookAt(o + (_G.Side :: Vector3).Unit * 2.1 * h + V3(0, 0.35 * h, 0), o), 45
		else
			cam.CFrame, cam.FieldOfView = _G.Shot, _G.Fov
		end
		return
	end
	local v = VIEW[view] or VIEW.wide
	local guest = Yard.all[me] and Yard.all[me].by.visit
	if view == "chase" and guest then -- камера сбоку от гостя из упряжки
		local p = base:PointToObjectSpace(guest.at.Position)
		_G.Eye = if _G.Eye then _G.Eye:Lerp(p, 0.12) else p
		v = { _G.Eye + V3(-15, 7, 13), _G.Eye + V3(0, 3.5, 0), 52 }
	end
	local beast = Yard.all[me] and Yard.all[me].by[view]
	if (view == "call" or view == "come") and Yard.all[me] then beast = Yard.all[me].pets[1] end -- call_go_gJ: зов, come_road_gJ: приход с дороги, с настила (deck), от гнёзд (nest)
	if beast and view == "come" then -- камера ждёт у ограды сбоку
		local x = (Yard.all[me].tracks[1] or beast.track).x
		local z = if one == "deck" then 128 else 2
		cam.CameraType = Enum.CameraType.Scriptable
		local h = beast.rig.height
		cam.CFrame, cam.FieldOfView = CFrame.lookAt((base * CFrame.new(x + 7 + 3.2 * h, 2 + 0.8 * h, z + (if one == "deck" then -6 else 4))).Position, (base * CFrame.new(x, 0.5 * h + 1.5, z + (if one == "deck" then -4 else 2))).Position), 60
		return
	end
	if beast then -- chief_10_20, guard_, imp_: камера сбоку, едет за зверем
		local p, h = base:PointToObjectSpace(beast.at.Position), beast.rig.height
		_G.Eye = if _G.Eye then _G.Eye:Lerp(p, 0.15) else p
		local r = base:VectorToObjectSpace(beast.at.RightVector) * (if string.find(arg, "_left") then -1 else 1)
		_G.Side = if _G.Side then _G.Side:Lerp(r, 0.05) else r
		v = { _G.Eye + _G.Side.Unit * 2.1 * h + V3(0, 0.6 * h, 0), _G.Eye + V3(0, 0.42 * h, 0), 55 }
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame, cam.FieldOfView = CFrame.lookAt((base * CFrame.new(v[1])).Position, (base * CFrame.new(v[2])).Position), v[3]
end
local function step(dt)
	now += dt tapeClock += dt
	_G.Bare()
	World.update(dt) lens() Camp.update(dt, true) Things.update(dt, true) Yard.tick(dt) lens() FxRec.update(dt) Rig.flush()
	_G.Posed(dt)
end
lens()
do -- дальнего в кадре не видно, а запись перебирает всё на каждом кадре
	local mid = (base * CFrame.new(0, 0, if road then 0 elseif mill then 112 else 40)).Position
	Camp.update(1 / 30, true) Rig.flush()
	for _, p in Rig.root:GetDescendants() do
		if p:IsA("BasePart") and p.Anchored and ((p.Position - mid) * V3(1, 0, 1)).Magnitude - math.max(p.Size.X, p.Size.Z) / 2 > 75 and not p:FindFirstAncestor("Yards") and not (p:FindFirstAncestorWhichIsA("Model") and p:FindFirstAncestorWhichIsA("Model"):GetAttribute("Skin")) then p:Destroy() end
	end
end
for _ = 1, 36 do step(1 / 30) end -- достроился
ready = true
_G.Mark = function(f)
	local y = Yard.all[hero]
	f.p = { t = now, pets = {} }
	for _, pet in y.pets do
		local k = {} for _, n in pet.rig.nodes do local w = { n.world:GetComponents() } for i = 1, 12 do w[i] = math.floor(w[i] * 1e4 + 0.5) / 1e4 end k[n.name] = w end
		f.p.pets[pet.role] = { k, pet.c, if pet.hold then 1 else 0, pet.busy }
	end
	local b = { base:GetComponents() } f.p.base = b
	local s = y.scene
	local parts = {}
	for _, o in (if s and s.double then s.double.model else real):GetChildren() do if o:IsA("BasePart") then local w = { o.CFrame:GetComponents() } for i = 1, 12 do w[i] = math.floor(w[i] * 1e4 + 0.5) / 1e4 end parts[o.Name] = w end end
	f.p.man = parts
end
local STEP = 1 / hz
if mill then
	local Mill = mod("YardMill")
	local unit = Mill.get(hero)
	local s = string.match(hero.attrs.Home, "^([%w_]+)")
	_G.Shot, _G.Fov = Mill.shot(unit, s, require(Shared.PetData).bulk(s, tonumber(string.match(arg, "_m(%d+)")) or 10), env.view)
	print("дорожка", s, unit.deck.k, unit.deck.x, unit.deck.z)
	local function film(sec) for _ = 1, sec * hz do step(STEP) snap() end end
	local function say(what) local pet = Yard.all[hero].run print(what, now - 1000, if pet then string.format("до полотна %.2f", pet.jog.on - pet.c - pet.jog.cut) else "никого") end
	real:PivotTo(CFrame.lookAt(Mill.coach(unit), unit.at.Position * V3(1, 0, 1) + V3(0, Mill.coach(unit).Y, 0)))
	if one == "off" then
		Yard.trained("u1")
		hero.attrs.Jog = _G.Lead
		for _ = 1, 6 do step(1 / 30) end
		film(0.5)
		hero.attrs.Jog = nil say("отпущен")
		film(tonumber(string.match(arg, "_l(%d+)")) or 6)
	else
		if one == "call" then Yard.train("u1") end
		hero.attrs.Jog = _G.Lead
		step(STEP) say("зовут")
		for _ = 1, 20 * hz do -- сам он идёт пешком: съёмка с подхода к дорожке
			local pet = Yard.all[hero].run
			if one == "call" or pet and pet.jog.on - pet.c - pet.jog.cut < 2.6 then break end
			step(STEP)
		end
		snap()
		for _ = 1, 4 do film((tonumber(string.match(arg, "_l(%d+)")) or 4) / 4) say("бежит") end
	end
	return tapeOut()
elseif road then
	local WalkS, y = require(Shared.Walk), plans[me]
	local sec = tonumber(string.match(arg, "_l(%d+)") or "") or 7
	-- _num: без записи, одни числа: ближе всего двое подошли друг к другу, как высоко взлетал, сколько стопа ушла в землю
	local KerbN, near, top, sunk = require(Shared.Kerb), {}, {}, {}
	local num = string.find(arg, "_num") ~= nil
	_G.DoorSay = true
	local function gauge()
		local list = {}
		for _, pet in Yard.all[me].pets do
			if pet.c > -1e8 then
				local at = base:ToObjectSpace(pet.at)
				table.insert(list, { pet, at.X, at.Z, math.atan2(-at.LookVector.X, -at.LookVector.Z), at.Y - Rules.FLOOR })
				top[pet.s] = math.max(top[pet.s] or 0, at.Y - Rules.FLOOR)
			end
		end
		for i, a in list do for j = i + 1, #list do
			local b = list[j]
			if a[1].ride or b[1].ride then
				local deep = KerbN.clash(a[1].track.body, a[2], a[3], a[4], b[1].track.body, b[2], b[3], b[4])
				local key = a[1].s < b[1].s and a[1].s .. "+" .. b[1].s or b[1].s .. "+" .. a[1].s
				if deep > (near[key] or { -99 })[1] then near[key] = { deep, now, a[2] // 1, a[3] // 1 } end
			end
		end end
	end
	local function told()
		for key, v in near do if v[1] > -1 then print(string.format("просвет %s %.2f на %.2f у %d %d", key, -v[1], v[2] - 1000, v[3], v[4])) end end
		for key, v in top do print("высота", key, string.format("%.2f", v)) end
	end
	if view == "back" and string.find(arg, "_road") then -- _road: чужой двор, мы рядом на дороге. Хозяин уехал и вернулся, звери всё это время дома, саней нет
		Yard.all[me].mine = false me.attrs.Running = true y.fresh = true
		real:PivotTo(CFrame.lookAt((base * CFrame.new(-6, 4.35, -32)).Position, (base * CFrame.new(-2, 4, 0)).Position))
		for i = 1, hz * sec do
			if i == hz * sec // 2 then me.attrs.Running = nil end
			step(STEP) snap()
			if i % hz == 0 then print(string.format("%.1f", now - 1000), "саней", Yard.all[me].stall ~= nil, "зверей", #Yard.all[me].pets) end
		end
		return tapeOut()
	end
	if view == "back" then
		if string.find(arg, "_far") then Yard.all[me].mine = false end
		y.S.pets = {} y.fresh = true
		for _ = 1, 6 do step(1 / 30) end
		me.attrs.Parked = table.concat(_G.Crew, ",")
		_G.Free = true
		real:PivotTo(if one == "side" then base * CFrame.new(-60, 3, -40) else Yard.stand())
		-- Сервер: ответил через 0,2 с после просьбы, план пришёл ещё через 0,35.
		local KerbS, freed, planned = require(Shared.Kerb), nil, false
		local body, crew = {}, {}
		for _, one in Rules.home(me.attrs.Home) do body[one.role] = { role = one.role, body = WalkS.body(one.s), one = one } end
		for _, role in _G.Crew do table.insert(crew, body[role]) end
		table.sort(crew, function(a, b) return KerbS.before(a.body, b.body, a.role < b.role) end)
		local names = {} for _, c in crew do table.insert(names, c.role) end
		me.attrs.Parked = table.concat(names, ",")
		for i = 1, hz * sec do
			local s = Yard.all[me].stall
			if s and s.age > 1.6 and not freed then
				freed = now me.attrs.Parked = nil
			end
			if freed and not planned and now > freed + 0.35 then
				planned = true
				for n, role in KerbS.order(crew) do
					print("дом", role, WalkS.add(y.S, body[role].one, nil, { x = (KerbS.seat(n, #crew, body[role].body)), z = select(2, KerbS.seat(n, #crew, body[role].body)), n = WalkS.DOOR.road, hold = KerbS.calm(#crew), wait = 0, reach = function(b, x, z) return KerbS.need(WalkS.DOOR.road, b, x, z, n) end }, now))
				end
				y.fresh = true
				for _, a in y.S.pets do print(string.format("место %s %s x %.1f z %.1f w %.2f с %.2f дальше %.2f R %.1f", a.role, a.s, a.x, a.z, a.w, a.from - now, a.next - now, a.body.R)) end
			end
			step(STEP) gauge() if not num then snap() end
			if i % hz == 0 then local q = Yard.all[me].stall print(string.format("%.1f", now - 1000), "сани", q and string.format("занос %s ушли %s", tostring(q.drift ~= nil), tostring(q.go ~= nil)), "зверей", #Yard.all[me].pets) end
		end
		told()
	else
		-- _far: так это видит сосед, со своего двора. _no: сервер отказал через 0,5 с
		if string.find(arg, "_far") then Yard.all[me].mine = false me.attrs.Running = true y.S.pets = {} y.fresh = true else Yard.dash(true) end
		for i = 1, hz * sec do if string.find(arg, "_no") and i == hz // 2 then Yard.dash(false) end task.wait() step(STEP) gauge() if not num then snap() end end
		told()
		for _, pet in Yard.all[me].pets do print(pet.s, pet.gone, pet.till and pet.till - pet.c) end
	end
	return if num then "" else tapeOut()
end
if view == "call" then
	local WalkS, y, pet = require(Shared.Walk), plans[me], Yard.all[me].pets[1]
	local hand = V3(tonumber(string.match(arg, "_x(%-?%d+)") or "") or 3, 0, tonumber(string.match(arg, "_z(%d+)") or "") or 14)
	local p = base:PointToObjectSpace(pet.at.Position)
	real:PivotTo(CFrame.lookAt((base * CFrame.new(hand.X, 3.4, hand.Z)).Position, (base * CFrame.new(p.X, 3.4, p.Z)).Position))
	local way = hand - V3(p.X, 0, p.Z)
	local went = WalkS.beckon(y.S, pet.role, hand.X, hand.Z, math.atan2(-way.X, -way.Z) + math.pi, 25, now)
	y.fresh = true
	print("побежал", went, pet.s, p)
	local sat, n = 0, 0
	while sat < 7 and n < hz * 16 do n += 1 step(STEP) snap() local a = WalkS.doing(pet.track, pet.c) sat += if a and a.act == "wait" then STEP else 0 end
	print("сидит", sat, n / hz)
	return tapeOut()
elseif view == "come" then
	local WalkS, y = require(Shared.Walk), plans[me]
	local pet = Yard.all[me].pets[1]
	local one_ = { role = pet.role, s = pet.s, m = pet.m }
	y.S.pets = {} y.fresh = true
	for _ = 1, 20 do step(1 / 30) end
	local at_ = if one == "deck" then { x = 3, z = 119, wait = 3, n = WalkS.DOOR.deck } elseif one == "nest" then { x = -8, z = 12, wait = 2.6, n = WalkS.DOOR.nest } else { x = 6, z = 12, wait = 3.4, n = WalkS.DOOR.road }
	print("селится", WalkS.add(y.S, one_, nil, at_, now)) y.fresh = true
	for i = 1, hz * 6.5 do
		step(STEP) snap()
		local pet = Yard.all[me].pets[1]
		if i % 15 == 0 then local k = Yard.all[me].tracks[1] print(i, pet and base:PointToObjectSpace(pet.at.Position), pet and pet.extra ~= nil, k and k.n, k and k.from - now, k and k.x) end
	end
	return tapeOut()
end
if view == "pet" then
	-- _c93: на какой десятой секунды дня нажали, зверь может быть на бегу.
	local sec = tonumber(string.match(arg, "_c(%d+)") or "")
	if sec then at(sec / 10 - 1) for _ = 1, 30 do step(1 / 30) end end
	-- Игрок подошёл сам: с той стороны, откуда вход во двор.
	local pet = Yard.all[me].by[one]
	local p = base:PointToObjectSpace(pet.at.Position)
	local to = (V3(2, 0, 8) - V3(p.X, 0, p.Z)).Unit * 10.5
	to = CFrame.Angles(0, math.rad(tonumber(string.match(arg, "_w(%d+)") or "") or 0), 0) * to -- _w120: игрок стоит с другой стороны
	local p1 = p + to
	real:PivotTo(CFrame.lookAt((base * CFrame.new(p1.X, 3.4, p1.Z)).Position, (base * CFrame.new(p.X, 3.4, p.Z)).Position))
	cam.CFrame = CFrame.lookAt((real:GetPivot() * CFrame.new(0, 5.5, 11.5)).Position, (real:GetPivot() * CFrame.new(0, 1.5, 0)).Position) cam.FieldOfView = 70
	for _ = 1, 6 do step(STEP) snap() end
	me.attrs.Yard = nil
	local many = tonumber(string.match(arg, "_v(%d)") or "") or 1 -- какая из сцен зверя
	Yard.pet(me, one, many)
	me.attrs.Yard = Yard.all[me].stop.mark -- как ответил бы сервер
	local n = 0
	local stop = tonumber(string.match(arg, "_x(%d+)") or "") -- на какой десятой секунды игрок пошёл
	local go = false Yard.steer = function() return go end
	while (Yard.busy() or n < 10) and n < hz * 20 do n += 1 go = stop ~= nil and n / hz * 10 >= stop and n / hz * 10 < stop + 6 if go then real:PivotTo(real:GetPivot() + V3(7 * STEP, 0, 0)) end step(STEP) snap() end
	Yard.all[me].stop = nil -- часы записи быстрее настоящих
	local held = Rules.clock(me.attrs.Yard, now).stop
	me.attrs.Yard = Rules.hold(nil, held, "o")
	for _ = 1, Rules.BACK * hz do step(STEP) snap() end
	me.attrs.Yard = Rules.go(held, now)
	for _ = 1, hz * (if sec then 2 else 1) do step(STEP) snap() end
else
	local long = if two ~= "" then tonumber(two) - tonumber(one) else 5
	for _ = 1, long * hz do step(STEP) snap() end
end
if string.find(arg, "_list") then for _, k in Yard.all[me].tracks do for _, l in k.legs do if l.how ~= "walk" then print(string.format("%s %s %s %.1f-%.1f", k.role, k.s, l.how, l.a - 1000, l.b - 1000)) end end for _, a in k.acts do print(string.format("%s %s дело %s %.1f-%.1f", k.role, k.s, a.act, a.a - 1000, a.b - 1000)) end end end
return tapeOut()
