-- Живой заезд вдвоём, рулит автопилот rec.luau: chase_<мир>_lead<отрыв>_d<сколько от начала мира>_t<секунд>[_giant<номер зерна>[_two]].
-- giant: встреча с великаном, запись кончается через полторы секунды после удара. two: второй великан мира.
local arg = string.split("--ARG", "_")
local has = function(x) return table.find(arg, x) ~= nil end
local function num(key) for _, a in arg do local n = string.match(a, "^" .. key .. "(%-?[%d%.]+)$") if n then return tonumber(n) end end return nil end
local zone, sled = tonumber(arg[2]) or 1, "sled_husky"
local PairView, Guard = mod("PairView"), mod("Guard")
local Strike, Track = require(Shared.Strike), require(Shared.Track)
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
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
Hud.init() Windows.init() PairView.init() Camp.build() mod("DuelHud").init()
local pets, t = team(({ { "storm_wolf:normal:200", "snow_markhor:normal:120" }, [4] = { "sun_lion:normal:300", "dune_secretary:normal:200" }, [6] = { "sun_lion:normal:300", "storm_wolf:gold:200" } })[zone] or { "storm_wolf:normal:200", "snow_markhor:normal:120" })
State.set(state({ speed = num("speed") or math.max(9000, 2 * Zones.list[zone].need), pets = pets, team = t, runs = 9, sled = sled, sleds = { sled_start = true, [sled] = true }, best = 90000, settings = SEEN }))
mod("Controls").device = function() return "touch" end
local seed, pick = num("seed") or 5, nil
if num("giant") then
	Strike.AWAKE[zone] = true
	for n = 1, 90 do
		local try = n * 70 + 13
		for _, spot in Track.giantsOf(try) do if spot.zone == zone and spot.act == (if has("two") then 2 else 1) and not pick and num("giant") == n then seed, pick = try, spot end end
	end
	if not pick then -- такого номера нет: первый подходящий
		for n = 1, 90 do for _, spot in Track.giantsOf(n * 70 + 13) do if spot.zone == zone and spot.act == (if has("two") then 2 else 1) and not pick then seed, pick = n * 70 + 13, spot end end end
	end
end
local auto = Controls.read
local lead, clock, n, was = num("lead") or 30, 0, 0, 0
local function step(rec)
	clock += 1 / FPS
	if s then s.lead = lead + 3 * math.sin(clock * 1.3) s.wildNext = 99 if not pick then s.giantNext = 0 end end
	frame(1 / FPS, false)
	mod("SnowMan").update(1 / FPS)
	if rec then snap() end
	n += 1
	if n % 12 == 0 then task.wait() end
end
mine.Head.Transparency = 0
RunView.begin(false, seed, State.data.stats, nil, nil, zone, nil, nil, nil, { drive = true, id = 22, name = "Olaf", team = me.attrs.Team, sled = sled })
mine.Head.Transparency = 1
for _ = 1, 6 do step() end
PairView.go(1)
for _ = 1, 8 * FPS do s.ghost = 9 step() end
if pick then
	local v = s.stats.cruise
	s.d, s.v, s.x = pick.d - v * 6, v, -2
	s.giantNext = pick.id
	Sim.clear(s, { 30, v * 7 })
	mod("TrackView").open(s.d - 50, s.d + v * 7)
	Controls.read = function()
		local g = s.giant
		if not g then return { steer = Sim.toward(s, 0), jump = false, duck = false, nitro = false } end
		local to, jump, duck = Strike.play(g, s.d, s.x, s.v, 0.6)
		if g.how == "wind" then to = 4 end
		return { steer = if to and g.t > 0.45 then Sim.toward(s, to) else 0, jump = jump, duck = duck, nitro = false }
	end
	print("великан", pick.d, "зерно", seed, "скорость", v)
else
	s.d, s.x = math.max(s.d, Zones.list[zone].start + (num("d") or 700)), 0
end
s.zone = zone
-- weave<шаг>: каюр плавно лавирует от края к краю, вправо и влево по столько секунд. throw<шаг>: друг кидает снежки в йети раз в столько секунд.
if num("weave") then Controls.read = function() local to = 18 * math.sin(math.pi * clock / num("weave")) return { steer = Sim.toward(s, to), jump = false, duck = false, nitro = false } end end
if num("throw") then
	local was, count = step, 0
	step = function(rec) if (clock + 0.35) % num("throw") < 1 / FPS then count += 1 PairView.thrown(1 + count % 2, (count % 3 - 1) * 0.12, 0.05) end was(rec) end
end
for _ = 1, 3 * FPS do s.ghost = if pick then 0 else 2 step() end
cut("go")
local hits = s.hits or 0
for _ = 1, math.floor((num("t") or 5) * FPS) do step(true) end
print("ход", s.stats.cruise, "столкновений", (s.hits or 0) - hits, "место", s.d, "скорость", s.v)
return tapeOut()
