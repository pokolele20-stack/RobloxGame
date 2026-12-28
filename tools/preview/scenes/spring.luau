-- Источник. Дела: enter весь вход, soak сидит, splash брызгает (_two в соседа, _capy в капибару, она отвечает), fly гейзер (_orange мандарин на чужой голове), look вид. _two, _four, _six: сколько в воде.
local Rules = require(Shared.Spring)
local Y = Rules.AT
base = Y
VIEW = { side = { V3(13, 10, -14), V3(0, 2.5, 0), 55 }, wide = { V3(-26, 18, -34), V3(0, 5, 0), 55 }, far = { V3(-14, 12, -42), V3(0, 9, 0), 45 }, toe = { V3(-6, 4.5, -9), V3(0, 3.5, -8.8), 45 }, near = { V3(1.2, 3.6, -5.6), V3(0, 3, 0), 48 }, prof = { V3(-6, 3.2, -1), V3(0, 2.4, 0), 48 }, capy = { V3(-2.5, 4.4, -2), V3(0, 3, 6.5), 50 } }
yaw0 = math.atan2(-Y.LookVector.X, -Y.LookVector.Z) + 0.4
stand(real, Y * CF(1.5, 0, -18.5) * A(0, math.pi + 0.3, 0))
warmup()
if view ~= "film" then clearFar(Y.Position, 60) end
KEEP = {}
extra = function(put)
	local o = { things = {} }
	for _, m in Rig.root:GetDescendants() do if m:IsA("BasePart") and (string.find(m.Parent.Name, "spring_orange") or string.find(m.Parent.Name, "spring_foam")) and m.Position.Y > -50 then table.insert(o.things, { m.Parent.Name, put(m) }) end end
	return o
end
local n = if has("six") then 6 elseif has("four") then 4 elseif has("two") then 2 else 1
local list = { me }
for i = 2, n do local p, m = guest(i - 1, ({ 1.12, 0.84, 0.95, 1.05, 0.9 })[i - 1]) stand(m, Y * CF(i, 0, -20)) list[i] = p end
if view == "near" or view == "prof" then follow = function() return Y * Rules.seat(1) end end
local function sit(p, i, b, at) set(p, "spring", "sit", i, b, at) end
local function all(at) for i, p in list do sit(p, i, -1, at) end end
local Workspace = game:GetService("Workspace")
local function heat(s) Workspace:SetAttribute("Spring", Rules.write(s)) end
heat({ level = 0.1, from = now, rate = 0, boom = -1e6, roll = 0 })
local function slap(p, to, back) p.attrs.Splash = string.format("%.2f:%d:%d", now, to, if back then 1 else 0) end
if what == "look" then run(0.5)
elseif what == "enter" then
	for i = 2, n do sit(list[i], i, -1, now - 9) end
	local walk = Rules.walk(((real.HumanoidRootPart.Position - (Y * Rules.FOOT).Position) * V3(1, 0, 1)).Magnitude)
	run(0.2) sit(me, 1, walk, now) run(walk + Rules.ENTER + 3.5) me.attrs.Place = nil run(0.6)
elseif what == "soak" then all(now - 3) warm(0.5) run(9)
elseif what == "splash" then
	all(now - 8) warm(0.5) run(0.3)
	if has("capy") then slap(me, 0, true) run(5.2) else slap(me, 2) run(1.1) slap(list[2], 1) run(1.2) slap(me, 2) run(0.5) slap(list[2], 1) run(2.2) end
elseif what == "fly" then
	all(now - 8) heat({ level = 0.8, from = now, rate = 0.1, boom = -1e6, roll = 0 }) warm(1.4) run(0.6)
	local roll = if has("orange") then 0.21 else 0.8
	heat({ level = 0, from = now + Rules.FLY, rate = 0, boom = now, roll = roll })
	for i, p in list do set(p, "spring", "fly", i, roll, now) end
	run(Rules.FLY) all(now) run(if has("orange") then 6.5 else 1)
end
return tapeOut()
