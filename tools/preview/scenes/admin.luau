-- Админ: admin, admin:ru, admin:phone. Список игроков, вещи, переспрос, плашка о входе и метка над головой.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600", "storm_wolf:normal:400" })
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e7, rate = 5200, coins = 75000, pets = pets, team = t, slots = 4, best = 12480, tread = 4, rebirths = 2, hatched = 60, runs = 30, journey = { Step = 8, Have = 1757 } }))
me.attrs.Admin = true
me.GetAttributeChangedSignal = function() return born.Event end
root.CFrame = State.campSpawn()
local Panel = mod("AdminPanel")
Panel.init()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "")
me.attrs.Tag = "FF62B0Best sledder"
Panel.wear(me.Character) Panel.badge(me)
shot("admin_join" .. tail)
Hud.top():FindFirstChild("AdminPlate"):Destroy()
local guest = {}
for i, name in { "SnowyPaws", "Vanya_2014", "xXFrostKingXx", "Mila" } do
	guest[i] = setmetatable({ DisplayName = name, Name = name, UserId = i + 10 }, { __index = me })
	table.insert(env.players, guest[i])
end
local function look(name)
	for _ = 1, 3 do frame(1 / 30, true) end
	shot("admin_" .. name .. tail, "gui")
end
Panel.open() look("list")
Panel.open(guest[2], "pets") look("pets")
Panel.open(guest[2], "items") look("items")
Panel.open(guest[2], "stats") look("stats")
Panel.open(guest[2], "tags") look("tags")
Panel.open(guest[2], "pets", true) look("ban")
return done()
