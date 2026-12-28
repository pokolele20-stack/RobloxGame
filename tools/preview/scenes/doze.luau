-- Спящий король йети. Дела: tickle один, four вчетвером до чиха, eye приоткрыл глаз, sneeze, hold сгрёб (_left левой лапой), free вызволили, drop отпустил сам, sleep просто спит.
local Rules = require(Shared.Doze)
local Y = Rules.AT
base = Y
VIEW = { side = { V3(27, 8.5, -33), V3(1.5, 8.2, -9), 55 }, front = { V3(-5, 12, -52), V3(0, 9, -6), 48 }, near = { V3(22, 5, -17), V3(6, 4.5, -17), 48 }, nearl = { V3(-22, 5, -19), V3(-6, 4.5, -17), 48 }, wide = { V3(-34, 16, -62), V3(0, 6, -18), 55 }, eye = { V3(13, 1.7, -30), V3(1.4, 6.3, -13), 62 }, close = { V3(12, 9, -26), V3(1.5, 9.5, -10), 40 }, hug = { V3(5, 9, -30), V3(0, 9, -8), 45 }, prof = { V3(30, 9, -11), V3(0, 7.5, -10), 45 } }
local hist = {}
local st = { kind = "calm", at = now, from = now, level = 0, rate = 0, who = 0, spot = 1 }
local function tell() WS:SetAttribute("Doze", Rules.write(st)) end
local function go(kind, spot) st = { kind = kind, at = now, from = now, level = 0, rate = 0, who = 1, spot = spot or 1 } tell() end
local function mood(level, n) st.level, st.from, st.rate = level, now, Rules.rate(st.kind, n) tell() end
tell()
yaw0 = math.pi / 2 + math.pi - 0.5
stand(real, Y * CF(6, 0, -32) * A(0, math.pi, 0))
warmup()
if view ~= "film" then clearFar(Y.Position, 75) end
extra = function(put)
	local o = { yeti = {}, things = {} }
	for name, i in Camp.yeti.index do o.yeti[name] = { Camp.yeti:node(name):GetComponents() } end
	for _, m in Rig.root:GetDescendants() do if m:IsA("BasePart") and string.find(m.Parent.Name, "doze_") and m.Position.Y > -50 then table.insert(o.things, { m.Parent.Name, put(m) }) end end
	o.laugh, o.kind = Rules.level(st, now), st.kind
	return o
end
local list = { me }
local four = what == "four" or has("four")
if four then for i = 2, 4 do local home = ({ 14, -5, -13 })[i - 1] local p, m = guest(i - 1, ({ 0.86, 1.1, 0.95 })[i - 1]) stand(m, Y * CF(home, 0, -33) * A(0, math.pi, 0)) table.insert(list, p) end end
table.insert(tickers, function() for _, p in list do local one = Place.all[p] if p ~= me and one and one.mark then stand(p.Character, one.shown) end end end)
local mine = if has("left") then 1 else 2
local function sit(i, p, at) set(p, "doze", "tickle", i, Rules.walk(i, p.Character.HumanoidRootPart.Position), at) end
local ORDER = if mine == 1 then { 1, 2, 3, 4 } else { 2, 4, 1, 3 }
local function all(at) for i, p in list do sit(ORDER[i], p, at and at - 0.1 * i) end end
if what == "map" then
	for _, m in Rig.root:GetDescendants() do if m:IsA("Model") and m:FindFirstChildWhichIsA("BasePart") then local c, z = m:GetBoundingBox() local o = Y:PointToObjectSpace(c.Position) if math.abs(o.X) < 45 and o.Z < 5 and o.Z > -75 and c.Position.Y < 30 then print(string.format("MAP %s x%.1f z%.1f y%.1f size %.1f %.1f %.1f", m.Name, o.X, o.Z, c.Position.Y, z.X, z.Y, z.Z)) end end end
	for _, p in Rig.root:GetDescendants() do if p:IsA("BasePart") and p.CanCollide then local o = Y:PointToObjectSpace(p.Position) if math.abs(o.X) < 45 and o.Z < 5 and o.Z > -75 then print(string.format("BOX %s x%.1f z%.1f y%.1f size %.1f %.1f %.1f %s", p.Name, o.X, o.Z, p.Position.Y, p.Size.X, p.Size.Y, p.Size.Z, p.Parent.Name)) end end end
elseif what == "sleep" then
	run(4)
elseif what == "tickle" then
	run(0.3) sit(mine, me) run(1.2) mood(0, 1) run(tonumber(string.match(arg, "_t(%d+)") or "") or 4)
elseif what == "four" then
	for i, p in list do sit(ORDER[i], p) run(0.35) end run(4.2) mood(0.3, 4) run(2.3) go("sneeze")
	for i, p in list do set(p, "doze", "blown", ORDER[i], 0) end run(4.4) for _, p in list do p.attrs.Place = nil end run(0.6)
elseif what == "caught" then -- чих застал в дороге: кого у корзины, кого на полпути
	for i, p in list do sit(ORDER[i], p) run(0.35) end run(1.6) mood(0.8, 1) go("sneeze") for i, p in list do set(p, "doze", "blown", ORDER[i], 0) end run(4.4) for _, p in list do p.attrs.Place = nil end run(0.6)
elseif what == "eye" then
	all(now - 5) mood(0.45, 1) warm(0.6) run(0.3) go("eye") run(2.5) st = { kind = "calm", at = now, from = now, level = 0.5, rate = 0.1, who = 0, spot = 1 } tell() run(0.8)
elseif what == "kick" then -- весь круг одного: подбежал, щекочет, получил пяткой
	run(0.2) sit(mine, me) local long = Rules.walk(mine, real.HumanoidRootPart.Position) run(long) mood(0, 1) run(1 / Rules.rate("calm", 1)) go("kick", mine) set(me, "doze", "kicked", mine, 0) run(Rules.KICKED) me.attrs.Place = nil run(0.5)
elseif what == "sneeze" then
	all(now - 5) mood(0.8, 1) warm(0.8) run(0.2) go("sneeze") for i, p in list do set(p, "doze", "blown", ORDER[i], 0) end run(4.4) for _, p in list do p.attrs.Place = nil end run(0.6)
elseif what == "hold" then
	all(now - 5) mood(0.8, 1) warm(0.8) run(0.2) go("hold", mine) set(me, "doze", "held", mine, 0) run(tonumber(string.match(arg, "_t(%d+)") or "") or 5)
elseif what == "free" then
	all(now - 9) go("hold", mine) set(me, "doze", "held", mine, 0) st.at -= 4 st.from -= 4 tell() set(me, "doze", "held", mine, 0, now - 4) warm(0.6)
	mood(0.3, #list - 1) run(0.8) mood(Rules.level(st, now) + 0.09, #list - 1) run(0.8) mood(0.75, #list - 1) run(1)
	go("laugh", mine) set(me, "doze", "flung", mine, 0) run(3.4) me.attrs.Place = nil run(1.4)
elseif what == "late" then
	go("hold", mine) st.at -= 5 st.from -= 5 tell() set(me, "doze", "held", mine, 0, now - 5) warm(0.4) run(12)
elseif what == "drop" then
	go("hold", mine) st.at -= 14 st.from -= 14 tell() set(me, "doze", "held", mine, 0, now - 14) warm(0.6) run(0.3) go("drop", mine) set(me, "doze", "slid", mine, 0) run(4.3) me.attrs.Place = nil run(0.8)
end
return tapeOut()
