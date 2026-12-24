-- Забег для «Nobody picked him»: упряжка из трёх больших выдохлась, йети дышит в спину, потом сани срываются вперёд. Зайчика и седока ставит сцена (small.mjs).
_G.Near = 2000
setup({ "frost_mammoth:normal:900", "sun_lion:normal:900", "storm_wolf:normal:900" }, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v, hold.side = 16, 24, 1
place(1, 1250)
wipe(1230, 2400)
run(3.5, 60, false, bare)
-- Выдохлись: звери то бегут, то спотыкаются, каждый в свой срок.
local Animator, t = mod("Animator"), 0
local was, slow = Animator.step, { frost_mammoth = 0, sun_lion = 0.45, storm_wolf = 0.8 }
Animator.step = function(rig, dt, at, mood, speed)
	local o = slow[rig.id]
	if o and mood == "run" and t > 0 and t < 6.3 and (t + o) % 1.3 > 0.55 then mood = "trip" end
	return was(rig, dt, at, mood, speed)
end
local function ease(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
for _ = 1, 11 * HZ do
	t += 1 / HZ
	-- 0–6 с едва тянут, на 6,4 рывок
	hold.v = 24 - 8 * ease(t / 5) + 78 * ease((t - 6.4) / 0.9)
	hold.lead = 16 - 3 * ease(t / 5) + 60 * ease((t - 6.6) / 3)
	steady() bare() step(1 / HZ, true)
end
return tapeOut()
