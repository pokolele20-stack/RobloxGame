-- Обучение в первой погоне: кадр на каждую остановку времени, потом нужное нажатие.
local Sim = require(Shared.Sim)
local Controls = mod("Controls")
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init() Windows.init()
State.set(state({ runs = 0, best = 0, intro = false, settings = {} }))
local press = {}
Controls.read = function() local p = press press = {} return { steer = p.steer or 0, jump = p.jump or false, nitro = p.nitro or false } end
RunView.begin(true, 1, State.data.stats)
local log = {}
local function ride(to, steer) local n = 0 while s.d < to and n < 900 do press.steer = steer frame(1 / 30, false) n += 1 end table.insert(log, `{math.floor(s.d)}:{n}`) return n end
ride(306) shot("l_steer") ride(360, 1)
ride(709) shot("l_jump") press.jump = true frame(1 / 30) table.insert(log, "y" .. s.y) ride(760) table.insert(log, "slow" .. s.slow)
ride(936) shot("l_mush") press.nitro = true frame(1 / 30) table.insert(log, "nitro" .. s.nitro) ride(990) table.insert(log, "slow" .. s.slow)
print(table.concat(log, " "))
return done()
