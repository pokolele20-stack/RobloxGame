-- build:phone:teach[:ru|:en[:t1t2]]: обучение новичка по шагам и карточки с бонусом. Разом все шаги не влезают в ответ облака, поэтому по частям: t1, t2t3, t4t5.
-- Стройка во дворе, настоящий код Build и YardDecor. build:phone, build:se, build:pc; второе слово оставляет один кадр (camp rise hand tap drop drag full close). build:phone:tight: площадка для зверя, три случая.
local arg = string.split("--ARG", ":")
local size, only = arg[1], arg[2]
local Plots, Decor, Yards, Build, Things = require(Shared.Plots), require(Shared.Decor), mod("Yard"), mod("Build"), mod("YardDecor")
env.view = if size == "phone" then Vector2.new(844, 390) elseif size == "se" then Vector2.new(667, 375) else Vector2.new(1280, 720)
mod("L10n").ru = if arg[3] then arg[3] == "ru" else size ~= "pc"
if size ~= "pc" then mod("Controls").device = function() return "touch" end end
local pets, crew = team({ "storm_wolf:normal:300", "sun_lion:normal:600", "frost_jerboa:normal:90" })
State.set(state({ speed = 90000, coins = 5300, best = 12000, pets = pets, team = crew, hatched = 9, runs = 20, settings = { g_done = true } }))
me.FindFirstChild = function() end
me.attrs.Plot, me.attrs.Home, me.attrs.Running = 1, "storm_wolf:normal:30,sun_lion:normal:60,frost_jerboa:normal:9", false
me.attrs.Decor, me.attrs.Box = Decor.pack(Decor.START[3]), 14
if only == "teach" then me.attrs.Home, me.attrs.Decor, me.attrs.Box = "frost_jerboa:normal:9,storm_wolf:normal:5", Decor.pack(Decor.START[1]), 0 end
if only == "tight" then -- крупные жильцы и двор, где есть все три случая: просторно, тесно, закрыл соседа
	me.attrs.Home = "sun_lion:normal:60,frost_mammoth:normal:9"
	local own = {}
	for _, q in { { "fire", 1, 8 }, { "nest", 1, 12, 1 }, { "bench", 5, 9, 1 }, { "fir", 0, 0 }, { "fir", 16, 0 }, { "den", 13, 15, 1 }, { "fountain", 8, 21 }, { "tent", 13, 6 }, { "lantern", 11, 1 } } do table.insert(own, { id = q[1], cx = q[2], cz = q[3], r = q[4] or 0 }) end
	me.attrs.Decor = Decor.pack(own)
end
-- Ответчик на договоре Yard.Edit: считает так же, как экран.
local have, list, rev, box = {}, Decor.unpack(me.attrs.Decor), 0, me.attrs.Box
for _, t in list do have[t.id] = (have[t.id] or 0) + 1 end
if only ~= "teach" then have.fence, have.ball = if only == "tight" then nil else 4, 1 end
answers.Setting = function() return { ok = true } end
answers["Yard.Edit"] = function(q)
	if q.rev == rev then
		if q.op == "load" then list = Decor.unpack(q.L) elseif q.op == "take" then table.remove(list, q.i) elseif q.op == "move" then list[q.i] = { id = list[q.i].id, cx = q.cx, cz = q.cz, r = q.r }
		elseif q.op == "gift" then have.box = (have.box or 0) + 1
		else if q.op == "buy" then have[q.id] = (have[q.id] or 0) + 1 box -= Decor.items[q.id].cost end table.insert(list, { id = q.id, cx = q.cx, cz = q.cz, r = q.r }) end
		rev += 1
	end
	me.attrs.Decor, me.attrs.Box = Decor.pack(list), box
	return { ok = true, data = { rev = rev, L = Decor.pack(list), own = table.clone(have), box = box } }
end
Hud.init() Windows.init() Camp.build() Things.init() Build.init()
local base, t0 = Plots.yard(1), 10000
Yards.now = function() return t0 end
Yards.init()
root.CFrame = CFrame.lookAt((base * CFrame.new(4, 3.4, 20)).Position, (base * CFrame.new(0, 3.4, 60)).Position)
WS.CurrentCamera.FieldOfView = 70
local function step(n) for _ = 1, n do t0 += 1 / 30 frame(1 / 30, true) Yards.tick(1 / 30) Things.update(1 / 30, true) Build.update(1 / 30) task.wait() end end
WS.CurrentCamera.CFrame = CFrame.lookAt((base * CFrame.new(4, 11, 6)).Position, (base * CFrame.new(0, 3, 45)).Position)
WS.CurrentCamera.Focus = root.CFrame
step(120)
local plain = shot
shot = function(name) if (not only or only == name) and (not arg[4] or string.find(arg[4], string.sub(name, 1, 2), 1, true)) then drawSigns() plain(`build_{size}_{name}{if arg[3] then "_" .. arg[3] else ""}`) end end
Hud.friends()
shot("camp")
if only == "hud" then -- кнопка рядом с кнопкой друга и ящик в итоге заезда
	Hud.mate = function() return "one", { UserId = 2, DisplayName = "Masha" } end
	Hud.friends() step(2) only = nil shot("mate")
	Hud.result({ coins = 640, eggs = { "egg_snow" }, distance = 2650, best = false, wild = {}, lost = 0, box = 1 }, { d = 2650, zone = 1 }) step(20) shot("result")
	return done()
end
Build.open()
if only == "teach" then
	only = nil
	local function named(name) for _, o in gui.Build:GetDescendants() do if o.Name == name then return o end end end
	local function tap(name) -- кнопка под пальцем: в проверке нет Roblox, который бы её нажал
		Build.press("f", Vector2.new(env.view.X - 5, env.view.Y - 5), false, true) step(1) Build.release("f")
		if name == "check" then Build.key(Enum.KeyCode.E) else Build.close() end
	end
	step(60) shot("t1_a") step(18) shot("t1_b") step(20) shot("t1_c")
	if string.find(arg[4] or "", "t9", 1, true) then Build.key(Enum.KeyCode.R) for _, o in gui.Build:GetDescendants() do if o.Name == "box" then Build.press("f", Vector2.new(48, 100), false, false) Build.release("f") end end end
	local card = named("box")
	local at = card.Position
	local k = env.view.X / (gui.Build:FindFirstChildWhichIsA("Frame").AbsoluteSize.X * (env.view.Y / 720)) -- карточка в пикселях
	local z = named("Shelf").Size.Y.Offset / env.view.Y
	local from = Vector2.new(at.X.Offset + card.Size.X.Offset / 2, at.Y.Offset + card.Size.Y.Offset / 2) / z
	Build.press("f", from, true, false) Build.drag("f", from + Vector2.new(60, 4)) step(4)
	local to = Vector2.new(env.view.X * 0.6, env.view.Y * 0.62)
	Build.drag("f", from:Lerp(to, 0.6)) step(4) Build.drag("f", to) step(10) shot("t2_drag")
	Build.release("f") step(20) shot("t3_plus") step(16) shot("t3_fly") step(40) shot("t3_tick")
	tap("check") step(36) shot("t4_exit")
	tap("cross") step(12) shot("t5_fall") step(34) shot("t5_end")
	return done()
end
step(10) shot("rise")
step(52) shot("hand") step(18)
if only == "strip" then -- падение и уборка подряд
	only = nil
	local at = Vector2.new(690, 470)
	step(20)
	Build.press("f", Vector2.new(100, 110), false, false) Build.drag("f", at - Vector2.new(60, 0)) step(4) Build.drag("f", at) step(6)
	Build.release("f") step(30)
	for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g ~= signs then g.Enabled = false end end
	Build.key(Enum.KeyCode.C)
	for i, n in { 1, 3, 2, 1, 1, 2, 3, 5 } do step(n) shot("s" .. i) end
	step(20) Build.key(Enum.KeyCode.Delete)
	for i = 9, 11 do step(2) shot("s" .. i) end
	return done()
end
if only == "tight" then
	only = nil
	local cam, V = WS.CurrentCamera, env.view
	local Kit, worst, frames, sum = require(Client.play.Kit), 0, 0, 0 -- сколько стоит расчёт площадки
	local slice = Kit.slice
	Kit.slice = function(co, till) local a = os.clock() slice(co, till) a = os.clock() - a worst = math.max(worst, a) frames += 1 sum += a end
	local touch = size ~= "pc"
	local function at(cx, cz) -- точка экрана, где вещь в руке встанет на эту клетку: палец на 34 точки ниже
		local q = cam.CFrame:PointToObjectSpace(base * (Decor.at({ id = "ball", cx = cx, cz = cz, r = 0 }).Position))
		local f = V.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -q.Z
		return Vector2.new(V.X / 2 + q.X * f, V.Y / 2 - q.Y * f + (if touch then 34 else 0))
	end
	local tip = Instance.new("Frame") -- подушечка пальца, 9 мм на телефоне
	tip.AnchorPoint, tip.Size, tip.BackgroundColor3, tip.BackgroundTransparency, tip.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(52, 52), Color3.fromHex("C98F6B"), 0.35, 50
	Instance.new("UICorner", tip).CornerRadius = UDim.new(0.5, 0)
	local over = Instance.new("ScreenGui") over.IgnoreGuiInset, over.DisplayOrder, over.Parent = true, 99, gui
	tip.Visible, tip.Parent = touch, over
	local function to(cx, cz) local p = at(cx, cz) tip.Position = UDim2.fromOffset(p.X, p.Y) Build.drag("f", p) step(14) end
	Build.press("f", Vector2.new(40, 100), touch, false)
	Build.drag("f", Vector2.new(V.X * 0.4, 104)) step(4)
	to(8, 13) shot("roomy")
	to(13, 22) step(6) shot("tight")
	to(12, 3) Build.release("f") tip.Visible = false step(24) shot("closed")
	Build.key(Enum.KeyCode.E) step(6) shot("after")
	print(string.format("СЧЁТ худший кадр %.2f мс, кадров %d, всего %.1f мс", worst * 1000, frames, sum * 1000))
	return done()
end
local V, k = env.view, if size == "pc" then 92 else 78
local function act(name) for _, o in gui.Build:GetDescendants() do if o.Name == name then return o end end end
-- С полки под пальцем: первая карточка едет на занятое место.
Build.press("f", Vector2.new(8 + k * 1.5 + 8, 60 + k / 2), size ~= "pc", false)
Build.drag("f", Vector2.new(V.X * 0.4, V.Y * 0.5)) step(3)
Build.drag("f", Vector2.new(V.X * 0.5, V.Y * 0.52)) step(3)
Build.drag("f", Vector2.new(V.X * 0.62, V.Y * 0.62)) step(4) shot("drag")
Build.release("f") step(2) shot("drop")
step(40) shot("tap")
-- Стоящая вещь у края: кнопки не уходят с экрана.
for _ = 1, 3 do Build.key(Enum.KeyCode.C) step(12) end shot("full")
Build.key(Enum.KeyCode.E)
Build.close() step(10) shot("fall")
step(30) shot("close")
return done()
