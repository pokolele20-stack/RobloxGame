-- Первый ящик новичка в заезде (Cargo): шар роняет его на корму. drop_<back|side|own>[_phone][_left]. Кадры 30 в секунду, от появления шара.
local arg = "--ARG"
local function has(f) return string.find(arg, f) ~= nil end
local Path, Cargo, Party = mod("Path"), mod("Cargo"), mod("Party")
local cam, CF, V3 = WS.CurrentCamera, CFrame.new, Vector3.new
env.view = if has("phone") then Vector2.new(844, 390) else Vector2.new(1280, 720)
Hud.init() Windows.init() Camp.build()
real.Parent = WS sit()
local pets, t = team({ "frost_jerboa:normal:10", "snow_markhor:normal" })
for k in SEEN do end
State.set(state({ speed = 400, pets = pets, team = t, runs = 1, settings = SEEN }))
local party
do local old = Party.new Party.new = function(...) party = old(...) return party end end
Controls.read = function() local p = press press = {} return { steer = p.steer or 0, jump = false, duck = false, nitro = false } end
RunView.begin(false, 5, State.data.stats, nil, nil, 1, nil, true, nil, nil, nil, true)
local function go(sec) for _ = 1, sec * 30 do s.lead, s.ghost = 42, 9 frame(1 / 30, false) end end
go(12) s.d += 420 go(1.2)
for i = math.floor(s.d / 200), math.floor(s.d / 200) + 8 do for _, it in Sim.chunk(s, i) do s.taken[it.id] = true mod("TrackView").take(it.id) end end
go(1) Cargo.clear() print("корма", party.hind, party.seat, party.sled.size)
Cargo.start(if has("left") then 1 else -1)
for i = 1, 30 * 7.2 do
	s.lead, s.ghost = 42, 9
	if has("steer") and i == 160 then press.steer = 1 elseif has("steer") and i == 185 then press.steer = -1 end
	frame(1 / 30, false)
	local f = party.frame
	if has("side") then
		cam.CFrame = CFrame.lookAt((f * CF(-9, 5.5, 8)).Position, (f * CF(0, 3, 1.5)).Position) cam.FieldOfView = 58
	elseif has("front") then
		cam.CFrame = CFrame.lookAt((f * CF(8, 6, -7)).Position, (f * CF(0, 4, 4)).Position) cam.FieldOfView = 58
	end
	snap()
end
return tapeOut()
