-- Цена моржа: детали, треугольники не считаются. Место у круга и у места появления, с почтой и без. Время своих функций PostView внутри кадра Place. postcost:on и postcost:off, сравнить
local Rules = require(Shared.Post)
Hud.init() Windows.init()
local Place = mod("Place")
local own, real = 0, Place.add
Place.add = function(name, way)
	if name == "post" then for _, k in { "pose", "step", "view", "after" } do local old = way[k] way[k] = function(...) local a = os.clock() local q = table.pack(old(...)) own += os.clock() - a return table.unpack(q, 1, q.n) end end end
	return real(name, way)
end
local function count() local n, all = 0, {} for _, p in WS:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then n += 1 all[p] = true elseif p:IsA("ParticleEmitter") or p:IsA("PointLight") then all[p] = true end end return n, all end
local function run(name, n) local list = {} for _ = 1, n do local a, b = os.clock(), own Place.update(1 / 60) Place.pose(1 / 60) table.insert(list, { os.clock() - a, own - b }) frame(1 / 60, true) end
	local s = {} for k = 1, 2 do table.sort(list, function(a, b) return a[k] < b[k] end) s[k] = string.format("середина %.3f мс, худший из ста %.3f мс", list[n // 2][k] * 1000, list[n * 99 // 100][k] * 1000) end
	local sum, live = 0, 0 for _, q in list do sum += q[2] if q[2] > 5e-6 then live += 1 end end
	print(name .. ": все места лагеря " .. s[1] .. "; морж " .. string.format("%.3f мс за позу, поз %d из %d кадров, до него %.0f", sum / math.max(1, live) * 1000, live, n, (Rules.AT.Position - WS.CurrentCamera.CFrame.Position).Magnitude))
end
local on = "--ARG" == "on"
if on then WS:SetAttribute("Post", true) WS:SetAttribute("PostLeft", 83) mod("PostView").init() end
Camp.build()
State.set(state({ speed = 9e6, best = 40000 }))
State.data.post = { list = {}, full = false, got = 0, no = 0 }
local cam, spawn = WS.CurrentCamera, State.campSpawn()
root.CFrame = spawn
cam.CFrame = CFrame.lookAt((spawn * CFrame.new(0, 7, 12)).Position, (spawn * CFrame.new(0, 2, -10)).Position)
for _ = 1, 200 do Place.update(1 / 60) Place.pose(1 / 60) frame(1 / 60, true) end
local n, all = count()
local by = {} for p in all do local top = p while top.Parent and top.Parent ~= Rig.root and top.Parent ~= WS do top = top.Parent end by[top.Name] = (by[top.Name] or 0) + 1 end
local s = {} for k, v in by do if string.find(k, "[Pp]ost") or string.find(k, "radiant") then table.insert(s, k .. " " .. v) end end
print("деталей в лагере " .. n .. ": " .. table.concat(s, ", "))
run("от места появления", 600)
local X = Rules.AT
root.CFrame = X * CFrame.new(3, 0, -34) cam.CFrame = CFrame.lookAt(X * Vector3.new(4, 7, -47), X * Vector3.new(3, 8.5, 0))
run("вплотную", 900)
return "[]"
