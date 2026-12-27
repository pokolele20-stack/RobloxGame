-- Весь вход на настоящем Main, после tools/promo/trailer/rec.luau: загрузка, начало, погоня, пропасть, дом. wholerec:0-6 секунды записи.
-- two: дважды замерзает снеговиком, old: тело R6, ru, phone, idle: ни одного нажатия, skip: пропуск в каждой сцене, skip ats3: только в третьей, skip atx: только в пропасти, p2: номер площадки, cost: цена кадра каждой части против погони, sixty/slow: 60 и 24 кадра в секунду в расчёте.
local arg = "--ARG"
local from, to = string.match(arg, "([%d%.]+)%-([%d%.]+)")
from, to = tonumber(from), tonumber(to)
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
WS:SetAttribute("Window", 8)
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("3F7DE6"), Color3.fromHex("3F7DE6")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("3F7DE6"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
real:Destroy()
real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
me.HasAppearanceLoaded = function() return true end
_G.Near = 420
local Sim = require(Shared.Sim)
local s
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local settings = if string.find(arg, "ru") then { ru = true } else {}
local mine = { pets = { a = { s = "frost_jerboa", m = "normal", x = 0 }, b = { s = "ember_tarsier", m = "normal", x = 0 } }, team = { "a", "b" } }
answers["State.Get"] = state({ intro = false, runs = 0, hatched = 0, settings = settings, pets = mine.pets, team = mine.team })
me.attrs.Plot = tonumber(string.match(arg, "p(%d)") or "1")
answers["Run.Start"] = function() return { ok = true, data = { intro = true, seed = 1, stats = State.data.stats, done = {} } } end
answers["Run.Finish"] = function()
	local plot = me.attrs.Plot
	State.set(state({ intro = true, runs = 1, hatched = 0, coins = 100, settings = settings, pets = mine.pets, team = mine.team, nests = { { egg = "egg_snow", at = os.time() - 1 } } }))
	me.attrs.Plot = plot
	return { ok = true, data = { intro = true, coins = 100, eggs = { "egg_snow" }, distance = 0, best = false } }
end
do
--MAIN
end
local Controls, Intro, Screen, Fall = mod("Controls"), mod("Intro"), mod("IntroScreen"), mod("IntroFall")
local idle, skip = string.find(arg, "idle") ~= nil, string.find(arg, "skip") ~= nil
Intro.auto = not idle
Controls.read = function()
	if idle or not s then return { steer = 0, jump = false, nitro = false, duck = false } end
	local jump, target, near = false, 0, math.huge
	for x = -19, 19 do
		local free = true
		for i = math.floor(s.d / 200), math.floor((s.d + 110) / 200) do for _, it in Sim.chunk(s, i) do
			if it.d > s.d - 4 and it.d < s.d + 100 and it.kind == "block" and math.abs(it.x - x) < it.r + 2.6 then free = false end
		end end
		if free and math.abs(x - s.x) < near then target, near = x, math.abs(x - s.x) end
	end
	for _, it in Sim.chunk(s, math.floor((s.d + s.v * 0.4) / 200)) do if it.kind == "bar" and it.d > s.d and it.d < s.d + s.v * 0.4 then jump = true end end
	return { steer = Sim.toward(s, target), jump = jump, nitro = s.energy >= 1, duck = false }
end
local out, was, mark = {}, "", 0
local cost, order = {}, {}
-- Детали в конусе камеры до 1300 studs: то, что рисует телефон.
local function count()
	local cam = WS.CurrentCamera
	local seen, casts = 0, 0
	local ty = math.tan(math.rad(cam.FieldOfView / 2)) local tx = ty * env.view.X / env.view.Y
	for _, p in WS.Live:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then
		local q, r = cam.CFrame:PointToObjectSpace(p.Position), p.Size.Magnitude / 2
		if q.Z < r and -q.Z < 1300 + r and math.abs(q.X) < -q.Z * tx + r * 1.5 and math.abs(q.Y) < -q.Z * ty + r * 1.5 then seen += 1 if p.CastShadow then casts += 1 end end
	end end
	return seen, casts
end
local only = string.match(arg, "at(s%d)") -- ats3: пропуск только в сцене 3, atx: только в пропасти
if string.find(arg, "atx") then only = "конец" end
local froze, ice, two = 0, false, string.find(arg, "two") ~= nil
local calc = if string.find(arg, "sixty") then 2 else 1
local rate = if string.find(arg, "slow") then 24 else FPS
for i = 0, math.floor(to * rate + 0.5) do
	local at = i / rate
	local name = if Intro.active then "s" .. Intro.at() elseif RunView.active then (if s and s.d >= Fall.FROM then "конец" else "погоня") else "лагерь"
	if name ~= was then table.insert(out, name .. "@" .. string.format("%.1f", at)) was, mark = name, at end
	if skip and (not only or name == only) and at - mark > 1 and at - mark < 1.05 then if Intro.active then Intro.skip() elseif name == "конец" then RunView.hurry() end end
	if two and Intro.active and Intro.at() == 3 then -- не отпускает кнопку, пока дважды не станет снеговиком
		local iced = (Intro.state().frost or 0) > 0.5
		if iced and not ice then froze += 1 end
		ice = iced
		Screen.hold = froze < 2 and Intro.state().w <= 0
	end
	local began = os.clock()
	for _ = 1, calc do tapeClock += 1 / rate / calc _G.Step(1 / rate / calc) end
	if string.find(arg, "cost") then
		local c = cost[name]
		if not c then c = { ms = {}, seen = 0, casts = 0, n = 0, most = 0 } cost[name] = c table.insert(order, name) end
		table.insert(c.ms, (os.clock() - began) * 1000)
		if i % 15 == 0 then local a, b = count() c.seen += a c.casts += b c.n += 1 c.most = math.max(c.most, a) end
	end
	FxRec.update(1 / rate)
	if at >= from then snap() end
	if i % 10 == 0 then task.wait() end
end
do -- чем кончился вход: игрок свободен, камера и экран лагеря на месте, шапка на голове
	local char = me.Character
	local h, r, head = char:FindFirstChildOfClass("Humanoid"), char.HumanoidRootPart, char.Head
	local hat = 0
	for _, p in WS:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 and not p:IsDescendantOf(char) and (p.Position - head.Position).Magnitude < 1.6 then hat += 1 end end
	local shown = gui.Camp:FindFirstChildWhichIsA("Frame")
	table.insert(out, `\nконец: закреплён {r.Anchored}, шаг {h.WalkSpeed}, сидит {h.Sit}, камера {WS.CurrentCamera.CameraType.Name}, лагерь виден {shown ~= nil and shown.Visible}, деталей у головы {hat}`)
end
if two then table.insert(out, `снеговиков {froze}`) end
heard = {}
for _, name in order do
	local c, sum = cost[name], 0
	for _, v in c.ms do sum += v end
	table.sort(c.ms)
	table.insert(out, string.format("\n%s | кадр средн %.2f p95 %.2f макс %.1f мс | в кадре %d, больше всего %d, с тенью %d", name, sum / #c.ms, c.ms[math.ceil(#c.ms * 0.95)], c.ms[#c.ms], c.seen / math.max(1, c.n), c.most, c.casts / math.max(1, c.n)))
end
print(table.concat(out, " "))
return tapeOut()
