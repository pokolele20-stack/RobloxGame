-- Числа: плавно ли зверь переходит из дворовой позы в позу сцены. Все виды, все поглаживания, угощения и мяч, по три часа дня. guestjerk:1из4.
-- За кадр в 1/30 с: на сколько студов прыгает ход таза и головы (разница двух соседних сдвигов, на ровном бегу ноль) и на сколько радиан поворачивается сустав.
local Yard = mod("Yard")
local Rules = require(Shared.Yard)
local part, parts = string.match("--ARG", "(%d+)%D+(%d+)") part, parts = tonumber(part) or 1, tonumber(parts) or 1
local now, got = 14.3, nil
Yard.now = function() return now end
me.attrs.Decor = require(Shared.Decor).pack(require(Shared.Decor).START[2]) walkPlan(Yard, function() return now end)
Net.Send = function(name, ...) if name == "Yard.Pet" then got = { ... } end end
State.set(state({ speed = 9e6, best = 1, rebirths = 0, coins = 3.1e6, pets = {}, team = {}, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.UserId = 1, 0, 1
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
real.Name, real.Parent, me.Character, char.Parent = "Me", WS, real, nil
real.HumanoidRootPart.Anchored = true
Yard.steer = function() return false end
local D = 1 / 30
local function step() now += D Camp.update(D, true) Yard.tick(D) Rig.flush() end
local list = {}
local only = string.match("--ARG", "^(%l[%w_]*_%d)J?%w*J?c?[%d%.]*$") -- guestjerk:frost_narwhal_2c31.5: по кадрам, если позвать на 31,5 секунде его дня
local set = tonumber(string.match("--ARG", "c([%d%.]+)$"))
for s, times in Rules.TIME do
	for n = 1, #times do table.insert(list, { s, n }) end
	for n in Rules.PLAY[s] or {} do table.insert(list, { s, n }) end
end
table.sort(list, function(a, b) return a[1] .. a[2] < b[1] .. b[2] end)
for i, one in list do
	if only and only ~= one[1] .. "_" .. one[2] or not only and i % parts ~= part % parts then continue end
	local s, n = one[1], one[2]
	local role = Rules.ROLE[s]
	me.attrs.Home, me.attrs.Yard = s .. ":normal:10", nil
	for try = 1, 3 do
		Yard.drop(me)
		now += 11.7
		if set then now += (set - 2 - now) % 50 end
		for _ = 1, 60 do -- смотрю на него и до нажатия: чего не видно, то стоит
			local pet = Yard.all[me] and Yard.all[me].by[role]
			if pet then WS.CurrentCamera.CFrame = CFrame.lookAt(pet.at.Position + Vector3.new(14, 9, -14), pet.at.Position) end
			step()
		end
		local y = Yard.all[me]
		local pet = y and y.by[role]
		if pet and string.find("--ARG", "free") then -- никто не звал: что зверь делает сам
			for f = 1, 200 do WS.CurrentCamera.CFrame = CFrame.lookAt(pet.at.Position + Vector3.new(14, 9, -14), pet.at.Position) step() local b = pet.rig:node("Body").Position print(string.format("%.2f %.2f %.2f v %.1f %s", pet.c, b.Y, pet.at.Y, pet.act.vel.Magnitude, pet.way)) end
			return done()
		end
		if not pet then print("нет зверя", s) break end
		got = nil
		local day = pet.c
		real:PivotTo(CFrame.new(pet.at.Position * Vector3.new(1, 0, 1) + Vector3.new(6, 3, 0)))
		WS.CurrentCamera.CFrame = CFrame.lookAt(pet.at.Position + Vector3.new(14, 9, -14), pet.at.Position)
		Yard.pet(me, role, n)
		if y.stop then me.attrs.Yard = y.stop.mark end
		if not got then print("не началась", s, n) me.attrs.Yard = nil continue end
		local base = y.base * CFrame.new(got[4], 0, got[5]) * CFrame.Angles(0, got[6], 0)
		local rig, old, last = pet.rig, {}, {}
		local took, since = nil, 0
		local top = { { 0, 0, "", 0, "" }, { 0, 0, "", 0, "" }, { 0, 0, "", 0, "" } } -- поворачивается; полсекунды стыка; дальше
		for f = 1, 200 do
			if not y.scene then real:PivotTo(base * CFrame.new(Yard.way.spot.X, 3, Yard.way.spot.Y)) end
			step()
			since += D
			if y.scene and not y.scene.cuddle.wait and not took then took = since end
			local k = if not took then 1 elseif since - took < 0.5 then 2 else 3
			if f > 2 or took then
				for j, node in rig.nodes do
					local up = if node.parent then rig.nodes[node.parent].world else CFrame.identity
					local own = up:ToObjectSpace(node.world)
					if old[j] then
						local _, a = (old[j]:Inverse() * own):ToAxisAngle()
						a = math.abs(a)
						if a > top[k][2] then top[k][2], top[k][3] = a, string.format("%s %.2f", node.name, since - (took or 0)) end
						if node.name == "Body" or node.name == "Head" then
							local go = node.world.Position - last[j][1]
							if last[j][2] then local d = (go - last[j][2]).Magnitude if d > top[k][4] then top[k][4], top[k][5] = d, string.format("%s %.2f", node.name, since - (took or 0)) end end
							last[j] = { node.world.Position, go }
						end
					else
						last[j] = { node.world.Position }
					end
					old[j] = own
				end
			end
			if only then
				local a, b = y.base:PointToObjectSpace(rig:node("Body").Position), y.base:PointToObjectSpace(rig:node("Head").Position)
				print(string.format("%.2f таз %.2f %.2f %.2f голова %.2f %.2f %.2f", since, a.X, a.Y, a.Z, b.X, b.Y, b.Z), y.scene and (y.scene.cuddle.wait and "ждёт" or "сцена") or "идёт", string.format("v %.1f way %s soft %.2f из %.2f", pet.act.vel.Magnitude, pet.way, pet.from and pet.melt or 9, pet.soft), (function() local o = "" for _, m in pet.act.moves do local u = ((pet.hold and pet.hold.t or pet.c) - m.at) / m.time if u > 0 and u < 1 then o ..= string.format(" %s %.2f k%.2f", m.name, u, m.k) end end return o end)(), string.match("--ARG", "J(%w+)J") and (function() local n = rig.nodes[rig.index[string.match("--ARG", "J(%w+)J")]] local x, yy, z = n.rot:ToEulerAnglesXYZ() return string.format("  угол %.2f %.2f %.2f", x, yy, z) end)() or "")
			end
			if took and since - took > 2.6 then break end
		end
		print(string.format("%s_%dc%.1f %s поворот %.2f %s %.2f %s | стык %.2f %s сустав %.2f %s | дальше %.2f %s %.2f %s", s, n, day, if took then string.format("%.2f", took) else "НЕТ", top[1][4], top[1][5], top[1][2], top[1][3], top[2][4], top[2][5], top[2][2], top[2][3], top[3][4], top[3][5], top[3][2], top[3][3]))
		Yard.quit() for _ = 1, 3 do Yard.tick(D) end if y.scene then y.scene = nil end y.stop = nil me.attrs.Yard = nil
	end
end
return done()
