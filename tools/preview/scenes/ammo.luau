-- Попадание в морду хранителю: SCENE ammo:<мир>:<face|half|game>:<шаг кадров>:<имя>:<с кадра>:<по кадр>. face морда крупно, half весь зверь сбоку, game глазами друга, который кидает.
local arg = string.split("--ARG", ":")
if not snap then local Sim = require(game.ReplicatedStorage.Shared.Sim) local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local FPS = 60
local snap = function() end
local zone, sled = tonumber(arg[1]), "sled_husky"
local PairView, Double, Guard, Path3 = mod("PairView"), mod("Double"), mod("Guard"), mod("Path")
local V3 = Vector3.new
local cam = WS.CurrentCamera
local on, wire = {}, {}
Net.On = function(name, f) on[name] = f end
local clock = 0
Net.Send = function(name, ...) table.insert(wire, { t = clock, name = name, ... }) end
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
if table.find(arg, "ru") then mod("L10n").ru = true end
if table.find(arg, "phone") then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() PairView.init() Camp.build() mod("DuelHud").init()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120" })
State.set(state({ speed = 9000, pets = pets, team = t, runs = 9, sled = sled, sleds = { sled_start = true, [sled] = true }, best = 90000, settings = SEEN }))
local stats = State.data.stats
mod("Controls").device = function() return "touch" end -- кнопка сама целится в середину зверя
local hold -- держит отрыв
local function step(rec)
	local dt = 1 / FPS
	clock += dt
	if hold and s then s.lead = hold s.ghost = 9 end
	frame(dt, false)
	if rec then snap() end
end
local n = 0
local function go(sec, rec, each) for i = 1, math.floor(sec * FPS + 0.5) do if each then each(i / FPS) end step(rec) n += 1 if n % 12 == 0 then task.wait() end end end
local function begin(drive)
	mine.Head.Transparency = 0
	RunView.begin(false, 5, stats, nil, nil, zone, nil, nil, nil, { drive = drive, id = if drive then 22 else 22, name = "Olaf", team = me.attrs.Team, sled = sled })
	mine.Head.Transparency = 1 -- рисовальщик не знает, что голова настоящего каюра спрятана
	go(0.2) PairView.go(1)
end
local eye, STEP, tag, A1, A2 = arg[2] or "face", tonumber(arg[3]) or 8, arg[4] or "am", tonumber(arg[5]) or 1, tonumber(arg[6]) or 99
local game_ = eye == "game"
local Ammo = mod("Ammo")
if game_ then
	-- Лента каюра, потом тот же заезд глазами друга.
	begin(true) hold = 34 go(11)
	local tape, i = wire, 1 wire = {}
	RunView.leave() clock = 0
	begin(false) hold = 34
	local function feed() while tape[i] and tape[i].t + 0.1 <= clock do if tape[i].name == "Pair.Drive" then on["Pair.Tape"](tape[i][1], tape[i][2]) end i += 1 end end
	go(6.4, false, feed)
	local first = true
	local function aimed() PairView.throw(true) end
	mod("Controls").device = function() return "touch" end
	for k = 1, A2 do
		for _ = 1, STEP do feed() step() if first then first = false aimed() end end
		if k >= A1 then shot(string.format("%s_%02d", tag, k), "3d") end
	end
	return done()
end
begin(true) hold = 34 go(7)
root.CFrame = CFrame.new(0, -500, 0)
PairView.thrown(2, 0, 0)
local hitAt
local old = Ammo.hit
Ammo.hit = function(...) hitAt = clock return old(...) end
for _ = 1, 90 do step() if hitAt then break end end
if not hitAt then error("не попал") end
local rig = Guard.rig
for k = 1, A2 do
	if k > 1 then for _ = 1, STEP do step() end end
	if k >= A1 then
		local h = rig.height
		local base = Path3.frame(Guard.d, Guard.x, 0)
		if eye == "face" then
			local spec = Ammo.of(rig.id)
			local up = rig:node(spec.head).Position.Y - base.Position.Y
			local f = base * CFrame.new(0, up, -0.25 * h)
			cam.CFrame, cam.FieldOfView = CFrame.lookAt((f * CFrame.new(0.55 * h, 0.12 * h, -1.05 * h)).Position, f.Position), 46
		else
			local f = base * CFrame.new(0, 0.45 * h, 0)
			cam.CFrame, cam.FieldOfView = CFrame.lookAt((f * CFrame.new(1.5 * h, 0.2 * h, -1.5 * h)).Position, f.Position), 46
		end
		shot(string.format("%s_%02d", tag, k), "3d")
	end
end
print("ВРЕМЯ", clock - hitAt)
return done()
