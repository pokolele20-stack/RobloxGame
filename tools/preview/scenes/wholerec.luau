-- Весь вход на настоящем Main, после tools/promo/trailer/rec.luau: загрузка, начало, погоня, пропасть, дом. wholerec:0-6 секунды записи.
-- old: тело R6, ru, phone, idle: ни одного нажатия, skip: пропуск в каждой сцене, p2: номер площадки, sixty/slow: 60 и 24 кадра в секунду в расчёте.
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
local two = { pets = { a = { s = "frost_jerboa", m = "normal", x = 0 }, b = { s = "ember_tarsier", m = "normal", x = 0 } }, team = { "a", "b" } }
answers["State.Get"] = state({ intro = false, runs = 0, hatched = 0, settings = settings, pets = two.pets, team = two.team })
me.attrs.Plot = tonumber(string.match(arg, "p(%d)") or "1")
answers["Run.Start"] = function() return { ok = true, data = { intro = true, seed = 1, stats = State.data.stats, done = {} } } end
answers["Run.Finish"] = function()
	local plot = me.attrs.Plot
	State.set(state({ intro = true, runs = 1, hatched = 0, coins = 100, settings = settings, pets = two.pets, team = two.team, nests = { { egg = "egg_snow", at = os.time() - 1 } } }))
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
local calc = if string.find(arg, "sixty") then 2 else 1
local rate = if string.find(arg, "slow") then 24 else FPS
for i = 0, math.floor(to * rate + 0.5) do
	local at = i / rate
	local name = if Intro.active then "s" .. Intro.at() elseif RunView.active then (if s and s.d >= Fall.FROM then "конец" else "погоня") else "лагерь"
	if name ~= was then table.insert(out, name .. "@" .. string.format("%.1f", at)) was, mark = name, at end
	if skip and at - mark > 1 and at - mark < 1.05 then if Intro.active then Intro.skip() elseif name == "конец" then RunView.hurry() end end
	for _ = 1, calc do tapeClock += 1 / rate / calc _G.Step(1 / rate / calc) end
	FxRec.update(1 / rate)
	if at >= from then snap() end
	if i % 10 == 0 then task.wait() end
end
heard = {}
print(table.concat(out, " "))
return tapeOut()
