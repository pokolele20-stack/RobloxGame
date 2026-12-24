-- Сцены у ворот мира кадрами. gatefilm:<мир>:<shut|short|open>[:phone][:big]: номер мира за воротами, какая сцена, телефон 844×390, упряжка из великанов.
-- Чаще и только нужное место: 5:open:r15:w28-45 это 15 кадров в секунду с 2,8 до 4,5 с.
-- Собирает и рисует tools/preview/gatefilm.sh.
local Enc = game:GetService("EncodingService")
local Controls, Sim, Guard, GateFilm = mod("Controls"), require(Shared.Sim), mod("Guard"), mod("GateFilm")
local STEP = 1 / (tonumber(string.match("--ARG", ":r(%d+)")) or 8)
local FROM, TO = string.match("--ARG", ":w(%d+)%-(%d+)")
FROM, TO = (tonumber(FROM) or 0) / 10, (tonumber(TO) or 1e9) / 10
local words = string.split("--ARG", ":")
local world, kind = tonumber(words[1]), words[2]
if string.find("--ARG", "phone") then env.view = Vector2.new(844, 390) end
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init()
local pets, t = team(if string.find("--ARG", "big") then { "inferno_dragon:normal:9000", "storm_wolf:normal:9000", "spirit_stag:normal:9000", "night_panther:gold:4000" } else { "storm_wolf:normal:900", "snow_markhor:normal:300", "night_panther:gold:200", "frost_jerboa:normal:100" })
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local gate, need = Zones.list[world].start, Zones.list[world].need
local shut = kind ~= "open"
State.set(state({ speed = if shut then math.floor(need * 0.62) else need * 1.3, world = world - 1, pets = pets, team = t, best = Zones.list[world - 1].start + 900, runs = 9, sled = "sled_husky" }))
local stats = Balance.runStats(State.data.speed, {}, Balance.sledList[2])
local tape, n, soon, clock = {}, 0, 0, 0
local start = 0
local function keep()
	if clock - start < FROM - 1e-3 or clock - start > TO then return end
	drawSigns()
	shot(string.format("f_%03d", n))
	n += 1
	table.insert(tape, H:JSONEncode(shots[#shots]))
	table.clear(shots)
end
local function go(long, every, stop)
	local t0 = clock
	while clock - t0 < long and not (stop and stop()) do
		frame(1 / 30, false)
		if every and clock >= soon then keep() soon = clock + every end
		clock += 1 / 30
	end
end
local answer = Net.Request
local ended = nil
Net.Request = function(name, ...) if name == "Run.Finish" then ended = clock task.wait(99) end return answer(name, ...) end
local function begin(from)
	RunView.begin(false, 977, stats, nil, nil, world - 1, if shut then world - 1 else world)
	go(2.6, nil)
	s.d, s.lead, s.v, s.ghost = from, 60, 150, 99
	go(0.2, nil)
end
if kind == "short" then
	begin(gate - 330) go(12, nil, function() return ended end)
	RunView.stop()
	task.wait(0.8) -- затемнение после первого заезда
	ended = nil
end
begin(if shut then gate - 330 else gate - 360)
env.gui.Cover.Frame.BackgroundTransparency = 1
soon, start = clock, clock
if shut then
	go(14, STEP, function() return ended end)
	print("конец сцены", ended, "кадров", n, "сани", s.d, "ворота", gate)
else
	local t0 = clock
	go(6.2, STEP)
	print("открыто, кадров", n, "сани", s.d, "ворота", gate, "мир", s.zone, clock - t0)
end
RunView.stop()
local kept = 0
for _, o in WS.Live:GetChildren() do if string.find(o.Name, "gate_lock") or string.find(o.Name, "host_") then kept += 1 end end
print("осталось моделей ворот", kept)
return buffer.tostring(Enc:Base64Encode(Enc:CompressBuffer(buffer.fromstring("[" .. table.concat(tape, ",") .. "]"), Enum.CompressionAlgorithm.Zstd, 9)))
