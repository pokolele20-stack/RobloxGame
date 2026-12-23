-- Поимка вблизи: мир ARG, камера сбоку у саней. Смотреть, что лапа лежит на задке, а игрока видно. render.mjs grab<мир> 1 800
local Zones2 = require(Shared.Zones)
local TEAMS = { { "astral_leviathan:normal:9", "inferno_dragon:normal:9", "void_tarasque:normal:9", "frost_mammoth:normal:9", "celestial_qilin:normal:9" }, { "sun_lion:normal:9", "storm_wolf:normal:9", "snow_markhor:normal:9" } }
local w = ARG % 10
setup(TEAMS[ARG // 10 + 1], "sled_husky", 1e6)
local EVERY = 3
local function part(name, sec, each) cut(name) for i = 1, math.floor(sec * FPS) do if each then each(i / FPS) end frame(1 / FPS) if i % EVERY == 0 then snap() end end end
if w == 1 then
	RunView.begin(false, 5, State.data.stats)
	roll(3.4)
else
	RunView.begin(false, 5, State.data.stats)
	roll(2.6)
end
s.stats.cruise = 150
if w > 1 then
	s.zone, s.d, s.v, s.lead, s.x, s.ghost = w - 1, Zones2.list[w].start - 10, 140, 90, 0, 0
	roll(0.4)
end
local function grab() -- вплотную сбоку от саней, со стороны игрока
	local r = _G.TestEnv.player.Character.HumanoidRootPart.CFrame
	local cam = WS.CurrentCamera
	cam.CFrame = CFrame.lookAt((r * CFrame.new(20, 6, -13)).Position, (r * CFrame.new(0, 1.5, 3)).Position)
	cam.FieldOfView = 50
end
s.lead = 24 roll(0.5) wipe(s.d - 60, s.d + 300)
local n = 0
while n < 80 do
	if not s.caught then s.lead, s.ghost, s.slow = 0.001, 0, 0.8 end
	frame(1 / FPS)
	if s.caught then n += 1 grab() if n > 24 and n % 7 == 0 then snap() end end
end
return tapeOut()
