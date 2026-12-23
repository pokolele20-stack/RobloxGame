-- Фильм по кадрам. film:1 — секунды 0–3, film:2 — 3–6 и так далее; film:0,4,8 — точные секунды.
-- После 14,4 с идёт заезд. Слова в запросе: old — старое тело R6, phone — телефон, ru — по-русски.
local Film, Fx = mod("Film"), mod("Fx")
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("E8542F"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
local arg = "--ARG"
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil
real.Parent = WS
real.HumanoidRootPart.Anchored = true
me.Character = real
-- Пока в лагере нет флага yetiHidden, его йети здесь не строится.
local exists = Rig.exists
Rig.exists = function(id) return id ~= "yeti_king" and exists(id) end
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
if string.find(arg, "ru") then mod("L10n").ru = true Ui.russian() end
Hud.init() Windows.init() Camp.build()
local fresh = state({ intro = false, runs = 0 })
State.set(fresh)
Hud.show(false)
World.zone(1)
World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
local over = false
Film.play(function() return { ok = true } end, function()
	over = true
	Camp.far(false)
	RunView.begin(true, 5, fresh.stats)
end)
local times = {}
for n in string.gmatch(arg, "[%d%.]+") do table.insert(times, tonumber(n)) end
if #times == 1 and not string.find(arg, "%.") then local from = (times[1] - 1) * 3 times = {} for i = 0, 5 do times[i + 1] = from + 0.25 + i * 0.5 end end
local t = 0
for _, want in times do
	while t < want do
		World.update(1 / 30) Film.update(1 / 30) RunView.update(1 / 30) Camp.update(1 / 30, not over) Rig.flush()
		t += 1 / 30
	end
	shot(string.format("f%04d", want * 100))
end
return done()
