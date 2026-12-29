-- Препятствие мира: двенадцатым аргументом его имя из Pieces, тринадцатым нажатия «секунда:что» через ; (l r j d n; auto: сам прыгает и пригибается), считая от пробуждения первого предмета.
-- Раскадровка новой езды. lane:<duo|solo|guest>:<камера: back|side|own>:<что: lane|swerve|jump|duck|rush>:<сани>:<звери через ;>
local arg = string.split("--ARG", ":") for i = 1, 14 do if arg[i] == "" then arg[i] = nil end end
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
local seen = {} for _, id in { "steer", "jump", "mush", "roller", "swing", "pulse", "drop", "mud", "bounce", "ramp", "egg", "power", "wild", "giant", "duck", "ball", "thin", "slab", "fall", "crack", "pit", "column", "jelly", "wheel", "flame", "cap", "vine", "portal", "float" } do seen["l_" .. id] = true end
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
local trapAt = 0
if arg[12] then
	local Track, Pieces, Zones, Balance = require(Shared.Track), require(Shared.Pieces), require(Shared.Zones), require(Shared.Balance)
	local home = math.ceil((Zones.list[tonumber(arg[10]) or 1].start + 900) / 200)
	trapAt = home * 200 + 20
	Track.giantsOf = function() return {} end Track.wildOf = function() return {} end
	Track.chunk = function(_, index)
		local all, n = {}, 0
		local rand = Track.rng(tonumber(arg[14]) or 7)
		local function add(kind, d, x, r, h, y, model) n += 1 local it = { id = 9000 + n, kind = kind, d = d, x = x, r = r, h = h, y = y, model = model, zone = tonumber(arg[10]) or 1, phase = 0 } table.insert(all, it) return it end
		Pieces.place(arg[12], trapAt, 64, rand, add, function(from, x, count, x2, up) for i = 0, count - 1 do add("coin", from + i * 7, x + ((x2 or x) - x) * i / math.max(1, count - 1), 1.4, 99, 2.2 + (up or 0) * math.sin(math.pi * i / math.max(1, count - 1))) end end)
		local mine = {} for _, it in all do if math.floor(it.d / 200) == index then table.insert(mine, it) end end
		return mine
	end
end
local reel, drv = nil, nil
RunView.begin(false, 5, State.data.stats, nil, nil, tonumber(arg[10]), nil, true, nil, if who == "solo" then nil else { run = 1, drive = not guest, id = 77, name = "Mia", team = table.concat(spec2, ","), sled = sled })
if who ~= "solo" then PairView.go(1) end
local function go(sec, lead) for _ = 1, math.floor(sec * FPS + 0.5) do s.lead = lead or 42 s.ghost = 9 frame(1 / FPS, false) end end
if guest then
	local PT = PairTape
	Controls.read = function() return { steer = 0, jump = false, duck = false, nitro = false } end
	PT.step = function(_, st, dt, react) local p = press press = {} react(st, Sim.step(st, dt, { steer = p.steer or 0, jump = p.jump or false, duck = p.duck, nitro = p.nitro or false })) end
end
go(12) s.d = if arg[12] then trapAt - 330 else s.d + (tonumber(arg[11]) or 420) go(1.2)
for i = math.floor(s.d / 200), math.floor(s.d / 200) + (if what == "road" or arg[12] then -1 else 40) do for _, it in Sim.chunk(s, i) do s.taken[it.id] = true TrackViewM.take(it.id) end end
go(1)
local out = {}
local function look()
	if eye == "spot" then -- сбоку от препятствия, камера стоит
		cam.CFrame = CFrame.lookAt(Path.frame(trapAt - 34, 25, 15).Position, Path.frame(trapAt + 6, -4, 3).Position) cam.FieldOfView = 62
	elseif eye == "side" then
		local f = party.frame
		local base = Path.frame(s.d, s.x * 0.6, s.y * 0.6)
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
elseif what == "trap" then
	local todo = {} for _, a in string.split(arg[13] or "", ";") do local p = string.split(a, "=") if p[2] then table.insert(todo, { tonumber(p[1]), p[2] }) end end
	local at0, log = nil, {}
	local step0 = Sim.step
	Sim.step = function(st, dt, input) local ev = step0(st, dt, input) for _, e in ev do if e.kind ~= "coin" then table.insert(log, string.format("%s %.2f", e.kind, at0 and s.t - at0 or -1)) end end return ev end
	local function tick() s.lead = 42 s.ghost = 0
		if not at0 and s.d > trapAt - s.v * 2.1 then at0 = s.t end
		if at0 and todo[1] and s.t - at0 >= todo[1][1] then local k = table.remove(todo, 1)[2] if k == "l" then press.steer = -1 elseif k == "r" then press.steer = 1 elseif k == "j" then press.jump = true elseif k == "d" then press.duck = true elseif k == "n" then s.energy = 1 press.nitro = true end end
		if arg[13] == "auto" then for i = -1, 1 do for _, it in Sim.chunk(s, math.floor(s.d / 200) + i) do
			local far = (it.d - s.d) / s.v
			if not s.taken[it.id] and far > 0 and far < 0.36 and not s.air and s.duck <= 0 then if it.kind == "log" then press.jump = true elseif it.kind == "bar" and far < 0.26 then press.duck = true end end
		end end end
		frame(1 / FPS, false)
	end
	while not at0 do tick() end
	for i = 1, math.max(8, math.min(A2, 90)) do for _ = 1, STEP do tick() end snap() end
	print("СОБЫТИЯ", table.concat(log, ", "), "скорость", s.v)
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
