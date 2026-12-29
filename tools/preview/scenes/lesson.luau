-- Обучение в первой погоне: кадр на каждую остановку времени, потом нужное нажатие.
local Sim = require(Shared.Sim)
local Controls = mod("Controls")
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
if "--ARG" == "phone" then
	env.view = Vector2.new(844, 390)
	Controls.device = function() return "touch" end
end
Hud.init() Windows.init()
State.set(state({ runs = 0, best = 0, intro = false, settings = {} }))
local press = {}
Controls.read = function() local p = press press = {} return { steer = p.steer or 0, jump = p.jump or false, nitro = p.nitro or false } end
RunView.begin(true, 1, State.data.stats)
local log = {}
local Lessons = mod("Lessons")
local function busy() local n = 0 while not Lessons.busy() and n < 1500 do frame(1 / 30, false) n += 1 end for _ = 1, 8 do frame(1 / 30, false) end table.insert(log, `{math.floor(s.d)}`) end
local function go() for _ = 1, 24 do frame(1 / 30, false) end table.insert(log, `ход {math.floor(s.v)} полоса {s.lane} x {math.floor(s.x)} y {math.floor(s.y)} сбавил {s.slow} рывок {s.nitro}`) end
busy() shot("l_steer") press.steer = 1 go() shot("l_steer2")
busy() shot("l_jump") press.jump = true for _ = 1, 8 do frame(1 / 30, false) end shot("l_jump2") go()
busy() shot("l_mush") press.nitro = true go() shot("l_mush2")
print(table.concat(log, " | "))
return done()
