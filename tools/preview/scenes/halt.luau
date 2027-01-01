-- Хранитель догнал и останавливает сани: SCENE=halt strip.sh halt_<мир>_<сани>_v<скорость>[_x-18|_x18][_two][_far<секунд>]. Кадры от поимки, камерой игры; вид сбоку и числа из той же записи (haltnum.py).
-- two: сани на двоих, смотрит каюр. Глазами друга: SCENE=pair strip.sh catch_1_start. _tall, _low, _old: тело. _f24, _f60: шагов в секунду. _hill: сразу за горкой.
-- event: ивент йети, хранитель крупнее.
-- wheel: поимка сразу за каруселью. bo, dive: через 2,4 с после поимки приходит Бо или прыгает друг.
local arg = string.split("--ARG", "_")
local has = function(x) return table.find(arg, x) ~= nil end
local function num(key) for _, a in arg do local n = string.match(a, "^" .. key .. "(%-?[%d%.]+)$") if n then return tonumber(n) end end return nil end
local zone, sled = tonumber(arg[2]), "sled_" .. (arg[3] or "husky")
local PairView, Guard, Way = mod("PairView"), mod("Guard"), mod("Path")
local V3 = Vector3.new
local cam = WS.CurrentCamera
FPS = num("f") or 30
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	if has("tall") then look.BodyTypeScale, look.ProportionScale, look.HeightScale = 1, 1, 1.05 end
	if has("low") then look.HeightScale, look.WidthScale = 0.9, 1 end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if has("old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
if real then real:Destroy() end
local mine, other = human("1D74D8", "F5CD30", "2B2B4A"), human("E0489D", "FFD8A8", "3A2B5A")
local pal = person("Olaf", {}, other) pal.UserId = 22
me.Character, me.UserId, me.DisplayName = mine, 11, "Me"
root = mine.HumanoidRootPart
env.players = { me, pal }
other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
if has("phone") then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() PairView.init() Camp.build() mod("DuelHud").init()
local pets, t = team(if has("big") then { "inferno_dragon:normal:9000", "void_tarasque:normal:9000", "yeti_king:normal:9000" } elseif has("one") then { "frost_jerboa:normal:10" } else { "storm_wolf:normal:200", "snow_markhor:normal:120" })
State.set(state({ speed = math.max(9000, 2 * Zones.list[zone].need), pets = pets, team = t, runs = 9, sled = sled, sleds = { sled_start = true, [sled] = true }, best = 90000, settings = SEEN }))
mod("Controls").device = function() return "touch" end
local party
do local old = mod("Party").new mod("Party").new = function(...) party = old(...) return party end end
local function cf(c) local x = { c:GetComponents() } for i = 1, 12 do x[i] = math.floor(x[i] * 1e4 + 0.5) / 1e4 end return x end
local clock, at = 0, nil
mod("Halt").take = num("take")
if has("was") then mod("Halt").has = function() return false end end -- прежняя поимка, для сравнения
if num("far") then mod("Hud").askRevive = function() while true do task.wait() end end end -- окно открыто, игрок думает
-- Пометки для чисел: сани, скорость, опоры хранителя, его кости в осях дороги у саней.
do local old = _G.Mark _G.Mark = function(f, ids)
	old(f, ids)
	local rig = Guard.rig
	if not s or not rig then return end
	local h = { t = if at then clock - at else -1, scene = Guard.scene, sled = cf(party.frame), size = { party.sled.size.X, party.sled.size.Y, party.sled.size.Z }, seat = { party.seat.X, party.seat.Y, party.seat.Z }, scale = rig.scale, side = Guard.side, feet = {}, bones = {}, pets = {} }
	for _, l in rig.anim.b.legs do
		if l.down or l.arm then
			local bone = rig:node(if l.bones[3] ~= "" then l.bones[3] else l.bones[2])
			local low, p = 1e9, nil
			for _, q in l.sole or {} do
				local w = bone * q
				local y = w.Y - Way.frame(Way.START_Z - w.Z, 0).Y
				if y < low then low, p = y, w end
			end
			h.feet[l.name] = { cf(bone), r3(low), p and { r3(p.X), r3(p.Y), r3(p.Z) } }
		end
	end
	for i, n in rig.nodes do h.bones[n.name] = { cf(rig:node(n.name)), n.parent and rig.nodes[n.parent].name or "" } end
	local low, name = 1e9, "" -- самая нижняя точка тела кроме опор
	for _, g in rig.anim.b.low do if not g.leg then for _, q in g.q do local w = rig:node(rig.nodes[g.i].name) * q local y = w.Y - Way.frame(Way.START_Z - w.Z, 0).Y if y < low then low, name = y, rig.nodes[g.i].name end end end end
	h.low = { r3(low), name }
	for _, p in party.pets do table.insert(h.pets, { cf(p.rig.root), r3(p.push or 0) }) end
	h.body = {}
	for _, m in WS:GetDescendants() do
		if m.Name == "Double" and m:IsA("Model") then
			local own, near = {}, false
			for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not p:FindFirstAncestorWhichIsA("Accessory") then own[p.Name] = { cf(p.CFrame), { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) } } if p.Name == "Head" then near = (p.Position - party.frame.Position).Magnitude < 30 end end end
			if near then h.body[if #h.body == 0 then 1 else 2] = own end
		end
	end
	h.touch = {}
	for id, c in Guard.halt and Guard.halt.touch or {} do h.touch[id] = { r3((c.got - c.at).Magnitude - c.far), r3(c.got.X), r3(c.got.Y), r3(c.got.Z), c.road and 1 or 0 } end
	f.halt = h
end end
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local n = 0
local function step(rec) clock += 1 / FPS local ok, why = xpcall(frame, function(e) return tostring(e) .. "\n" .. debug.traceback() end, 1 / FPS, false) if not ok then error(why, 0) end mod("SnowMan").update(1 / FPS) if rec then snap() end n += 1 if n % 12 == 0 then task.wait() end end
if has("event") then WS:SetAttribute("YetiEvent", WS:GetServerTimeNow() + 9999) end -- йети проснулся: хранители на четверть больше
mine.Head.Transparency = 0
RunView.begin(false, num("seed") or 5, State.data.stats, nil, nil, zone, nil, nil, nil, if has("two") then { drive = true, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled } else nil)
mine.Head.Transparency = 1
if has("two") then for _ = 1, 6 do step() end PairView.go(1) end
local v, x = num("v") or 100, num("x") or 0
local goal = num("d") or (Zones.list[zone].start + 560)
if has("hill") then
	local Hills = require(Shared.Hills)
	for _, h in Hills.list do if h.foot > Zones.list[zone].start + 200 then goal = h.foot + (num("foot") or 32) break end end
end
if has("wheel") then -- карусель прямо перед поимкой: её снесёт хранитель
	local Track, Sim, found = require(Shared.Track), require(Shared.Sim), nil
	for i = math.floor((goal - 400) / Track.CHUNK), math.floor((goal + 6000) / Track.CHUNK) do for _, it in Sim.chunk(s, i) do if it.kind == "wheel" and not found then found = it.d end end end
	goal = (found or error("нет карусели")) + 14
end
for _ = 1, 8 * FPS do step() end
s.d = math.max(s.d, goal - 260) s.zone = zone
for _ = 1, 40 * FPS do
	s.lead, s.ghost = math.clamp((goal - s.d) * 0.3, 8, 60), 9
	s.v, s.x, s.lane = v, x, math.sign(x)
	if s.d >= goal then break end
	step(has("wheel") and s.d > goal - 70)
end
for _ = 1, 40 do s.ghost, s.lead, s.v, s.slow = 0, -1, v, 0 step(true) if s.caught then break end end
at = clock
cut("caught")
local bo
for i = 1, math.floor((num("far") or 3.2) * FPS) do
	step(true)
	if (has("bo") or has("dive")) and not bo and clock - at > 2.4 then bo = true if has("bo") then task.wait(2.2) RunView.revive() else task.wait(2.2) RunView.dive() end end
end
return tapeOut()
