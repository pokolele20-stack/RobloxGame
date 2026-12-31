-- Игра с друзьями: кнопки, выбор попутчика, приглашение, встреча. friends:<что>[:ru][:phone]. Без phone экран 1920×1080.
-- result: лист итога, camp: лагерь, pick: выбор, invite: карточка у друга, came: встреча. Проверочные имена выдуманы.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
env.view = if small then Vector2.new(844, 390) else Vector2.new(1920, 1080)
local acts = {} do local Ui = mod("Ui") local real = Ui.button Ui.button = function(p, text, pos, size, color, act, o) local b = real(p, text, pos, size, color, act, o) table.insert(acts, { b, act }) return b end end
local DuelHud = mod("DuelHud")
me.GetAttributeChangedSignal = function() return Instance.new("BindableEvent").Event end
Hud.init() Windows.init() Camp.build() DuelHud.init()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120", "sun_lion:gold:60" })
local base = { speed = 8e4, coins = 7500, pets = pets, team = t, best = 6480, runs = 30, world = 2, wins = 4, sled = "sled_moss", sleds = { sled_start = true, sled_moss = true }, settings = { g_done = true }, nests = { { egg = "egg_snow", at = os.time() } } }
local others = {}
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Tundra88" } do
	local at = { Speed = 10 ^ (i + 2.3), Best = ({ 900, 3400, 7200, 11800 })[i], Wins = ({ 7, 0, 134, 0 })[i], Running = i == 2 or nil }
	others[i] = setmetatable({ DisplayName = n, Name = n, UserId = i + 20, GetAttribute = function(_, k) return at[k] end }, { __index = me })
end
Hud.invite = function() end Hud.who()
-- Портреты Roblox в просмотр не приходят: вместо них лица из tools/preview/faces.py.
do local take = shot shot = function(...) for _, o in gui:GetDescendants() do local id = o:IsA("ImageLabel") and string.match(o.Image, "HeadShot&id=(%d+)") if id then o.Image = "rbxassetid://" .. 900000 + id end end return take(...) end end
local kind, who = "out", nil
Hud.mate = function() return kind, who end
local function crowd(n) table.clear(env.players) env.players[1] = me for i = 1, n do env.players[i + 1] = others[i] end kind, who = if n == 0 then "out" elseif n == 1 then "one" else "many", if n == 1 then others[1] else nil Hud.who() Hud.friends() end
State.set(state(base))
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "")
local ended = { coins = 1240, eggs = { "egg_snow" }, distance = 4100, best = false, wild = {}, lost = 0 }
local what = arg[1]
if what == "result" then
	for _, n in { 0, 1 } do crowd(n) Hud.result(ended, { d = 4100, zone = 1 }) shot("fr_result" .. n .. tail) Hud.closeResult() end
elseif what == "side" then -- Д2: лица сбоку от листа, одно нажатие на любого
	crowd(4) kind = nil Hud.result(ended, { d = 4100, zone = 1 })
	local f, C = gui.Over:FindFirstChildWhichIsA("ImageLabel", true), Ui.C
	if small then f.Position -= UDim2.fromOffset(150, 0) end
	local side = Ui.panel(f, UDim2.new(1, 6, 0.5, 0), UDim2.fromOffset(226, 470), C.blue, Vector2.new(0, 0.5))
	Ui.text(side, mod("L10n").t("to_friend"), UDim2.fromOffset(10, 8), UDim2.new(1, -20, 0, 40), 24)
	for i = 1, 3 do
		local b = Ui.button(side, "", UDim2.new(0.5, 0, 0, 54 + (i - 1) * 100), UDim2.fromOffset(198, 94), if i < 3 then C.green else C.slate, function() end, { anchor = Vector2.new(0.5, 0), pic = "card" }).frame
		DuelHud.face(b, 20 + i, UDim2.fromOffset(46, 43), 64, C.yellow) Ui.text(b, others[i].Name, UDim2.fromOffset(82, 0), UDim2.new(1, -90, 1, -7), Ui.fitpx(others[i].Name, 66, 17, true), { raw = true })
	end
	Ui.button(side, mod("L10n").t("to_out"), UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(198, 78), C.cyan, function() end, { anchor = Vector2.new(0.5, 1), px = 20 })
	shot("fr_side" .. tail)
elseif what == "camp" then
	for _, n in { 0, 1, 4 } do crowd(n) shot("fr_camp" .. n .. tail) end
elseif what == "pick" then
	crowd(4) DuelHud.pick({ { id = 21, name = "NordicFox", busy = false, pal = true }, { id = 22, name = "Pavel_2014", busy = true, pal = true }, { id = 23, name = "sledqueen", busy = false, pal = false }, { id = 24, name = "Tundra88", busy = false, pal = false } }, 2, function() end, function() end, function() end, function() end) shot("fr_pick0" .. tail)
	for _, n in { "Mate1", "Mate3" } do for _, row in acts do if row[1].frame.Name == n then row[2]() end end end shot("fr_pick" .. tail) DuelHud.closeCard()
	DuelHud.strip(21, "NordicFox", "to_ask", 15, function() end, nil, { id = 23, name = "sledqueen", busy = false, pal = false }) shot("fr_wait2" .. tail)
elseif what == "worlds" then -- выбор мира: один друг, три открытых мира и все восемь; второй друг едет туда же
	local Zones = require(Shared.Zones)
	for _, n in { 3, 8 } do base.best, base.speed = Zones.list[n].start + 10, 1e12 State.set(state(base)) crowd(1) DuelHud.pick({ { id = 21, name = "NordicFox", busy = false, pal = true } }, 1, function() end, function() end, function() end, function() end, 1) shot("fr_worlds" .. n .. tail) end
	DuelHud.pick({ { id = 22, name = "Pavel_2014", busy = false, pal = true } }, 1, function() end, function() end, function() end, function() end, 1, 5) shot("fr_worlds_second" .. tail)
	crowd(4) DuelHud.pick({ { id = 21, name = "NordicFox", busy = false, pal = true }, { id = 22, name = "Pavel_2014", busy = true, pal = true }, { id = 23, name = "sledqueen", busy = false, pal = false }, { id = 24, name = "Tundra88", busy = false, pal = false } }, 2, function() end, function() end, function() end, function() end) shot("fr_worlds_many" .. tail) DuelHud.closeCard()
	DuelHud.strip(21, "NordicFox", "to_ask", 15, function() end, function() end, nil, 5) shot("fr_worlds_wait" .. tail)
elseif what == "invite" then
	crowd(1)
	DuelHud.invite({ id = 21, name = "NordicFox", world = 2, wins = 7, ride = true, gift = true }, function() end) shot("fr_invite" .. tail) DuelHud.closeInvite()
	Hud.result(ended, { d = 4100, zone = 1 }) DuelHud.invite({ id = 21, name = "NordicFox", world = 2, wins = 7, ride = true }, function() end) shot("fr_invite_over" .. tail) DuelHud.closeInvite() Hud.closeResult()
elseif what == "came" then
	crowd(1)
	DuelHud.strip(21, "NordicFox", "to_learn") shot("fr_came_new" .. tail)
	DuelHud.strip(21, "NordicFox", "to_ask", 15, function() end) shot("fr_wait" .. tail)
	DuelHud.strip(21, "NordicFox", "to_on_ride") shot("fr_on_ride" .. tail)
elseif what == "arrive" then -- вошёл по приглашению: уже стоит рядом с тем, кто звал, и видит его карточку
	crowd(1) char.Parent = nil
	local home = State.campSpawn()
	for i, c in { { "1D74D8", "F5CD30" }, { "E05A3A", "FFD8A8" } } do
		local look = Instance.new("HumanoidDescription")
		for part, hex in { Head = c[2], LeftArm = c[1], RightArm = c[1], Torso = c[1], LeftLeg = "2B2B4A", RightLeg = "2B2B4A" } do look[part .. "Color"] = Color3.fromHex(hex) end
		local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
		m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
		m.HumanoidRootPart.CFrame = home * CFrame.new(if i == 1 then 5 else 0, 0, 0) * CFrame.Angles(0, if i == 1 then 0.35 else -0.35, 0)
	end
	WS.CurrentCamera.CFrame = CFrame.lookAt((home * CFrame.new(2.5, 6.5, 13)).Position, (home * CFrame.new(2.5, 1.2, -6)).Position)
	shot("fr_near" .. tail)
	DuelHud.invite({ id = 21, name = "NordicFox", world = 2, wins = 7, ride = true, gift = true }, function() end) shot("fr_arrive" .. tail)
end
return done()
