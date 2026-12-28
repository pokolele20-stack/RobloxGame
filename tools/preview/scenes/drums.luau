-- Барабаны. Дела: play1…play4 подошёл и играет, solo1…solo4 посреди партии, slam общий удар (_out погас, иначе взлёт), look вид. _four: играют четверо, _two двое.
local Rules = require(Shared.Drums)
base = CF(Rules.FIRE)
VIEW = { leap = { V3(12, 6, -5), V3(0, 6.6, 0), 55 }, side = { V3(13, 7, -13), V3(0, 3.5, 3), 60 }, wide = { V3(20, 24, -30), V3(0, 2, 0), 55 }, near = { V3(5, 4.6, -5.6), V3(0, 3, 0), 50 }, prof = { V3(9, 4.2, 0.5), V3(0, 3.2, -0.8), 45 }, fire = { V3(0, 5.5, -13), V3(0, 5.5, 0), 50 }, back = { V3(-6, 6, 9), V3(0, 3, 0), 55 } }
local i = tonumber(string.match(what, "%d")) or 1
yaw0 = Rules.ANGLES[i]
local list = { me }
stand(real, Rules.seat(i) * CF(3.5, 0, 5) * A(0, 0.4, 0))
warmup()
if view ~= "film" then clearFar(Rules.FIRE, 60) end
KEEP = {}
extra = function(put)
	local o = { things = {} }
	for _, m in Rig.root:GetDescendants() do if m:IsA("BasePart") and (string.find(m.Parent.Name, "drum_mallet") or string.find(m.Parent.Name, "drum_lid") or string.find(m.Parent.Name, "drum_skin")) then table.insert(o.things, { m.Parent.Name, put(m) }) end end
	return o
end
if view == "near" or view == "prof" or view == "back" or view == "leap" then follow = function() return Rules.seat(i) end end
-- Часы сцены ставим на нужную долю фразы
local want = if has("out") then "out" else "leap"
local function to(beat)
	local p = math.floor(now / (Rules.BEAT * Rules.PHRASE)) + 1
	while Rules.ending(p) ~= want do p += 1 end
	now = (p * Rules.PHRASE + beat) * Rules.BEAT
end
local others = {}
for k = 1, 4 do if k ~= i and (has("four") or has("two") and k <= (if i == 1 then 2 else 1)) then local p, m = guest(#others + 1, ({ 1.12, 0.86, 0.95 })[#others + 1]) stand(m, Rules.seat(k) * CF(0, 0, 3)) others[k] = p end end
local function sit(p, k, walk, at) set(p, "drums", "play", k, walk, at) end
if what == "look" then run(0.5)
elseif string.find(what, "play") then
	to(-3)
	for k, p in others do sit(p, k, 0.5, now - 8) end
	local far = ((real.HumanoidRootPart.Position - Rules.seat(i).Position) * V3(1, 0, 1)).Magnitude
	run(0.3) sit(me, i, Rules.walk(far), now) run(5) me.attrs.Place = nil run(0.6)
elseif string.find(what, "solo") then
	to(3) for k, p in others do sit(p, k, 0.5, now - 8) end sit(me, i, 0.5, now - 8) warm(0.5) run(8)
elseif string.find(what, "slam") then
	to(18) for k, p in others do sit(p, k, 0.5, now - 8) end sit(me, i, 0.5, now - 8) warm(0.5) run(7)
end
return tapeOut()
