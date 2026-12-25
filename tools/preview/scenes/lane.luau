-- Раскадровка новой езды. lane:<duo|solo|guest>:<камера: back|side|own>:<что: lane|swerve|jump|duck|rush>:<сани>:<звери через ;>
local arg = string.split("--ARG", ":") for i = 1, 11 do if arg[i] == "" then arg[i] = nil end end
local who, eye, what = arg[1], arg[2] or "back", arg[3] or "lane"
local sled = arg[4] or "sled_husky"
local crew = string.split(arg[5] or "storm_wolf;snow_markhor", ";")
local Sim, Double, Guard, Path, Party = require(Shared.Sim), mod("Double"), mod("Guard"), mod("Path"), mod("Party")
local Controls, PairView, PairTape = mod("Controls"), mod("PairView"), mod("PairTape")
local TrackViewM = mod("TrackView")
local V3, A = Vector3.new, CFrame.Angles
local cam = WS.CurrentCamera
Hud.init() Windows.init() Camp.build() PairView.init()
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
char.Parent = nil
local mine = human("1D74D8", "F5CD30", "2B2B4A") me.Character = mine root = mine.HumanoidRootPart
for _, p in mine:GetDescendants() do if p:IsA("BasePart") then p.CFrame += V3(0, -300, 0) end end
local pal = human("E0489D", "FFD8A8", "3A2B5A") pal.Parent = nil
local mia = { UserId = 77, Character = pal, DisplayName = "Mia" }
function mia:GetAttribute() return nil end
env.players = { me, mia }
local spec = {} for _, id in crew do table.insert(spec, id .. ":normal:200") end
local pets, t = team(spec)
local seen = {} for _, id in { "steer", "jump", "mush", "roller", "swing", "pulse", "drop", "mud", "bounce", "ramp", "egg", "power", "wild", "giant" } do seen["l_" .. id] = true end
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = sled, best = 3000, settings = seen }))
local s, party
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
do local old = Party.new Party.new = function(...) party = old(...) return party end end
local press = {}
Controls.read = function() local p = press press = {} return { steer = p.steer or 0, jump = p.jump or false, duck = p.duck or false, nitro = p.nitro or false } end
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local guest = who == "guest"
local spec2 = {} for _, id in crew do table.insert(spec2, id .. ":normal:200") end
local FPS = 30
local reel, drv = nil, nil
RunView.begin(false, 5, State.data.stats, nil, nil, tonumber(arg[10]), nil, true, nil, if who == "solo" then nil else { run = 1, drive = not guest, id = 77, name = "Mia", team = table.concat(spec2, ","), sled = sled })
if who ~= "solo" then PairView.go(1) end
local function go(sec, lead) for _ = 1, math.floor(sec * FPS + 0.5) do s.lead = lead or 42 s.ghost = 9 frame(1 / FPS, false) end end
if guest then
	local PT = PairTape
	Controls.read = function() return { steer = 0, jump = false, duck = false, nitro = false } end
	PT.step = function(_, st, dt, react) local p = press press = {} react(st, Sim.step(st, dt, { steer = p.steer or 0, jump = p.jump or false, duck = p.duck, nitro = p.nitro or false })) end
end
go(12) s.d += tonumber(arg[11]) or 420 go(1.2)
for i = math.floor(s.d / 200), math.floor(s.d / 200) + (if what == "road" then -1 else 40) do for _, it in Sim.chunk(s, i) do s.taken[it.id] = true TrackViewM.take(it.id) end end
go(1)
local out = {}
local function look()
	if eye == "side" then
		local f = party.frame
		local base = Path.frame(s.d, s.x * 0.6, 0)
		cam.CFrame = CFrame.lookAt((base * CFrame.new(-17, 7, 17)).Position, (base * CFrame.new(0, 4.5, -2)).Position) cam.FieldOfView = 54
	elseif eye == "front" then
		local base = Path.frame(s.d, s.x * 0.6, 0)
		cam.CFrame = CFrame.lookAt((base * CFrame.new(-15, 6, -13)).Position, (base * CFrame.new(0, 4.5, 2)).Position) cam.FieldOfView = 54
	elseif eye == "team" then
		local base = Path.frame(s.d + 22, s.x * 0.6, 0)
		cam.CFrame = CFrame.lookAt((base * CFrame.new(-30, 11, -26)).Position, (base * CFrame.new(0, 4, 4)).Position) cam.FieldOfView = 58
	elseif eye == "right" then
		local base = Path.frame(s.d, s.x * 0.85, 0)
		cam.CFrame = CFrame.lookAt((base * CFrame.new(11, 6.5, 13)).Position, (base * CFrame.new(1, 4, 1.5)).Position) cam.FieldOfView = 56
	end
end
local n = 0
local A1, A2 = tonumber(arg[8]) or 1, tonumber(arg[9]) or 99 -- только эти кадры: ответ облака не больше 4 МБ
local function snap() look() n += 1 if n >= A1 and n <= A2 then shot(string.format("%s_%02d", arg[7] or "ln", n), "3d") end end
local STEP = tonumber(arg[6]) or 3
local function film(frames) for i = 1, frames do for _ = 1, STEP do s.lead = 42 s.ghost = 9 frame(1 / FPS, false) end snap() end end
snap()
if what == "lane" then press.steer = 1 film(5) press.steer = -1 film(4)
elseif what == "swerve" then press.steer = 1 go(0.2) press.steer = -1 film(20)
elseif what == "jump" then press.jump = true film(9)
elseif what == "duck" then press.duck = true film(7)
elseif what == "road" then STEP = 14
	-- Обычная езда: бот объезжает, кадр каждые полсекунды.
	Controls.read = function()
		local best
		for i = math.floor(s.d / 200), math.floor((s.d + 130) / 200) do for _, it in Sim.chunk(s, i) do
			if it.d > s.d + 6 and it.d < s.d + 110 and (it.kind == "block" or it.kind == "roller") and not s.taken[it.id] and (not best or it.d < best.d) then best = it end
		end end
		if not best then return { steer = 0, jump = false, nitro = false } end
		local want, top = s.lane, -1e9
		for lane = -1, 1 do
			local open = 20
			for _, it in Sim.chunk(s, math.floor(best.d / 200)) do if (it.kind == "block" or it.kind == "roller") and math.abs(it.d - best.d) < 8 then open = math.min(open, math.abs(Sim.itemX(it, s.t + (it.d - s.d) / s.v) - lane * 18)) end end
			if math.min(open, 11) - math.abs(lane - s.lane) * 0.1 > top then want, top = lane, math.min(open, 11) - math.abs(lane - s.lane) * 0.1 end
		end
		return { steer = math.sign(want - s.lane), jump = false, nitro = false }
	end
	film(12)
elseif what == "rush" then s.energy = 1 press.nitro = true film(9)
end
return done()
