--!strict
-- Граница мира. Прежний хранитель за неё не идёт: тормозит у ворот всеми лапами и бесится, каждый по-своему, а нового
-- в это время уже выводит Guard. Обоих видно в одном кадре: понятно, что погоня сменилась. Правил не меняет, только вид.
local Animator = require(script.Parent.Animator)
local Zones = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Zones"))
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Soil = require(script.Parent.Soil)
local Stage = require(script.Parent.arrives.Stage)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, exp, max = math.sin, math.exp, math.max
local ease, hill, now = Stage.ease, Stage.hill, Stage.now

local Balk = {}
local BRAKE, STOP = 0.12, 0.6 -- упёрся лапами, встал
local RUN = 105
local BEAT = 1.0 -- когда бьёт об землю

local c: any = nil

-- t идёт от начала сцены. o: общая поза, e: кости, clasp: кисти.
local ACT: { [string]: (any, any, any, number, number, any, CFrame) -> () } = {
	-- Йети встаёт во весь рост и лупит обоими кулаками по дороге.
	yeti_king = function(e, o, _, t, K, clasp, at)
		local rear = hill(t, STOP - 0.08, BEAT - 0.2, BEAT - 0.12, BEAT)
		local hit = if t > BEAT then exp(-(t - BEAT) * 5) else 0
		o.pitch += 0.34 * rear - 0.22 * hit
		o.lift += 0.07 * rear - 0.08 * hit
		o.neck += 0.2 * rear - 0.15 * hit
		o.jaw -= 0.8 * rear + 0.5 * hit
		local k = ease((t - STOP + 0.08) / 0.12) * (1 - ease((t - BEAT - 0.55) / 0.3))
		for i = -1, 1, 2 do
			local high, floor = V3(i * 9 * K, 27 * K, -2 * K), V3(i * 7 * K, 1.6 * K, -12 * K)
			local p = V3(i * 9 * K, 3 * K, -9 * K):Lerp(high, rear):Lerp(floor, math.clamp((t - BEAT + 0.13) / 0.13, 0, 1) ^ 1.7)
			clasp[i] = { at = at * CF(p), k = k, fist = 1 }
		end
	end,
	-- Леший цепляется когтями за дорогу и мотает кроной.
	forest_leshy = function(e, o, _, t, K, clasp, at)
		local dig = hill(t, BRAKE, BRAKE + 0.12, STOP + 0.1, STOP + 0.3)
		local rage = hill(t, STOP + 0.05, STOP + 0.2, BEAT + 0.45, BEAT + 0.75)
		o.pitch += 0.2 * rage
		o.neck += 0.2 * rage
		o.jaw -= 0.75 * rage
		o.tilt += 0.3 * sin(t * 24) * rage
		o.chestY += 0.14 * sin(t * 24 - 0.8) * rage
		e.CrownA = { 0.16 * sin(t * 24 - 1.5) * rage, 0, 0 }
		e.CrownBL, e.CrownBR = { 0, 0, 0.26 * sin(t * 24 - 1.3) * rage }, { 0, 0, 0.26 * sin(t * 24 - 1.3) * rage }
		for i = -1, 1, 2 do
			clasp[i] = { at = at * CF(i * 8 * K, 1.4 * K, -13 * K), k = dig, fist = 0.6 }
		end
	end,
	-- Диметродон встаёт боком на тормозе, раскрывает парус и хлещет хвостом.
	crystal_dimetrodon = function(e, o, _, t)
		local rage = hill(t, STOP - 0.05, STOP + 0.12, BEAT + 0.4, BEAT + 0.7)
		o.pitch += 0.16 * rage
		o.neck += 0.26 * rage
		o.jaw -= 0.8 * rage
		o.roll += 0.08 * sin(t * 13) * rage
		e.SailA, e.SailC = { 0.2 * rage, 0, 0.12 * sin(t * 26) * rage }, { -0.2 * rage, 0, 0.12 * sin(t * 26 - 1.4) * rage }
		e.SailB = { 0, 0, 0.14 * sin(t * 26 - 0.7) * rage }
		for i, name in { "Tail", "Tail2", "Tail3" } do
			e[name] = { 0, (0.35 + 0.1 * i) * sin(t * 13 - 0.7 * i) * rage, 0 }
		end
	end,
	-- Аммат трижды щёлкает пастью вслед саням и роет песок.
	dune_ammit = function(e, o, foot, t)
		local snap = 0
		for i = 0, 2 do
			local a = STOP + 0.02 + 0.27 * i
			snap += hill(t, a, a + 0.13, a + 0.15, a + 0.2)
		end
		local lunge = hill(t, STOP - 0.02, STOP + 0.12, BEAT + 0.35, BEAT + 0.6)
		o.neck += 0.12 * lunge - 0.14 * snap
		o.jaw -= 0.95 * snap
		o.head += 0.2 * snap
		o.slide -= 0.05 * snap
		local paw = hill(t, BEAT + 0.05, BEAT + 0.15, BEAT + 0.5, BEAT + 0.6)
		local f = foot.LegFR
		if f then
			f[1], f[2] = f[1] + 0.35 * max(0, sin(t * 22)) * paw, f[2] + 0.4 * math.cos(t * 22) * paw
		end
		e.ManeL, e.ManeR = { 0, 0, 0.3 * lunge }, { 0, 0, -0.3 * lunge }
	end,
	-- Кракен колотит щупальцами по дороге, как капризный ребёнок.
	candy_kraken = function(e, o, _, t)
		local rage = hill(t, STOP - 0.08, STOP + 0.06, BEAT + 0.5, BEAT + 0.8)
		local beat = t * 15
		o.jaw -= 0.7 * rage
		o.tilt += 0.18 * sin(beat) * rage
		o.lift += 0.05 * math.abs(sin(beat)) * rage
		for i = -1, 1, 2 do
			local s = if i < 0 then "L" else "R"
			local up = max(0, i * sin(beat)) * rage
			e["TentB" .. s] = { 0, 0, i * -1.15 * up }
			e["TentB" .. s .. "2"] = { 0, 0, i * -0.7 * up }
			e["TentB" .. s .. "3"] = { 0, 0, i * -0.5 * max(0, i * sin(beat - 0.5)) * rage }
			e["TentC" .. s] = { 0, 0, i * -0.6 * max(0, -i * sin(beat)) * rage }
		end
		e.Mantle = { 0.1 * sin(beat * 2) * rage, 0, 0.08 * sin(beat - 0.6) * rage }
	end,
	-- Виверна тормозит крыльями, встаёт на дыбы и бьёт ими по воздуху.
	inferno_dragon = function(e, o, _, t)
		local air = hill(t, BRAKE - 0.05, BRAKE + 0.1, BEAT + 0.35, BEAT + 0.65)
		local cry = hill(t, STOP + 0.05, STOP + 0.18, BEAT + 0.3, BEAT + 0.5)
		o.spread = max(o.spread or 0, air)
		o.beat = 0.9 * math.cos((t - BRAKE) * 13) * air
		o.pitch += 0.32 * air
		o.neck += 0.1 * air
		o.jaw -= 1 * cry
		for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
			e[name] = { 0.1 * air, 0.24 * sin(t * 9 - 0.6 * i) * air, 0 }
		end
	end,
	-- Головы гидры орут по очереди и сцепляются: кто виноват.
	toxic_hydra = function(e, o, _, t)
		local rage = hill(t, STOP - 0.05, STOP + 0.1, BEAT + 0.5, BEAT + 0.8)
		local spat = hill(t, BEAT - 0.05, BEAT + 0.12, BEAT + 0.4, BEAT + 0.65)
		local l, r = max(0, sin(t * 17)) * rage, max(0, sin(t * 17 - 2.1)) * rage
		o.pitch += 0.12 * rage
		e.NeckA = { 0.22 * rage - 0.2 * spat, 0, 0 }
		e.JawA = { -0.85 * hill(t, STOP, STOP + 0.1, BEAT - 0.1, BEAT) * 1, 0, 0 }
		e.NeckBL, e.NeckBL2 = { 0.3 * l, -0.5 * spat, 0 }, { 0.2 * l, -0.5 * spat, 0 }
		e.NeckBR, e.NeckBR2 = { 0.3 * r, 0.5 * spat, 0 }, { 0.2 * r, 0.5 * spat, 0 }
		e.HeadBL, e.HeadBR = { 0, -0.4 * spat, 0 }, { 0, 0.4 * spat, 0 }
		e.JawBL, e.JawBR = { -0.95 * max(l, 0.7 * spat), 0, 0 }, { -0.95 * max(r, 0.7 * spat), 0, 0 }
	end,
}

function Balk.clear()
	if c then
		c.rig:destroy()
		c = nil
	end
end

-- rig: прежний хранитель, index: мир, в который въехали сани. d: где он сейчас. cut: камера только что сменила точку,
-- поэтому он ещё только подбегает; иначе (на него смотрит пассажир) уже стоит.
function Balk.take(rig: any, index: number, d: number, x: number, cut: boolean)
	Balk.clear()
	local line = Zones.list[index].start - 20 - rig.size.Z * 0.5
	local anim = rig.anim
	anim.onStep, anim.extra, anim.clasp, anim.gaze, anim.tau, anim.crouch, anim.slew = nil, nil, nil, nil, nil, 0, nil
	c = { rig = rig, index = index, act = ACT[rig.id], x = x * 0.4, t = if cut then 0 else STOP, stop = if cut then line else d }
	-- Столько проедет: ровно, потом на тормозе.
	c.from = c.stop - RUN * (BRAKE + (STOP - BRAKE) * 0.4)
end

-- dt настоящее время. d: где сани, look: куда он смотрит.
function Balk.step(dt: number, d: number, look: Vector3)
	if not c then
		return
	end
	if d > Zones.list[c.index].start + 460 then
		Balk.clear()
		return
	end
	local was, rig = c.t, c.rig
	c.t += dt
	local t, K = c.t, rig.scale
	local u = math.clamp((t - BRAKE) / (STOP - BRAKE), 0, 1)
	local at = Path.frame(if t < BRAKE then c.from + RUN * t else c.stop - RUN * (STOP - BRAKE) * 0.4 * (1 - u) ^ 2.5, c.x, -0.2)
	local skid = hill(t, BRAKE - 0.04, BRAKE + 0.1, STOP - 0.06, STOP + 0.16)
	local e, clasp = {}, {}
	local act: ((...any) -> ())? = c.act
	rig.anim.tweak = function(o: any, foot: any)
		-- На тормозе садится на задние, передние выставлены вперёд, потом корпус догоняет.
		o.pitch += 0.2 * skid - 0.12 * hill(t, STOP - 0.04, STOP + 0.05, STOP + 0.06, STOP + 0.2)
		o.lift -= 0.07 * skid
		o.head -= 0.1 * skid
		for _, name in { "LegFL", "LegFR" } do
			local f = foot[name]
			if f then
				f[2] -= 0.3 * skid
			end
		end
		if act then
			act(e, o, foot, t, K, clasp, at)
		end
		return nil
	end
	rig.anim.extra = e
	rig.anim.clasp = clasp
	rig.anim.gaze = { at = look, k = 0.9 }
	rig.anim.road, rig.anim.sunk = c.x, 0.2
	Animator.step(rig, dt, at, if t < BRAKE then "run" else "idle", if t < BRAKE then RUN else 0)
	local soil = Soil.color(c.stop)
	if Stage.drip(t, was, BRAKE, STOP - 0.05, 0.05) then -- пашет дорогу
		for i = -1, 1, 2 do
			Fx.burst(at * CF(i * 5 * K, 1, -8 * K), 4, { color = soil, color2 = Color3.new(1, 1, 1), size = 4.5, life = 0.7, speed = 30, spread = 50, gravity = 30, smoke = true })
		end
	end
	if now(t, was, BRAKE) then
		Sound.play("land", 0.5, 0.7)
	end
	if now(t, was, STOP + 0.04) then
		Sound.voice(rig.id, "effort", nil, 0.8)
	end
	if now(t, was, BEAT) and (rig.id == "yeti_king" or rig.id == "candy_kraken") then
		Fx.burst(at * CF(0, 1, -12 * K), 16, { color = soil, color2 = Color3.new(1, 1, 1), size = 5.5, life = 0.8, speed = 40, spread = 80, smoke = true })
		Fx.shake(1.2)
		Sound.play("smash", 0.5, 0.6)
	end
end

return Balk
