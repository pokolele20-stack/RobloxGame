-- Горка. Дела: sit подошёл и сел, solo один, train вчетвером (_two вдвоём), late с места last (_last), spill спрыгнул, look просто горка. Конец: _legs, _miss, _neck, _tada.
local Rules = require(Shared.Hill)
local Y = Rules.AT
base = Y
VIEW = { side = { V3(70, 22, -60), V3(0, 9, -62), 60 }, front = { V3(16, 9, -176), V3(0, 10, -60), 55 }, top = { V3(-13, 28, -13), V3(0, 25.5, 4), 60 }, pile = { V3(4, 9, -160), V3(0, 4, -128), 55 }, back = { V3(12, 34, 46), V3(0, 18, -40), 60 }, wide = { V3(90, 60, -190), V3(0, 6, -60), 55 }, near = { V3(6, 4, -9), V3(0, 2, 0), 55 }, along = { V3(9, 4, -1), V3(0, 1.6, 0), 60 } }
local END = { legs = 0.05, miss = 0.04, neck = 0.6, tada = 0.9 }
local roll = 0.05
for name, r in END do if has(name) then roll = r end end
for _ = 1, 60 do local kind, hoop = Rules.ending(roll) if has("miss") then if kind == "legs" and not hoop then break end elseif has("tada") then break elseif hoop then break end roll += 0.007 end
local ROLLS = { roll, 0.62, 0.3, 0.93, 0.2 }
yaw0 = math.atan2(-Y.LookVector.X, -Y.LookVector.Z) + 0.4
stand(real, Y * CF(8, Rules.TOP, 9) * A(0, 1, 0))
warmup()
if view ~= "film" then clearFar((Y * CF(0, 0, -60)).Position, 125) end
extra = function(put)
	local o = { things = {} }
	for _, m in Rig.root:GetDescendants() do if m:IsA("BasePart") and string.find(m.Parent.Name, "hill_tube") and m.Position.Y > -50 then table.insert(o.things, { m.Parent.Name, put(m) }) end end
	return o
end
local many = if has("four") then 4 elseif has("two") then 2 else 1
if what == "train" and many == 1 then many = 4 end
local list = { me }
for i = 2, many do local p, m = guest(i - 1, ({ 0.86, 1.1, 0.95 })[i - 1]) stand(m, Y * CF(9, Rules.TOP, 6 + i * 4) * A(0, 1, 0)) table.insert(list, p) end
if has("last") then table.remove(list, 1) table.insert(list, me) end
if has("second") and many > 2 then list[1], list[2] = list[2], list[1] end
table.insert(tickers, function() for _, p in list do local one = Place.all[p] if p ~= me and one and one.mark then stand(p.Character, one.shown) end end end)
if view == "near" or view == "along" then follow = function() local one = Place.all[me] local at = one and one.shown or Y local _, yaw = Y:ToEulerAnglesYXZ() return CF(at.Position) * A(0, yaw, 0) end end
local n = #list
local function ride(at)
	for i, p in list do set(p, "hill", "ride", i * 10 + n, ROLLS[i], at) end
end
local LAST = 0
for i = 1, n do LAST = math.max(LAST, Rules.long(n, i, ROLLS[i])) end
if what == "look" then
	run(0.4)
elseif what == "sit" then
	for i, p in list do set(p, "hill", "sit", i, -Rules.walk(((Y * Rules.seat(i)).Position - p.Character.HumanoidRootPart.Position).Magnitude)) run(0.7) end run(4.5)
elseif what == "solo" or what == "train" then
	for i, p in list do set(p, "hill", "sit", i, 0, now - 5) end warm(0.5) run(0.3)
	ride(now) run(LAST) for _, p in list do p.attrs.Place = nil end run(0.8)
elseif what == "end" then
	for i, p in list do set(p, "hill", "sit", i, 0, now - 5) end warm(0.5)
	ride(now - Rules.hit(n, 1) + 0.9) warm(0.2) run(LAST - Rules.hit(n, 1) + 0.6) for _, p in list do p.attrs.Place = nil end run(0.8)
elseif what == "spill" then
	set(me, "hill", "sit", 1, 0, now - 5) warm(0.5) ride(now - 1) warm(0.2) run(1.6) set(me, "hill", "spill", 11, 2.8) run(3) me.attrs.Place = nil run(0.6)
end
return tapeOut()
