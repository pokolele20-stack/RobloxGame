-- Вышка. Дела: climb лезет (_gulp глянул вниз), wait у края, zip один (_two, _three гирляндой), end только колокол, drop отпустил руки, look вид. Конец: _flip, _splat. _second, _third: я не первый.
local Rules = require(Shared.Tower)
local Y = Rules.AT
base = Y
local L = Rules.LONG
VIEW = { side = { V3(34, 24, 6), V3(0, 18, 0), 62 }, wide = { V3(120, 60, -60), V3(0, 14, -120), 60 }, front = { V3(-6, 31.5, -16), V3(0, 29.5, -3), 58 }, ladder = { V3(9, 6, 20), V3(0, 9, 7), 60 }, bell = { V3(24, 10, -(L + 6)), V3(0, 9, -(L + 6)), 60 }, far = { V3(30, 14, -(L - 40)), V3(0, 9, -(L + 8)), 55 }, near = { V3(8, 5, -4), V3(0, 3, 0), 55 }, along = { V3(14, 1, -3), V3(0, 2, 0), 60 }, prof = { V3(10, 2.5, 1), V3(0, 2.5, 0), 55 } }
local roll = if has("splat") then 0.9 else 0.3
yaw0 = math.atan2(-Y.LookVector.X, -Y.LookVector.Z) + 0.5
local up = not (what == "climb" or what == "look")
stand(real, if up then Y * CF(2.5, Rules.TOP, 3) else Y * CF(4, 0, 15) * A(0, 0.5, 0))
warmup()
if view ~= "film" then clearFar((Y * CF(0, 0, -L / 2)).Position, 260) end
KEEP = {}
extra = function(put)
	local o = { things = {} }
	for _, m in Rig.root:GetDescendants() do if m:IsA("BasePart") and (string.find(m.Parent.Name, "tower_cart") or string.find(m.Parent.Name, "tower_bell")) and m.Position.Y > -50 then table.insert(o.things, { m.Parent.Name .. "/" .. m.Name, put(m) }) end end
	return o
end
local many = if has("three") then 3 elseif has("two") then 2 else 1
local list = { me }
for i = 2, many do local p, m = guest(i - 1, ({ 0.86, 1.1, 0.95 })[i - 1]) stand(m, Y * CF(-2.5, Rules.TOP, i * 1.6)) table.insert(list, p) end
if has("second") then list[1], list[2] = list[2], list[1] end
if has("third") then list[1], list[3] = list[3], list[1] end
table.insert(tickers, function() for _, p in list do local one = Place.all[p] if p ~= me and one and one.mark then stand(p.Character, one.shown) end end end)
if view == "near" or view == "along" or view == "prof" then follow = function() local one = Place.all[me] local at = one and one.shown or Y local _, yaw = Y:ToEulerAnglesYXZ() return CF(at.Position) * A(0, yaw, 0) end end
local n = #list
local function far(p, at) return ((at - p.Character.HumanoidRootPart.Position) * V3(1, 0, 1)).Magnitude end
local function zip(at) for i, p in list do set(p, "tower", "zip", i * 10 + n, roll, at) end end
local function hang(at) for i, p in list do set(p, "tower", "hang", i, -Rules.WALK, at) end end
local function free() for _, p in list do p.attrs.Place = nil end end
if what == "look" then run(0.4)
elseif what == "climb" then
	local r = if has("gulp") then 0.1 else 0.8
	local walk = Rules.walk(far(me, (Y * Rules.FOOT).Position))
	set(me, "tower", "climb", math.floor(walk * 100), r) run((Rules.climb(r, walk))) me.attrs.Place = nil run(0.6)
elseif what == "wait" then
	for i, p in list do set(p, "tower", "hang", i, -Rules.walk(far(p, (Y * Rules.spot(i)).Position))) run(0.8) end run(4.6)
elseif what == "zip" then
	hang(now - 5) warm(0.5) run(0.2) zip(now) run(Rules.long(n)) free() run(0.8)
elseif what == "end" then
	hang(now - 5) warm(0.5) zip(now - Rules.stop(n) + 1.4) warm(0.4) run(1 + Rules.KICK + Rules.LAND) free() run(0.8)
elseif what == "drop" then
	hang(now - 5) warm(0.5) zip(now - 3) warm(0.4) run(0.6) for i, p in list do set(p, "tower", "drop", i * 10 + n, 4) end run(Rules.DROP) free() run(0.6)
end
return tapeOut()
