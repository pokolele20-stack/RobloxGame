--!strict
-- Как каждый хранитель терпит друга на морде и как от него избавляется. Время q идёт от удара.
-- land: куда он прыгает, back: на сколько хранителя отбросило, throw: миг броска, body: поза, hands: до позы, limbs: кости после неё,
-- fresh: его отбили, и скорость лапы ему не досталась, pal: друг, step: снег, звук и прочее разовое, shots: кадры до броска. Мерки для роста 30.
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Man = require(script.Parent.SnowMan)
local Kit = require(script.Parent.DiveKit)

local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local ease, gate, kick, once, mix, on, near, spot = Kit.ease, Kit.gate, Kit.kick, Kit.once, Kit.mix, Kit.on, Kit.near, Kit.spot

local Ways: { [string]: any } = {}
local Out = {}
function Out.of(id: string): any
	return Ways[id] or Ways.yeti_king
end
function Out.run(c: Kit.Scene, name: string, k: number?)
	local f: ((Kit.Scene, number?) -> ())? = c.way[name]
	if f then
		f(c, k)
	end
end

-- Хлопок в точке касания.
local function thump(c: Kit.Scene, name: string, beats: { number }, at: () -> Vector3)
	for i, b in beats do
		if once(c, name .. i, b) then
			Fx.burst(CFrame.new(at()), 9, { color = Color3.new(1, 1, 1), size = 2 * c.K, life = 0.4, speed = 30, smoke = true })
			Fx.shake(1.8)
			c.mark.stop = 0.05
			Sound.play("snow_kick", 0.75 + 0.07 * i, 1)
		end
	end
end
-- Голова отлетает от удара, шея и грудь догоняют её позже, потом всё качнётся обратно. down: бьют сверху, голова ныряет.
local function blow(o: any, q: number, at: number, k: number, down: boolean?)
	local e = Kit.shock(q, at, 6.5, 13) * k
	local late = Kit.shock(q, at + 0.05, 5, 10) * k
	local way = if down then -1 else 1
	o.head += 0.36 * e * way
	o.neck += 0.16 * late * way
	o.pitch += 0.1 * late * way
	o.chest += 0.12 * late * way
	o.jaw -= 0.7 * math.max(0, late)
	o.ears -= 0.6 * Kit.shock(q, at + 0.08, 4, 14) * k
end

---------------------------------------------------------------------------
-- 1. Йети: встал на брови, бьёт в лоб, держась за корону. Влез в кольцо рога и раскачивает его. Снял за ноги, разглядел, бросил через плечо
---------------------------------------------------------------------------
do
	local BEATS = { 0.5, 0.84, 1.18 }
	local HOP, RING, GRAB, LOOK, WIND, THROW = 1.34, 1.72, 2.5, 2.75, 3.65, 4.05
	local BROW_L, BROW_R = spot("Head", 1.9, 5.2, -6.6, V3(0, 1, -0.2)), spot("Head", -1.9, 5.2, -6.6, V3(0, 1, -0.2))
	local TOOTH, LOW_L, LOW_R = spot("Head", 0.7, 7.9, -5.7), spot("Head", 0.35, 6.7, -5.55), spot("Head", -0.35, 6.7, -5.55)
	local FOOT_L, FOOT_R = spot("Head", 8.8, -0.3, -2.3, V3(0.2, 1, -0.2)), spot("Head", 7.2, -0.1, -2.5, V3(-0.2, 1, -0.2))
	local TOP_L, TOP_R = spot("Head", 8.9, 5.6, -2.3), spot("Head", 6.9, 5.4, -2.3)
	local HOLLOW = V3(2.8, -2.3, -3) -- низ кулака от запястья: щиколотки внутри, остальное висит
	-- Куда идёт кулак: к щиколоткам, к лицу, вниз на замах и через плечо.
	local function palm(c: Kit.Scene): (CFrame, number)
		local q = c.q
		if q < GRAB then
			c.mark.prey = Kit.where(c, FOOT_L):Lerp(Kit.where(c, FOOT_R), 0.5) + c.stand:VectorToWorldSpace(V3(0, 0.8, -0.4) * c.K)
		end
		local reach = ease((q - GRAB + 0.42) / 0.36)
		local up, wind, out = ease((q - GRAB - 0.04) / 0.45), ease((q - WIND) / 0.26), clamp((q - THROW + 0.2) / 0.24, 0, 1) ^ 1.6
		local a, b, d = near(c, 13 + 0.5 * sin(q * 2.3), 27.5 + 0.6 * sin(q * 3.1), 24), near(c, 13, 13, 21), near(c, 11, 48, -7)
		local take = Kit.hand(c, V3(-0.4, 0.15, 0.9), V3(-0.9, -0.1, -0.4))
		local at = (c.mark.prey :: Vector3):Lerp(a.Position, up):Lerp(b.Position, wind):Lerp(d.Position, out)
		-- Подходит спереди-справа, а не сквозь голову.
		at += c.stand:VectorToWorldSpace(V3(7, -4, -5) * c.K * (1 - reach))
		return CFrame.new(at) * take:Lerp(Kit.toss(c, "ArmR1", at), wind) * CFrame.new(-HOLLOW * c.K), reach
	end
	local function feet(c: Kit.Scene, l: Kit.Spot, r: Kit.Spot, soft: number, lift: number)
		Kit.grip(c, "LF", l, { soft = soft, lift = lift })
		Kit.grip(c, "RF", r, { soft = soft, lift = lift })
	end
	local function heave(q: number): number -- рывок, отпустил, рывок
		return 0.55 + 0.45 * sin((q - RING) * 11 - 1.2)
	end
	Ways.yeti_king = {
		throw = THROW, back = 5,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "Head", 0, 7.6, -7.4)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", LOW_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", LOW_R, { soft = 0.02, k = k })
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			-- Встал, развёл руки и ревёт. Увидел летящего: осёкся, голова назад.
			local gone = 1 - ease(q / 0.35)
			local up, see = ease((q + 1.85) / 0.5) * gone, ease((q + 0.55) / 0.3) * gone
			o.pitch += 0.22 * up
			o.arms += 1.5 * up + 0.12 * sin(q * 31) * up * (1 - see)
			o.chest += 0.12 * up
			o.neck += 0.1 * up + 0.1 * see
			o.head += 0.14 * up - 0.3 * see
			o.jaw -= 0.9 * up - 0.5 * see
			blow(o, q, 0, 1)
			for i, b in BEATS do
				blow(o, q, b, 0.55)
				o.look += 0.14 * Kit.shock(q, b, 6, 15) * (if i == 2 then -1 else 1)
			end
			-- Рог тянут: голова валится набок рывками, он упирается.
			local pull = gate(q, RING - 0.05, GRAB + 0.1, 0.25, 0.3)
			o.tilt += (0.14 + 0.34 * heave(q)) * pull
			o.look -= (0.18 + 0.16 * heave(q)) * pull
			o.roll += 0.1 * heave(q) * pull
			o.jaw -= (0.25 + 0.4 * heave(q)) * pull
			o.ears -= 0.5 * pull
			-- Разглядывает: голова набок в одну сторону, в другую, нос к самому лицу.
			local see2 = gate(q, LOOK, WIND, 0.25, 0.2)
			o.look -= 0.4 * see2
			o.chestY -= 0.12 * see2
			o.tilt += (0.3 * ease((q - LOOK - 0.1) / 0.2) - 0.6 * ease((q - LOOK - 0.55) / 0.22)) * see2
			o.head += 0.1 * see2
			o.jaw += 0.2 * see2
			-- Замах вниз и рывок через плечо всем телом.
			local wind, out = ease((q - WIND) / 0.24) * (1 - ease((q - THROW + 0.16) / 0.16)), gate(q, THROW - 0.18, THROW + 0.45, 0.18, 0.5)
			o.pitch += -0.2 * wind + 0.24 * out
			o.chestY += 0.3 * wind - 0.4 * out
			o.lift -= 0.05 * wind
			o.look -= 0.4 * out
			o.head += 0.3 * out
			o.jaw -= 0.7 * out
		end,
		hands = function(c: Kit.Scene)
			local clasp: any = {}
			-- Обе руки над головой: сейчас ударит по саням. Друг успел раньше, и они опадают.
			local up = ease((c.q + 1.8) / 0.5) * (1 - ease((c.q - 0.03) / 0.5))
			if up > 0 then
				local shake = 0.7 * sin(c.q * 33) * (1 - ease(c.q / 0.1))
				for side = -1, 1, 2 do
					clasp[side] = { at = near(c, 13 * side + 5 * side * ease(c.q / 0.4), 40 + shake * side - 8 * ease(c.q / 0.4), 3) * A(2.4, 0, 0), free = true, k = up, fist = 1 }
				end
			end
			if c.q > GRAB - 0.42 then
				local at, k = palm(c)
				clasp[1] = { at = at, free = true, wrist = true, k = k * (1 - ease((c.q - THROW - 0.15) / 0.6)), fist = 0.25 + 0.75 * ease((c.q - GRAB + 0.06) / 0.1) * (1 - ease((c.q - THROW) / 0.06)) }
			end
			c.rig.anim.clasp = clasp
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			return Kit.play(c, {
				{ from = 0, go = function(_, q)
					feet(c, BROW_L, BROW_R, 0.14, 0.5)
					local both = BEATS[3]
					if q < 0.12 then
						Kit.grip(c, "LH", LOW_L, { soft = 0.02 })
						Kit.grip(c, "RH", LOW_R, { soft = 0.02 })
					elseif q < both - 0.26 or q > both + 0.1 then
						Kit.grip(c, "LH", TOOTH, { soft = 0.12 })
					end
					-- Два удара правой, третий обеими с размаха.
					local pose = Kit.punches(c, q, { BEATS[1], BEATS[2] }, Kit.HOLD, LOW_R)
					local s = q - both
					if s > -0.3 and s < 0.25 then
						pose = if s < -0.06 then mix(pose, Kit.LOAD, 0.75 * ease((s + 0.3) / 0.2)) else mix(mix(Kit.LOAD, Kit.SLAM, clamp((s + 0.06) / 0.06, 0, 1)), Kit.HOLD, ease((s - 0.08) / 0.15))
						if s > -0.06 and s < 0.1 then
							Kit.grip(c, "LH", LOW_L, { soft = 0.06 })
							Kit.grip(c, "RH", LOW_R, { soft = 0.06 })
						end
					end
					pose = table.clone(pose)
					pose[1], pose[2], pose[3], pose[4] = 1.3, 1.1, 1.5, 1.35 -- ноги согнуты и стоят на бровях
					-- Замахнулся, вырос и отклонился; ударил, осел в удар.
					local rear = 0
					for _, b in BEATS do
						rear += gate(q, b - 0.24, b - 0.06, 0.14, 0.06) - 0.8 * kick(q, b, 9)
					end
					return pose, Kit.mount(c, "Head", 0, 7.7 + 0.35 * rear, -7.6 - 0.35 * rear) * A(0.1 * rear, 0, 0)
				end },
				{ from = HOP, soft = 0, go = function(_, s) -- перепрыгнул на рог и повис в кольце
					local to, u = Kit.hop(c, "hop", Kit.mount(c, "Head", 7.9, 3.1, -3.6, 0.3), s, RING - HOP, 3.5)
					if u > 0.8 then
						Kit.grip(c, "LH", TOP_L, { soft = 0.1 })
						Kit.grip(c, "RH", TOP_R, { soft = 0.1 })
					end
					if u > 0.87 then
						feet(c, FOOT_L, FOOT_R, 0.12, 0)
					end
					return mix(mix(Kit.PUSH, Kit.TUCK, ease(u / 0.4)), Kit.REACH, ease((u - 0.45) / 0.35)), to
				end },
				{ from = RING, soft = 0, go = function(_, s)
					feet(c, FOOT_L, FOOT_R, 0.12, 0)
					Kit.grip(c, "LH", TOP_L, { soft = 0.1 })
					Kit.grip(c, "RH", TOP_R, { soft = 0.1 })
					local e = heave(c.q) * ease(s / 0.15)
					local pose = Kit.flat({ hip = { 0.5, 0.4 }, knee = { 0.8, 0.7 }, arm = { 2.6, 2.6 }, folds = { 0.3, 0.3 }, wide = { 0.1, 0.1 }, lean = -0.1 - 0.35 * e, neck = 0.1 - 0.4 * e, twist = 0.2 * sin(s * 11) })
					return pose, Kit.mount(c, "Head", 7.9 + 0.5 * e, 3.1 - 0.3 * e, -3.6 - 1.0 * e, 0.3) * A(0.3 * e, 0, 0.12 * e)
				end },
				{ from = GRAB, soft = 0, go = function(_, s) -- за щиколотки вниз головой: качается сам, сначала бьётся, потом машет рукой
					local grip = on(c, "ArmR3", HOLLOW.X, HOLLOW.Y, HOLLOW.Z).Position
					local p = Kit.pend(c, "hang", grip, 2.7, 5)
					local up = (p - grip).Unit
					local side = c.stand:VectorToWorldSpace(V3(-1, 0, 0.35 * sin(s * 2)))
					side = (side - up * side:Dot(up)).Unit
					local turn = CFrame.fromMatrix(p, side, up, side:Cross(up))
					Kit.hold(c, "LF", "fist", grip - up * 0.2, { soft = 0.1 })
					if s < 0.14 then
						Kit.grip(c, "LH", TOP_L)
						Kit.grip(c, "RH", TOP_R)
					end
					local wave = 0.45 * sin(c.q * 15)
					local shy = Kit.flat({ hip = { 0.05, 0.75 + 0.2 * sin(s * 5) }, knee = { 0.05, 1.35 }, arm = { 2.85 + 0.15 * sin(s * 4), 1.7 }, folds = { 0.2, 1.3 + 0.4 * wave }, wide = { 0.35, 0.5 + wave }, lean = 0.05, neck = 0.35, turn = 0.3 * sin(s * 3) })
					local pose = mix(mix(Kit.flail(c.q, 0.9), Kit.LIMP, ease((s - 0.5) / 0.25)), shy, gate(c.q, LOOK + 0.35, WIND, 0.15, 0.1))
					local to = if s < 0.3 then (c.mark.from :: CFrame).Rotation:Lerp(turn.Rotation, ease(s / 0.3)) else turn.Rotation
					return pose, CFrame.new(p) * to
				end },
			})
		end,
		step = function(c: Kit.Scene)
			thump(c, "punch", BEATS, function()
				return Kit.where(c, LOW_R)
			end)
			for i = 0, 2 do
				if once(c, "horn" .. i, RING + 0.12 + 0.28 * i) then
					Sound.play("creak", 0.8 + 0.1 * i, 0.8)
				end
			end
			if once(c, "grab", GRAB) then
				Sound.play("snow_hit", 0.7)
				Fx.shake(1.5)
			end
			if once(c, "hum", LOOK + 0.15) then
				Sound.voice(c.rig.id, "effort", nil, 0.4)
			end
			if once(c, "swing", WIND + 0.2) then
				Sound.voice(c.rig.id, "effort", nil, 0.9)
			end
		end,
		shots = {
			{ till = HOP + 0.05, eye = { { 0, -12, 4, 17 }, { HOP, -9.5, 6, 13.5 } }, aim = { { 0, 0.5, 4, 3 }, { HOP, 0, 5, 3 } }, fov = { { 0, 56 }, { HOP, 48 } } },
			{ till = GRAB + 0.12, eye = { { HOP, 15, 6, 17 }, { GRAB, 13, 7, 15 } }, aim = { { HOP, 5, 3.5, 2 } }, fov = { { HOP, 54 } } },
			{ till = WIND, eye = { { GRAB, -7, 1, 23 }, { WIND, -3, 0, 20 } }, aim = { { GRAB, 4.5, 0, 5 }, { WIND, 5, -1, 5 } }, fov = { { GRAB, 56 }, { WIND, 50 } } },
			{ till = 99, eye = { { WIND, 21, -3, 25 }, { THROW, 24, -4, 26 } }, aim = { { WIND, 4, -1, 0 }, { THROW, 5, 6, -2 } }, fov = { { WIND, 62 }, { THROW, 68 } } },
		},
	}
end

-- Увидел летящего: осёкся. Общее начало у тех, кто не поднимает рук. После удара эта поза уходит сама.
local function loom(o: any, q: number, rear: number)
	local gone = 1 - ease(q / 0.35)
	local up, see = ease((q + 1.85) / 0.5) * gone, ease((q + 0.5) / 0.3) * gone
	o.pitch += rear * up
	o.chest += 0.1 * up
	o.neck += (0.16 + 0.03 * sin(q * 9)) * up
	o.head += 0.12 * up - 0.28 * see
	o.jaw -= 0.95 * up - 0.55 * see
	o.spread += 0.8 * up
end
-- Кадры почти одинаковы: спереди слева, ближе, потом общий план броска.
local function shots(list: { { any } }): { any }
	local out = {}
	for i, s in list do
		local a, b = if i > 1 then list[i - 1][1] else 0, s[1]
		table.insert(out, { till = if i == #list then 99 else b, eye = { { a, s[2][1], s[2][2], s[2][3] }, { b, s[3][1], s[3][2], s[3][3] } }, aim = { { a, s[4][1], s[4][2], s[4][3] } }, fov = { { a, s[5] }, { b, s[6] or s[5] } }, pal = s[7], root = s[8] })
	end
	return out
end

---------------------------------------------------------------------------
-- 2. Леший: встал ему на нос и дёргает за брови. Первый хлопок мимо, второй прихлопнул. Прилип к ладони, стряхнуть удалось с третьего раза
---------------------------------------------------------------------------
do
	local TUGS = { 0.5, 0.8, 1.1, 1.38 }
	local MISS, CLAP, OPEN, WIND, THROW = 1.95, 2.6, 2.95, 4.0, 4.36
	local FOOT_L, FOOT_R = spot("Head", 0.6, 2.9, -10.45, V3(0.1, 0.8, -0.6)), spot("Head", -0.6, 2.9, -10.45, V3(-0.1, 0.8, -0.6))
	local BROW_L, BROW_R = spot("BrowR", 1.1, 1.7, -1.5), spot("BrowL", -1.1, 1.7, -1.5)
	local NOSE_L, NOSE_R = spot("Head", 0.8, 3.5, -9.7), spot("Head", -0.8, 3.5, -9.7)
	local THICK, DEEP = 2.15, 1.9 -- друг на ладони: спиной к ней и на столько дальше запястья
	local function brow(q: number, side: number): number
		local sum = 0
		for i, b in TUGS do
			sum += (if (i % 2 == 0) == (side > 0) then 1 else -0.4) * Kit.shock(q, b - 0.05, 4.5, 11)
		end
		return sum
	end
	-- Трясёт ладонью: каждый взмах шире.
	local function wring(q: number): number
		return gate(q, 3.45, WIND, 0.1) * (0.65 + 0.7 * (q - 3.45)) * sin((q - 3.45) * 23)
	end
	-- Кость кисти, у которой на ладони в точке at лежит друг.
	local function palm(c: Kit.Scene, at: Vector3, turn: CFrame, thick: number): CFrame
		return CFrame.new(at) * turn * CFrame.new(0, thick * c.K, DEEP * c.K)
	end
	local function stuck(c: Kit.Scene): CFrame
		return c.rig:node("ArmL3") * CFrame.new(V3(0, -THICK, -DEEP) * c.K) * A(-pi / 2, 0, 0)
	end
	Ways.forest_leshy = {
		throw = THROW, back = 4,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "Head", 0, 5.6, -10.9)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", BROW_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", BROW_R, { soft = 0.02, k = k })
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			loom(o, q, 0.12)
			blow(o, q, 0, 0.9)
			for side = -1, 1, 2 do
				local e = brow(q, side)
				Kit.bone(c, "Brow" .. (if side > 0 then "R" else "L"), 0.5 * e, 0, -0.22 * side * e)
			end
			-- Голову дёргает к той руке, что тянет.
			for i, b in TUGS do
				local e = Kit.shock(q, b, 5.5, 12)
				o.tilt += 0.22 * e * (if i % 2 == 0 then 1 else -1)
				o.look += 0.1 * e * (if i % 2 == 0 then -1 else 1)
				o.head += 0.16 * e
				o.neck += 0.08 * Kit.shock(q, b + 0.05, 5, 10)
				o.jaw -= 0.35 * math.max(0, e)
				o.ears -= 0.4 * Kit.shock(q, b + 0.07, 4, 14)
			end
			-- Хлопки: замахнулся всем телом назад, подался вперёд, от хлопка голова клюёт.
			for i, b in { MISS, CLAP } do
				o.head += 0.2 * gate(q, b - 0.36, b - 0.1, 0.2, 0.08) - 0.3 * Kit.shock(q, b, 6, 12)
				o.pitch += 0.06 * gate(q, b - 0.36, b - 0.1, 0.2, 0.08) - 0.05 * Kit.shock(q, b, 6, 12)
				o.jaw += 0.35 * kick(q, b, 4)
			end
			-- Не понял, где он: заглядывает в ладони.
			o.tilt += 0.18 * gate(q, MISS + 0.15, CLAP - 0.3, 0.15)
			-- Смотрит на ладонь, потом трясёт ею.
			local see = gate(q, OPEN, THROW - 0.1, 0.25, 0.15)
			o.look += 0.34 * see
			o.head -= 0.1 * see
			o.tilt -= 0.28 * gate(q, OPEN + 0.15, 3.45, 0.15) * see
			local w = wring(q)
			o.chestY += 0.14 * w
			o.roll += 0.05 * w
			o.look -= 0.12 * w
			o.jaw -= 0.6 * gate(q, 3.5, WIND, 0.1)
			local wind, out = ease((q - WIND) / 0.2) * (1 - ease((q - THROW + 0.18) / 0.16)), gate(q, THROW - 0.18, THROW + 0.45, 0.17, 0.5)
			o.chestY += 0.5 * out - 0.35 * wind
			o.pitch += 0.16 * out - 0.1 * wind
			o.look += 0.4 * out
			o.head += 0.25 * out
			o.jaw -= 0.6 * out
		end,
		hands = function(c: Kit.Scene)
			local q = c.q
			local clasp: any = {}
			local up = ease((q + 1.8) / 0.5) * (1 - ease((q - 0.03) / 0.5))
			if up > 0 then
				local shake = 0.6 * sin(q * 33) * (1 - ease(q / 0.1))
				for side = -1, 1, 2 do
					clasp[side] = { at = near(c, side * (17 + 3 * ease(q / 0.4)), 42 + shake * side - 9 * ease(q / 0.4), 5) * A(1.3, 0, 0), free = true, k = up, fist = 0.6 }
				end
			elseif q > 1.35 then
				if q < MISS then -- первый раз над головой у друга, второй раз ровно по нему
					c.mark.clap = on(c, "Head", 0, 11.6, -12.5).Position
				elseif q < CLAP then
					c.mark.clap = (c.mark.clap :: Vector3):Lerp(c.at.Position, ease((q - MISS - 0.1) / 0.3))
				end
				local shut = clamp((q - MISS + 0.12) / 0.12, 0, 1) ^ 2 - 0.85 * ease((q - MISS - 0.08) / 0.22) + 0.85 * clamp((q - CLAP + 0.12) / 0.12, 0, 1) ^ 2
				local wide = 14 * (1 - shut) + (if q < MISS + 0.1 then 1.5 else THICK)
				local go, w = ease((q - OPEN) / 0.35), wring(q)
				for side = -1, 1, 2 do
					clasp[side] = { at = palm(c, c.mark.clap, Kit.hand(c, V3(-0.12 * side, 1, 0.15), V3(-side, 0, 0)), wide), free = true, wrist = true, k = ease((q - 1.35) / 0.3), fist = 0 }
				end
				if q > OPEN then
					clasp[1].at += c.stand:VectorToWorldSpace(V3(9, -10, 2) * c.K * go)
					clasp[1].k = 1 - ease((q - OPEN - 0.1) / 0.45)
					local wind, out = ease((q - WIND) / 0.2), clamp((q - THROW + 0.2) / 0.24, 0, 1) ^ 1.6
					local look = palm(c, near(c, -6 + 1.2 * w, 23 + 3 * w, 21 + 1.5 * w).Position, Kit.hand(c, V3(0.45, 0.8, 0.25 + 0.35 * w), V3(0.8, 0.2 + 0.3 * w, -0.6)), THICK)
					local way = near(c, -8, 13, 21).Position:Lerp(near(c, -9, 44, -8).Position, out)
					clasp[-1].at = (clasp[-1].at :: CFrame):Lerp(look, go):Lerp(palm(c, way, Kit.toss(c, "ArmL1", way), THICK), wind)
					clasp[-1].k = 1 - ease((q - THROW - 0.15) / 0.55)
				end
			end
			c.rig.anim.clasp = clasp
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			local function feet(soft: number, lift: number)
				Kit.grip(c, "LF", FOOT_L, { soft = soft, lift = lift })
				Kit.grip(c, "RF", FOOT_R, { soft = soft, lift = lift })
			end
			return Kit.play(c, {
				{ from = 0, go = function(_, s)
					-- Стоит на носу и дёргает брови по очереди, всем телом: присел, рванул, откинулся.
					feet(0.14, 0.4)
					Kit.grip(c, "LH", BROW_L, { soft = 0.05 })
					Kit.grip(c, "RH", BROW_R, { soft = 0.05 })
					local l, r = brow(s, 1), brow(s, -1)
					local dip = 0
					for _, b in TUGS do
						dip += gate(s, b - 0.2, b - 0.06, 0.12, 0.05)
					end
					local pull = math.max(0, l, r)
					return Kit.flat({ hip = { 1.2, 1.1 }, knee = { 1.5, 1.4 }, arm = { 1.5, 1.5 }, folds = { 0.6, 0.6 }, wide = { 0.35, 0.35 }, lean = 0.35 + 0.25 * dip - 0.55 * pull, neck = 0.1 - 0.35 * pull, twist = 0.3 * (l - r) }), Kit.mount(c, "Head", 0.35 * (r - l), 5.5 - 0.45 * dip + 0.2 * pull, -10.9 - 0.5 * pull) * A(0.12 * pull, 0.15 * (l - r), 0.12 * (l - r))
				end },
				{ from = MISS - 0.2, soft = 0.13, go = function(_, s) -- упал плашмя на нос: ладони сошлись над самой головой
					feet(0.1, 0)
					Kit.grip(c, "LH", NOSE_L, { soft = 0.1 })
					Kit.grip(c, "RH", NOSE_R, { soft = 0.1 })
					local e = Kit.shock(c.q, MISS, 7, 18)
					return Kit.flat({ hip = { 2.0, 1.8 }, knee = { 2.1, 2.0 }, arm = { 1.4, 1.4 }, folds = { 0.8, 0.8 }, wide = { 0.5, 0.5 }, lean = 0.75 + 0.2 * e, neck = -0.4 }), Kit.mount(c, "Head", 0, 4.9 - 0.2 * e, -11.35)
				end },
				{ from = MISS + 0.28, soft = 0.18, go = function(_, s) -- выглянул, увидел ладонь, выставил руки
					feet(0.1, 0)
					local see = ease((s - 0.18) / 0.14)
					local brace = Kit.flat({ hip = { 0.5, 0.2 }, knee = { 0.6, 0.6 }, arm = { 1.6, 1.5 }, folds = { 0.35, 0.35 }, wide = { 0.5, 0.5 }, lean = -0.15, neck = 0.25 })
					local peek = Kit.flat({ hip = { 0.8, 0.7 }, knee = { 1.1, 1.0 }, arm = { 0.5, 0.4 }, folds = { 0.9, 0.9 }, wide = { 0.6, 0.6 }, lean = 0.3, neck = 0.25, turn = 0.9 * sin(s * 15) })
					return mix(peek, brace, see), Kit.mount(c, "Head", 0, 5.6 + 0.35 * see, -10.8) * A(0, 0.5 * pi * see, 0)
				end },
				{ from = CLAP - 0.03, soft = 0.05, go = function(_, s) -- сплющило, потом прилип спиной к левой ладони и отдирает то руку, то ногу
					local q = c.q
					local w = wring(q)
					local late = wring(q - 0.05)
					local squeeze = 1 - ease((q - OPEN) / 0.2)
					local tear = 0.5 + 0.5 * sin(q * 9)
					local free = gate(q, OPEN + 0.1, 3.45, 0.2, 0.1)
					local stick = Kit.flat({
						hip = { 0.15 + 0.7 * free * tear - 0.3 * late, 0.1 - 0.5 * late }, knee = { 0.2 + 0.9 * free * tear, 0.2 + 0.4 * math.abs(late) },
						arm = { 0.7 + 0.9 * late, 0.6 + 1.0 * free * (1 - tear) + 0.9 * late }, folds = { 0.25, 0.2 + 0.8 * free * (1 - tear) }, wide = { 1.35, 1.35 - 0.5 * free * (1 - tear) },
						lean = 0.3 * late, neck = 0.1 + 0.45 * late, turn = 0.5 * sin(s * 6) * (1 - squeeze),
					})
					return mix(stick, Kit.flat({ hip = { 0.1, 0.1 }, knee = { 0.1, 0.1 }, arm = { 1.2, 1.2 }, folds = { 0.1, 0.1 }, wide = { 1.5, 1.5 }, lean = 0, neck = 0, turn = 1.3 }), squeeze), stuck(c) * A(0, 0.12 * late, 0)
				end },
			})
		end,
		step = function(c: Kit.Scene)
			for i, b in TUGS do
				if once(c, "tug" .. i, b) then
					Sound.play("creak", 0.9 + 0.12 * i, 0.8)
					Fx.shake(1)
				end
			end
			for name, at in { miss = MISS, clap = CLAP } :: { [string]: number } do
				if once(c, name, at) then
					Fx.burst(CFrame.new(c.mark.clap or c.at.Position), 24, { color = Color3.fromHex("CFE8A0"), color2 = Color3.fromHex("8FBF4D"), size = 2.4, life = 0.6, speed = 40, smoke = true })
					Fx.shake(4)
					c.mark.stop = 0.05
					Sound.play("smash", if name == "miss" then 1.2 else 0.9)
				end
			end
			for i = 0, 2 do
				if once(c, "wring" .. i, 3.5 + 0.17 * i) then
					Sound.play("near", 1.1 + 0.1 * i, 0.7)
				end
			end
			if once(c, "swing", WIND + 0.15) then
				Sound.play("timber", 1.3, 0.9)
			end
		end,
		shots = shots({
			{ 1.5, { -13, 3, 14 }, { -10, 4, 11 }, { 0, 0.5, -3 }, 54, 48 },
			{ OPEN + 0.05, { 9, 5, 24 }, { 7, 4, 21 }, { 0, 1, -1 }, 60, 56 },
			{ WIND, { 14, 6, 13 }, { 11, 5, 14 }, { -2, 0, 2 }, 58, 52 },
			{ THROW, { -20, -6, 27 }, { -21, -7, 28 }, { -3, 2, 0 }, 64, 70 },
		}),
	}
end

---------------------------------------------------------------------------
-- 3. Диметродон: сидит верхом на парусе, как матрос на мачте, и раскачивает его. Подбросил спиной и отбил хвостом
---------------------------------------------------------------------------
do
	local JUMP, SWING, BUCK, THROW = 0.44, 0.92, 3.05, 3.66
	local FOOT_L, FOOT_R = spot("Head", 1.2, 3.25, -9.8, V3(0.1, 1, -0.1)), spot("Head", -1.2, 3.25, -9.8, V3(-0.1, 1, -0.1))
	local HORN_L, HORN_R = spot("Head", 0.35, 6.4, -9.05), spot("Head", -0.35, 6.1, -9)
	-- Верхом: шип перед ним, парус между коленями.
	local KNEE_L, KNEE_R = spot("SailB", -0.4, 20.3, 2.3, V3(-1, 0.25, 0)), spot("SailB", 0.4, 20.3, 2.3, V3(1, 0.25, 0))
	local MAST_L, MAST_R = spot("SailB", -0.2, 23.6, 1.5), spot("SailB", 0.2, 24.4, 1.4)
	local BLADE = V3(-3.5, 10, -2.2) -- середина лопасти на хвосте от его последней кости
	local function lean(q: number): number
		-- Качели раскачиваются сами: каждый мах шире.
		return gate(q, SWING, BUCK - 0.1, 0.2, 0.15) * (0.18 + 0.14 * (q - SWING)) * sin((q - SWING) * 5.6)
	end
	local function ball(c: Kit.Scene): Vector3 -- где хвост встретит друга
		return near(c, 0, 26, -24).Position
	end
	Ways.crystal_dimetrodon = {
		throw = THROW, back = 4, fresh = true,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "Head", 0, 6, -10.6)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", HORN_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", HORN_R, { soft = 0.02, k = k })
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			loom(o, q, 0.16)
			blow(o, q, 0, 0.9)
			-- Друг оттолкнулся от морды: она клюнула.
			o.head -= 0.22 * Kit.shock(q, JUMP, 6, 12)
			local w = lean(q)
			for i, name in { "SailA", "SailB", "SailC" } do
				Kit.bone(c, name, 0, 0, w * (if i == 2 then 1 else 0.7))
			end
			-- Парус тяжёлый: тело валится за ним и переступает.
			o.roll += 0.14 * lean(q - 0.08)
			o.slide += 0.02 * w
			-- Крутит головой: ищет его то за одним плечом, то за другим, всегда не с той стороны.
			local seek = gate(q, SWING + 0.1, BUCK - 0.25, 0.25, 0.2)
			o.look += 0.85 * seek * sin((q - SWING) * 5.6 + 0.6)
			o.tilt += 0.2 * seek * sin((q - SWING) * 5.6 + 0.2)
			o.head += 0.15 * seek
			o.jaw -= (0.35 + 0.12 * sin(q * 11)) * seek
			-- Понял. Присел и поддал спиной.
			local low = gate(q, BUCK - 0.3, BUCK - 0.04, 0.18, 0.07)
			local up = gate(q, BUCK - 0.04, BUCK + 0.18, 0.09, 0.35)
			o.lift += -0.13 * low + 0.07 * up
			o.pitch += 0.08 * low - 0.2 * up
			o.head += 0.3 * low - 0.25 * up
			o.jaw += 0.3 * low - 0.5 * up
			-- Косится на падающего, замахивается всем телом и бьёт.
			o.look -= 0.5 * gate(q, BUCK + 0.15, THROW - 0.14, 0.15, 0.1)
			o.chestY += 0.4 * gate(q, THROW - 0.36, THROW - 0.12, 0.16, 0.1) - 0.45 * gate(q, THROW - 0.12, THROW + 0.35, 0.1, 0.4)
			o.roll -= 0.08 * Kit.shock(q, THROW, 5, 10)
			o.look += 0.8 * gate(q, THROW - 0.1, THROW + 1.2, 0.15, 0.3)
			o.jaw -= 0.6 * gate(q, THROW, THROW + 0.6, 0.1, 0.3)
		end,
		limbs = function(c: Kit.Scene)
			local q = c.q
			local k = gate(q, BUCK + 0.05, THROW + 0.18, 0.3, 0.5)
			if k > 0 then
				-- Замах справа, лопасть встречает его на лету и проносит дальше.
				local wind, hit, past = near(c, 22, 20, -26).Position, ball(c) + c.stand.RightVector * 2.6 * c.K, near(c, -19, 25, -27).Position
				local u, v = clamp((q - THROW + 0.16) / 0.16, 0, 1) ^ 2, ease((q - THROW) / 0.2)
				Kit.chain(c.rig, { "Tail", "Tail2", "Tail3" }, BLADE * c.K, wind:Lerp(hit, u):Lerp(past, v), k)
			end
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			local function mast(w: number, lag: number): CFrame
				return Kit.mount(c, "SailB", 0.3 * w, 22.7, 2.3, 0) * A(0, pi, 0) * A(0.08 * math.abs(w), 0, 0.75 * lag)
			end
			return Kit.play(c, {
				{ from = 0, go = function(_, s) -- вцепился в рог, осел, сжался и прыгнул
					Kit.grip(c, "LF", FOOT_L, { soft = 0.12 })
					Kit.grip(c, "RF", FOOT_R, { soft = 0.12 })
					if s < JUMP - 0.12 then
						Kit.grip(c, "LH", HORN_L)
						Kit.grip(c, "RH", HORN_R)
					end
					local dip, go = ease((s - 0.16) / 0.14), clamp((s - JUMP + 0.1) / 0.1, 0, 1) ^ 2
					return mix(mix(Kit.HOLD, Kit.CROUCH, dip), Kit.PUSH, go), Kit.mount(c, "Head", 0, 5.9 - 0.7 * dip + 1.1 * go, -10.6)
				end },
				{ from = JUMP, soft = 0, go = function(_, s)
					local to, u = Kit.hop(c, "hop", mast(0, 0), s, SWING - JUMP)
					if u > 0.9 then
						Kit.grip(c, "LH", MAST_L, { soft = 0.08 })
						Kit.grip(c, "RH", MAST_R, { soft = 0.08 })
					end
					return mix(mix(Kit.PUSH, Kit.TUCK, ease(u / 0.45)), Kit.REACH, ease((u - 0.5) / 0.35)), to
				end },
				{ from = SWING, soft = 0, go = function(_, s) -- на каждом махе отклоняется наружу и машет рукой и ногой
					local w, lag = lean(c.q), lean(c.q - 0.09)
					local out = ease((math.abs(w) - 0.1) / 0.22) * (1 - ease((c.q - BUCK + 0.35) / 0.12))
					Kit.grip(c, "LH", MAST_L, { soft = 0.08 })
					Kit.grip(c, "LF", KNEE_L, { soft = 0.12 })
					if out < 0.3 then
						Kit.grip(c, "RH", MAST_R, { soft = 0.12 })
						Kit.grip(c, "RF", KNEE_R, { soft = 0.12 })
					end
					local low = gate(c.q, BUCK - 0.28, BUCK - 0.02, 0.16, 0.06) -- мачта ушла вниз: вжался в неё
					local wave = 0.4 * sin(s * 18)
					local settle = 0.35 * Kit.shock(s, 0, 7, 14)
					return Kit.flat({ hip = { 1.0, 0.8 + 0.3 * out }, knee = { 1.3, 1.3 - 0.9 * out }, arm = { 1.4, 1.6 + 1.1 * out }, folds = { 0.7, 0.6 - 0.3 * out + wave * out }, wide = { 0.1, 0.1 + 0.9 * out }, lean = 0.15 + 0.5 * low + settle, neck = 0.1 + 0.2 * out, twist = -0.35 * out, turn = -0.5 * w }), mast(w, lag) * CFrame.new(0, -0.3 * low - settle, 0)
				end },
				{ from = BUCK, soft = 0, go = function(_, s) -- взлетел над спиной и падает прямо под хвост
					local a = (c.mark.toss or c.at) :: CFrame
					c.mark.toss = a
					local span = THROW - BUCK
					local u = clamp(s / span, 0, 1)
					return mix(Kit.STAR, Kit.flail(c.q, 1), ease(s / 0.15)), CFrame.new(Kit.lob(a.Position, ball(c), u * span, span)) * Kit.tumble(c, a, -5.2 * u, 0.6 * u)
				end },
			})
		end,
		step = function(c: Kit.Scene)
			for i = 0, 3 do
				if once(c, "creak" .. i, SWING + 0.1 + 0.52 * i) then
					Sound.play("creak", 1.2 + 0.08 * i, 0.5)
				end
			end
			if once(c, "hop", JUMP) then
				Sound.play("jump", 1)
			end
			if once(c, "buck", BUCK) then
				Sound.play("boing", 0.8)
				Fx.shake(2.5)
			end
			if once(c, "bat", THROW) then
				Sound.play("bo_hit", 1.25)
				Fx.burst(CFrame.new(c.at.Position), 26, { color = Color3.fromHex("C08BFF"), color2 = Color3.fromHex("6FF2E4"), size = 1.6, life = 0.7, speed = 60, glow = 1, gravity = 40 })
			end
		end,
		shots = shots({
			{ 0.5, { -12, 4, 17 }, { -13, 5, 16 }, { 0, 2, 0 }, 56 },
			{ BUCK - 0.3, { -19, 35, 16 }, { -13, 38, 13 }, { 0, 36, 1 }, 54, 48, 0.5, "stand" },
			{ THROW, { -34, 34, 10 }, { -34, 32, -6 }, { 0, 28, -14 }, 60, 56, 0.35, "stand" },
		}),
	}
end

---------------------------------------------------------------------------
-- 4. Аммит: повис на солнце её короны, как на рычаге, и съехал с ним до самой морды. Постучался, она мотнула головой и поймала его пастью
---------------------------------------------------------------------------
do
	local JUMP, HANG = 0.36, 0.74
	local TUGS, KNOCK = { 1.02, 1.3, 1.58 }, { 1.86, 2.0, 2.14 }
	local FLIP, IN, SNAP, FREE, SPIT = 2.36, 2.9, 3.55, 4.25, 4.75
	local CHEW = { 3.72, 3.94, 4.16 }
	local FOOT_L, FOOT_R = spot("Head", 0.6, 1.0, -9.6, V3(-0.15, 1, 0)), spot("Head", -0.6, 1.0, -9.6, V3(0.15, 1, 0))
	local FIST_L, FIST_R = spot("Head", 0.55, 3.6, -4.4), spot("Head", -0.55, 3.6, -4.4)
	local RIM_L, RIM_R, FACE = spot("Crown", -0.7, 7.35, -3.35), spot("Crown", -1.8, 6.75, -3.35), spot("Crown", -1.1, 5.6, -3.85)
	local STEP_L, STEP_R = spot("Head", -0.35, 1.1, -10.3, V3(0, 1, 0.2)), spot("Head", -1.2, 1.5, -10.1, V3(0, 1, 0.4))
	local JAW_L, JAW_R = spot("Jaw", -0.75, -2.45, -6.1, V3(0, 0.93, -0.36)), spot("Jaw", 0.75, -2.45, -6.1, V3(0, 0.93, -0.36))
	local ROOF_L, ROOF_R = spot("Head", -0.8, -2, -7.6), spot("Head", 0.8, -2, -7.6)
	local function lever(q: number): number -- корона сначала дрожит, потом разом съезжает на глаза
		local sum = 0
		for _, b in TUGS do
			sum += 0.34 * ease((q - b) / 0.09) + 0.05 * Kit.shock(q, b + 0.09, 9, 26)
		end
		return sum * (1 - ease((q - FREE) / 0.22))
	end
	local function press(q: number): number -- давит распорку: рывок, ещё рывок
		return 0.45 * ease((q - 3.06) / 0.12) + 0.4 * ease((q - 3.3) / 0.12) + 0.05 * sin(q * 38) * gate(q, IN + 0.05, SNAP, 0.1, 0.03)
	end
	Ways.dune_ammit = {
		throw = SPIT, back = 4, steep = 1.7,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "Head", 0, 4.3, -7.9)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", FIST_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", FIST_R, { soft = 0.02, k = k })
		end,
		clean = function(c: Kit.Scene)
			Kit.hide(c, false)
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			loom(o, q, 0.2)
			blow(o, q, 0, 0.9)
			o.head -= 0.16 * Kit.shock(q, JUMP, 6, 12)
			Kit.bone(c, "Crown", -lever(q), 0, 0)
			for i, b in TUGS do
				blow(o, q, b, 0.5, true)
				o.tilt += 0.12 * Kit.shock(q, b, 6, 12)
			end
			-- Ослепла: водит головой, принюхивается, на каждый стук вздрагивает.
			local blind = gate(q, TUGS[2], FLIP - 0.16, 0.2, 0.1)
			o.look += 0.22 * blind * sin(q * 6)
			o.tilt += 0.12 * blind * sin(q * 6 + 1)
			o.jaw -= 0.25 * blind
			o.ears -= 0.5 * blind
			for i, b in KNOCK do
				blow(o, q, b, 0.28)
			end
			-- Нырнула и мотнула головой вверх: он взлетел, пасть раскрылась под ним.
			local dip, up = gate(q, FLIP - 0.18, FLIP - 0.04, 0.12, 0.05), gate(q, FLIP - 0.05, FLIP + 0.12, 0.07, 0.3)
			o.head += -0.3 * dip + 0.42 * up
			o.neck += -0.2 * dip + 0.25 * up
			o.jaw += 0.3 * dip
			local gape = ease((q - FLIP - 0.07) / 0.17) * (1 - ease((q - SNAP + 0.05) / 0.05))
			local open = 1.2 - 0.5 * ease((q - IN + 0.05) / 0.14) - 0.38 * press(q)
			o.head += 0.36 * gape
			o.slide += 0.11 * gate(q, FLIP + 0.12, SNAP + 0.2, 0.3, 0.6) -- подалась под него
			o.jaw -= open * gape
			o.tilt += 0.08 * sin(q * 38) * gate(q, IN + 0.05, SNAP, 0.1, 0.03)
			blow(o, q, IN, 0.3, true)
			o.head -= 0.3 * Kit.shock(q, SNAP, 6, 12)
			o.jaw += 0.3 * gate(q, SNAP, 4.4, 0.04)
			for i, b in CHEW do
				local e = kick(q, b - 0.1, 9)
				o.jaw -= 0.5 * e
				o.tilt += 0.16 * e * (if i % 2 == 0 then 1 else -1)
				o.neck -= 0.08 * e
			end
			-- Поморщилась, набрала воздуха и плюнула через спину.
			local wind = gate(q, 4.35, SPIT - 0.1, 0.22, 0.08)
			o.head -= 0.35 * wind
			o.neck -= 0.2 * wind
			o.lift -= 0.05 * wind
			o.chest += 0.14 * wind
			local out = gate(q, SPIT - 0.1, SPIT + 0.35, 0.1, 0.45)
			o.neck += 0.55 * out
			o.head += 0.75 * out
			o.pitch += 0.2 * out
			o.jaw -= 0.9 * out
			o.ears -= 0.6 * Kit.shock(q, SPIT + 0.05, 4, 13)
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			Kit.hide(c, c.q > SNAP + 0.02 and c.q < SPIT - 0.03)
			local fwd = c.stand.LookVector
			local function hang(): CFrame -- солнце короны перед ним, руки на его верхнем крае
				return CFrame.new((Kit.where(c, RIM_L):Lerp(Kit.where(c, RIM_R), 0.5)) + V3(0, -2.55, 0) + fwd * 0.95) * c.stand.Rotation * A(0, pi, 0)
			end
			local function rims()
				Kit.grip(c, "LH", RIM_L, { soft = 0.08 })
				Kit.grip(c, "RH", RIM_R, { soft = 0.08 })
			end
			return Kit.play(c, {
				{ from = 0, go = function(_, s)
					Kit.grip(c, "LF", FOOT_L, { soft = 0.12 })
					Kit.grip(c, "RF", FOOT_R, { soft = 0.12 })
					local dip, go = ease((s - 0.1) / 0.14), clamp((s - JUMP + 0.1) / 0.1, 0, 1) ^ 2
					return mix(mix(Kit.HOLD, Kit.CROUCH, dip), Kit.PUSH, go), Kit.mount(c, "Head", 0, 3.6 - 0.4 * dip + 1.2 * go, -9.4)
				end },
				{ from = JUMP, soft = 0, go = function(_, s)
					local to, u = Kit.hop(c, "hop", hang(), s, HANG - JUMP, 2.2)
					if u > 0.86 then
						rims()
					end
					return mix(mix(Kit.PUSH, Kit.TUCK, 0.7 * ease(u / 0.4)), Kit.REACH, ease((u - 0.4) / 0.35)), to
				end },
				{ from = HANG, soft = 0, go = function(_, s) -- висит, раскачивается и дёргает всем весом
					local q = c.q
					rims()
					local yank, slack = 0, 0
					for _, b in TUGS do
						yank += gate(q, b - 0.04, b + 0.05, 0.05, 0.12)
						slack += gate(q, b - 0.2, b - 0.07, 0.12, 0.05)
					end
					local land = ease((q - TUGS[3] - 0.04) / 0.1)
					if land > 0 then
						Kit.grip(c, "LF", STEP_L, { soft = 0.09 })
						Kit.grip(c, "RF", STEP_R, { soft = 0.09 })
					end
					local swing = sin(s * 9) * (1 - land)
					local pose = Kit.flat({
						hip = { 0.35 + 1.1 * slack + 0.45 * swing, 0.3 + 1.0 * slack - 0.45 * swing }, knee = { 0.6 + 1.3 * slack, 0.7 + 1.2 * slack },
						arm = { 2.9 - 0.3 * slack, 2.8 - 0.3 * slack }, folds = { 0.2 + 0.9 * slack, 0.2 + 0.9 * slack }, wide = { 0.15, 0.15 }, lean = 0.1 + 0.25 * slack - 0.2 * yank, neck = 0.3,
					})
					local stand = Kit.flat({ hip = { 0.6, 0.4 }, knee = { 0.9, 0.8 }, arm = { 2.4, 2.4 }, folds = { 0.4, 0.4 }, wide = { 0.15, 0.15 }, lean = 0.1, neck = 0.3 })
					return mix(pose, stand, land), hang() * CFrame.new(0, 0.5 * slack - 0.15 * yank, 0) * A(0.14 * swing - 0.25 * slack, 0, 0)
				end },
				{ from = KNOCK[1] - 0.2, soft = 0.12, go = function(_, s) -- одной рукой держится за край, другой стучит: есть кто дома?
					Kit.grip(c, "LF", STEP_L, { soft = 0.1 })
					Kit.grip(c, "RF", STEP_R, { soft = 0.1 })
					local q = c.q
					if q < FLIP - 0.1 then
						Kit.grip(c, "LH", RIM_L, { soft = 0.1 })
					end
					local ear = gate(q, KNOCK[3] + 0.06, FLIP - 0.06, 0.07, 0.06) -- прислушался
					local rap = 0
					for _, b in KNOCK do
						rap += gate(q, b - 0.035, b + 0.02, 0.035, 0.05)
						if q > b - 0.035 and q < b + 0.05 then
							Kit.grip(c, "RH", FACE, { soft = 0.035 })
						end
					end
					local pose = Kit.flat({ hip = { 0.55, 0.3 }, knee = { 0.8, 0.6 }, arm = { 2.3, 1.7 }, folds = { 0.5, 1.7 - 0.9 * rap }, wide = { 0.15, 0.2 }, lean = 0.1 + 0.2 * rap + 0.25 * ear, neck = 0.15, turn = -0.9 * ear, twist = -0.2 + 0.3 * rap })
					return pose, Kit.mount(c, "Head", -0.75, 4.0 - 0.2 * ear, -10.5)
				end },
				{ from = FLIP, soft = 0, go = function(_, s) -- подбросило: кувыркнулся через спину и влетел в пасть ногами вниз
					local mouth = Kit.where(c, JAW_L):Lerp(Kit.where(c, JAW_R), 0.5) + V3(0, 2.7, 0)
					local a = (c.mark.toss or c.at) :: CFrame
					c.mark.toss = a
					local span = IN - FLIP
					local u = clamp(s / span, 0, 1)
					-- Летит туда, где пасть окажется, а не туда, где она сейчас: её мотает, и дуга ломалась бы.
					local there = a.Position + c.stand:VectorToWorldSpace(V3(2.24, 0.1, 6.03) * c.K)
					local p = Kit.lob(a.Position, there:Lerp(mouth, ease((u - 0.65) / 0.35)), u * span, span)
					if u > 0.93 then
						Kit.grip(c, "LF", JAW_L, { soft = 0.07 })
						Kit.grip(c, "RF", JAW_R, { soft = 0.07 })
					end
					return mix(mix(Kit.STAR, Kit.TUCK, ease(u / 0.35)), Kit.REACH, ease((u - 0.65) / 0.3)), CFrame.new(p) * a.Rotation:Lerp(c.stand.Rotation, ease((u - 0.6) / 0.4)) * A(2 * pi * ease(u / 0.92), 0, 0) * CFrame.new(0, 0, 0.9 * ease(u / 0.35) * (1 - ease((u - 0.65) / 0.3))) -- вокруг середины сгруппированного тела
				end },
				{ from = IN, soft = 0, go = function(_, s) -- распорка: ноги в нижней челюсти, руки в нёбе, лицом к саням
					local q = c.q
					Kit.grip(c, "LF", JAW_L, { soft = 0.07 })
					Kit.grip(c, "RF", JAW_R, { soft = 0.07 })
					if q < SNAP - 0.03 then
						Kit.grip(c, "LH", ROOF_L, { soft = 0.09 })
						Kit.grip(c, "RH", ROOF_R, { soft = 0.09 })
					end
					local low, high = Kit.where(c, JAW_L):Lerp(Kit.where(c, JAW_R), 0.5), Kit.where(c, ROOF_L):Lerp(Kit.where(c, ROOF_R), 0.5)
					local gap = (high - low).Magnitude
					local bend = clamp((5.7 - gap) / 2.6, 0, 1)
					local shake = 0.07 * sin(q * 38)
					local pose = Kit.flat({
						hip = { 0.25 + 1.3 * bend, 0.1 + 1.2 * bend }, knee = { 0.3 + 1.9 * bend, 0.3 + 1.8 * bend }, arm = { 2.95 - 0.5 * bend + shake, 2.95 - 0.5 * bend - shake },
						folds = { 0.25 + 1.5 * bend, 0.25 + 1.5 * bend }, wide = { 0.35, 0.35 }, lean = 0.1 + 0.3 * bend, neck = 0.1 - 0.35 * bend, turn = 0.9 * sin(q * 5) * (1 - bend),
					})
					return mix(pose, Kit.TUCK, ease((q - SNAP + 0.05) / 0.05)), CFrame.new(low:Lerp(high, 0.5)) * c.stand.Rotation
				end },
				{ from = SNAP + 0.02, soft = 0.03, go = function(_, s)
					return Kit.TUCK, on(c, "Jaw", 0, -0.6, -6)
				end },
			})
		end,
		step = function(c: Kit.Scene)
			if once(c, "hop", JUMP) then
				Sound.play("jump", 1.1, 0.8)
			end
			for i, b in TUGS do
				if once(c, "tug" .. i, b) then
					Sound.play("lane", 0.8 + 0.12 * i)
					Fx.shake(1.2)
				end
			end
			for i, b in KNOCK do
				if once(c, "knock" .. i, b) then
					Sound.play("bo_hit", 1.7, 0.6)
				end
			end
			if once(c, "gape", FLIP) then
				Sound.voice(c.rig.id, "roar", nil, 0.8)
				Fx.shake(2)
			end
			if once(c, "in", IN) then
				Sound.play("snow_kick", 1.1, 0.8)
				c.mark.stop = 0.05
			end
			if once(c, "snap", SNAP) then
				Sound.play("chomp", 0.6, 1.4)
				Fx.shake(4)
			end
			for i, b in CHEW do
				if once(c, "chew" .. i, b) then
					Sound.play("chomp", 0.75 + 0.05 * i, 0.9)
				end
			end
			if once(c, "crown", FREE) then
				Sound.play("lane", 1.3, 0.6)
			end
			if once(c, "spit", SPIT) then
				Sound.voice(c.rig.id, "pain")
				Fx.burst(CFrame.new(c.at.Position), 24, { color = Color3.fromHex("DDF3FF"), size = 1.6, life = 0.6, speed = 46, gravity = 40 })
			end
		end,
		shots = shots({
			{ JUMP + 0.02, { -12, 3, 16 }, { -12, 4, 15 }, { 0, 2, 0 }, 54, 50 },
			{ FLIP - 0.1, { -13, 5, 20 }, { -10, 3, 14 }, { 0, 2, -2 }, 58, 50 },
			{ FLIP + 0.3, { -13, 1, 19 }, { -12, 0, 18 }, { 0, 0, -2 }, 60, 58 },
			{ SNAP, { -8, -6, 15 }, { -6, -7.5, 12 }, { 0, -5.5, -2 }, 58, 48 },
			{ 4.35, { 7, 2, 17 }, { 6, 1.5, 15 }, { 0, 0, 0 }, 52, 48 },
			{ SPIT, { -20, -5, 21 }, { -21, -6, 22 }, { 0, 3, -5 }, 62, 68 },
		}),
	}
end

---------------------------------------------------------------------------
-- 5. Кракен: скачет на нём, как на батуте. Поймал на лету, пообнимал, пожонглировал и бросил за спину
---------------------------------------------------------------------------
do
	local LANDS, JUMPS = { 0, 0.56, 1.2 }, { 0.16, 0.7, 1.34 } -- коснулся, оторвался
	local HUG, JUG = 1.96, 3.05
	local PASS = { { JUG, 3.5, 0, 1 }, { 3.72, 4.18, 1, -1 }, { 4.4, 4.86, -1, 1 } } -- бросил, поймал, чьим щупальцем, в чьё
	local SPIN = { [0] = 0, 1.5 * pi, 3.5 * pi, 4.5 * pi } -- живот, живот, спина
	local THROW = 5.24
	local FEET = {
		{ spot("Mantle", 0.9, 9.2, -3.85, V3(0, 0.8, -0.6)), spot("Mantle", -0.9, 9.2, -3.85, V3(0, 0.8, -0.6)) },
		{ spot("Mantle", 0.8, 10.55, -3, V3(0, 0.9, -0.4)), spot("Mantle", -0.8, 10.55, -3, V3(0, 0.9, -0.4)) },
	}
	local FIST_L, FIST_R = spot("Mantle", 0.5, 10.9, -2.65), spot("Mantle", -0.5, 10.9, -2.65)
	local HAND_L, HAND_R = spot("TentBL3", -4.3, 5.3, -1.9), spot("TentBR3", 4.3, 5.3, -1.9)
	local function crown(side: number): Vector3 -- верх завитка на щупальце: им обнимает, на нём и ловит
		return V3(2.7 * side, 5.8, -1.6)
	end
	local function dent(q: number): number -- батут: прогнулся и вытолкнул
		for i, b in LANDS do
			if q >= b and q < JUMPS[i] then
				return sin(pi * (q - b) / (JUMPS[i] - b))
			end
		end
		return 0
	end
	local function heart(c: Kit.Scene, q: number): Vector3
		local s = q - HUG
		local toss = clamp((q - JUG + 0.24) / 0.24, 0, 1)
		return near(c, 1.3 * sin(s * 4.6) * ease(s / 0.3), 22 + 0.5 * sin(s * 9.2) - 1.6 * Kit.shock(q, HUG, 6, 12) - 2.6 * sin(pi * toss), 14).Position
	end
	-- Где верх завитка в миг q.
	local function cup(c: Kit.Scene, side: number, q: number): Vector3
		local y = 21
		for i, p in PASS do
			if p[4] == side then
				local off = if PASS[i + 1] then PASS[i + 1][1] else p[2] + 0.24
				y -= 2.8 * sin(pi * clamp((q - p[2]) / (off - p[2]), 0, 1)) -- поймал: просел и подбросил
			end
			if p[3] == side then
				y += 1.8 * gate(q, p[1], p[1] + 0.08, 0.06, 0.25)
			end
		end
		return near(c, side * (8.5 + 0.4 * sin(q * 5)), y, 14).Position
	end
	Ways.candy_kraken = {
		throw = THROW, back = 3,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "Mantle", 0, 11.6, -4.3)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", FIST_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", FIST_R, { soft = 0.02, k = k })
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			loom(o, q, 0.06)
			blow(o, q, 0, 0.4, true)
			local e = dent(q)
			o.lift -= 0.12 * e
			o.jaw -= 0.7 * e
			o.head -= 0.12 * e
			for _, b in JUMPS do
				o.lift += 0.03 * Kit.shock(q, b, 7, 16)
			end
			-- Задрал глаза: следит, куда он улетает.
			o.head += 0.2 * gate(q, JUMPS[2], HUG, 0.15)
			-- Обнимает: глаза закрыты, качается из стороны в сторону.
			local hug = gate(q, HUG, JUG - 0.1, 0.3, 0.2)
			o.tilt += 0.28 * hug * sin((q - HUG) * 4.6)
			o.roll += 0.1 * hug * sin((q - HUG) * 4.6 - 0.3)
			o.head += 0.12 * hug
			if hug > 0.6 and q < JUG - 0.25 then
				o.blink = true
			end
			for _, p in PASS do
				local u = clamp((q - p[1]) / (p[2] - p[1]), 0, 1)
				if q > p[1] and q < p[2] + 0.1 then -- водит глазами за другом
					o.look += 0.4 * (p[3] + (p[4] - p[3]) * ease(u))
					o.head += 0.3 * 4 * u * (1 - u)
				end
				if p[4] ~= 0 then -- поймал: качнуло в ту сторону
					o.roll -= 0.06 * p[4] * Kit.shock(q, p[2], 6, 10)
					o.lift -= 0.02 * Kit.shock(q, p[2], 6, 12)
				end
			end
			o.jaw -= 0.4 * gate(q, JUG, THROW, 0.15)
			local wind, out = gate(q, 4.96, THROW - 0.18, 0.12, 0.1), gate(q, THROW - 0.18, THROW + 0.35, 0.16, 0.5)
			o.pitch += 0.12 * out - 0.1 * wind
			o.chestY += 0.25 * wind - 0.2 * out
			o.head += 0.4 * out
			o.lift += 0.05 * out - 0.04 * wind
		end,
		limbs = function(c: Kit.Scene)
			local q = c.q
			for side = -1, 1, 2 do
				local s = if side > 0 then "R" else "L"
				local k, goal, turn = 0, Vector3.zero, c.stand.Rotation
				if q < JUG then
					-- Развёл пошире и хлопнул с двух сторон ровно тогда, когда он долетел.
					k = ease((q - HUG + 0.62) / 0.45)
					local shut = clamp((q - HUG + 0.16) / 0.16, 0, 1) ^ 2
					goal = heart(c, math.max(q, HUG)) + c.stand:VectorToWorldSpace(V3(side * (0.95 + 9 * c.K * (1 - shut)), 0.35 - 2 * (1 - shut), 0))
					turn *= A(0, 0, side * (1.25 - 0.5 * (1 - shut)))
				else
					k = 1 - ease((q - THROW - 0.15) / 0.55)
					local open = ease((q - JUG) / 0.2)
					goal = (heart(c, JUG) + c.stand:VectorToWorldSpace(V3(side * 0.95, 0.35, 0))):Lerp(cup(c, side, q), open)
					turn *= A(0, 0, side * 1.25 * (1 - open))
					if side > 0 then -- последний бросок через голову
						local wind, out = ease((q - 4.98) / 0.12), clamp((q - THROW + 0.2) / 0.23, 0, 1) ^ 1.7
						goal = goal:Lerp(near(c, 11, 15.5, 17).Position, wind):Lerp(near(c, 7, 38, -8).Position, out) + c.stand.RightVector * (5 * c.K * sin(pi * out))
						turn *= A(-0.5 * wind * (1 - out) + 1.0 * out, 0, 0)
					end
				end
				Kit.tip(c, { "TentB" .. s, "TentB" .. s .. "2" }, "TentB" .. s .. "3", crown(side) * c.K, goal, turn, k)
			end
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			local q = c.q
			if q < JUG then
				local parts: { Kit.Part } = {}
				for i, b in LANDS do
					local feet = FEET[math.min(i, 2)]
					table.insert(parts, { from = b, soft = if i == 1 then nil else 0, go = function(_: Kit.Scene, s: number): (any, CFrame) -- присел вместе с макушкой и вылетел вверх
						Kit.grip(c, "LF", feet[1], { soft = if i == 1 then 0.1 else 0.03 })
						Kit.grip(c, "RF", feet[2], { soft = if i == 1 then 0.1 else 0.03 })
						local e = dent(q)
						local go = clamp((s - 0.07) / 0.07, 0, 1) :: number
						local top = if i == 1 then Kit.mount(c, "Mantle", 0, 11.6 + 1.1 * go, -4.2) else Kit.mount(c, "Mantle", 0, 13.2 - 1.1 * e, -3.5)
						return mix(mix(Kit.STAND, Kit.CROUCH, e), Kit.PUSH, go * go), top
					end })
					table.insert(parts, { from = JUMPS[i], soft = 0, go = function(_: Kit.Scene, s: number): (any, CFrame)
						local last = i == #LANDS
						local span = (if last then HUG else LANDS[i + 1]) - JUMPS[i]
						local to = if last then CFrame.new(heart(c, HUG)) * c.stand.Rotation else Kit.mount(c, "Mantle", 0, 13.2, -3.5)
						local at, u = Kit.hop(c, "hop" .. i, to, s, span)
						-- Первый раз просто взлетел, второй раз сальто назад, третий: разножка и разворот лицом к саням.
						local air = if i == 2 then Kit.TUCK elseif i == 3 then Kit.flat({ hip = { 1.3, 1.3 }, knee = { 0.15, 0.15 }, arm = { 1.5, 1.5 }, folds = { 0.1, 0.1 }, wide = { 0.7, 0.7 }, lean = 0.35, neck = 0.1 }) else Kit.STAR
						local pose = mix(mix(Kit.PUSH, air, ease(u / 0.35)), if last then Kit.flail(q, 0.8) else Kit.STAND, ease((u - 0.6) / 0.35))
						if not last and u > 0.9 then
							Kit.grip(c, "LF", FEET[2][1], { soft = 0.05 })
							Kit.grip(c, "RF", FEET[2][2], { soft = 0.05 })
						end
						return pose, if i == 2 then at * A(2 * pi * ease(u), 0, 0) else at
					end })
				end
				table.insert(parts, { from = HUG, soft = 0, go = function(_, s) -- сжали с боков: руки поверх щупалец, болтает ногами
					Kit.grip(c, "LH", HAND_L, { soft = 0.12 })
					Kit.grip(c, "RH", HAND_R, { soft = 0.12 })
					local tight = Kit.shock(s, 0, 5, 12)
					local swing, tired = sin(s * 4.6 - 0.6), 1 - 0.55 * ease((s - 0.5) / 0.3)
					local w = 0.55 * sin(s * 13) * tired
					return Kit.flat({ hip = { 0.55 + w + 0.5 * tight, 0.55 - w + 0.5 * tight }, knee = { 0.6 - 0.5 * w, 0.6 + 0.5 * w }, arm = { 1.7, 1.7 }, folds = { 0.5, 0.5 }, wide = { 1.1, 1.1 }, lean = 0.15 * tight, neck = 0.25 - 0.3 * tight, turn = 0.6 * sin(s * 6) }), CFrame.new(heart(c, q)) * c.stand.Rotation * A(0.12 * sin(s * 9), 0, 0.2 * swing)
				end })
				return Kit.play(c, parts)
			end
			local i = if q < PASS[2][1] then 1 elseif q < PASS[3][1] then 2 else 3
			local p = PASS[i]
			local side = p[4]
			local belly = i < 3 -- лёг на завиток животом, последний раз спиной
			local high = V3(0, 0.62, 0)
			local r = c.stand.Rotation
			if q < p[2] then
				local a = (c.mark["p" .. i] or c.at) :: CFrame
				c.mark["p" .. i] = a
				local span = p[2] - p[1]
				local u = clamp((q - p[1]) / span, 0, 1)
				local pose = mix(Kit.flail(q, 1), if belly then Kit.STAR else Kit.LIMP, ease((u - 0.7) / 0.3))
				return pose, CFrame.new(Kit.lob(a.Position, cup(c, side, p[2]) + high, u * span, span)) * r * A(SPIN[i - 1] + (SPIN[i] - SPIN[i - 1]) * (u + 0.12 * sin(pi * u)), 0.25 * sin(pi * u) * side, 0)
			end
			-- Лежит на завитке: прогнулся от удара, руки и ноги свисают и взлетают на подбросе.
			local s = q - p[2]
			local slap, bob = Kit.shock(s, 0, 6, 14), sin(q * 17)
			local at = c.rig:node(if side > 0 then "TentBR3" else "TentBL3") * CFrame.new(crown(side) * c.K)
			local tilt = if i == 3 then r:Inverse() * at.Rotation else CFrame.identity
			local pose = if belly
				then Kit.flat({ hip = { 0.5 + 0.5 * slap, 0.35 + 0.5 * slap + 0.2 * bob }, knee = { 0.5, 0.7 }, arm = { 1.9 - 0.6 * slap, 2.1 - 0.6 * slap - 0.2 * bob }, folds = { 0.4, 0.4 }, wide = { 0.6, 0.6 }, lean = 0.35 + 0.25 * slap, neck = 0.3 })
				else Kit.flat({ hip = { -0.1 - 0.4 * slap, 0.1 - 0.4 * slap }, knee = { 0.8, 1.0 + 0.2 * bob }, arm = { 2.9, 2.7 }, folds = { 0.3, 0.3 }, wide = { 0.7, 0.7 }, lean = -0.35 - 0.2 * slap, neck = 0.35 })
			return pose, CFrame.new(at.Position) * r * tilt * CFrame.new(high) * A(SPIN[i], 0, 0)
		end,
		step = function(c: Kit.Scene)
			for i, b in LANDS do
				if once(c, "hop" .. i, b + 0.03) then
					Sound.play("boing", 0.85 + 0.12 * i)
					Fx.shake(1.5)
				end
			end
			if once(c, "hug", HUG) then
				Sound.play("splat", 0.7)
				Sound.voice(c.rig.id, "win", nil, 0.8)
				c.mark.stop = 0.05
				Fx.shake(1.5)
			end
			for i, p in PASS do
				if once(c, "up" .. i, p[1]) then
					Sound.play("jump", 1.1 + 0.1 * i, 0.8)
				end
				if once(c, "got" .. i, p[2]) then
					Sound.play("splat", 1.1, 0.6)
				end
			end
		end,
		shots = shots({
			{ HUG - 0.22, { -15, 10, 25 }, { -14, 11, 24 }, { 0, 15, -5 }, 62, 62 },
			{ JUG - 0.05, { -8, 6, 25 }, { -5, 6, 21 }, { 0, 5, 2 }, 54, 46 },
			{ 4.9, { 2, 6, 32 }, { 0, 6, 31 }, { 0, 8, 0 }, 62 },
			{ THROW, { -20, 1, 26 }, { -21, 0, 27 }, { 2, 10, -4 }, 64, 70 },
		}),
	}
end

---------------------------------------------------------------------------
-- 6. Дракон: сел верхом и рулит за рога, потом слез на нос и отчитывает его. Получил дым в лицо и крылом под зад
---------------------------------------------------------------------------
do
	local MOUNT, SEAT = 0.2, 0.52
	local TURNS = { { 0.72, 1 }, { 1.2, -1 }, { 1.68, 1 } }
	local DOWN, NOSE, SMOKE, THROW = 2.18, 2.52, 3.42, 4.8
	local POKE = { 2.98, 3.2 }
	local SOOT = Color3.fromHex("CDC6C9") -- пепел: чёрного на чёрных скалах не видно
	local CREST_L, CREST_R = spot("Head", 0.55, 3.25, -0.5, V3(0, 1, -0.2)), spot("Head", -0.55, 3.25, -0.5, V3(0, 1, -0.2))
	local HIT_L, HIT_R = spot("Head", 0.4, 3.35, 0.9), spot("Head", -0.4, 3.35, 0.9)
	-- Верхом он лицом к саням: левая рука у него со стороны −x.
	local HORN_L, HORN_R = spot("Head", -1.8, 4.2, 0.1), spot("Head", 1.8, 4.2, 0.1)
	local REST_L, REST_R = spot("Head", -0.9, 2.4, -1.75, V3(0, 0.83, -0.55)), spot("Head", 0.9, 2.4, -1.75, V3(0, 0.83, -0.55))
	local NOSE_L, NOSE_R = spot("Head", 0.55, -0.55, -4, V3(0.2, 0.9, -0.3)), spot("Head", -0.55, -0.6, -4.25, V3(-0.2, 0.9, -0.3))
	local BROW = spot("Head", -0.35, 2.15, -2.55)
	local function wheel(q: number): number
		local sum = 0
		for _, w in TURNS do
			sum += w[2] * gate(q, w[1], w[1] + 0.34, 0.16, 0.2)
		end
		return sum
	end
	Ways.inferno_dragon = {
		throw = THROW, back = 4, steep = 1.5, fresh = true,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "Head", 0, 5.1, -0.9)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", HIT_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", HIT_R, { soft = 0.02, k = k })
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			loom(o, q, 0.15)
			blow(o, q, 0, 0.8, true)
			blow(o, q, SEAT, 0.3, true)
			local w, late = wheel(q), wheel(q - 0.07)
			o.look -= 0.75 * w
			o.tilt += 0.4 * w
			o.roll += 0.14 * late
			o.chestY -= 0.25 * late
			local panic = gate(q, 0.4, DOWN - 0.1, 0.2, 0.25)
			o.beat += 0.5 * panic * sin(q * 12)
			o.neck += 0.05 * panic * sin(q * 12 - 1)
			o.spread += 0.5 * panic - 4 * ease((q - THROW - 0.35) / 0.35) -- шлёпнул и сложил крылья: раскрытые лезут в кадр полёта
			o.jaw -= 0.5 * panic
			-- Он съехал на нос: голова клюнула. Смотрит на палец, косится, на каждый тычок моргает.
			blow(o, q, NOSE, 0.45, true)
			local see = gate(q, NOSE + 0.05, SMOKE - 0.45, 0.15, 0.2)
			o.look += 0.1 * see * sin(q * 14)
			o.head -= 0.14 * see
			for _, b in POKE do
				blow(o, q, b, 0.3)
				if q > b and q < b + 0.09 then
					o.blink = true
				end
			end
			local wind = gate(q, SMOKE - 0.24, SMOKE - 0.04, 0.18, 0.06)
			o.neck += 0.2 * wind
			o.head += 0.1 * wind
			o.chest += 0.22 * wind
			o.jaw += 0.2 * wind
			local puff = gate(q, SMOKE - 0.05, SMOKE + 0.35, 0.06, 0.25)
			o.neck -= 0.14 * puff
			o.jaw -= 0.55 * puff
			o.chest -= 0.12 * puff
			o.jaw -= (0.3 + 0.1 * sin(q * 20)) * gate(q, 3.9, 4.4, 0.15) -- доволен собой, хихикает
			o.head += 0.05 * sin(q * 20) * gate(q, 3.9, 4.4, 0.15)
			o.tilt += 0.22 * gate(q, 3.9, 4.45, 0.15)
			o.look += 0.45 * gate(q, THROW - 0.1, THROW + 0.8, 0.1, 0.3)
			o.chestY += 0.35 * gate(q, THROW - 0.35, THROW - 0.1, 0.15, 0.1) - 0.45 * gate(q, THROW - 0.1, THROW + 0.4, 0.08, 0.4)
			o.roll += 0.1 * Kit.shock(q, THROW, 5, 9)
		end,
		limbs = function(c: Kit.Scene)
			local q = c.q
			local k = gate(q, THROW - 0.5, THROW + 0.2, 0.25, 0.4)
			if k > 0 then
				local face = c.at.Position + c.stand:VectorToWorldSpace(V3(2.6, -1.2, -0.5) * c.K)
				local wind, past = near(c, 19, 27, 17).Position, near(c, 3, 44, -16).Position
				if q > THROW then
					face = c.mark.slap
				end
				c.mark.slap = face
				local u, v = clamp((q - THROW + 0.13) / 0.13, 0, 1) ^ 2, ease((q - THROW) / 0.2)
				Kit.chain(c.rig, { "WingR1", "WingR2", "WingR3" }, V3(3, 4, 0) * c.K, wind:Lerp(face, u):Lerp(past, v), k)
			end
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			local function seat(w: number): CFrame -- лицом к саням, валится в поворот вместе с головой
				local at = on(c, "Head", 0.12 * w, 4.4, -0.35)
				return CFrame.new(at.Position) * at.Rotation:Lerp(c.stand.Rotation, 0.35) * A(0, 0, -0.18 * w)
			end
			local function nose(high: number, back: number): CFrame
				return Kit.mount(c, "Head", 0, 1.95 + high, -4.35 - back, 0.4)
			end
			local function stance(soft: number)
				Kit.grip(c, "LF", NOSE_L, { soft = soft })
				Kit.grip(c, "RF", NOSE_R, { soft = soft })
			end
			return Kit.play(c, {
				{ from = 0, go = function(_, s)
					Kit.grip(c, "LF", CREST_L, { soft = 0.1 })
					Kit.grip(c, "RF", CREST_R, { soft = 0.1 })
					local go = clamp((s - MOUNT + 0.1) / 0.1, 0, 1) ^ 2
					return mix(Kit.CROUCH, Kit.PUSH, go), Kit.mount(c, "Head", 0, 4.9 + 1.0 * go, -0.7)
				end },
				{ from = MOUNT, soft = 0, go = function(_, s) -- подскочил, развернулся в воздухе и сел
					local at, u = Kit.hop(c, "hop", seat(0), s, SEAT - MOUNT)
					local sit = Kit.flat({ hip = { 1.3, 1.3 }, knee = { 1.0, 1.0 }, arm = { 0.9, 0.9 }, folds = { 0.5, 0.5 }, wide = { 0.9, 0.9 }, lean = 0.1, neck = 0.1 })
					return mix(mix(Kit.PUSH, Kit.STAR, ease(u / 0.35)), sit, ease((u - 0.45) / 0.5)), at
				end },
				{ from = SEAT, soft = 0, go = function(_, s) -- верхом на голове, рога вместо руля
					local q = c.q
					local w, late = wheel(q), wheel(q - 0.08)
					Kit.grip(c, "LF", REST_L, { soft = 0.12 })
					Kit.grip(c, "RF", REST_R, { soft = 0.12 })
					Kit.grip(c, "LH", HORN_L, { soft = 0.1 })
					Kit.grip(c, "RH", HORN_R, { soft = 0.1 })
					local bump = 0.12 * sin(q * 12 - 1.6) + 0.3 * Kit.shock(s, 0, 6, 13)
					local up = ease((q - DOWN + 0.2) / 0.16) -- привстал, готовясь спрыгнуть
					return Kit.flat({ hip = { 1.25, 1.25 }, knee = { 1.5, 1.5 }, arm = { 0.8 + 0.5 * w, 0.8 - 0.5 * w }, folds = { 0.4, 0.4 }, wide = { 0.9, 0.9 }, lean = 0.12 + bump + 0.3 * up, neck = 0.1 - 0.5 * bump, twist = 0.4 * w, turn = -0.5 * wheel(q + 0.1) }), seat(late) * CFrame.new(0, -0.35 * bump + 0.5 * up, -0.25 * up)
				end },
				{ from = DOWN, soft = 0, go = function(_, s) -- перемахнул на нос с разворотом
					local at, u = Kit.hop(c, "down", nose(0, 0), s, NOSE - DOWN, 0.8)
					if u > 0.88 then
						stance(0.06)
					end
					return mix(mix(Kit.PUSH, Kit.TUCK, 0.6 * ease(u / 0.4)), Kit.STAND, ease((u - 0.5) / 0.45)), at
				end },
				{ from = NOSE, soft = 0, go = function(_, s) -- руки в боки, грозит пальцем и тычет им в лоб
					local q = c.q
					stance(0.08)
					local land = Kit.shock(s, 0, 7, 12)
					local poke = 0
					for _, b in POKE do
						poke += gate(q, b - 0.05, b + 0.03, 0.05, 0.08)
						if q > b - 0.05 and q < b + 0.06 then
							Kit.grip(c, "RH", BROW, { soft = 0.05 })
						end
					end
					local wag = 0.45 * sin(s * 17) * gate(q, NOSE + 0.12, POKE[1] - 0.12, 0.1)
					local scold = Kit.flat({ hip = { 0.12, -0.05 }, knee = { 0.2, 0.12 }, arm = { -0.25, 1.95 - 0.3 * poke }, folds = { 1.5, 1.15 - 0.6 * poke }, wide = { 0.6, 0.15 + wag }, lean = 0.12 + 0.28 * poke, neck = 0.05 + 0.1 * sin(s * 17), turn = -0.4 * wag, twist = 0.35 * poke })
					return mix(scold, Kit.CROUCH, 0.5 * math.max(0, land)), nose(-0.35 * math.max(0, land), 0.25 * land)
				end },
				{ from = SMOKE, soft = 0.06, go = function(_, s) -- сдуло: отогнулся назад, замахал руками, удержался. Стоит в саже, кашляет, моргает
					local q = c.q
					stance(0.1)
					local gust = gate(s, 0, 0.24, 0.13, 0.35)
					local cough = kick(s, 0.55, 9) + kick(s, 0.78, 9)
					local see = ease((q - THROW + 0.42) / 0.14) -- увидел крыло и зажмурился
					local pose = Kit.flat({ hip = { 0.12 + 0.35 * cough, 0.0 + 0.35 * cough }, knee = { 0.2 + 0.6 * cough, 0.15 + 0.6 * cough }, arm = { 0.35 + 1.3 * cough, 0.35 }, folds = { 0.35 + 1.6 * cough, 0.3 }, wide = { 0.55, 0.55 }, lean = 0.1 + 0.5 * cough, neck = -0.1, turn = 0.7 * gate(s, 0.98, 1.3, 0.12) })
					local swim = Kit.flat({ hip = { 0.5, 0.2 }, knee = { 0.9, 0.6 }, arm = { 2.2 + 0.7 * sin(s * 24), 2.2 - 0.7 * sin(s * 24) }, folds = { 0.2, 0.2 }, wide = { 0.9, 0.9 }, lean = -0.55, neck = -0.2 })
					local brace = Kit.flat({ hip = { 0.9, 0.6 }, knee = { 1.2, 1.0 }, arm = { 1.9, 2.2 }, folds = { 1.5, 1.4 }, wide = { 0.1, 0.0 }, lean = 0.35, neck = -0.35, turn = 0.5 })
					return mix(mix(pose, swim, gust), brace, see), nose(-0.15 * cough - 0.5 * see, 0.55 * gust) * A(-0.45 * gust, 0, 0)
				end },
			})
		end,
		step = function(c: Kit.Scene)
			for i, w in TURNS do
				if once(c, "turn" .. i, w[1]) then
					Sound.play("lane", 0.9 + 0.1 * i)
					Sound.voice(c.rig.id, "effort", nil, 0.6)
				end
			end
			for i, b in POKE do
				if once(c, "poke" .. i, b) then
					Sound.play("bo_hit", 1.8, 0.4)
				end
			end
			if once(c, "smoke", SMOKE) then
				Sound.play("steam", 0.7, 1.3)
				Fx.shake(2)
				for _, p in c.pal.model:GetDescendants() do
					if p:IsA("BasePart") then
						p.Color = SOOT
						if p:IsA("MeshPart") then
							p.TextureID = ""
						end
					elseif p:IsA("Clothing") or p:IsA("ShirtGraphic") or p:IsA("Decal") and p.Name ~= "face" then
						p:Destroy()
					elseif p:IsA("SurfaceAppearance") then
						p.Color = SOOT
					elseif p:IsA("SpecialMesh") then
						p.VertexColor = V3(0.8, 0.78, 0.79)
					end
				end
			end
			if c.q > SMOKE and c.q < SMOKE + 0.32 then
				Fx.burst(Kit.nose(c.rig) * A(-pi / 2 - 0.1, 0, 0), 5, { color = Color3.fromHex("4A4246"), color2 = Color3.fromHex("6B6166"), size = 3.4, life = 1, speed = 26, smoke = true, spread = 30, gravity = -8 })
			end
			for i, at in { SMOKE + 0.55, SMOKE + 0.78 } do
				if once(c, "cough" .. i, at) then
					Sound.voice(c.rig.id, "pain", nil, 0.8)
					Man.puff(c.at.Position + V3(0, 2, 0), 0.5)
				end
			end
			if once(c, "wing", THROW) then
				Sound.play("snow_kick", 0.6, 1.3)
				Fx.shake(3)
			end
		end,
		shots = shots({
			{ DOWN - 0.05, { -10, 6, 17 }, { -8, 7, 14 }, { 0, 3.4, -3 }, 58, 54 },
			{ SMOKE - 0.12, { -10, 3, 10 }, { -8.5, 2.6, 8.5 }, { 0, 2.2, 1.6 }, 58, 52 },
			{ THROW - 0.35, { 9, 4, 13 }, { 8, 3.6, 12 }, { 0, 2, 0.6 }, 54, 48 },
			{ THROW, { -15, 3, 20 }, { -16, 3, 21 }, { 1, 3, -2 }, 58, 62 },
		}),
	}
end

---------------------------------------------------------------------------
-- 7. Гидра: боксирует средней в лоб, крайние бросились и столкнулись под ним. Поймали за руки и за ноги, перетянули и перебросили через себя
---------------------------------------------------------------------------
do
	local PUNCH = { 0.42, 0.68, 0.94 }
	local HOP, BONK, LAND, TOSS, CATCH, WIND, THROW = 1.32, 1.56, 1.92, 2.36, 2.9, 4.0, 4.42
	local FOOT_L, FOOT_R = spot("HeadA", 0.65, 0.95, -6.6, V3(0.1, 1, 0)), spot("HeadA", -0.65, 0.95, -6.6, V3(-0.1, 1, 0))
	local FIST_L, FIST_R, SPIKE = spot("HeadA", 0.7, 2.75, -3.95), spot("HeadA", -0.7, 2.75, -3.95), spot("HeadA", 0, 3.7, -4.45)
	local function teeth(side: number): Vector3 -- между зубами крайней головы, у самого конца морды: она вылеплена повёрнутой
		return V3(2.4 * side, -1.2, -6.2)
	end
	local function bow(q: number): number -- кто перетягивает: рывок в одну сторону, рывок в другую
		local s = (q - CATCH - 0.12) * 8.2
		return (sin(s) + 0.25 * sin(3 * s)) * gate(q, CATCH + 0.12, WIND, 0.12, 0.2)
	end
	local function middle(c: Kit.Scene, q: number): Vector3 -- где они его держат
		local wind, out = ease((q - WIND) / 0.22), clamp((q - THROW + 0.2) / 0.23, 0, 1) ^ 1.7
		return near(c, 1.8 * bow(q), 19 - 1.2 * Kit.shock(q, CATCH, 6, 11), 15).Position:Lerp(near(c, 0, 14.5, 14).Position, wind):Lerp(near(c, 0, 29, 9).Position, out) + c.stand.LookVector * (4 * c.K * sin(pi * out))
	end
	Ways.toxic_hydra = {
		throw = THROW, back = 4,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "HeadA", 0, 3.4, -6.3)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", FIST_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", FIST_R, { soft = 0.02, k = k })
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			loom(o, q, 0.14)
			blow(o, q, 0, 0.7)
			local extra = c.rig.anim.extra
			local nod, neck, turn, jaw = 0.4 * Kit.shock(q, 0, 6, 12), 0.2 * Kit.shock(q, 0.05, 5, 10), 0, 0
			for i, b in PUNCH do
				blow(o, q, b, 0.35)
				nod += 0.32 * Kit.shock(q, b, 6.5, 13)
				neck += 0.14 * Kit.shock(q, b + 0.05, 5, 10)
				turn += 0.16 * Kit.shock(q, b, 6, 12)
				jaw -= 0.4 * math.max(0, Kit.shock(q, b + 0.04, 6, 12))
			end
			local dip, toss = gate(q, TOSS - 0.28, TOSS - 0.1, 0.16, 0.12), gate(q, TOSS - 0.1, TOSS + 0.14, 0.15, 0.3)
			local tug = bow(q)
			local out = gate(q, THROW - 0.18, THROW + 0.4, 0.16, 0.45)
			-- Увидела обеих и отпрянула: они столкнулись перед самым её носом. А когда его перебрасывают, отклонилась назад.
			local duck, under = gate(q, BONK - 0.2, BONK + 0.06, 0.18, 0.24), gate(q, THROW - 0.36, THROW + 0.5, 0.26, 0.5)
			nod += 0.55 * toss - 0.36 * dip - 0.2 * gate(q, CATCH, WIND, 0.2) - 0.12 * Kit.shock(q, LAND, 7, 13) - 0.2 * duck - 0.2 * under
			neck += 0.3 * toss - 0.15 * dip + 0.25 * gate(q, CATCH - 0.4, WIND, 0.26) + 0.3 * duck + 0.45 * under
			turn += 0.42 * bow(q - 0.06) -- средняя следит, кто перетянет
			jaw -= 0.5 * gate(q, CATCH + 0.1, THROW + 0.5, 0.2, 0.3) + 0.14 * sin(q * 21) * gate(q, CATCH + 0.2, WIND, 0.2)
			extra.HeadA = { nod, turn, 0.5 * turn }
			extra.NeckA2 = { neck, 0, 0 }
			extra.NeckA = { 0.12 * duck + 0.4 * under, 0, 0.3 * under }
			extra.JawA = { jaw, 0, 0 }
			-- После удара лбами обе плывут.
			local dizzy = gate(q, BONK + 0.08, TOSS + 0.1, 0.1, 0.25)
			for side = -1, 1, 2 do
				local s = if side > 0 then "R" else "L"
				local bang = Kit.shock(q, BONK, 5, 13)
				extra["HeadB" .. s] = { 0.35 * bang + 0.2 * dizzy * cos(q * 11 + side), 0.3 * dizzy * sin(q * 11 + side), -0.3 * side * bang }
				extra["JawB" .. s] = { -0.55 * gate(q, BONK - 0.35, BONK - 0.04, 0.12, 0.05) - 0.3 * dizzy - 0.7 * gate(q, CATCH - 0.3, CATCH - 0.03, 0.12, 0.05) + 0.12 * gate(q, CATCH, THROW, 0.04, 0.04) - 0.5 * gate(q, THROW, THROW + 0.4, 0.05, 0.3), 0, 0 }
			end
			o.roll += 0.06 * tug
			o.lift -= 0.03 * Kit.shock(q, BONK, 6, 12)
			o.pitch += -0.12 * gate(q, WIND, THROW - 0.2, 0.2, 0.1) + 0.24 * out
			o.lift -= 0.05 * gate(q, WIND, THROW - 0.2, 0.2, 0.1)
		end,
		limbs = function(c: Kit.Scene)
			local q = c.q
			for side = -1, 1, 2 do
				local s = if side > 0 then "R" else "L"
				local neck = { "NeckB" .. s, "NeckB" .. s .. "2" }
				local shape = CFrame.lookAt(Vector3.zero, V3(0.36 * side, -0.08, -0.93)):Inverse()
				if q < TOSS then -- замах в сторону и бросок навстречу друг другу
					local wide = near(c, side * 19, 27, 12).Position
					local bump = near(c, side * 0.25, 25.5, 13).Position
					local goal = wide:Lerp(bump, clamp((q - BONK + 0.14) / 0.14, 0, 1) ^ 2):Lerp(near(c, side * 15, 24, 12).Position, ease((q - BONK - 0.03) / 0.3))
					Kit.tip(c, neck, "HeadB" .. s, V3(2.6 * side, -0.2, -6.8) * c.K, goal, c.stand.Rotation * CFrame.lookAt(Vector3.zero, V3(-side, 0.05, -0.35)) * shape, gate(q, BONK - 0.55, BONK + 0.4, 0.32, 0.4))
				else -- одна берёт за руки, другая за ноги
					local wait = 1 - clamp((q - CATCH + 0.14) / 0.14, 0, 1) ^ 2
					local goal = middle(c, math.max(q, CATCH)) + c.stand:VectorToWorldSpace(V3(side * (if side < 0 then 2.55 else 3.0) + side * 9 * wait, -5 * wait, 0))
					local pull = 0.12 * bow(q - 0.03)
					Kit.tip(c, neck, "HeadB" .. s, teeth(side) * c.K, goal, c.stand.Rotation * A(0, pull, 0.6 * pull) * CFrame.lookAt(Vector3.zero, V3(-side, -0.1, -0.1)) * shape, gate(q, CATCH - 0.4, THROW + 0.12, 0.34, 0.5))
				end
			end
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			local function feet(soft: number)
				Kit.grip(c, "LF", FOOT_L, { soft = soft })
				Kit.grip(c, "RF", FOOT_R, { soft = soft })
			end
			local function snout(y: number, z: number): CFrame
				return Kit.mount(c, "HeadA", 0, y, z)
			end
			local GUARD = Kit.flat({ hip = { 0.75, 0.4 }, knee = { 0.95, 0.75 }, arm = { 1.35, 1.15 }, folds = { 1.7, 1.8 }, wide = { 0.1, 0.15 }, lean = 0.2, neck = 0, twist = -0.15 })
			return Kit.play(c, {
				{ from = 0, go = function(_, s) -- боксирует: стойка, пританцовывает, бьёт правой в лоб
					feet(0.12)
					local bob = 0.12 * sin(s * 15)
					local pose = Kit.punches(c, s, PUNCH, GUARD, SPIKE)
					local reach = 0
					for _, b in PUNCH do
						reach += gate(s, b - 0.06, b + 0.03, 0.06, 0.1)
					end
					return pose, snout(3.3 + bob - 0.1 * reach, -6.7 + 0.85 * reach)
				end },
				{ from = 1.06, go = function(_, s) -- заметил одну, вторую, присел
					feet(0.12)
					local dip, go = ease((c.q - HOP + 0.16) / 0.1), clamp((c.q - HOP + 0.06) / 0.06, 0, 1) ^ 2
					local look = Kit.flat({ hip = { 0.5, 0.4 }, knee = { 0.75, 0.65 }, arm = { 0.7, 0.7 }, folds = { 0.8, 0.8 }, wide = { 0.8, 0.8 }, lean = 0.05, neck = 0.1, turn = 1.2 * sin(s * 24), twist = 0.3 * sin(s * 24 - 0.4) })
					return mix(mix(look, Kit.CROUCH, dip), Kit.PUSH, go), snout(3.4 - 0.7 * dip + 1.0 * go, -6.8)
				end },
				{ from = HOP, soft = 0, go = function(_, s) -- подпрыгнул, поджал ноги: под ним бум
					local pad = snout(3.75, -6.8)
					c.mark.pad = c.mark.pad or c.stand:ToObjectSpace(pad)
					local at, u = Kit.hop(c, "up", (c.stand * (c.mark.pad :: CFrame)):Lerp(pad, ease((s / (LAND - HOP) - 0.6) / 0.4)), s, LAND - HOP)
					if u > 0.9 then
						feet(0.05)
					end
					local tuck = Kit.flat({ hip = { 1.9, 1.7 }, knee = { 1.8, 1.7 }, arm = { 2.3, 2.3 }, folds = { 0.3, 0.3 }, wide = { 0.9, 0.9 }, lean = 0.4, neck = -0.35 })
					return mix(mix(Kit.PUSH, tuck, ease(u / 0.35)), Kit.STAND, ease((u - 0.6) / 0.35)), at
				end },
				{ from = LAND, soft = 0, go = function(_, s) -- ха, мимо! Кулаки вверх, пружинит на коленях
					feet(0.08)
					local land = math.max(0, Kit.shock(s, 0, 8, 12))
					local bob = 0.5 + 0.5 * sin(s * 17 - 1)
					local up = ease((s - 0.08) / 0.14) * (1 - ease((c.q - TOSS + 0.12) / 0.1))
					local win = Kit.flat({ hip = { 0.25 + 0.4 * bob, 0.1 + 0.4 * bob }, knee = { 0.35 + 0.7 * bob, 0.3 + 0.7 * bob }, arm = { 2.6 + 0.3 * bob, 2.8 - 0.3 * bob }, folds = { 0.5 - 0.3 * bob, 0.2 + 0.3 * bob }, wide = { 0.45, 0.45 }, lean = -0.1, neck = 0.25, turn = 0.4 * sin(s * 8) })
					return mix(mix(Kit.STAND, Kit.CROUCH, land), win, up), snout(3.7 - 0.75 * land - 0.35 * bob * up, -6.8)
				end },
				{ from = TOSS, soft = 0, go = function(_, s) -- средняя поддела снизу
					local a = (c.mark.toss or c.at) :: CFrame
					c.mark.toss = a
					local span = CATCH - TOSS
					local u = clamp(s / span, 0, 1)
					local lie = c.stand.Rotation * A(0, 0, pi / 2) -- лёг поперёк: руки к левой голове, ноги к правой
					local turn = Kit.tumble(c, a, 2 * pi * u, 0):Lerp(lie, ease((u - 0.45) / 0.55))
					return mix(Kit.flail(c.q, 1), Kit.flat({ hip = { 0.1, 0.1 }, knee = { 0.1, 0.1 }, arm = { 3.0, 3.0 }, folds = { 0.1, 0.1 }, wide = { 0.1, 0.1 }, lean = 0, neck = 0.2 }), ease((u - 0.7) / 0.3)), CFrame.new(Kit.lob(a.Position, middle(c, CATCH), u * span, span)) * turn
				end },
				{ from = CATCH, soft = 0, go = function(_, s) -- растянут между пастями: руки в одной, ноги в другой, живот провисает и подбрасывает
					local q = c.q
					local hands, legs = c.rig:node("HeadBL") * CFrame.new(teeth(-1) * c.K), c.rig:node("HeadBR") * CFrame.new(teeth(1) * c.K)
					Kit.hold(c, "LH", "bite", hands * V3(0, 0, 0.35), { soft = 0.05 })
					Kit.hold(c, "RH", "bite", hands * V3(0, 0, -0.35), { soft = 0.05 })
					local along = (hands.Position - legs.Position).Unit
					Kit.hold(c, "LF", "bite", legs.Position + c.stand.LookVector * 0.3, { soft = 0.05, up = along })
					Kit.hold(c, "RF", "bite", legs.Position - c.stand.LookVector * 0.3, { soft = 0.05, up = along })
					local w = sin(q * 16.4)
					local pose = Kit.flat({ hip = { 0.1 + 0.25 * w, 0.1 + 0.25 * w }, knee = { 0.1 + 0.2 * w, 0.1 + 0.2 * w }, arm = { 3.0, 3.0 }, folds = { 0.1, 0.1 }, wide = { 0.05, 0.05 }, lean = -0.25 * w, neck = 0.3, turn = 0.8 * bow(q - 0.08) })
					local at = legs.Position:Lerp(hands.Position, 0.54) - V3(0, 0.25 + 0.3 * w, 0)
					return pose, CFrame.new(at) * CFrame.lookAt(Vector3.zero, c.stand.LookVector, along) * A(0, 0.35 * bow(q - 0.05), 0)
				end },
			})
		end,
		step = function(c: Kit.Scene)
			thump(c, "punch", PUNCH, function()
				return Kit.where(c, SPIKE)
			end)
			if once(c, "hop", HOP) then
				Sound.play("jump", 1.1, 0.8)
			end
			if once(c, "bonk", BONK) then
				Sound.play("bo_hit", 1.5)
				Fx.shake(4)
				c.mark.stop = 0.05
				Fx.burst(near(c, 0, 26, 13), 16, { color = Color3.fromHex("FFE04A"), color2 = Color3.new(1, 1, 1), size = 1.5, life = 0.8, speed = 34, glow = 1, gravity = 30 })
			end
			if once(c, "toss", TOSS) then
				Sound.play("jump", 0.9)
			end
			if once(c, "catch", CATCH) then
				Sound.play("chomp", 0.8)
				Fx.shake(1.5)
				c.mark.stop = 0.05
			end
			for i = 0, 2 do
				if once(c, "tug" .. i, CATCH + 0.2 + 0.35 * i) then
					Sound.voice(c.rig.id, "effort", nil, 0.6)
				end
			end
		end,
		shots = shots({
			{ 1.1, { -11, 3, 17 }, { -9.5, 4, 15.5 }, { 0, 1.5, 0 }, 54, 50 },
			{ CATCH - 0.05, { -4, 5, 31 }, { -3, 5, 28 }, { 0, 2.5, 0 }, 58, 56 },
			{ WIND, { 4, -4, 21 }, { 1, -5, 16.5 }, { 0, -6, 0 }, 52, 46 },
			{ THROW, { -22, -7, 27 }, { -23, -8, 28 }, { 0, 2, -2 }, 64, 70 },
		}),
	}
end

---------------------------------------------------------------------------
-- 8. Тараск: закрыл собой солнце на его спине, и тот заснул. Проснулся, втягивает: друг повис на носу, сорвался и улетел в пасть. Икота
---------------------------------------------------------------------------
do
	local JUMP, SUN, SLIP, BACK, NOSE, WAKE = 0.42, 1.08, 1.34, 2.38, 3.2, 3.6
	local SUCK, HANG, LOSE, SNAP, THROW = 3.92, 4.12, 4.42, 4.54, 5.35
	local HITCH = { 1.72, 1.9, 2.08 }
	local HIC = { 4.82, 5.06 }
	local FOOT_L, FOOT_R = spot("Head", 0.6, 2.27, -9.1, V3(0.3, 0.88, -0.36)), spot("Head", -0.6, 2.27, -9.1, V3(-0.3, 0.88, -0.36))
	local FIST_L, FIST_R = spot("Head", 0.55, 4.55, -6.75), spot("Head", -0.55, 4.55, -6.75)
	local EDGE_L, EDGE_R = spot("Head", 0.6, 0.35, -12.45), spot("Head", -0.6, 0.35, -12.45)
	-- Насколько сполз по шару, в радианах: сорвался, потом три рывка вверх.
	local function slid(q: number): number
		local up = 0
		for _, b in HITCH do
			up += ease((q - b) / 0.13) / 3
		end
		return 0.62 * clamp((q - SLIP) / 0.24, 0, 1) ^ 2 * (1 - up)
	end
	-- Рамка на солнце: центр шара, спиной к камере, лицом в шар. down: на сколько ниже верхней точки.
	local function ball(c: Kit.Scene, down: number): (Vector3, CFrame)
		local out = CFrame.lookAt(Vector3.zero, c.stand:VectorToWorldSpace(V3(0.3, -0.75, 0.75)), c.stand.UpVector)
		return on(c, "Sun", 0, 6.5, 0).Position, out * A(down, 0, 0)
	end
	local function belly(c: Kit.Scene, down: number, high: number): CFrame
		local at, turn = ball(c, down)
		return CFrame.new(at + turn * V3(0, 0, 3.25 * c.K + 0.62 + high)) * turn
	end
	-- Обнимает шар: рука и нога крест-накрест перехватывают на каждом рывке.
	local function cling(c: Kit.Scene, limb: string, side: number, high: number, wide: number, odd: boolean)
		local q, step = c.q, 0
		for i, b in HITCH do
			if q > b - 0.1 and (i % 2 == 1) == odd then
				step = i
			end
		end
		local down = slid(q)
		if step > 0 then
			down = slid(HITCH[step] + 0.13) - 0.12
		elseif q > HITCH[1] - 0.1 then
			down = slid(HITCH[1] - 0.1)
		end
		local at, turn = ball(c, down)
		local n = V3(wide * side, high, 1).Unit
		Kit.hold(c, limb, step, at + turn * (n * (3.25 * c.K + 0.05)), { soft = 0.1, lift = 0.35, up = turn * n })
	end
	Ways.void_tarasque = {
		throw = THROW, back = 4, steep = 1.6,
		land = function(c: Kit.Scene): CFrame
			return Kit.mount(c, "Head", 0, 5.0, -8.9)
		end,
		strike = function(c: Kit.Scene, k: number)
			Kit.grip(c, "LH", FIST_L, { soft = 0.02, k = k })
			Kit.grip(c, "RH", FIST_R, { soft = 0.02, k = k })
		end,
		clean = function(c: Kit.Scene)
			Kit.hide(c, false)
		end,
		body = function(c: Kit.Scene, o: any, foot: any)
			local q = c.q
			loom(o, q, 0.14)
			blow(o, q, 0, 0.8)
			o.head -= 0.14 * Kit.shock(q, JUMP, 6, 12)
			o.lift -= 0.04 * Kit.shock(q, SUN, 6, 11) -- шлёпнулся ему на солнце: присел
			-- Стемнело: зевает во всю пасть, голова опускается, засыпает стоя.
			local yawn = gate(q, SUN + 0.12, 1.75, 0.3, 0.25)
			o.jaw -= 1.15 * yawn
			o.head += 0.35 * yawn
			o.ears -= 0.5 * yawn
			local nap = gate(q, 1.7, WAKE, 0.55, 0.08)
			o.neck -= 0.24 * nap
			o.head += 0.06 * nap
			o.lift -= (0.07 + 0.02 * sin(q * 3.4)) * nap
			o.tilt += 0.16 * nap
			o.ears -= 0.6 * nap
			o.jaw -= 0.16 * nap * (1 + sin(q * 3.4))
			if q > 1.35 and q < WAKE then
				o.blink = true
			end
			o.head -= 0.1 * Kit.shock(q, NOSE, 6, 12)
			-- Очнулся: уши торчком, скосился на того, кто стоит на носу.
			o.ears += 0.9 * gate(q, WAKE, SUCK, 0.05, 0.2)
			o.head -= 0.1 * gate(q, WAKE + 0.06, SUCK, 0.12, 0.1)
			-- Втягивает: пасть настежь, грудь раздувается.
			local suck = gate(q, SUCK - 0.1, SNAP - 0.03, 0.14, 0.04)
			o.jaw -= 1.2 * suck
			o.head += -0.22 * suck + 0.03 * sin(q * 60) * suck
			o.chest += 0.2 * suck
			o.slide += 0.05 * suck
			o.ears -= 0.4 * suck
			o.head -= 0.3 * Kit.shock(q, SNAP, 6, 12)
			-- Икает: два раза мелко, на третьем друг вылетает через голову назад.
			for _, b in HIC do
				o.head += 0.3 * Kit.shock(q, b, 8, 15)
				o.neck += 0.12 * Kit.shock(q, b + 0.04, 7, 13)
				o.lift += 0.05 * Kit.shock(q, b, 8, 15)
				o.ears += 0.5 * Kit.shock(q, b + 0.05, 6, 15)
			end
			local wind = gate(q, 5.14, THROW - 0.07, 0.12, 0.05)
			o.head -= 0.3 * wind
			o.lift -= 0.04 * wind
			local out = gate(q, THROW - 0.09, THROW + 0.1, 0.09, 0.4)
			o.head += 0.8 * out
			o.neck += 0.5 * out
			o.pitch += 0.16 * out
			o.jaw -= 1.1 * out
			o.lift += 0.06 * out
		end,
		pal = function(c: Kit.Scene): (any, CFrame)
			Kit.hide(c, c.q > SNAP and c.q < THROW - 0.03)
			local function hugs()
				cling(c, "LH", -1, 0.55, 0.5, true)
				cling(c, "RH", 1, 0.55, 0.5, false)
				cling(c, "LF", -1, -0.72, 0.5, false)
				cling(c, "RF", 1, -0.72, 0.5, true)
			end
			local HUG = Kit.flat({ hip = { 0.6, 0.6 }, knee = { 0.6, 0.6 }, arm = { 2.0, 2.0 }, folds = { 0.4, 0.4 }, wide = { 0.8, 0.8 }, lean = 0.15, neck = 0.1 })
			-- На носу. back: спиной к нему, лицом к саням, и левая нога у него тогда со стороны −x.
			local function toes(z: number, back: boolean, step: number)
				for side = -1, 1, 2 do
					local walk = math.max(0, sin(step * pi * 2 + side * pi / 2))
					local at = z + 0.35 * cos(step * pi * 2 + side * pi / 2) * (if step % 1 > 0 then 1 else 0)
					Kit.grip(c, if (side < 0) == back then "LF" else "RF", spot("Head", 0.55 * side, 2.35 + 0.5 * (z + 9) + 0.5 * (at - z) + 0.45 * walk * (if step % 1 > 0 then 1 else 0), at, V3(0.3 * side, 0.88, -0.36)), { soft = 0.08 })
				end
			end
			return Kit.play(c, {
				{ from = 0, go = function(_, s)
					Kit.grip(c, "LF", FOOT_L, { soft = 0.1 })
					Kit.grip(c, "RF", FOOT_R, { soft = 0.1 })
					local dip, go = ease((s - 0.14) / 0.14), clamp((s - JUMP + 0.1) / 0.1, 0, 1) ^ 2
					return mix(mix(Kit.HOLD, Kit.CROUCH, dip), Kit.PUSH, go), Kit.mount(c, "Head", 0, 4.6 - 0.4 * dip + 1.1 * go, -9)
				end },
				{ from = JUMP, soft = 0, go = function(_, s) -- длинный прыжок через гриву
					local at, u = Kit.hop(c, "hop", belly(c, 0, 0), s, SUN - JUMP)
					if u > 0.98 then
						hugs()
					end
					return mix(mix(Kit.PUSH, Kit.SOAR, ease(u / 0.35)), mix(Kit.STAR, HUG, ease((u - 0.8) / 0.2)), ease((u - 0.45) / 0.35)), at
				end },
				{ from = SUN, soft = 0, go = function(_, s) -- распластался на солнце, сполз, вскарабкался, оглянулся: спит?
					local q = c.q
					hugs()
					local splat = math.max(0, Kit.shock(s, 0, 9, 12))
					local pull = 0
					for _, b in HITCH do
						pull += gate(q, b, b + 0.1, 0.05, 0.1)
					end
					local peek = gate(q, 2.12, 2.32, 0.08, 0.08)
					local go = ease((q - BACK + 0.14) / 0.12)
					local side = sin((q - HITCH[1]) * pi / 0.18) * gate(q, HITCH[1], HITCH[3], 0.1, 0.12)
					local pose = Kit.flat({ hip = { 0.6 + 0.4 * side, 0.6 - 0.4 * side }, knee = { 0.6 + 0.4 * side, 0.6 - 0.4 * side }, arm = { 2.0, 2.0 }, folds = { 0.4, 0.4 }, wide = { 0.8, 0.8 }, lean = 0.15 - 0.3 * pull, neck = 0.1 + 0.3 * pull, turn = 1.0 * peek + 0.3 * side, twist = 0.2 * side })
					return pose, belly(c, slid(q), 0.05 - 0.2 * splat + 0.35 * go) * A(0, 0, 0.12 * side)
				end },
				{ from = BACK, soft = 0, go = function(_, s) -- оттолкнулся ногами и прыгнул назад на нос, с разворотом
					local pad = Kit.mount(c, "Head", 0, 4.75, -8.9)
					local to = CFrame.new(pad.Position) * pad.Rotation * A(0, pi, 0)
					local at, u = Kit.hop(c, "back", to, s, NOSE - BACK)
					if u > 0.97 then
						toes(-9, true, 0)
					end
					return mix(mix(Kit.STAR, Kit.TUCK, 0.7 * ease((u - 0.22) / 0.25)), Kit.STAND, ease((u - 0.6) / 0.35)), at
				end },
				{ from = NOSE, soft = 0, go = function(_, s) -- присел, замер, на цыпочках к краю, палец у губ
					local q = c.q
					local walk = clamp((s - 0.1) / 0.34, 0, 1)
					local z = -9 - 0.8 * walk
					toes(z, true, walk * 0.999)
					local land = math.max(0, Kit.shock(s, 0, 8, 11))
					local w = sin(walk * pi * 2)
					local tip = Kit.flat({ hip = { 0.35 + 0.35 * w, 0.35 - 0.35 * w }, knee = { 0.55 + 0.2 * w, 0.55 - 0.2 * w }, arm = { 0.8, 1.75 }, folds = { 0.7, 2.1 }, wide = { 0.9, -0.1 }, lean = 0.2, neck = 0, turn = 0.8 * sin(s * 12) })
					local chill = ease((q - WAKE - 0.04) / 0.08) -- спиной почуял: вытянулся
					local stiff = Kit.flat({ hip = { 0.15, 0.1 }, knee = { 0.25, 0.2 }, arm = { 0.15, 0.15 }, folds = { 0.2, 0.2 }, wide = { 0.35, 0.35 }, lean = -0.05, neck = 0.15, turn = 1.0 * ease((q - WAKE - 0.1) / 0.1) })
					local at = Kit.mount(c, "Head", 0, 4.85 + 0.5 * (z + 9) - 0.6 * land + 0.12 * math.abs(w) + 0.1 * chill, z)
					return mix(mix(tip, Kit.CROUCH, 0.7 * land), stiff, chill), at * A(0, pi, 0)
				end },
				{ from = WAKE + 0.2, soft = 0, go = function(_, s) -- подскочил и обернулся
					local at, u = Kit.hop(c, "jolt", Kit.mount(c, "Head", 0, 4.5, -9.9), s, SUCK - WAKE - 0.2)
					if u > 0.7 then
						toes(-9.8, false, 0)
					end
					return mix(mix(Kit.STAND, Kit.STAR, ease(u / 0.4)), Kit.CROUCH, 0.6 * ease((u - 0.6) / 0.4)), at
				end },
				{ from = SUCK, soft = 0.05, go = function(_, s) -- сдёрнуло с носа: вцепился в край, ноги уже в пасти, пальцы съезжают
					local q = c.q
					local u, lose = ease(s / (HANG - SUCK)), clamp((q - LOSE) / (SNAP - LOSE), 0, 1)
					local edge = on(c, "Head", 0, 0.35, -12.45)
					if q < LOSE and u > 0.4 then
						local slip = 0.35 * ease((q - HANG - 0.1) / (LOSE - HANG - 0.1))
						for limb, e in { LH = EDGE_L, RH = EDGE_R } :: { [string]: Kit.Spot } do
							local jump = if limb == "LH" and q > 4.24 and q < 4.33 then 0.5 else 0 -- одна рука сорвалась и вцепилась снова
							Kit.grip(c, limb, spot("Head", e.at.X, e.at.Y - slip - 0.3 * jump, e.at.Z - 0.5 * slip - jump), { soft = 0.07 })
						end
					end
					local w = q * 27
					-- Съезжает с носа вперёд, потом вниз, и повисает на руках.
					local a = (c.mark.edge or edge:PointToObjectSpace(c.at.Position)) :: Vector3
					c.mark.edge = a
					local ahead, down = ease(u / 0.6), ease((u - 0.3) / 0.7)
					local swing = edge * V3(a.X * (1 - ahead) + 0.12 * sin(w * 0.7), a.Y + (-2.25 - 0.25 * sin(w * 0.5) - a.Y) * down, a.Z + (-1.3 - 0.8 * sin(pi * u) - a.Z) * ahead)
					local hang = CFrame.new(swing) * c.stand.Rotation * A(0, pi, 0) * A(0.3 * down + 0.08 * sin(w), 0, 0.12 * sin(w * 0.6))
					local mouth = on(c, "Jaw", 0, 0.6, -5.5)
					local gone = CFrame.new(mouth.Position) * c.stand.Rotation * A(0, pi, 0) * A(1.3, 0, 0)
					local flap = Kit.flat({ hip = { 0.55 + 0.45 * sin(w), 0.55 - 0.45 * sin(w) }, knee = { 0.35, 0.35 }, arm = { 2.7, 2.7 }, folds = { 0.15, 0.15 }, wide = { 0.15, 0.15 }, lean = -0.1, neck = 0.25 })
					local lost = Kit.flat({ hip = { 0.4 + 0.3 * sin(w), 0.4 - 0.3 * sin(w) }, knee = { 0.4, 0.4 }, arm = { 2.5 + 0.4 * sin(w), 2.5 - 0.4 * sin(w) }, folds = { 0.3, 0.3 }, wide = { 0.35, 0.35 }, lean = -0.2, neck = 0.3 })
					return mix(flap, lost, ease(lose / 0.3)), hang:Lerp(gone, lose ^ 2)
				end },
				{ from = SNAP, soft = 0, go = function(_, s)
					return Kit.TUCK, on(c, "Jaw", 0, 0.6, -5.5)
				end },
			})
		end,
		step = function(c: Kit.Scene)
			if once(c, "hop", JUMP) then
				Sound.play("jump", 0.9)
			end
			if once(c, "sun", SUN) then
				Sound.play("splat", 1.2)
				Fx.shake(1)
				c.mark.stop = 0.05
			end
			for i, b in HITCH do
				if once(c, "hitch" .. i, b) then
					Sound.play("lane", 1.2 + 0.1 * i, 0.5)
				end
			end
			if once(c, "yawn", SUN + 0.25) then
				Sound.voice(c.rig.id, "win", nil, 0.8)
			end
			for i, b in { 1.95, 2.5, 3.05 } do
				if once(c, "snore" .. i, b) then
					Sound.voice("bo", "breath", nil, 0.7)
					Fx.burst(Kit.nose(c.rig) * A(-pi / 2 + 0.6, 0, 0), 5, { color = Color3.fromHex("BFB4FF"), size = 2.2, life = 1.1, speed = 8, smoke = true, spread = 14, gravity = -8 })
				end
			end
			if once(c, "wake", WAKE) then
				Sound.voice(c.rig.id, "effort", nil, 0.7)
			end
			if once(c, "suck", SUCK) then
				Sound.play("portal", 1.2)
			end
			if c.q > SUCK and c.q < SNAP then
				local m = on(c, "Jaw", 0, 1, -8)
				Fx.burst(m * CFrame.new((math.random() - 0.5) * 16, (math.random() - 0.5) * 14, -18), 2, { color = Color3.fromHex("8A7BFF"), color2 = Color3.fromHex("7FE3FF"), size = 1, life = 0.35, speed = 4, glow = 1 })
			end
			if once(c, "snap", SNAP) then
				Sound.play("chomp", 0.6, 1.4)
				Fx.shake(3)
			end
			for i, b in { HIC[1], HIC[2], THROW } do
				if once(c, "hic" .. i, b) then
					Sound.voice(c.rig.id, "pain", nil, 1.2)
				end
			end
		end,
		shots = shots({
			{ 0.55, { -13, 4, 17 }, { -14, 5, 16 }, { 0, 2, -2 }, 56 },
			{ 1.75, { -27, 38, 25 }, { -24, 38, 23 }, { -1, 36, 5 }, 66, 54, nil, "stand" },
			{ BACK + 0.06, { -18, 44, 25 }, { -11, 42, 16 }, { 0, 35.5, 3 }, 56, 38, nil, "stand" },
			{ NOSE + 0.06, { -24, 13, 21 }, { -22, 12, 19 }, { 0, 9, -9 }, 60, 56 },
			{ SUCK - 0.05, { -13, 7, 16 }, { -12, 7, 15 }, { 0, 5.5, -1 }, 62, 60 },
			{ SNAP + 0.1, { -14, 1, 17 }, { -12, 0, 16 }, { 0, 0.5, 0 }, 58, 50 },
			{ 5.1, { 14, 4, 22 }, { 12, 4, 19 }, { 0, 2.5, 1 }, 62, 54 },
			{ THROW, { -22, -5, 22 }, { -23, -6, 23 }, { 0, 4, -6 }, 64, 70 },
		}),
	}
end

return Out
