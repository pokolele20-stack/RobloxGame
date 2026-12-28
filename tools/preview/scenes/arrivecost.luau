-- Цена въезда и обочины: один и тот же кусок пути с ними и без, по очереди четыре раза. Числа, без картинок.
-- plain: просто заезд, как есть, работает и на версии без въездов: сравнивать версии несколькими прогонами.
-- head.luau + этот файл, --ARG: side (обочина мира 1, 45 с) или gate (въезд в мир 2, _w<n> в мир n), _two вдвоём за каюра.
local arg = string.split("--ARG", "_")
local has = function(x) return table.find(arg, x) ~= nil end
local what = arg[1]
local goal = 2 for _, a in arg do goal = tonumber(string.match(a, "^w(%d)$")) or goal end
local plain = what == "plain"
local function maybe(name) local ok, m = pcall(mod, name) return if ok then m else {} end
local PairView, Sim, Controls, Arrive, Roadside = mod("PairView"), require(Shared.Sim), mod("Controls"), maybe("Arrive"), maybe("Roadside")
local s, out, DEBUG = nil, {}, has("debug")
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
mod("Fx").smash = function() end
local two = has("two")
if two then
	local function human() local m = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15) m.Parent = WS m.HumanoidRootPart.Anchored = true return m end
	if real then real:Destroy() end
	local mine, other = human(), human()
	local pal = person("Olaf", {}, other) pal.UserId = 22
	me.Character, me.UserId, me.DisplayName = mine, 11, "Me"
	root = mine.HumanoidRootPart env.players = { me, pal }
	local old = Arrive.prepare if old then Arrive.prepare = function(s2, dt) return old(s2, dt, 0) end end
end
Hud.init()
if two then Windows.init() PairView.init() Camp.build() mod("DuelHud").init() Controls.device = function() return "touch" end end
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300", "night_panther:gold:200", "frost_jerboa:normal:100" })
State.set(state({ speed = Zones.list[math.min(goal, #Zones.list)].need * 1.3, world = goal - 1, pets = pets, team = t, best = if what == "gate" then Zones.list[goal].start - 900 else 9000, runs = 9, sled = "sled_husky", settings = SEEN }))
local stats = Balance.runStats(State.data.speed, {}, Balance.sledList[2])
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local own = 0
if Roadside.update then local old = Roadside.update Roadside.update = function(...) local a = os.clock() old(...) own += os.clock() - a end end
if what == "gate" then for _, k in { "prepare", "begin", "update", "view", "settle" } do local old = Arrive[k] if old then Arrive[k] = function(...) local a = os.clock() local q = table.pack(old(...)) own += os.clock() - a return table.unpack(q, 1, q.n) end end end end
local DT, n = 1 / 60, 0
local function step() frame(DT, false) n += 1 if n % 30 == 0 then task.wait() end end
-- Предметы перед камерой: видимые детали, из них полупрозрачные, работающие частицы. Считается между кадрами, время не портит.
local stock = { 0, 0, 0, 0 }
local function census()
	local cam = WS.CurrentCamera.CFrame
	stock[1] += 1
	for i, o in WS:GetDescendants() do
		if o:IsA("BasePart") and o.Transparency < 1 then
			local p = cam:PointToObjectSpace(o.Position)
			if p.Z < 0 and p.Z > -900 and math.abs(p.X) < -p.Z * 1.3 + 20 then stock[2] += 1 if o.Transparency > 0 then stock[3] += 1 end end
		elseif o:IsA("ParticleEmitter") and o.Enabled then stock[4] += 1 end
	end
end
-- Мерка машины: одна и та же работа между кадрами. Облако выдаёт то быструю, то медленную, без поправки разброс до 20 %.
local yard, mule = {}, {}
for i = 1, 40 do local p = Instance.new("Part") p.Anchored = true p.CFrame = CFrame.new(i * 3, -400, 0) p.Parent = WS mule[i] = p end
local function gauge()
	local a = os.clock()
	local cf, bag, spots = CFrame.new(1, 2, 3), {}, {}
	for i = 1, 1500 do cf = cf * CFrame.Angles(0.01, 0.02, 0) bag[i] = { cf.Position, math.sin(i) } end
	for i, p in mule do spots[i] = CFrame.new(i * 3, -400, bag[i][2]) end
	for _ = 1, 4 do WS:BulkMoveTo(mule, spots, Enum.BulkMoveMode.FireCFrameChanged) for i, p in mule do p.CFrame = spots[i] end end
	yard[#yard + 1] = (os.clock() - a) * 1000
end
local best = { {}, {} } -- тот же кадр пути в разных проходах: меньшее время, без случайных задержек машины
local seen, busyRows = {}, { {}, {} } -- кадры, когда сценка на виду: те же самые кадры без неё
local rows, mineRows, kinds, made = { {}, {} }, {}, {}, 0
WS.DescendantAdded:Connect(function(o) if string.find(o:GetFullName(), "arrive_") then made += 1 end end)
for pass = 0, 4 do -- нулевой проход греет запас, в счёт не идёт
	local on = pass % 2 == 0 or plain
	Arrive.OFF, Roadside.OFF = not on or has("off"), not on or has("off")
	RunView.begin(false, 977, stats, nil, nil, goal - 1, if what == "gate" then goal else goal - 1, nil, nil, if two then { drive = has("two"), id = 22, name = "Olaf", team = me.attrs.Team, sled = "sled_husky" } else nil)
	for i = 1, 160 do step() end
	if two then PairView.go(1) for i = 1, 9 * 60 do step() end end
	if what == "gate" then s.d, s.v = Zones.list[goal].start - 700, stats.cruise end
	made = 0
	local list = if pass == 0 then {} else rows[if on then 2 else 1]
	for i = 1, if what == "gate" then 60 * 14 else 60 * (if has("long") then 150 else 45) do
		if what == "side" and s.stop and s.d > s.stop - 400 then break end -- за воротами закрытого мира заезд кончается сам, и его итог пришёл бы в следующий проход
		s.ghost, s.lead, own = 99, 60, 0
		local a = os.clock() step() list[#list + 1] = (os.clock() - a) * 1000
		if what == "side" then
			if on and Roadside.scene and Roadside.scene.near and Roadside.scene.near < 440 then seen[i] = true end
			if pass > 0 and seen[i] then local r = busyRows[if on then 2 else 1] r[#r + 1] = list[#list] end
		end
		if DEBUG and on and i % 600 == 0 then out[#out + 1] = `т {math.floor(s.t)} d {math.floor(s.d)} zone {s.zone} egg3 {s.egg3 ~= nil} foe {s.foe ~= nil} giant {s.giant ~= nil} wild {s.wild ~= nil} swap {s.swap ~= nil} lesson {s.lesson ~= nil} lead {s.lead}` end
		if pass > 0 then local r = best[if on then 2 else 1] r[i] = math.min(r[i] or math.huge, list[#list]) end
		if pass > 0 and i % 60 == 0 then gauge() end
		if plain and pass > 0 and i % 450 == 0 then census() end
		if on and pass > 0 and (what ~= "gate" or Arrive.on) then
			mineRows[#mineRows + 1] = own * 1000
			local c = Roadside.scene
			if c and c.near and not c.seen then c.seen = true kinds[#kinds + 1] = `{c.id} {math.floor(c.d)} м на {math.floor(s.t)} с` end
		end
	end
	out[#out + 1] = `проход {pass}: деталей жителей создано в пути {made}, проехали {math.floor(s.d)}`
	RunView.stop()
	for i = 1, 5 do Rig.flush() task.wait() end
end
local function line(label, r) local q, sum = table.clone(r), 0 for _, x in q do sum += x end table.sort(q) out[#out + 1] = string.format("%-12s средн %6.3f  p95 %6.3f  p99 %6.3f  макс %6.2f", label, sum / #q, q[math.ceil(#q * .95)], q[math.ceil(#q * .99)], q[#q]) return sum / #q, q[math.ceil(#q * .95)] end
local a1, a2 = line("без", if plain then { 1 } else rows[1]) local b1, b2 = line("с ними", rows[2]) line(if what == "gate" then "въезд сам" else "обочина сама", mineRows)
out[#out + 1] = string.format("разница: средн %+.1f %%, p95 %+.1f %%", (b1 / a1 - 1) * 100, (b2 / a2 - 1) * 100)
if #busyRows[1] > 0 then
	local c1, c2 = line("кадры без", busyRows[1]) local e1, e2 = line("кадры с", busyRows[2])
	out[#out + 1] = string.format("только пока сценка на виду, кадров %d: средн %+.1f %%, p95 %+.1f %%", #busyRows[1], (e1 / c1 - 1) * 100, (e2 / c2 - 1) * 100)
end
do
	local d1, d2 = line("чистые", best[2])
	if not plain then
		local e1, e2 = line("чистые без", best[1]) out[#out + 1] = string.format("ЧИСТАЯ РАЗНИЦА: средн %+.1f %%, p95 %+.1f %%", (d1 / e1 - 1) * 100, (d2 / e2 - 1) * 100)
		if what == "side" then local p, q = {}, {} for i in seen do if best[1][i] and best[2][i] then p[#p + 1], q[#q + 1] = best[1][i], best[2][i] end end
			if #p > 0 then local g1, g2 = line("на виду без", p) local h1, h2 = line("на виду с", q) out[#out + 1] = string.format("ЧИСТАЯ НА ВИДУ: средн %+.1f %%, p95 %+.1f %%", (h1 / g1 - 1) * 100, (h2 / g2 - 1) * 100) end end
	end
end
do table.sort(yard) local m = yard[math.ceil(#yard / 2)] or 1 local w1, w2 = b1 / m, b2 / m out[#out + 1] = string.format("мерка машины %.3f, в мерках: средн %.4f p95 %.4f", m, w1, w2) end
if stock[1] > 0 then out[#out + 1] = string.format("предметы перед камерой %.0f, полупрозрачных %.1f, частиц %.1f", stock[2] / stock[1], stock[3] / stock[1], stock[4] / stock[1]) end
out[#out + 1] = "сценки: " .. table.concat(kinds, "; ")
print(table.concat(out, "\n")) return "[]"
