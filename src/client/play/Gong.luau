--!nonstrict
-- Большой гонг: бьёт каждый чем умеет. БОМ: солнце качается, волна сдувает шерсть, зверь дрожит вместе с гонгом. Замахнулся слишком близко: гонг вернулся и стукнул по носу. Великан щёлкает его одним пальцем, и солнце делает полный оборот.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp
local ease, hill = Kit.ease, Kit.hill
local PIN, MID, THICK = 7.5, 4.4, 0.55

return {
	gong = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 8.8, 0), "snow", 6, function(s: number, node: string): (CFrame?, Vector3?) -- ком снега на раму: диск качнулся
			return if node == "Gong" then A(0.07 * s, 0, 0) else nil, nil
		end, true)
		local own = k.thing
		local p = own:PointToObjectSpace(Vector3.zero)
		-- К лицу или к спине, что ближе. Место перед диском: зверь обходит раму, если стоял сбоку.
		local face = if p.Z > 0 then 1 else -1
		local out = own:VectorToWorldSpace(V3(0, 0, face))
		local yaw = math.atan2(out.X, out.Z)
		if not k.fan and not Kit.free(k.info, (own * V3(0, 0, face * (2 - k.body.nose))).X, (own * V3(0, 0, face * (2 - k.body.nose))).Z, yaw) and Kit.free(k.info, (own * V3(0, 0, -face * (2 - k.body.nose))).X, (own * V3(0, 0, -face * (2 - k.body.nose))).Z, yaw + pi) then
			face, out = -face, -out
			yaw = math.atan2(out.X, out.Z)
		end
		local c = k:at(0, 0, 0)
		local hits: { { number } } = {}
		-- Маятник: сила в радианах, один удар догоняет другой. over: полный оборот за сколько секунд.
		local over: { number }? = nil
		local twirl: { number }? = nil
		local function swing0(t: number): number
			local a = 0
			for _, q in hits do
				local u = t - q[1]
				if u > 0 then
					a += q[2] * sin(5.2 * u) * exp(-(q[3] or 0.55) * u)
				end
			end
			if over and t > over[1] then
				local u = min(1, (t - over[1]) / over[2])
				a += 2 * pi * (1 - (1 - u) ^ 1.7) + (if u >= 1 then 0.5 * sin(5.2 * (t - over[1] - over[2])) * exp(-1.6 * (t - over[1] - over[2])) else 0)
			end
			return a
		end
		-- Тело отодвигает солнце от себя, а не проходит сквозь него.
		local skin, extra, before = Touch.skin(k), 0, nil :: number?
		local free = swing0
		local frame = CF(own * V3(0, PIN, 0)) * own.Rotation
		local function swing(t: number): number
			return free(t) + extra
		end
		local function shove(t: number)
			extra *= exp(-6 * (if before then clamp(t - before, 0, 0.05) else 0.016))
			before = t
			if over and t > over[1] and t < over[1] + over[2] then
				extra = 0
				return
			end
			local a = free(t)
			skin.fresh(frame * V3(0, -(PIN - MID) * math.cos(a + extra), -face * (PIN - MID) * sin(a + extra)), 5)
			for _, v in skin.list do
				local q = frame:PointToObjectSpace(v)
				local r = Vector2.new(q.Y, q.Z).Magnitude
				if q.Y < 1 and r < 6.3 and abs(q.X) < 3.1 and q.X * q.X + (r - PIN + MID) ^ 2 < 10 then
					local own2 = math.atan2(-q.Z * face, -q.Y) -- угол этой точки от отвеса, в сторону от зверя
					local need = own2 + (THICK + 0.05) / max(1, r)
					if need > a + extra and need < a + extra + 1.2 and need < 1.3 then
						extra = need - a
					end
				end
			end
		end
		k:toy("Gong", function(t: number): (CFrame, Vector3?)
			shove(t)
			local hum = 0
			for _, q in hits do
				local u = t - q[1]
				if u > 0 then
					hum += q[2] * sin(75 * u) * exp(-1.8 * u)
				end
			end
			local spin = 0
			if twirl and t > twirl[1] then
				local u = min(1, (t - twirl[1]) / twirl[2])
				spin = 4 * pi * (1 - (1 - u) ^ 2.2)
			end
			return A(face * swing(t), spin, 0) * CF(0.12 * hum, 0, 0), V3(1 + 0.05 * hum, 1 - 0.05 * hum, 1)
		end)
		-- Место на диске, когда он качнулся (оси сцены), y от середины.
		local function disc(t: number, y: number, x: number): Vector3
			local r = PIN - MID - y
			local a = swing(t)
			return own * V3(x, PIN - r * cos(a) + THICK * sin(a) * 0, face * (THICK - r * sin(a)))
		end
		k.floor = k.flat
		local t = k:notice(true)
		if k.s == "prism_mantis" then -- клешни врозь, пока не ударит: иначе они толкают диск уже с места
			k:pose(-k.lead - 0.1, -k.lead, t + 0.5, t + 1, { arms = -0.8, spread = 0.6 })
		end
		k.beside = if k.big and k.kind == "paw" then 0.36 elseif k.s == "void_tarasque" or k.s == "yeti_king" then 0.16 else nil
		local way = if k.s == "void_tarasque" then "paw" elseif k.s == "spirit_stag" and k.big then "paw" elseif k.s == "leaf_pangolin" or k.s == "crystal_nautilus" and k.big then "ram" else nil -- ящер в прыжке не дотягивался ногами до солнца
		local function bom(at: number, power: number)
			Touch.sound(k, at, "gong", 1, power)
			k:cue(at, "thud", power)
			Touch.burst(k, at, function(): Vector3
				return own * V3(0, MID, face * 0.8)
			end, "spark", math.floor(8 + 10 * power), 1 + 0.3 * power)
		end
		-- Отпрянул. Секретарь отскакивает, не приседая: в приседе его длинная стопа ехала; левиафан поджимает хвост, иначе хлещет им по снегу.
		local function jolt(at: number, power: number): number
			if k.s == "dune_secretary" or k.s == "spirit_stag" and not k.big then
				k:pose(at, at + 0.07, at + 0.3, at + 0.6, { ears = 0.9, neck = 0.24, jaw = -0.45, flash = 0.6, spread = 0.8, beat = 0.5, tail = 0.5 })
				return Acts.recoil(k, at, 1.3 * power + 0.4)
			elseif k.s == "astral_leviathan" then
				k:pose(at, at + 0.1, at + 0.5, at + 1, { pitch = -0.25, tail = -0.4, lift = 0.05 })
			end
			return Acts.startle(k, at, power)
		end
		-- Дрожит вместе с гонгом.
		local function hum(a: number, b: number, power: number)
			for name, amp in { roll = 0.05, tilt = 0.12, chestY = 0.05, look = 0.05 } do
				k:curve(a, b, name, function(now: number): number
					return amp * power * sin(39 * (now - a) + (if name == "tilt" then 1.5 else 0)) * exp(-1.6 * (now - a)) * hill(now, a, a + 0.04, b - 0.2, b)
				end)
			end
			k:pose(a, a + 0.06, b - 0.3, b, { ears = 0.9, flash = 0.5, jaw = -0.2 })
			if k.kind == "bird" then -- хохолок дыбом, перья звенят и затихают
				k:curve(a, b, "spread", function(now: number): number
					return power * (0.35 + 0.3 * sin(44 * (now - a))) * exp(-1.5 * (now - a)) * hill(now, a, a + 0.05, b - 0.2, b)
				end)
				k:curve(a, b, "ears", function(now: number): number
					return power * 0.4 * sin(44 * (now - a) + 1) * exp(-1.3 * (now - a)) * hill(now, a, a + 0.05, b - 0.2, b)
				end)
			end
		end
		-- Сколько идти отсюда домой (счёт тот же, что у Kit.finish).
		local function home(x: number, z: number): number
			local turn = abs((yaw + pi) % (2 * pi) - pi)
			return max(V3(x, 0, z).Magnitude / (k.body.speed * 0.6) * 1.25, 0.25 + turn * max(0.34, 0.8 / k.body.whirl))
		end
		-- Ответ на звон, пока диск качается: звон ушёл в зверя, и тело звенит. Всё крупно, чтобы читалось издали.
		-- Копытный и толстокожий встаёт на дыбы и дрожит, птица подпрыгивает вслед за солнцем то вправо, то влево, парящего закручивает бочкой, ящер садится на хвост и мотает головой, остальных трясёт мелкими прыжками.
		local function jitter(a: number, b: number, power: number)
			for name, amp in { roll = 0.09, tilt = 0.24, chestY = 0.09, look = 0.12 } do
				k:curve(a, b, name, function(now: number): number
					return amp * power * sin(38 * (now - a) + (if name == "tilt" then 1.6 else 0)) * hill(now, a, a + 0.08, b - 0.2, b)
				end)
			end
		end
		local function rear(a: number, b: number)
			local angle = if k.s == "yeti_king" then 0.6 elseif k.s == "prism_mantis" then 0.3 elseif k.kind == "heavy" or k.kind == "low" then (if k.big then 0.34 else 0.4) elseif k.big then 0.4 else 0.52
			k:rear(a + 0.22, a + 0.52, b, angle)
			k:pose(a + 0.2, a + 0.45, b - 0.25, b, { neck = 0.25, jaw = -0.7, flash = 0.6, ears = 0.8, tail = if k.s == "prism_mantis" then -0.3 else 0.6 })
			jitter(a + 0.3, b - 0.05, 1)
			for name, amp in { pitch = 0.13, roll = 0.1, neck = 0.16 } do -- и шатается: стоять на задних трудно
				k:curve(a + 0.35, b - 0.2, name, function(now: number): number
					return amp * sin(2 * pi * (now - a - 0.35) / 0.7 + (if name == "roll" then 1.2 else 0)) * hill(now, a + 0.35, a + 0.5, b - 0.4, b - 0.2)
				end)
			end
			k:cue(b, "thud", 0.8)
			k:pose(b - 0.05, b + 0.08, b + 0.16, b + 0.45, { lift = -0.05, neck = -0.18, shut = 1 })
		end
		local function hops(a: number, b: number, up: number, turn: number, swing: number): number
			local q = k:last()
			local x, z, yaw0 = q[2], q[3], q.yaw
			local keep = k.body.sink
			k.body.sink = min(keep, 0.12)
			local n = max(1, math.floor((b - a) / (Acts.time(up) + k.body.sink + 0.03) + 0.2))
			local t0 = a
			for i = 1, n do
				local side = if i % 2 == 1 then k.dir else -k.dir
				local down = k:leap(t0, x, z, 0, up, yaw0 + (if i == n then 0 else turn * side))
				k:cue(down, "thud", 0.3)
				k:pose(t0, t0 + 0.12, down - 0.04, down + 0.12, { roll = swing * side, tilt = -1.6 * swing * side, look = 0.3 * side, ears = 0.9, arms = 0.9, spread = 0.8, tail = 0.7, whip = 0.6 * side, neck = if k.s == "void_tarasque" then 0.32 else 0.14, jaw = -0.3, flash = 0.4 })
				t0 = down + 0.03
			end
			k.body.sink = keep
			return t0
		end
		local function spin(a: number, b: number, back: number): number -- back: на сколько его отнесло
			local q = k:last()
			local x, y0, z = q[2], q.y or 0, q[3]
			local far = A(0, q.yaw, 0) * V3(0, 0, min(back, Acts.room(k, x, z, q.yaw, 2.5)))
			local time = min(b - a, 1.15 + 0.01 * k.h)
			k:wait(a)
			k:glide(a + 0.55 * time, x + far.X, y0 + (if back == 0 then 0.07 * k.h else max(0.8 + 0.25 * k.h, 0.5 * k:tip("nose").Y) + (if k.big then 0 else ({ prism_mantis = 1.5, candy_glaucus = 1.7, moon_moth = 1.2 } :: { [string]: number })[k.s] or 0)), z + far.Z, q.yaw)
			k:glide(a + time, x + far.X, 0, z + far.Z, q.yaw)
			if back == 0 or k.big or k.s == "crystal_dragon" or k.s == "frost_narwhal" then -- длинному вверх брюхом некуда деть морду: его трясёт и раскачивает
				jitter(a, a + time, 0.7)
				k:curve(a, a + time, "roll", function(now: number): number
					return 0.42 * k.dir * sin(4 * pi * (now - a) / time) * hill(now, a, a + 0.15, a + time - 0.2, a + time)
				end)
				return a + time
			end
			k:raw(function(now: number, o: { [string]: Vector3 })
				if now > a and now < a + time then
					o.Body = V3(0, 0, Acts.lap(k.dir * ease((now - a) / time)))
				end
			end)
			k:pose(a, a + 0.15, a + time - 0.15, a + time + 0.1, { spread = 0.4, tail = 0.5, flash = 0.6, jaw = -0.5 })
			k:cue(a + 0.1, "gust", 0.5)
			return a + time
		end
		local function wave(a: number, b: number) -- щупальца: мантия ходит волной, качает с боку на бок
			jitter(a, b, 1)
			for name, q in { roll = { 0.28, 0 }, pitch = { 0.14, 0.25 }, tilt = { 0.4, 0.15 }, neck = { 0.25, 0.4 }, look = { 0.3, 0.3 } } do
				k:curve(a, b, name, function(now: number): number
					return q[1] * k.dir * sin(2 * pi * ((now - a) / 0.8 - q[2])) * hill(now, a, a + 0.2, b - 0.3, b)
				end)
			end
			k:pose(a, a + 0.2, b - 0.3, b, { arms = 0.9, spread = 0.8, jaw = -0.5, flash = 0.5 })
		end
		local function dizzy(a: number, b: number) -- сел на хвост, морда ходит кругом, чешуя волной от носа к хвосту
			k:pose(a, a + 0.25, b - 0.4, b - 0.1, { pitch = 0.62, hinge = -1, lift = -0.1, slide = 0.06, jaw = -0.5, shut = 0.35, arms = 0.5 })
			local w = 2 * pi / 0.75
			for name, q in { tilt = { 0.7, 0 }, look = { 0.6, 0.25 }, neck = { 0.25, 0.5 }, roll = { 0.16, 0.6 } } do
				k:curve(a, b, name, function(now: number): number
					return q[1] * k.dir * sin(w * (now - a) - q[2] * 2 * pi) * hill(now, a, a + 0.25, b - 0.35, b)
				end)
			end
			k:raw(function(now: number, o: { [string]: Vector3 })
				if now > a and now < b then
					local f = hill(now, a, a + 0.2, b - 0.2, b)
					for i, name in { "Neck", "Chest", "Tail", "Tail2", "Tail3" } do
						if k.rig.index[name] then
							o[name] = (o[name] or Vector3.zero) + V3((if i > 2 then 0.32 else 0.16) * f * sin(w * (now - a) - 1.1 * i), (if i > 2 then 0.35 else 0) * f * sin(0.5 * w * (now - a) - 0.8 * i), 0)
						end
					end
				end
			end)
			k:move("shake", b - 0.35, 0.8, 1.2)
		end
		local function answer(a: number, b: number): number
			if k.kind == "tent" then
				wave(a, b)
				return b
			elseif k.air or #k.legs == 0 then
				return spin(a, b, 2.5)
			elseif k.s == "leaf_pangolin" then
				dizzy(a, b)
				return b
			elseif k.kind == "hoof" or k.s == "prism_mantis" or k.kind == "heavy" and #k.legs == 4 or k.big and k.kind == "paw" then
				rear(a, min(b, a + 1.7))
				return min(b, a + 1.7) + 0.1
			elseif k.kind == "bird" then
				local e = hops(a, b - 0.3, 0.5 + 0.03 * k.h, 0.55, 0.12)
				k:pose(e - 0.05, e + 0.15, e + 0.22, e + 0.45, { neck = -0.4, head = -0.2, shut = 0.8, ears = -0.4 }) -- кивнул: принято
				return e + 0.12
			end
			return hops(a, b, 0.35 + 0.032 * k.h, 0.24, if k.big then 0.1 else 0.17)
		end
		k.more = function(a: number, b: number) -- домой пришёл, а диск ещё качается
			if k.kind == "tent" then
				wave(a, b)
			elseif k.air or #k.legs == 0 then
				spin(a, b, 0)
			elseif k.kind == "bird" then -- голова за диском, на каждый проход хохол
				for name, amp in { look = 0.5, tilt = 0.25, ears = 0.8, spread = 0.3 } do
					k:curve(a, b, name, function(now: number): number
						local v = sin(2 * pi * (now - a) / 0.9)
						return amp * (if name == "ears" or name == "spread" then abs(v) else v * k.dir) * hill(now, a, a + 0.1, b - 0.2, b)
					end)
				end
			elseif k.s == "leaf_pangolin" then
				dizzy(a, b)
			else
				hops(a, min(b, a + 1.3), 0.35 + 0.032 * k.h, 0.3, if k.big then 0.08 else 0.14)
			end
		end
		local function after(from: number): number
			local s = k:last()
			local turn = abs((s.yaw + pi) % (2 * pi) - pi)
			local far = V3(s[2], 0, s[3]).Magnitude
			local back = if far < 0.05 and turn < 0.05 then 0.3 else max(0.35, far / (k.body.speed * 0.6) * 1.25, 0.25 + turn * max(0.34, 0.8 / k.body.whirl))
			local b = min(k.long - 0.3 - back, from + 2.4)
			return if b - from < 0.55 then from else answer(from, b)
		end
		-- Далеко или к диску не подойти: рявкнул с места, и гонг загудел в ответ громче него.
		local function echo(): any
			local cry = t + 0.55
			local on = cry + 0.42
			k:look(t, "", 0)
			for i, q in { { cry, 1 }, { cry + 1.75, 0.7 } } do
				if i == 2 and k.full < 5.8 then
					break
				end
				local a, s = q[1], q[2]
				k:pose(a - 0.5, a - 0.12, a - 0.05, a + 0.08, { neck = 0.32 * s, head = 0.12, slide = 0.05 * s, pitch = 0.05 * s, chest = 0.08, shut = 0.6, ears = -0.3 })
				k:pose(a, a + 0.12, a + 0.5, a + 0.75, { neck = -0.12, head = 0.16, jaw = -0.85 * s, slide = -0.05 * s, chest = 0.06, ears = -0.8, tail = 0.5, spread = 0.5 })
				k:curve(a + 0.05, a + 0.6, "tilt", function(now: number): number
					return 0.05 * sin(31 * (now - a)) * hill(now, a + 0.05, a + 0.15, a + 0.45, a + 0.6)
				end)
				k:cue(a + 0.05, "roar", s)
				table.insert(hits, { a + 0.42, 0.16 * s, 0.8 })
				table.insert(hits, { a + 0.62, 0.14 * s, 0.8 })
				bom(a + 0.42, 0.7 * s)
				on = a + 0.42
				hum(on + 0.1, on + 1, 0.7)
				k:pose(on + 0.3, on + 0.5, on + 0.9, on + 1.15, { tilt = 0.34 * (if i == 1 then k.dir else -k.dir), neck = -0.06, ears = 0.8 })
			end
			k:look(on + 0.4, "thing", 0.9)
			k:finish(after(on + 0.8))
			return Bow.done(k)
		end
		local goal = own * V3(0, clamp(k:tip("nose").Y * 0.8, 2.4, MID + 0.6), face * THICK)
		if k.s == "phoenix" and k.big then -- шея с аршин: клюёт повыше, чтобы горлом не мести снег
			goal += V3(0, 1, 0)
		end
		local nose = if k:has("trunk") then "trunk" else "nose"
		-- Мелкий йети: ладонь из-за плеча со всего маху. Звон уходит в лапу, из лапы в него: встал на дыбы, лапы вверх, трясётся целиком и плюхается.
		local function slap(): any
			local flank = abs(p.X) > abs(p.Z)
			local turn, face2, spot = yaw, out, V3()
			if flank then -- сбоку до солнца не дотянуться: бьёт по столбику, и солнце крутится волчком
				local side = if p.X > 0 then 1 else -1
				face2 = own:VectorToWorldSpace(V3(side, 0, 0))
				turn = math.atan2(face2.X, face2.Z)
				spot = own * V3(side * 4.75, 4.6, 0)
			else
				spot = own * V3(0, MID, face * (THICK + 0.1))
			end
			local look, l = A(0, turn, 0), k:front(k.dir)
			local d, len = l.side, k.len
			local back = max(0.3 - Touch.front(k, 9, 1.6), 0.5 * len - l.a.Z)
			local q = spot + look * V3(-0.8 * l.a.X, 0, back)
			local ready = Acts.walk(k, t, q.X, q.Z, 1, 0.7, turn) - 0.1
			local on = ready + 0.85
			local calm = on + 1.35
			k:look(ready - 0.1, "thing", 0.8)
			k:rear(ready, on - 0.35, on - 0.02, 0.5, { [l] = true })
			local function at(x: number, y: number, z: number): Vector3
				return spot + look * V3(x * d, y, z)
			end
			local function shake(now: number): number
				return exp(-1.5 * (now - on)) * hill(now, on, on + 0.05, calm - 0.2, calm)
			end
			local drop = calm - 0.12 -- плюхнулся на кулаки
			local other = k:front(-k.dir)
			local function up(w: any, x: number): (number) -> Vector3 -- лапа вскинута и дрожит на весу
				return function(now: number): Vector3
					return k:home(w, now) + look * V3(w.side * x * len + 0.9 * sin(41 * (now - on) + w.side) * shake(now), 1.15 * len, 0.2 * len)
				end
			end
			k:paw(l, ready - 0.05, drop + 0.02, {
				{ on - 0.42, at(0.75 * len, 1.1 * len, 0.75 * len), -1.2 }, { on - 0.12, at(0.85 * len, 1.15 * len, 0.95 * len), -1.2 },
				{ on, at(0, 0, 0), -1.5, hit = true }, { on + 0.26, up(l, 0.45), -1.2 }, { drop - 0.2, up(l, 0.45), -1.2 },
				{ drop, function(now: number): Vector3
					return k:home(l, now)
				end, 0 },
			})
			k:paw(other, on + 0.06, drop + 0.02, { { on + 0.3, up(other, 0.45), -1.2 }, { drop - 0.2, up(other, 0.45), -1.2 }, { drop, function(now: number): Vector3
				return k:home(other, now)
			end, 0 } })
			k:pose(on - 0.55, on - 0.3, on - 0.12, on + 0.03, { chestY = 0.4 * d, roll = 0.14 * d, look = -0.2 * d, jaw = -0.5, neck = 0.1 })
			k:pose(on - 0.08, on + 0.04, on + 0.1, on + 0.3, { chestY = -0.35 * d, roll = -0.12 * d, neck = -0.05 })
			if flank then
				local body = Acts.thing(k, "Body")
				body.lean(on, -face2, 0.2, 11, 2.2)
				twirl = { on, 1.5 }
			else
				table.insert(hits, { on, 0.6 })
			end
			bom(on, 1.3)
			k:pose(on + 0.03, on + 0.28, drop - 0.22, drop, { ears = 0.9, flash = 0.7, jaw = -0.8, neck = 0.25, pitch = 0.75, hinge = -1 })
			k:cue(drop, "thud", 0.8)
			k:snow(drop, V3(q.X, 0.1, q.Z) + look * V3(0, 0, k.foot.front), 1.6, 0.6)
			for name, amp in { roll = 0.16, tilt = 0.28, chestY = 0.14, lift = 0.02 } do
				k:curve(on, calm, name, function(now: number): number
					return amp * sin(41 * (now - on) + (if name == "tilt" then 1.6 else 0)) * shake(now)
				end)
			end
			-- Потряс головой: в ушах ещё звенит.
			k:pose(calm - 0.1, calm + 0.05, calm + 0.2, calm + 0.45, { chestY = 0.2 * d, look = 0.35 * d, neck = -0.15, jaw = -0.35, shut = 0.7, tilt = 0.15 * d })
			k:finish(after(calm + 0.4))
			return Bow.done(k)
		end
		if k.s == "yeti_king" and not k.big then
			return slap()
		end
		if (k.big or not k.fan) and abs(p.X) > abs(p.Z) then
			if k.big and (k.s == "yeti_king" or k.s == "void_tarasque") then -- лапы шире ворот: до столбика идти дальше, чем успеет, и с разбега колени в снегу
				return echo()
			end
			-- Пришёл сбоку: великану обходить крошечные воротца лень, мелкий не успеет вернуться, тюкнул столбик. Рама накренилась, солнце на верёвках закрутилось волчком.
			local side = if p.X > 0 then 1 else -1
			local flank = own:VectorToWorldSpace(V3(side, 0, 0))
			local turn = math.atan2(flank.X, flank.Z)
			local pole = own * V3(side * 4.45, if k.big then 5.6 else clamp(k:tip("nose").Y * 0.85, 2.2, 5.6), 0)
			local x, z = Acts.stand(k, nose, pole + flank * 0.9, turn, 9, 0.85)
			local ready = Acts.walk(k, t, x, z, 1, 1, turn)
			local time = k.long - ready > 5 + home(x, z) -- есть время: сперва понюхал столбик, иначе сразу бьёт, а время уходит на ответ
			if time then
				k:touch(nose, ready - 0.3, ready + 0.15, ready + 0.5, ready + 0.7, pole + flank * 1.1, 0.7)
				k:pose(ready, ready + 0.2, ready + 0.45, ready + 0.65, { tilt = 0.3 * k.dir, ears = 0.5 })
			end
			-- Длинная морда не пускает лапу к столбику: тогда лбом или носом.
			local how: string? = if k.s == "spirit_stag" and k.big then "paw" else Acts.way(k) -- рога великана на низком ударе уходят в снег
			local arm = if how == "kick" then 0.75 * k.len + 0.6 elseif how == "paw" then 0.62 * k.len - k:front(k.dir).a.Z else 99
			if how == "arm" then
				how = "peck"
			elseif k.s == "crystal_nautilus" and k.big or 0.3 - Touch.front(k, 9, 1.6) > arm + 0.3 then -- выросший наутилус щупальцем не достаёт: наплывает всем телом
				how = "ram"
			end
			local on = Acts.strike(k, ready + (if time then 0.55 else 0.05), pole, turn, 9, 0.6, how)
			local body = Acts.thing(k, "Body")
			body.lean(on, -flank, if k.big then 0.3 else 0.13, 11, 2.2)
			twirl = { on, 1.5 }
			bom(on, if k.big then 1.2 else 0.8)
			hum(on + 0.05, on + 0.9, 0.6)
			local s = jolt(on + 0.28, 0.5)
			k:look(on + 0.2, "thing", 0.9)
			k:curve(on + 0.7, on + 1.5, "look", function(now: number): number -- голова ходит за волчком
				return 0.22 * sin(9 * (now - on)) * hill(now, on + 0.7, on + 0.85, on + 1.3, on + 1.5)
			end)
			k:finish(after(s + 0.12))
			return Bow.done(k)
		end
		if k.big then
			-- Великан: наклонился, рассмотрел себя, щёлкнул. Солнце крутанулось вокруг перекладины и тюкнуло его.
			local x, z = Acts.stand(k, nose, goal + out * 0.8, yaw, 9, 0.85)
			local slow = t + 1.7 * home(x, z) + 2.1 > k.full and not k.beside -- дойдёт и ударит, а домой не поспеет
			if slow or not Acts.near(k, x, z, 2.4) or not Acts.open(k, V3(x, 0, z), V3(x, 0, z), yaw) then
				return echo()
			end
			local ready = if k.beside then t else Acts.walk(k, t, x, z, 1, 1, yaw)
			local time = k.long - ready > 3.4 and k.full - ready > 2.4 + home(x, z) and not k.beside
			if time then
				k:touch(nose, ready - 0.3, ready + 0.2, ready + 0.55, ready + 0.8, goal + out * 0.9, 0.7)
				k:pose(ready, ready + 0.2, ready + 0.5, ready + 0.75, { tilt = 0.3 * k.dir, ears = 0.4, neck = -0.05 })
			end
			local on = Acts.strike(k, if time then ready + 0.62 else ready, goal, yaw, 9, 0.6, way)
			table.insert(hits, { on, 0.02 })
			over = { on, 0.95 }
			bom(on, 1.2)
			hum(on, on + 0.9, 0.7)
			k:look(on, "", 0)
			k:pose(on + 0.08, on + 0.25, on + 0.6, on + 0.9, { neck = 0.22, head = 0.05, lift = 0.01, ears = 0.8 })
			k:curve(on + 0.1, on + 1.1, "tilt", function(now: number): number -- голова ходит за солнцем
				return 0.3 * sin(2 * pi * (now - on) / 0.95) * hill(now, on + 0.1, on + 0.3, on + 0.9, on + 1.1)
			end)
			local back = on + 0.98
			local here = k:last()
			if k.beside and on + 2.75 + home(here[2], here[3]) < k.full then -- солнце вернулось: что внутри? Нос к диску, а он ещё гудит
				back = on + 1.75
				k:touch(nose, on + 0.95, on + 1.4, back, back + 0.12, function(now: number): Vector3
					return disc(now, goal.Y - MID, 0) + out * 0.15
				end, 0.8)
				k:pose(on + 1, on + 1.4, back - 0.05, back + 0.05, { tilt = 0.3 * k.dir, ears = 0.5, slide = -0.02 })
				Touch.sound(k, back, "gong", 1, 0.45)
				table.insert(hits, { back, 0.12 })
				hum(back, back + 0.8, 1)
			end
			k:cue(back, "peck", 0.8)
			local s = jolt(back, 0.55)
			k:look(back + 0.1, "thing", 0.9)
			k:finish(after(s + 0.15))
			return Bow.done(k)
		end
		if k.fan then
			-- Волк: обнюхал отражение, отступил, лбом. Трясётся вместе с гонгом, потом сел и подвывает в ту же ноту.
			k.again = true
			local tight = k.tight == true -- пришёл сбоку, а дело короткое: бегом, два «шмыг», одна песня
			local nose1 = if tight then 0.35 else 0.8
			local x, z = Acts.stand(k, "nose", goal + out * 0.5, yaw, 9, 0.85)
			x, z = x + 0.4 * out.X, z + 0.4 * out.Z -- грива не в перекладине, нос всё равно дотягивается
			-- Сбоку: сперва мимо столба, мордой вперёд, и только за ним поворот к диску. Домой так же.
			local side = abs(p.X) > abs(p.Z)
			local bend = V3(x, 0, z) * 0.72 + out * 0.37 * (V3(x, 0, z):Dot(out))
			local begin = if tight then t - 0.3 else t
			if side then
				begin = k:go(begin, bend.X, bend.Z, 0.2 * yaw, if tight then 1.9 else 1.4)
			end
			local function leave(at: number)
				if side then
					at = k:go(at, bend.X, bend.Z, 0.2 * yaw, 1.15)
				end
				k:finish(at)
			end
			local ready = Acts.walk(k, begin, x, z, if tight then 2.2 else 1, if tight then 0.7 else 0.9, yaw)
			k:touch("nose", ready - 0.25, ready, ready + nose1, ready + nose1 + 0.2, function(now: number): Vector3
				return goal + out * (0.45 + 0.12 * sin(16 * now)) + V3(0, 0.6 * sin(3 * (now - ready)), 0)
			end, 0.8)
			k:pose(ready, ready + min(0.3, nose1 - 0.1), ready + nose1 - 0.1, ready + nose1 + 0.15, { tilt = 0.32 * k.dir, tail = 0.4, ears = 0.6 })
			-- Нюхает: солнце от носа чуть качается, шмыг, шмыг, шмыг.
			for i = 0, if tight then 1 else 3 do
				local sniff = ready + 0.02 + 0.26 * i
				table.insert(hits, { sniff, 0.035, 2.5 })
				k:cue(sniff, "peck", 0.25)
			end
			-- Хвосты веером: f от 0 (вместе) до 1 (солнцем врозь). К удару сложены и убраны назад, чтобы не закрывать диск.
			local tails = {}
			for name in k.rig.index do
				local side = string.match(name, "^Tail%w-([LR])1?$")
				if side then
					table.insert(tails, { name, if side == "L" then -1 else 1 })
				end
			end
			local fans: { { number } } = {}
			k:raw(function(now: number, o: { [string]: Vector3 })
				local f = 0
				for _, q in fans do
					f += q[3] * hill(now, q[1], q[1] + 0.3, q[2] - 0.3, q[2]) * (1 + 0.18 * sin(9 * (now - q[1])))
				end
				if abs(f) > 1e-3 then
					for _, q in tails do
						o[q[1]] = (o[q[1]] or Vector3.zero) + V3(0, 0, q[2] * 0.42 * f)
					end
				end
			end)
			local on = Acts.strike(k, ready + nose1 + 0.2, goal, yaw, 9, 1.1, "ram")
			table.insert(hits, { on, 0.5, 0.3 })
			bom(on, 1.4)
			table.insert(fans, { on - 0.55, on + 0.15, -0.6 })
			for i = 1, 3 do -- скребёт лапой перед разбегом
				k:cue(on - 0.2 - 0.22 * i, "dig", 0.35)
				table.insert(hits, { on - 0.2 - 0.22 * i, 0.02, 3 })
			end
			k:pose(on - 0.4, on - 0.15, on + 0.25, on + 0.6, { tail = -0.55 })
			local stop = Acts.recoil(k, on + 0.08, 2.6)
			hum(on, on + 1.4, 1.5)
			-- Слушает: ухо к гонгу, голова ходит за солнцем, лапа поджата и забыта.
			local cry = if tight then max(stop + 0.2, on + 0.75) else max(stop + 0.75, on + 1.35)
			table.insert(fans, { stop + 0.05, max(k.long - 0.5, cry + 1.7), 1 })
			k:look(on + 0.6, "", 0)
			local function listen(a: number, b: number, dir: number)
				k:curve(a, b, "look", function(now: number): number
					return -0.3 * dir * sin(5.2 * (now - on)) * hill(now, a, a + 0.25, b - 0.2, b)
				end)
				k:pose(a, a + 0.3, b - 0.25, b, { tilt = 0.42 * dir, neck = -0.1, ears = 0.8, chest = 0.05, tail = 0.35, [if dir > 0 then "FL" else "FR"] = { 0.3, -0.12, -0.5 } })
			end
			listen(stop - 0.1, cry, k.dir)
			local song = if tight then 1.35 else 1.65
			k:move("howl", cry, song, 1)
			k:cue(cry + 0.45, "howl", 0.9)
			k:cue(cry - 0.05, "thud", 0.35) -- сел
			for i = 0, 2 do -- солнце отзывается на вой
				table.insert(hits, { cry + 0.5 + 0.6 * i, 0.07, 1 })
			end
			local gap = clamp(k.long - cry - 1.65 - 1.15 - 0.9, 0.35, 0.8)
			local next = cry + 1.65 + gap
			local two = not tight and next + 1.15 + home(x, z) < k.full -- пришёл сбоку: домой далеко, хватит одной песни
			if two then
				listen(cry + 1.5, next, -k.dir)
			end
			-- Подобрал ноту: второй раз короче и выше.
			if two then
				k:move("howl", next, 1.15, 1)
				k:cue(next + 0.3, "howl", 0.75)
				table.insert(hits, { next + 0.35, 0.08, 1 })
				table.insert(hits, { next + 0.95, 0.08, 1 })
			end
			k:pose(cry - 0.2, cry + 0.1, cry + song - 0.25, cry + song + 0.05, { B = { 0, 0.1, 0 }, lift = -0.13, pitch = 0.42, hinge = -1, tail = 0.25, shut = 0.8 })
			if not two then
				leave(cry + (if tight then 1.1 else 1.65))
				return Bow.done(k)
			end
			k:pose(next - 0.1, next + 0.2, next + 0.9, next + 1.2, { B = { 0, 0.1, 0 }, lift = -0.13, pitch = 0.44, hinge = -1, tail = 0.4, shut = 0.8 })
			leave(next + 1.15)
			return Bow.done(k)
		end
		local y = goal.Y - MID
		local spot = disc(0, y, 0)
		if abs((yaw + pi) % (2 * pi) - pi) > 0.6 then -- сперва обошёл раму поодаль, потом шагнул к диску
			local tool = V3(0, 0, max(1.2, -k.foot.front + 2.6, if k.s == "prism_mantis" then 1.6 - Touch.front(k, 9, 3) else 0))
			local far = spot + out * tool.Z
			t = Acts.walk(k, t, far.X, far.Z, 1, 1, yaw) - 0.1
		end
		local on, how = Acts.strike(k, t, spot, yaw, 9, 1, way)
		local power = if how == "peck" then 0.62 else clamp(0.34 + 0.014 * k.h, 0.4, 0.58)
		table.insert(hits, { on, power })
		bom(on, 0.7 + power)
		if (k.joke or k.temper == "naughty" or k.temper == "sleepy" or k.temper == "stern") and not k.air then -- парящий от удара сам отлетает: усы мотылька держали диск на весу
			-- Засмотрелся: гонг качнулся обратно и стукнул. Полпериода маятника: 0.6 секунды туда, на пути обратно встречает нос.
			hum(on, on + 0.55, 0.8)
			k:pose(on + 0.05, on + 0.2, on + 0.45, on + 0.6, { neck = 0.05, tilt = 0.28 * k.dir, ears = 0.6 })
			if how == "kick" then
				k:finish(after(jolt(on + 0.72, 1) + 0.25))
				return Bow.done(k)
			end
			local back = on + 0.64
			k:touch(nose, back - 0.3, back - 0.03, back + 0.02, back + 0.12, function(now: number): Vector3
				return disc(now, y, 0) + out * 0.1
			end, 0.7)
			Touch.sound(k, back, "gong", 1, 0.5)
			k:cue(back, "peck", 0.8)
			table.insert(hits, { back, 0.16 })
			local stop = Acts.recoil(k, back + 0.04, 1.2 + 0.08 * k.h)
			hum(back, back + 1.1, 1.2)
			k:pose(back, back + 0.05, back + 0.5, back + 0.8, { shut = 1, neck = 0.2 })
			k:look(stop + 0.3, "thing", 0.9)
			k:finish(after(max(stop + 0.1, back + 0.45)))
			return Bow.done(k)
		end
		-- Сам испугался силы удара: отскок, дрожь, потом гордится.
		local down = if how == "ram" or how == "dash" then Acts.recoil(k, on + 0.07, 1.5 + 0.1 * k.h) elseif how == "kick" then on + 0.3 else jolt(on + (if how == "peck" then 0.32 else 0.14), 0.9)
		hum(on, on + (if k.kind == "bird" then 2 else 1.4), 1.2)
		local calm = down + (if k.s == "leaf_pangolin" then 0.15 else 0.35)
		if k.long - calm > 2.4 and k.s ~= "leaf_pangolin" then -- время есть: ещё раз, уже смелее
			local again, _ = Acts.strike(k, calm, disc(calm + 1, y, 0), yaw, 9, 1.1)
			table.insert(hits, { again, power * 1.1 })
			bom(again, 0.9 + power)
			hum(again, again + 1, 1)
			calm = again + 0.45
		end
		k:finish(after(calm - 0.2))
		return Bow.done(k)
	end),
}
