-- Числа: первые секунды угощения и мяча. guestwide:storm_wolf_9, guestwide:storm_wolf_9_own тело владельца (OWN=1 в прогоне), _l2 ступень двора.
-- Зверя зовут в разные минуты дня с разных сторон. В каждом кадре, пока гость идёт и камера подъезжает: от объектива до гостя и до любой кости зверя, целы ли оба в кадре,
-- не заслонён ли гость зверем или вещью, сколько гость стоит без дела, как быстро ходит походка.
local s, n = string.match("--ARG", "^(%a+_?%a-)_(%d)") n = tonumber(n)
local Yard, Double = mod("Yard"), mod("Double")
local Rules = require(Shared.Yard)
local now, got, left = 14.3, nil, 0
Yard.now = function() return now end
me.attrs.Decor = require(Shared.Decor).pack(require(Shared.Decor).START[2]) walkPlan(Yard, function() return now end)
Net.Send = function(name, ...) if name == "Yard.Pet" then got = { ... } elseif name == "Yard.Leave" then left += 1 end end
local pets, t = team({ "sun_lion:normal:600" })
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.UserId = 4e6, 4, 1
local role = Rules.ROLE[s]
local HOME = s .. ":normal:10"
me.attrs.Home = HOME
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local look = Instance.new("HumanoidDescription")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
real.Name, real.Parent, me.Character, char.Parent = "Me", WS, real, nil
real.HumanoidRootPart.Anchored = true
local shown = true
local was = Hud.show
Hud.show = function(on) shown = on was(on) end
local steer, held = false, 0
Yard.steer = function() return steer end
local D = 1 / 30
local function step() now += D Camp.update(D, true) Yard.tick(D) Rig.flush() end
for _ = 1, 60 do step() end

local Life, Cuddle, Land = mod("YardLife"), mod("Cuddle"), mod("YardLand")
local V3 = Vector3.new
do -- физики нет: корень ведём сами, ноги ставит походка игры
	local Lake, Walk, Gait = mod("Lake"), mod("Walk"), mod("Gait")
	local one, vel = nil, V3()
	Lake.input = function() return V3() end
	_G.Fast = 0
	Lake.move = function(o, vx, vz, yaw)
		one = one or assert(Walk.measure(real))
		vel = vel:Lerp(V3(vx, 0, vz), 1 - math.exp(-D * 16))
		_G.Fast = math.max(_G.Fast, vel.Magnitude)
		local at = CFrame.new(o.root.Position + vel * D) * CFrame.Angles(0, yaw, 0)
		o.root.CFrame = at
		Walk.put(one.parts, Gait.step(one.g, D, at, vel, at.Y - one.body.stand, nil), 1)
	end
	_G.Stop = function() vel = V3() one = nil end
end
local cam = WS.CurrentCamera
local SIZE = cam.ViewportSize
local aspect = math.clamp(SIZE.X / math.max(1, SIZE.Y), 1.2, 2.2)
local tight, cut, hid, many, worst, idle, moved, wait0 = 99, 0, 0, 0, "", 0, 0, 0
local lines = {}
for try = 0, tonumber(string.match("--ARG", "_n(%d+)")) or 15 do
	for _ = 1, 24 do for _ = 1, 4 do now += 0.125 end Camp.update(0.5, true) Yard.tick(D) end
	for _ = 1, 20 do step() end
	local y = Yard.all[me]
	local pet = y.by[role]
	me.attrs.Yard, got = nil, nil
	local a = try * 2.4
	local far = 6 + try % 4 * 2.5
	local at = pet.at.Position + V3(math.sin(a), 0, math.cos(a)) * math.max(far, mod("Bodies").trunk(pet.rig).far + 1)
	local q = y.base:PointToObjectSpace(at)
	if math.abs(q.X) > 28 or q.Z < 2 or q.Z > 95 then continue end
	if Yard.fits and not Yard.fits(y, pet, require(Client.cuddles[({ storm_wolf = "Wolf", night_panther = "Panther", phoenix = "Phoenix", frost_jerboa = "Jerboa", snow_markhor = "Markhor", leaf_pangolin = "Pangolin" })[s] .. (if n == 9 then "Ball" elseif n == 8 then "Treat" else "")])) then continue end
	_G.Stop()
	real:PivotTo(CFrame.new(at.X, 3 + y.base.Y, at.Z) * CFrame.Angles(0, a, 0))
	local clock = os.clock()
	Yard.pet(me, role, n)
	_G.Press = _G.Press or {}
	table.insert(_G.Press, os.clock() - clock)
	if not got then print("не началась", try) continue end
	me.attrs.Yard = Yard.all[me].stop.mark held = Rules.clock(me.attrs.Yard, now).stop
	local tall, tops = {}, {}
	for _, k in y.F.boxes do if k.h > 2.4 then table.insert(tall, V3(k.x, math.min(k.hx, k.hz) * 0.9, k.z)) table.insert(tops, k.h) end end
	for _, o in y.pets do if o ~= pet then local p = y.base:PointToObjectSpace(o.at.Position) table.insert(tall, V3(p.X, o.rig.height * 0.28, p.Z)) table.insert(tops, o.rig.height * 0.9) end end
	local near, nearT, out, shut, still, most, was, ride = 99, 0, 0, 0, 0, 0, nil, 0
	local since, began, by, wide, who = 0, nil, {}, 0, ""
	for _ = 1, 170 do
		step() since += D
		local c = y.scene and y.scene.cuddle
		if c and not c.wait then ride += D end
		if ride > 1.0 then break end
		local body = if y.scene then y.scene.double.model else real
		local eye = cam.CFrame.Position
		local span, high = math.tan(math.rad(cam.FieldOfView / 2)), 0
		local function look(p, soft)
			local v = cam.CFrame:PointToObjectSpace(p)
			local over = math.max(math.abs(v.Y) / span, math.abs(v.X) / span / aspect) / math.max(0.1, -v.Z)
			return if v.Z > 0 then 9 else over
		end
		local g, z = 99, 99
		local seen, all = 0, 0
		local mid = pet.rig:node("Body").Position
		for _, o in body:GetChildren() do
			if o:IsA("BasePart") and o.Name ~= "HumanoidRootPart" then
				g = math.min(g, (o.Position - eye).Magnitude - o.Size.Magnitude * 0.4)
				if ride == 0 then high = math.max(high, look(o.Position)) end
				-- Заслонён: между объективом и частью тела кость зверя или вещь.
				all += 1
				local d = o.Position - eye
				local shutBy = false
				for _, node in pet.rig.nodes do
					local w = pet.rig:node(node.name).Position - eye
					local u = w:Dot(d) / d:Dot(d)
					if u > 0 and u < 0.97 and (w - d * u).Magnitude < 0.09 * pet.rig.height then shutBy = true by[node.name] = true end
					if node.parent and string.sub(node.name, 1, 4) == "Wing" then -- крыло: полотно с перьями, а не одни кости
						local was = pet.rig:node(pet.rig.nodes[node.parent].name).Position - eye
						for k = 0.33, 1.7, 0.33 do
							local q = was + (w - was) * k
							local u = q:Dot(d) / d:Dot(d)
							if u > 0 and u < 0.97 and (q - d * u).Magnitude < 0.13 * pet.rig.height then shutBy = true by[node.name] = true end
						end
					end
				end
				local e, p = y.base:PointToObjectSpace(eye), y.base:PointToObjectSpace(o.Position)
				for i, w in tall do
					local f = (p - e) * V3(1, 0, 1)
					local to = V3(w.X - e.X, 0, w.Z - e.Z)
					local u = to:Dot(f) / f:Dot(f)
					if u > 0 and u < 1 and (to - f * u).Magnitude < w.Y and p.Y + (e.Y - p.Y) * (1 - u) < tops[i] then shutBy = true by[string.format("вещь %.0f,%.0f", w.X, w.Z)] = true end
				end
				seen += if shutBy then 0 else 1
			end
		end
		for _, node in pet.rig.nodes do
			local p = pet.rig:node(node.name).Position
			z = math.min(z, (p - eye).Magnitude - 0.07 * pet.rig.height)
			if ride == 0 then high = math.max(high, look(p)) end
		end
		if math.min(g, z) < near then near, nearT, who = math.min(g, z), since, if g < z then "гость" else "зверь" end
		wide = math.max(wide, high) if high > 1.02 then out += D end
		if seen < all * 0.6 then shut += D by[string.format('@%.2f', since)] = true end
		-- Стоит столбом: ни одна часть тела не сдвинулась.
		local go = 0
		local pose = {}
		for _, o in body:GetChildren() do if o:IsA("BasePart") then pose[o.Name] = o.CFrame:ToObjectSpace(body.HumanoidRootPart.CFrame) end end
		if y.scene then
			if was then for k, v in pose do if was[k] then go = math.max(go, (v.Position - was[k].Position).Magnitude) end end end
			still = if go < 0.006 then still + D else 0
			most = math.max(most, still)
		end
		was = if y.scene then pose else nil
		if y.scene and not began then began = since end
	end
	many += 1
	table.insert(lines, string.format("%2d с %4.1f: ближе всего %.1f на %.2f %s, не влез %.2f с, заслонён %.2f с, пришёл %.2f, ждал %.2f, столбом %.2f, край %.2f, закрыл %s", try, far, near, nearT, who, out, shut, began or -1, since - (began or since) - 1, most, wide, (function() local l = {} for k in by do table.insert(l, k) end return table.concat(l, " ") end)()))
	if near < tight then tight = near end
	cut, hid, idle = math.max(cut, out), math.max(hid, shut), math.max(idle, most)
	Yard.quit()
	me.attrs.Yard = nil
	for _ = 1, 300 do step() end
end
table.sort(_G.Press)
for _, l in lines do print(l) end
print(string.format("%s: вызовов %d, ближе всего к объективу %.1f, не влез до %.2f с, заслонён до %.2f с, столбом до %.2f с, нажатие обычно %.1f, до %.1f мс", "--ARG", many, tight, cut, hid, idle, _G.Press[#_G.Press // 2] * 1000, _G.Press[#_G.Press] * 1000))
return done()
