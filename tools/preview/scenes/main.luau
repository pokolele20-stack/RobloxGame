-- Настоящий вход нового игрока: код src/client/Main.client.luau вставляет shoot.sh на место метки.
local fresh = state({ intro = false, runs = 0, hatched = 0 })
answers["State.Get"] = fresh
answers["Run.Start"] = { intro = true, seed = 5, stats = fresh.stats }
answers["Daily.Status"] = { canClaim = true, rewardIndex = 1, nextStreak = 1 }
local Sim = require(Shared.Sim)
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
do
--MAIN
end
local Controls = mod("Controls")
local function run(sec) for _ = 1, sec * 30 do _G.Step(1 / 30) end end
local function to(d)
	while s.d < d and not s.done do
		local target = 0
		for i = math.floor(s.d / 200), math.floor((s.d + 130) / 200) do for _, it in Sim.chunk(s, i) do
			if it.d > s.d + 4 and it.d < s.d + 100 and it.kind == "block" and math.abs(it.x) < 14 then target = if it.x > 0 then -10 else 10 end
		end end
		Controls.read = function() return { steer = Sim.toward(s, target), jump = false, nitro = false } end
		_G.Step(1 / 30)
	end
end
-- Фильм целиком снимает film; здесь его пропускают и проверяют переход в заезд.
mod("Intro").skip() mod("Intro").skip() run(1) shot("i0") run(0.2)
assert(s, "фильм не перешёл в заезд")
run(0.4) shot("i1") run(0.8) shot("i2") run(1.2) shot("i3")
to(400) shot("i4") to(760) shot("i5") to(1310) shot("i6") to(1600) shot("i7")
RunView.stop()
Hud.result({ intro = true, coins = 100, eggs = { "egg_snow" }, distance = 0, best = false, wild = {} }, { d = 1950 })
shot("i8", "gui")
return done()
