-- Игра на дорожке, только картинка. mill:<мир>+<мир>…,<слова>: t<сек>;<сек> свои моменты, miss (бот ошибается), stand (не играет),
-- jump<n>, hit, cheer<n>: двенадцать кадров с n-го прыжка, удара, ступени. side: камера сбоку, видно тело.
-- beam: двенадцать кадров с перекладиной, beamhit: удар о неё. light: светлые штаны. auras: звери со ступенями.
-- hud: вместе с экраном (ru по-русски), teach: первый раз, с подсказками. phone, old (тело R6), tier<1..8>, solo (без зверей), strip<сек> двенадцать кадров подряд с этого момента через 1/20 с.
local arg = "--ARG"
local function has(w) return string.find(arg, "," .. w, 1, true) ~= nil end
local Scene, Fx, Rules = mod("MillScene"), mod("Fx"), require(Shared.Mill)
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("E8542F"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
if has("light") then look.LeftLegColor, look.RightLegColor = Color3.fromHex("DDE3EE"), Color3.fromHex("DDE3EE") end
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if has("old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil
real.Parent = WS
real.HumanoidRootPart.Anchored = true
me.Character = real
if has("phone") then env.view = Vector2.new(844, 390) mod("Controls").device = function() return "touch" end end
local pets, t = team(if has("auras") then { "storm_wolf:normal:20000:eternal", "grove_tortoise:normal:3000:cosmic", "leaf_pangolin:normal:200:mythic", "candy_glaucus:gold:900:celestial" } else { "storm_wolf:normal:20000", "grove_tortoise:normal:3000", "leaf_pangolin:normal:200", "candy_glaucus:gold:900" })
State.set(state({ pets = pets, team = t }))
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
World.zone(1) World.weather("clear")
local worlds = {}
for n in string.gmatch(string.match(arg, "^[^,]+"), "%d+") do table.insert(worlds, tonumber(n)) end
local e = Scene.begin({ tier = tonumber(string.match(arg, ",tier(%d)")) or 3, worlds = worlds, team = if has("solo") then {} else mod("Party").parse(me.attrs.Team) })
local play, plan = Rules.new(977), {}
mod("L10n").ru = has("ru")
local L, hud, base, flight = mod("L10n"), nil, 640, 0
if has("hud") then
	hud = mod("MillHud").begin(base, 61)
	e.aim = hud.aim
	e.onArrive = function(fly) flight -= fly.gain hud:arrive(fly.gain * 14, fly.kind == "gold") end
	e.onWorld = function(zone) if e.t > 5 then hud:card(L.t("z_" .. zone.id), L.t("mill_faster"), zone) end end
	for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = g.Name == "Mill" end end
	gui = hud and gui
end
local lane, last, jump = 2, 0, -9
if not has("stand") then
	math.randomseed(4)
	for k = 0, 6 do for _, it in Rules.phase(977, k) do
		if it.kind ~= "snow" and not (has("miss") and math.random() < 0.25) then
			while lane ~= it.lane do local way = if it.lane > lane then 1 else -1 last = math.max(last + 0.13, it.at - 0.22) table.insert(plan, { last, way }) lane += way end
			if it.high and it.at - jump > Rules.AIR - 0.02 then jump = it.at - (if it.kind == "gold" then 0.3 else 0.08) table.insert(plan, { jump, 0 }) end
		end
	end end
	table.sort(plan, function(a, b) return a[1] < b[1] end)
end
local now, n = 0, 0
local Mill = mod("Mill")
local lesson = { play = play, hud = hud, teach = { sided = false, hopped = false } }
local function run(to)
	while now < to - 1e-4 do
		local dt = 1 / 60
		now += dt
		local out = {}
		while plan[1] and plan[1][1] <= now do local m = table.remove(plan, 1) if Rules.move(play, m[1], m[2], out) then if m[2] == 0 then e:jump() else e:turn(m[2]) end end end
		Rules.step(play, now, out)
		for _, ev in out do if ev.kind == "hit" then e:hit(ev) else flight += ev.gain e:take(ev) end if hud then hud:streak(play.streak, play.best) end end
		if hud then
			if has("teach") then if lesson.teach then lesson.t = now Mill.teach(lesson) end end
			hud:set(base + 14 * (2 * now + play.gain - flight), 1) hud:step(dt)
		end
		World.update(dt) e:step(dt, now, play) Fx.update(dt) mod("Aura").update(dt) Rig.flush()
	end
end
local at = {}
local what, which = string.match(arg, ",(jump)(%d+)") if not what then what, which = string.match(arg, ",(cheer)(%d+)") end
if not what and has("hit") then what, which = "hit", 1 end
local beam = nil
if has("beam") then for k = Rules.BEAMS, 6 do for _, it in Rules.phase(977, k) do if it.beam == 1 and not beam then beam = it.at end end end end
if beam then if has("beamhit") then for i = #plan, 1, -1 do if plan[i][2] == 0 and math.abs(plan[i][1] - beam) < 0.6 then table.remove(plan, i) end end end for i = 0, 11 do table.insert(at, beam - 0.6 + i * 0.12) end end
if what then
	local seen, count = nil, 0
	while count < tonumber(which) and now < 100 do run(now + 1 / 60) local v = if what == "jump" then play.jumped elseif what == "hit" then e.hitAt else e.upAt if v ~= seen and v > 0 then seen = v count += 1 end end
	for i = 0, 11 do table.insert(at, now + i * (if what == "jump" then 0.058 elseif what == "hit" then 0.08 else 0.09)) end
end
local strip = tonumber(string.match(arg, ",strip([%d%.]+)"))
if what or beam then elseif strip then for i = 0, 11 do table.insert(at, strip + i / 20) end
else for s in string.gmatch(string.match(arg, ",t([%d%.;]+)") or "0.3;2.5;5;8.7;12;17;29;30.4;31.5;45", "[%d%.]+") do table.insert(at, tonumber(s)) end end
local from = os.clock()
for i, s in at do run(s) if has("side") then local cam = WS.CurrentCamera local base = CFrame.new(e.x, 2600, -9000) cam.FieldOfView = 34 cam.CFrame = CFrame.lookAt((base * CFrame.new(-15, 4, -5)).Position, (base * CFrame.new(0, 3.4 + e.y * 0.6, 0)).Position) end shot(string.format("mill_%s_%02d", (string.gsub(arg, "%W", "_")), i), if hud then nil else "3d") end
local count = 0 for _, p in WS:GetDescendants() do if p:IsA("BasePart") and (p:FindFirstAncestor("Mill") or p:FindFirstAncestor("Live")) then count += 1 end end
print("ДЕТАЛЕЙ", count, "секунд на прогон", os.clock() - from, "игры", now)
return done()
