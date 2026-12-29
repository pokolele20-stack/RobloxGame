-- Стройка во дворе, настоящий код Build и YardDecor. build:phone, build:se, build:pc; второе слово оставляет один кадр (camp rise hand tap drop drag full close).
local arg = string.split("--ARG", ":")
local size, only = arg[1], arg[2]
local Plots, Decor, Yards, Build, Things = require(Shared.Plots), require(Shared.Decor), mod("Yard"), mod("Build"), mod("YardDecor")
env.view = if size == "phone" then Vector2.new(844, 390) elseif size == "se" then Vector2.new(667, 375) else Vector2.new(1280, 720)
mod("L10n").ru = size ~= "pc"
local pets, crew = team({ "storm_wolf:normal:300", "sun_lion:normal:600", "frost_jerboa:normal:90" })
State.set(state({ speed = 90000, coins = 5300, best = 12000, pets = pets, team = crew, hatched = 9, runs = 20, settings = { g_done = true } }))
me.FindFirstChild = function() end
me.attrs.Plot, me.attrs.Home, me.attrs.Running = 1, "storm_wolf:normal:30,sun_lion:normal:60,frost_jerboa:normal:9", false
me.attrs.Decor, me.attrs.Box = Decor.pack(Decor.START[3]), 14
-- Ответчик на договоре Yard.Edit: считает так же, как экран.
local have, list, rev, box = {}, Decor.unpack(me.attrs.Decor), 0, 14
for _, t in list do have[t.id] = (have[t.id] or 0) + 1 end
have.fence, have.ball = 4, 1
answers["Yard.Edit"] = function(q)
	if q.rev == rev then
		if q.op == "load" then list = Decor.unpack(q.L) elseif q.op == "take" then table.remove(list, q.i) elseif q.op == "move" then list[q.i] = { id = list[q.i].id, cx = q.cx, cz = q.cz, r = q.r }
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
shot = function(name) if not only or only == name then drawSigns() plain(`build_{size}_{name}`) end end
Hud.friends()
shot("camp")
Build.open()
step(10) shot("rise")
step(70) shot("hand")
local V, k = env.view, if size == "pc" then 92 else 78
local function act(name) for _, o in gui.Build:GetDescendants() do if o.Name == name then return o end end end
-- С полки под пальцем: первая карточка едет на занятое место.
Build.press("f", Vector2.new(8 + k * 1.5 + 8, 60 + k / 2), size ~= "pc", false)
do local f = act("fence") print("fence", f.AbsolutePosition, f.AbsoluteSize) end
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
