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
walkPlan(Yard, function() return now end, seed)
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
local others = string.match(arg, "_g([%u%d]%w*)") -- _gNM: во дворе живут другие, по букве на вид
if others then
	local names = { N = "frost_narwhal", M = "frost_mammoth", K = "snow_markhor", P = "leaf_pangolin", T = "grove_tortoise", S = "spirit_stag", J = "frost_jerboa", W = "storm_wolf", B = "moss_shoebill", L = "sun_lion", D = "night_panther", Q = "celestial_qilin", A = "dune_ammit", U = "candy_baku", Y = "yeti_king", R = "lava_babirusa", E = "ember_tarsier", O = "sand_moloch", I = "crystal_dimetrodon", V = "void_tarasque", H = "magma_therizino", C = "dune_secretary", Z = "shroom_armadillo", X = "phoenix", G = "nebula_quetzal", F = "inferno_dragon", ["1"] = "toxic_hydra", ["2"] = "astral_leviathan", ["3"] = "prism_mantis", ["4"] = "star_anomalocaris", ["5"] = "crystal_nautilus", ["6"] = "candy_glaucus", ["7"] = "candy_hippocampus", ["8"] = "candy_kraken", ["9"] = "toxic_angler", ["0"] = "moon_moth", a = "crystal_dragon" }
	me.attrs.Home = string.gsub(others, "%w", function(c) return names[c] .. ":normal:10," end)
end
me.UserId = 1
local function thick() local r, list = Random.new(seed), {} for _ = 1, 400 do if #list < 40 then local t = { id = Decor.order[r:NextInteger(1, #Decor.order)], cx = r:NextInteger(0, 17), cz = r:NextInteger(0, 27), r = r:NextInteger(0, 3) } if Decor.free(list, t) then table.insert(list, t) end end end return Decor.pack(list) end
me.attrs.Decor = if field == 0 then "" elseif field == 4 then thick() else Decor.pack(Decor.START[field])
World.init() Hud.init() Windows.init() Camp.build() Things.init() Yard.init()
World.zone(1)
char:Destroy()
real.Name = "Me" real.Parent = WS me.Character = real
local base = Plots.yard(1)
real:PivotTo(base * CFrame.new(if view == "chase" then -12 else 3, 3.4, 6) * CFrame.Angles(0, math.pi, 0))
real.HumanoidRootPart.Anchored = true
local cam = WS.CurrentCamera
local VIEW = { far = { V3(6, 15, -42), V3(-2, 5, 52), 60 }, eye = { V3(1.5, 6.5, 1), V3(-3, 5.2, 54), 74 }, over = { V3(30, 27, 12), V3(-7, 0, 59), 72 }, stop = { V3(1, 10, -2), V3(1, 3.5, 36), 60 }, wide = { V3(8, 17, 11), V3(-3, 2.5, 52), 72 }, fire = { V3(-6, 8, 15), V3(12, 5, 44), 55 }, hill = { V3(-2, 7, 44), V3(18, 9, 80), 58 }, jump = { V3(-24, 13, 36), V3(4, 6, -16), 68 }, trip = { V3(-6, 9, 19), V3(18, 4, 54), 64 }, side = { V3(33, 11, 18), V3(-6, 4, 44), 60 }, top = { V3(0, 95, 53), V3(0, 0, 54), 50 }, gate = { V3(3, 9.5, -6), V3(0, 6, 36), 70 } }
local ready = false
local function lens()
	if view == "pet" and ready then return end
	local v = VIEW[view] or VIEW.wide
	local guest = Yard.all[me] and Yard.all[me].by.visit
	if view == "chase" and guest then -- камера сбоку от гостя из упряжки
		local p = base:PointToObjectSpace(guest.at.Position)
		_G.Eye = if _G.Eye then _G.Eye:Lerp(p, 0.12) else p
		v = { _G.Eye + V3(-15, 7, 13), _G.Eye + V3(0, 3.5, 0), 52 }
	end
	local beast = Yard.all[me] and Yard.all[me].by[view]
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
	local mid = (base * CFrame.new(0, 0, 40)).Position
	Camp.update(1 / 30, true)
	for _, p in Rig.root:GetDescendants() do
		if p:IsA("BasePart") and p.Anchored and ((p.Position - mid) * V3(1, 0, 1)).Magnitude - math.max(p.Size.X, p.Size.Z) / 2 > 75 and not p:FindFirstAncestor("Yards") and not (p:FindFirstAncestorWhichIsA("Model") and p:FindFirstAncestorWhichIsA("Model"):GetAttribute("Skin")) then p:Destroy() end
	end
end
for _ = 1, 36 do step(1 / 30) end -- достроился
ready = true
_G.Mark = function(f)
	local y = Yard.all[me]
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
