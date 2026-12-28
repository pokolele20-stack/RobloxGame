-- Черновик: зверь соседа на один заезд. lend:phone_ru, lend:phone_en, lend:wide_ru. Настоящие детали интерфейса игры, самих окон в src ещё нет.
-- 1 гость у чужого зверя, 2 хозяину пришла просьба, 3 зверь вернулся к хозяину.
local small = string.find("--ARG", "phone") ~= nil
env.view = if small then Vector2.new(844, 390) else Vector2.new(1280, 720)
local Yard, L10n, Ask, Ui, DH = mod("Yard"), mod("L10n"), mod("YardAsk"), mod("Ui"), mod("DuelHud")
local now = 14.3
local Sky = require(Shared.Weather) Sky.of = function() return Sky.list[1] end
Yard.now = function() return now end
local C, V2, LEFT = Ui.C, Vector2.new, Enum.TextXAlignment.Left
local pets, t = team({ "sun_lion:normal:600", "snow_markhor:normal:80", "moss_shoebill:normal:80" })
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.attrs.Home, me.UserId = 4e6, 4, "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10", 1
L10n.choose(string.find("--ARG", "ru") ~= nil, if string.find("--ARG", "ru") then "ru-ru" else "en-us")
World.init() Hud.init() Windows.init() Camp.build() Yard.init() DH.init()
World.zone(1)
local cam = WS.CurrentCamera
local SAY = {
	ride = { "Ride", "В заезд" }, asks = { "wants to take your wolf", "просит твоего волка" }, one = { "One ride. Brings you coins.", "Один заезд. Вернётся с монетами." }, ok = { "Lend", "Дать" }, all = { "Always", "Всегда" }, no = { "Not now", "Не сейчас" },
	back = { "Your wolf is back", "Волк вернулся" }, with = { "Rode with Kit", "Ездил с Kit" }, take = { "Take", "Забрать" },
}
local lang = if string.find("--ARG", "ru") then "ru" else "en"
local ru = if lang == "ru" then 2 else 1
local function say(k) return SAY[k][ru] end
local phone = small
local function face(...) local parent, at, size, color = ... local ring = DH.face(parent, 1, at, size, color) local p = ring:FindFirstChildOfClass("ImageLabel") p.Image, p.BackgroundTransparency = "rbxassetid://900002", 1 end -- в игре тут лицо игрока
local function card(w, h, color, y)
	local gui = Ui.screen("Lend", 4)
	local f = Ui.panel(gui, if y then UDim2.new(0.5, 0, 0, y) else UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(w, h), color, if y then V2(0.5, 0) else V2(0.5, 0.5), "card")
	Ui.scale(f, if phone then 1.4 else 1)
	return f, gui
end
local function pet(f, at, size, tilt) local s = Ui.sticker(f, "storm_wolf.normal", at, UDim2.fromOffset(size, size), V2(0.5, 0.5)) s.Rotation = tilt or 0 return s end
local function line(f, text, x, y, w, px, o) o = o or {} o.raw = true o.align = o.align or LEFT return Ui.text(f, text, UDim2.fromOffset(x, y), UDim2.fromOffset(w, px + 10), Ui.fitpx(text, w - 4, px, true), o) end
do
	-- 1. Гость рядом с волком: под «Погладить» ряд, большие квадраты под палец.
	now = 14.3
	for _ = 1, 60 do
		local pet = Yard.all[me] and Yard.all[me].by.chief
		if pet then
			local at = pet.at.Position
			local back = Vector3.new(0.3, 0, -1).Unit
			local stand = Vector3.new(at.X, 3, at.Z) + back * 7
			char:PivotTo(CFrame.lookAt(stand, Vector3.new(at.X, 3, at.Z)))
			cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 70
			cam.CFrame = CFrame.lookAt(stand + back * 17 + Vector3.new(0, 6.5, 0), stand + Vector3.new(0, 3.5, 0))
		end
		now += 1 / 60
		World.update(1 / 60) Camp.update(1 / 60, true) Hud.campUpdate(1 / 60) Yard.tick(1 / 60) Rig.flush()
	end
	local on, p, s = Ask.rect()
	print("ask", on, p, s)
	local gui = Ui.screen("Lend", 2)
	local k = 1 / gui.Size.Y.Scale
	local size = if phone then 84 else 60
	local top = (p.Y + s.Y / 2) / k + 8
	local word = Ui.wide(say("ride"), 24 * size / 60) + size + 14
	local wide = size * 2 + 16 + word
	local x = p.X / k - wide / 2
	for n, id in { "treat", "ball" } do
		local b = Ui.button(gui, "", UDim2.fromOffset(x + (n - 1) * (size + 8), top), UDim2.fromOffset(size, size), if n == 1 then C.orange else C.violet, function() end, { pic = "chip" })
		local pic = Ui.sticker(b.frame, "treat", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(size * 0.8, size * 0.8), V2(0.5, 0.5))
		if n == 2 then pic.Image, pic.ImageRectSize, pic.ImageRectOffset = "rbxassetid://900001", Vector2.zero, Vector2.zero end
	end
	local b = Ui.button(gui, "", UDim2.fromOffset(x + 2 * (size + 8), top), UDim2.fromOffset(word, size), C.blue, function() end, { pic = "chip" })
	Ui.sticker(b.frame, "sled_husky", UDim2.new(0, size * 0.5, 0.5, -3), UDim2.fromOffset(size * 0.86, size * 0.86), V2(0.5, 0.5))
	Ui.text(b.frame, say("ride"), UDim2.fromOffset(size + 2, 0), UDim2.new(1, -size - 8, 1, -6), 24 * size / 60, { align = LEFT, raw = true })
	shot(`lend{if phone then "p" else "w"}_{lang}_1`)
	gui.Parent:Destroy()
	Ask.hide()
	-- 2. Хозяин у своей дорожки, просьба сверху, пятнадцать секунд.
	root.CFrame = State.campSpawn()
	for _ = 1, 30 do frame(1 / 30, true) end
	Ask.hide()
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
	local f, g2 = card(640, 214, C.blue, 2)
	Ui.rays(f, UDim2.fromOffset(540, 90), 0.2)
	face(f, UDim2.fromOffset(78, 70), 104, C.yellow)
	line(f, "Kit", 146, 12, 270, 36) line(f, say("asks"), 146, 56, 290, 25) line(f, say("one"), 146, 88, 290, 18, { color = Ui.DIM })
	pet(f, UDim2.fromOffset(536, 62), 150, 5)
	local _, fill = Ui.bar(f, UDim2.fromOffset(146, 120), UDim2.fromOffset(280, 14), C.yellow) fill.Size = UDim2.fromScale(0.7, 1)
	for n, o in { { "ok", C.green, 18, 226, 28 }, { "all", C.cyan, 254, 180, 26 }, { "no", C.slate, 444, 178, 22 } } do
		Ui.button(f, say(o[1]), UDim2.new(0, o[3], 1, -16), UDim2.fromOffset(o[4], 58), o[2], function() end, { anchor = V2(0, 1), px = o[5] })
	end
	shot(`lend{if phone then "p" else "w"}_{lang}_2`)
	g2.Parent:Destroy()
	-- 3. Вернулся: сколько проехал и что принёс.
	local r, g3 = card(500, 372, C.violet)
	Ui.rays(r, UDim2.fromOffset(110, 96), 0.2)
	pet(r, UDim2.fromOffset(104, 92), 196, -5)
	face(r, UDim2.fromOffset(176, 150), 62, C.yellow)
	line(r, say("back"), 212, 26, 272, 32) line(r, say("with"), 212, 72, 272, 24, { color = Ui.DIM }) line(r, L10n.t("far", L10n.far(3480)), 212, 104, 272, 38, { color = C.yellow })
	local coins = "+" .. L10n.num(1240)
	Ui.sticker(r, "coin", UDim2.new(0.5, -Ui.wide(coins, 48) / 2 - 12, 0, 226), UDim2.fromOffset(62, 62), V2(0.5, 0.5))
	Ui.text(r, coins, UDim2.new(0.5, 26, 0, 196), UDim2.fromOffset(400, 60), 48, { anchor = V2(0.5, 0), raw = true })
	Ui.button(r, say("take"), UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(260, 74), C.green, function() end, { anchor = V2(0.5, 1), px = 34 })
	shot(`lend{if phone then "p" else "w"}_{lang}_3`)
	g3.Parent:Destroy()
end
return done()
