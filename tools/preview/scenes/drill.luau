-- Тренировка вдвоём. drill:<вид>+<вид>…,<слова>: intro вступление по кадрам, pull рывок по фазам, pack стая, push йети,
-- grow рост, flag флаги, finish финиш. Ещё: x<опыт>, best<метры>, chain (смена мира из леса), solo (в упряжке один), phone, pad, old (тело R6), only<кадр>;<кадр> только эти кадры, side точно сбоку (видно лапы), t<сек>;<сек> свои моменты вступления.
local arg = "--ARG"
local function has(w) return string.find(arg, "," .. w, 1, true) ~= nil end
local Drill, Fx = mod("DrillScene"), mod("Fx")
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("E8542F"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if has("old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil
real.Parent = WS
real.HumanoidRootPart.Anchored = true
me.Character = real
if has("phone") then env.view = Vector2.new(844, 390) elseif has("pad") then env.view = Vector2.new(1024, 768) end
for id in string.gmatch(string.match(arg, "^[^,]+"), "[%w_]+") do
local pets, t = team(if has("solo") then { id .. ":normal:0" } else { id .. ":normal:0", "grove_tortoise:normal:200", "storm_wolf:normal:0", "candy_glaucus:normal:900" })
State.set(state({ pets = pets, team = t }))
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
World.zone(1) World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
local x = tonumber(string.match(arg, ",x(%d+)")) or 900
if has("chain") then Drill.begin({ s = "leaf_pangolin", m = "normal", x = 0, best = 0 }):destroy() end
local cam, light = WS.CurrentCamera, game:GetService("Lighting")
local before = { cam.CameraType, cam.FieldOfView, cam.CFrame, light.ClockTime, light.Ambient, light.Air.Density, real.HumanoidRootPart.CFrame }
local e = Drill.begin({ s = id, m = "normal", x = x, best = tonumber(string.match(arg, ",best(%d+)")) or 40, chain = has("chain") })
if has("side") then for _, p in e.hero.model:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 1 end end end
local now = 0
local function run(sec) for _ = 1, math.max(1, math.floor(sec * 60 + 0.5)) do World.update(1 / 60) e:step(1 / 60) Fx.update(1 / 60) Rig.flush() now += 1 / 60 end end
local n, few = 0, string.match(arg, ",only([%w;]+)")
local function snap(name) n += 1 if few and not string.find(";" .. few .. ";", ";" .. name .. ";", 1, true) then return end
	if has("side") then local r = e.rig.size cam.FieldOfView = 30 local at = CFrame.new(0, 2000, 8000) * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, 0, -e.s) cam.CFrame = CFrame.lookAt((at * CFrame.new(r.Magnitude * 2 + 6, r.Y * 0.25, 0)).Position, (at * CFrame.new(0, r.Y * 0.42, 0)).Position) end
	shot(string.format("%s_%02d_%s", id, n, name), "3d") end
local function parts() local out = 0 for _, p in WS:GetDescendants() do if p:IsA("BasePart") and p:FindFirstAncestor("Drill") then out += 1 end end return out end
print("ДЕТАЛЕЙ в начале", parts())
if has("intro") then
	local own = string.match(arg, ",t([%d%.;]+)")
	local at = {}
	for s in string.gmatch(own or "0.05;0.5;0.8;1.0;1.12;1.22;1.35;1.5;1.7;1.95;2.3;3.1", "[%d%.]+") do table.insert(at, tonumber(s)) end
	for _, s in at do run(s - now) snap(string.format("intro%03d", s * 100)) end
else
	run(3.1)
end
if has("pull") then
	run(0.3) e:pull(1)
	for i, s in { 0.09, 0.09, 0.09, 0.14, 0.24 } do run(s) snap("one" .. i) end
	for i = 1, 6 do while not e.free do run(1 / 60) end e:pull(if i > 3 then 3 else 1) end
	run(0.12) snap("row1") run(0.1) snap("row2") run(0.1) snap("row3") run(1.2) snap("rest")
end
if has("flag") then
	for i = 1, 60 do while not e.free do run(1 / 60) end e:pull(2) e:meters(i * 2) if i == 17 or i == 48 then snap("near" .. i) elseif i == 21 or i == 52 then snap("flag" .. i) end end
end
if has("grow") then
	run(0.5) snap("small") e:grow(PetData.level(x) + 4) run(0.4) snap("grow1") run(0.5) snap("grow2") run(1.2) snap("big")
end
for word, mult in { pack = 50, push = 100 } do
	if has(word) then
		for i = 1, 3 do while not e.free do run(1 / 60) end e:pull(1) end
		run(0.6) e:help(mult)
		for i, s in { 0.3, 0.3, 0.3, 0.35, 0.3, 0.5, 0.7, 0.4, 0.3 } do run(s) snap(word .. i) end
		run(0.9) snap(word .. "after")
	end
end
if has("finish") then
	for i = 1, 4 do while not e.free do run(1 / 60) end e:pull(1) end
	e:finish()
	for i, s in { 0.3, 0.3, 0.35, 0.4, 0.4, 0.35, 0.25, 0.3, 0.5, 0.6 } do run(s) snap("finish" .. i) end
	assert(e.done, "финиш не кончился")
end
print("ДЕТАЛЕЙ", parts(), "ПЯТНО", e:spot())
e:destroy() World.update(1 / 60)
assert(cam.CameraType == before[1] and cam.FieldOfView == before[2] and cam.CFrame == before[3], "камера не вернулась")
assert(math.abs(light.ClockTime - before[4]) < 0.05 and math.abs(light.Air.Density - before[6]) < 0.02, "свет не вернулся")
assert(real.HumanoidRootPart.CFrame == before[7] and not Rig.root:FindFirstChild("Drill"), "сцена не убрана")
end
return done()
