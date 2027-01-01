-- Доходит ли игрок до зверя среди вещей двора: настоящие Yard, Lake.move и преграды, тело игрока упирается и скользит вдоль них, как у Humanoid.
-- bash tools/test/petway.sh [двор 1..3 или 4: тесный] [часть]. Застрял: 0,4 с жмёт в преграду и стоит.
local V3, CF = Vector3.new, CFrame.new
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra ~= nil then " — " .. tostring(extra) else ""))
end
local DECOR, PART = tonumber("--ARG") or 3, tonumber("--PART") or 0
local Yard, Lake, Camp, Env = mod("Yard"), mod("Lake"), mod("CampView"), mod("Env")
local Rules, Decor, Plots, Walk = require(Shared.Yard), require(Shared.Decor), require(Shared.Plots), require(Shared.Walk)
local now, got, left = 1000, nil, 0
Yard.now = function() return now end
Lake.now = Yard.now
Net.Send = function(name, ...) if name == "Yard.Pet" then got = { ... } elseif name == "Yard.Leave" then left += 1 end end
walkPlan(Yard, function() return now end)
local ready = os.time() - 10
local nests = {} for i = 1, 6 do nests[i] = { egg = "snow_egg", at = ready } end
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, runs = 20, hatched = 20, nestSlots = 6, nests = nests }))
me.attrs.Best, me.attrs.Rebirths, me.UserId, me.attrs.Plot = 4e6, 4, 1, 1
local function thick() local r, list = Random.new(7), {} for _ = 1, 400 do if #list < 44 then local t = { id = Decor.order[r:NextInteger(1, #Decor.order)], cx = r:NextInteger(0, 17), cz = r:NextInteger(0, 27), r = r:NextInteger(0, 3) } if Decor.free(list, t) then table.insert(list, t) end end end return Decor.pack(list) end
me.attrs.Decor = if DECOR == 4 then thick() else Decor.pack(Decor.START[DECOR])
local HOMES = { "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10", "sun_lion:normal:10,candy_kraken:normal:10,leaf_pangolin:normal:10", "yeti_king:normal:10,phoenix:normal:10,lava_babirusa:normal:10", "prism_ceratops:normal:10,shatter_bull:normal:10", "hoop_cobra:normal:10,lava_babirusa:normal:10" }
World.init() Hud.init() Windows.init() Camp.build() Yard.init() World.zone(1)
local r15 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
for _, o in r15:GetDescendants() do
	if o:IsA("AnimationConstraint") then
		local j = Instance.new("Motor6D")
		j.Name, j.C0, j.C1, j.Part0, j.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
		j.Parent = o.Parent o:Destroy()
	end
end
r15.HumanoidRootPart.Anchored = true
r15.Name, r15.Parent, me.Character, char.Parent = "Me", WS, r15, nil
local root, hum = r15.HumanoidRootPart, r15:FindFirstChildOfClass("Humanoid")
local high = hum.HipHeight + root.Size.Y / 2
local yard = Plots.yard(1)
Yard.steer = function() return false end
Lake.input = function() return V3() end
local go = V3()
local lake = Lake.move
Lake.move = function(o, vx, vz, yaw) lake(o, vx, vz, yaw) go = V3(vx, 0, vz) end
local bump = RaycastParams.new() bump.RespectCanCollide = true bump.CollisionGroup = "Players"
local D = 1 / 30
local frames = 0
local function step() now += D frames += 1 Camp.update(D, true) mod("YardDecor").update(D, true) Yard.tick(D) Rig.flush() if frames % 30 == 0 then task.wait() end end
local function hit(from, v) return WS:Spherecast(from, 1, v, bump) end
local function inside(p) local o = OverlapParams.new() o.RespectCanCollide = true o.CollisionGroup = "Players" o.FilterDescendantsInstances = { r15 } return #WS:GetPartBoundsInRadius(p, 0.9, o) > 0 end
local tries, came, close, stuck, far, leaves, bad, slow, walked, lost = 0, 0, 0, 0, 0, 0, 0, 0, 0, {}
local cost = {}
for h, home in HOMES do
	if PART > 0 and h ~= PART then continue end
	me.attrs.Home, me.attrs.Yard = home, nil
	for _, s in string.split(home, ",") do
		local role = Rules.ROLE[string.split(s, ":")[1]]
		for try = 0, 9 do
			Yard.drop(me) me.attrs.Yard = nil now += 7.3
			root.CFrame = CF((yard * V3(0, high, 200)))
			WS.CurrentCamera.CameraType = Enum.CameraType.Custom
			WS.CurrentCamera.CFrame = CFrame.lookAt((yard * CF(0, 60, -30)).Position, (yard * CF(0, 0, 45)).Position)
			for _ = 1, 20 do step() end
			local y = Yard.all[me]
			bump.FilterDescendantsInstances = { r15, y.folder }
			local pet = y.by[role]
			if not pet then continue end
			-- с десяти сторон, на расстоянии, с которого видна кнопка; встать можно только на свободное место
			local a = try * 2.4
			local p for d = 15, 7, -1 do
				local q = pet.at.Position * V3(1, 0, 1) + V3(math.sin(a), 0, math.cos(a)) * d + V3(0, high + 0.5, 0)
				if not inside(q) then p = q break end
			end
			if not p then continue end
			root.CFrame = CF(p) * CFrame.Angles(0, a, 0)
			hum.WalkSpeed = 28 hum.AutoRotate = true
			got, left = nil, 0
			local s0 = os.clock() Yard.pet(me, role) table.insert(cost, (os.clock() - s0) * 1000)
			if not got then continue end
			tries += 1
			me.attrs.Yard = y.stop.mark
			if got[3] == Rules.CLOSE then close += 1 for _ = 1, 100 do step() end Yard.quit() continue end
			local still, hung, took, gap = 0, false, nil, 0
			for f = 1, 240 do
				go = V3()
				step()
				if y.scene then
					took = f * D
					local c = y.scene.cuddle
					local q = c.base:PointToObjectSpace(root.Position) * V3(1, 0, 1)
					gap = (mod("Cuddle").door(c.way, q) - q).Magnitude
					break
				end
				if left > 0 then break end
				local v, from = go * D, root.Position
				for _ = 1, 3 do
					local x = v.Magnitude > 1e-3 and hit(from, v + v.Unit * 0.05)
					if not x then from += v break end
					local n = (x.Normal * V3(1, 0, 1))
					n = if n.Magnitude > 0.05 then n.Unit else -v.Unit
					v -= n * math.min(0, v:Dot(n))
				end
				local moved = ((from - root.Position) * V3(1, 0, 1)).Magnitude
				walked += moved
				root.CFrame = CF(from) * root.CFrame.Rotation
				still = if go.Magnitude > 3 and moved < go.Magnitude * D * 0.25 then still + D else 0
				hung = hung or still > 0.4
			end
			local spot = yard:PointToObjectSpace(p)
			local name = string.format("%s из %.0f,%.0f", pet.s, spot.X, spot.Z)
			if hung then stuck += 1 table.insert(lost, "застрял " .. name) end
			if left > 0 then leaves += 1 table.insert(lost, "бросил " .. name) end
			if took then came += 1 slow = math.max(slow, took) end
			if took and gap > 1.5 then far += 1 table.insert(lost, string.format("издалека %.1f %s", gap, name)) end
			if took then
				for _ = 1, 900 do if not y.scene and not (WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable) then break end step() end
				if inside(root.Position) then
					local o = OverlapParams.new() o.RespectCanCollide = true o.CollisionGroup = "Players" o.FilterDescendantsInstances = { r15 }
					local q, what = yard:PointToObjectSpace(root.Position), {}
					for _, b in WS:GetPartBoundsInRadius(root.Position, 0.9, o) do table.insert(what, string.format("%s %s", tostring(b.ExtentsSize), tostring(yard:PointToObjectSpace(b.Position)))) end
					bad += 1 table.insert(lost, string.format("внутри вещи после сцены %s: %s, до вещей %.2f: %s", name, tostring(q), Walk.exact(y.F, q.X, q.Z), table.concat(what, " ; ")))
				end
				if math.abs(hum.WalkSpeed - 28) > 0.1 or not hum.AutoRotate then bad += 1 table.insert(lost, "не ходит после " .. name) end
			end
			Yard.quit()
		end
	end
end
local solids = 0
for _, o in WS:GetDescendants() do if o:IsA("BasePart") and o.CanCollide and o.Transparency == 1 then local q = yard:PointToObjectSpace(o.Position) if math.abs(q.X) < 31 and q.Z > 0 and q.Z < require(Shared.Yard).TO then solids += 1 end end end
check("преграды двора на месте", solids >= 10, solids)
table.sort(cost)
check(string.format("двор %d: %d раз погладили", DECOR, tries), tries >= 12)
check("ни разу не упёрся в вещь", stuck == 0, stuck)
check("сцена не начинается издалека", far == 0, far)
check("пошёл значит дошёл", leaves == 0, leaves)
check("после сцены стоит на свободном месте и ходит", bad == 0, bad)
table.insert(log, string.format("сцен %d, радуется на месте %d, дольше всего шёл %.1f с, нажатие стоит %.1f мс, худшее %.1f", came, close, slow, cost[math.ceil(#cost / 2)] or 0, cost[#cost] or 0))
table.insert(log, table.concat(lost, "; "))
table.insert(log, string.format("ошибок %d из 6", fails))
print(table.concat(log, "\n"))
