--!nonstrict
-- Пых-гриб: его ткнули, он набрал воздуха, щёки надулись, пых спорами в морду. Зверь держится, держится и чихает. От чиха великана с гриба слетает шляпка и возвращается ему же на макушку.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp, sqrt = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp, math.sqrt
local ease, hill = Kit.ease, Kit.hill
local TOP, ROOM = 5.3, 1.5
local SIDE = { { 0.5, 2.5 }, { 1.8, 2.6 }, { 2.7, 3.35 }, { 3.4, 3.4 }, { 4.3, 3.0 }, { 5.0, 2.3 }, { 5.6, 1.4 } }

return {
	puffer = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 5.6, 0), "snow", 5, function(s: number, node: string): (CFrame?, Vector3?) -- снег на шляпку: гриб надул щёки
			return if node == "Cap" then CF(0, 0.12 * abs(s), 0) else nil, if string.sub(node, 1, 5) == "Cheek" then V3(1, 1, 1) * (1 + 0.14 * s) else nil
		end, true)
		local c = k:at(0, 0, 0)
		local own = k.thing
		local body = Acts.thing(k, "Body")
		-- Щёки: вдох { с, полные, пых } и сила. Шляпка: вдох её приподнимает, пых подбрасывает.
		local breaths, flies = {}, {}
		local function breath(a: number, full: number, out: number, power: number)
			table.insert(breaths, { a, full, out, power })
		end
		local function cheeks(t: number): number
			local s = 0
			for _, q in breaths do
				s += q[4] * hill(t, q[1], q[2], q[3] - 0.02, q[3] + 0.09) - 0.35 * q[4] * Kit.ring(t, q[3] + 0.05, 1, 19, 6)
			end
			return s
		end
		table.insert(body.layers, function(t: number): (CFrame, Vector3)
			local s = cheeks(t)
			return CFrame.identity, V3(1 + 0.07 * s, 1 + 0.09 * s, 1 + 0.07 * s)
		end)
		for i, side in { 1, -1 } do
			k:toy("Cheek" .. i, function(t: number): (CFrame, Vector3?)
				local s = max(-0.35, cheeks(t))
				return CF(0.12 * s * side, 0.05 * s, -0.12 * s), Vector3.one * (1 + 0.42 * s)
			end)
		end
		k:toy("Cap", function(t: number): (CFrame, Vector3?)
			local s = cheeks(t)
			local cf = CF(0, 0.16 * max(0, s), 0)
			for _, q in breaths do -- пых: шляпка подпрыгнула и шлёпнулась
				cf *= CF(0, abs(Kit.ring(t, q[3], 0.55 * q[4], 11, 5)), 0) * A(Kit.ring(t, q[3], 0.16 * q[4], 17, 5), 0, Kit.ring(t, q[3] + 0.03, 0.1 * q[4], 14, 4))
			end
			for _, q in flies do
				local u = (t - q.at) / q.time
				if u > 0 and u < 1 then
					cf = CF(0, 0.5 * Kit.G * q.time ^ 2 * u * (1 - u), 0) * CFrame.fromAxisAngle(q.axis, 2 * pi * q.turns * u)
				elseif u >= 1 then
					cf *= CF(0, -0.12 * exp(-7 * (t - q.at - q.time)) * cos(20 * (t - q.at - q.time)), 0)
				end
			end
			return cf
		end)
		k.floor = function(): number
			return 0
		end
		local toward = -(c * V3(1, 0, 1)).Unit * -1 -- от зверя к грибу
		-- Пых: споры вылетают из-под шляпки в сторону зверя.
		local function puff(at: number, power: number)
			k:cue(at, "gust", 0.6 + 0.6 * power)
			body.press(at, at + 0.06, 0.16 * power, 0.07)
			body.lean(at, toward, 0.13 * power, 13, 4)
			-- Облачко: густое и мелкое у рта, дальше редкие большие клубы, каждый своего размера.
			for i, q in { { 0, 0, 0.5, "mist", 6, 1 }, { 0, 0.5, 0.9, "spore", 3, 0.55 }, { 0.05, -0.8, 1.4, "spore", 2, 0.95 }, { 0.09, 0.9, 1.7, "spore", 2, 1.45 } } do
				Touch.burst(k, at + q[1], function(): Vector3
					return c + V3(q[2], 2.5 + 0.35 * (i % 3), 0) - toward * (2 + q[3])
				end, q[4], math.floor(q[5] * (0.5 + 0.6 * power) + 0.5), q[6] * (0.8 + 0.35 * power))
			end
		end
		local t = k:notice(true)

		-- Прыгун: шляпка мягкая, прыг на ней, а на третий раз гриб чихнул и подбросил.
		local fit = min(1, ROOM / max(0.5, k.foot.r))
		if k.kind == "hop" and not k.big and fit > 0.45 then
			local mid = k.foot.mid
			local up = 1.5 + 0.1 * k.h
			t = max(0.35, t)
			k:tuck(t, t + k.body.sink, 999, 1000, fit)
			local on = k:leap(t, c.X, c.Z - mid, TOP, up, 0)
			local list = { 1.3, 2 }
			if k.full > 6.5 then
				table.insert(list, 1.6)
			end
			table.insert(list, if k.joke then 8 else 5.5)
			local last = k:bounce(list, 0.7, k:away())
			table.insert(body.layers, function(now: number): (CFrame, Vector3)
				local s = k:sag(now) / TOP
				return CFrame.identity, V3(1 + 0.6 * s, 1 - s, 1 + 0.6 * s)
			end)
			k.floor = function(x: number, z: number): number
				return if (k.info.spot:PointToObjectSpace(V3(x, 0, z)) * V3(1, 0, 1) - c * V3(1, 0, 1)).Magnitude < 2.6 then TOP else 0
			end
			k.dip = function(_: number, _: number, now: number): number
				return k:sag(now)
			end
			for i, q in k.hops do
				k:cue(q.at, "thud", 0.4)
				if i < #k.hops then
					local a, time = q.at + q.press, 2 * q.up / Kit.G
					local top = i == #k.hops - 1
					k:pose(a, a + time * 0.35, a + time * 0.6, a + time, { ears = if top then 1 else 0.6, jaw = -0.3, tail = 0.5, arms = 0.7, flash = if top then 0.7 else 0 })
					if top then
						breath(q.at - 0.5, q.at, a, 0.3)
						puff(a, 1.3)
						k:cue(a, "sneeze", 1)
					end
				end
			end
			k:look(on + 0.2, "", 0)
			local down = k:descend(last + 0.12, 1.4 + 0.08 * k.h)
			k.closes[1][3], k.closes[1][4] = down - 0.3, down
			k:cue(down, "thud", 0.4)
			k:finish(down + 0.4)
			return Bow.done(k)
		end
		body.round(SIDE)
		if k.fan then
			-- Дракон: нос к носу. Он надул щёки, и гриб надул. Гриб дунул первым. Терпел, терпел, чихнул: оба удивились. Потом укрыл крылом.
			local goal = c - toward * 2.9 + V3(0, 3, 0)
			local x, z = Acts.stand(k, "nose", goal - toward * 0.5, 0, 5.5, 0.88)
			local a = Acts.walk(k, t, x, z, 1, 0.9, 0)
			k:touch("nose", a - 0.4, a + 0.1, a + 2.3, a + 2.5, function(now: number): Vector3
				return goal - toward * (0.45 + 0.1 * sin(5 * now))
			end, 0.85)
			k:pose(a, a + 0.5, a + 0.9, a + 1.15, { pitch = 0.05, chest = 0.08, spread = 0.35, tail = 0.4, ears = 0.5, tilt = 0.15 * k.dir })
			breath(a + 0.8, a + 1.6, a + 2.35, 1.1)
			k:pose(a + 1.2, a + 1.9, a + 2.25, a + 2.4, { pitch = 0.08, chest = 0.12, spread = 0.7, tail = 0.6, ears = 0.7, tilt = -0.18 * k.dir, lift = 0.02 })
			local hit = a + 2.35
			puff(hit, 1.3)
			Acts.blown(k, hit + 0.04, hit + 0.5, 1)
			local still = hit + 0.55 -- держится: дрожь растёт
			k:curve(still, still + 0.7, "tilt", function(now: number): number
				return 0.05 * sin(34 * now) * ease((now - still) / 0.6) * hill(now, still, still + 0.1, still + 0.6, still + 0.7)
			end)
			local boom = Acts.sneeze(k, still + 0.3, 1.6)
			k:pose(boom - 0.3, boom - 0.08, boom - 0.02, boom + 0.05, { spread = 1, beat = 0.5 })
			for i = 0, 11 do -- кольцо дыма из ноздрей
				local w = i / 12 * 2 * pi
				Touch.burst(k, boom + 0.02, c - toward * 1.5 + V3(2 * cos(w), 4.2 + 1.5 * sin(w), 0), "snow", 1, 1.4)
			end
			body.lean(boom + 0.03, toward, 0.4, 11, 2.6)
			body.hop(boom + 0.25, 1.1)
			local stop = Acts.recoil(k, boom + 0.05, 2.2)
			k:pose(boom + 0.35, boom + 0.55, boom + 1, boom + 1.3, { ears = 0.9, flash = 0.6, tilt = 0.25 * k.dir, neck = 0.1 })
			local hug = max(stop + 0.05, boom + 0.75)
			local s = k:last()
			local near = Acts.walk(k, hug, s[2], z, 1, 0.7, 0)
			-- Понравилось: пыхают по очереди, каждый раз сильнее. Дракон колечком, гриб облачком. Под конец чихают вместе.
			local over = max(near + 1, k.long - 1.5)
			local n = clamp(math.floor((over - near) / 1.15), 0, 4)
			local pace = if n > 0 then (over - near) / n else 1
			k:look(near - 0.1, "", 0)
			for i = 1, n do
				local q, p, d = near + pace * (i - 1), 0.4 + 0.2 * i, if i % 2 == 1 then k.dir else -k.dir
				local his, own2 = q + 0.42 * pace, q + 0.9 * pace
				k:pose(q, his - 0.12, his - 0.05, his + 0.03, { slide = 0.03 * p, pitch = 0.07 * p, neck = 0.16, head = 0.1, chest = 0.14 * p, spread = 0.7 * p, tilt = 0.25 * d })
				k:pose(his - 0.03, his + 0.06, his + 0.12, his + 0.3, { slide = -0.07 * p, neck = -0.5 * p, pitch = -0.06 * p, jaw = -0.5, beat = 0.4 * p, tail = 0.5 })
				Touch.burst(k, his, Acts.on(k, "nose"), "snow", 4 + 2 * i, 0.7 + 0.2 * i)
				k:cue(his, "gust", 0.25 + 0.1 * i)
				body.lean(his + 0.05, toward, 0.14 * p + 0.05, 11, 3)
				breath(his + 0.12, own2 - 0.08, own2, 0.35 * p)
				puff(own2, 0.35 * p)
				k:pose(own2, own2 + 0.07, own2 + 0.12, own2 + 0.1 + 0.3 * pace, { slide = 0.08 * p, neck = 0.34 * p, pitch = 0.05 * p, shut = 1, ears = -0.7, tilt = -0.25 * d, lift = -0.03 * p })
			end
			local both = over + 0.5
			breath(over, both - 0.06, both, 0.8)
			k:pose(over, both - 0.14, both - 0.06, both + 0.02, { pitch = 0.1, neck = 0.3, chest = 0.12, spread = 1, slide = 0.05, shut = 0.8 })
			k:pose(both - 0.02, both + 0.06, both + 0.12, both + 0.45, { pitch = -0.1, neck = -0.32, slide = -0.05, beat = 0.9, jaw = -0.7, tail = 0.8, lift = -0.05 })
			k:cue(both, "sneeze")
			puff(both, 1.1)
			body.hop(both + 0.03, 1.4)
			over = both + 0.5
			k:finish(over)
			return Bow.done(k)
		end
		if k.big then
			-- Великан: обнюхал, гриб со страху пыхнул в ноздрю. Чих копится долго, а потом шляпка улетает.
			local tool = if k:has("trunk") then "trunk" else "nose"
			local goal = c - toward * (if k.s == "toxic_angler" then 3.2 else 1.2) + V3(0, if k.s == "toxic_angler" then 6.6 else 5.2, 0)
			local x, z = Acts.stand(k, tool, goal, 0, 5.5, 0.88)
			local a = Acts.walk(k, t, x, z, 1, 0.9, 0)
			local hit = a + 0.95
			breath(a + 0.12, a + 0.65, hit, 1)
			body.lean(a + 0.02, toward, 0.1, 7, 3)
			k:touch(tool, a - 0.45, a, hit + 0.02, hit + 0.3, function(now: number): Vector3
				local far = ease((now - a) / 0.15) -- ткнулся в шляпку и нюхает уже над ней
				return goal + V3(0.045 * k.h * sin(5 * (now - a)), 0.12 * sin(17 * now) + 0.55, 0) * far
			end, 0.85)
			k:pose(a, a + 0.25, hit - 0.1, hit, { tilt = 0.25 * k.dir, ears = 0.5, tail = 0.3 })
			puff(hit, 1)
			k:pose(hit, hit + 0.08, hit + 0.3, hit + 0.6, { ears = 0.9, neck = 0.2, flash = 0.7, slide = 0.03 })
			k:look(hit, "", 0)
			local boom = Acts.sneeze(k, hit + 0.35, 2)
			k:snow(boom + 0.03, c - toward * 2.5, 2.6, 1.6)
			body.lean(boom + 0.02, toward, 0.62, 9, 2.4)
			body.press(boom + 0.02, boom + 0.12, 0.2, 0.05)
			table.insert(flies, { at = boom + 0.04, time = 0.95, turns = 2, axis = own:VectorToObjectSpace(V3(1, 0, 0)) })
			k:cue(boom + 0.05, "toss", 1)
			k:cue(boom + 0.99, "chomp", 0.8)
			k:snow(boom + 0.99, c + V3(0, 0.2, 0), 2.2, 0.5)
			body.press(boom + 0.99, boom + 1.04, 0.22, 0.05)
			if k.s == "astral_leviathan" then -- хвост при чихе хлещет вниз: поджат выше снега
				k:pose(boom, boom + 0.12, boom + 0.3, boom + 0.75, { pitch = -0.2, tail = -0.3, lift = 0.03 })
			end
			local _ = Acts.recoil(k, boom + 0.03, 1.2 + 0.13 * k.h + (if k.s == "toxic_angler" then 2 else 0)) -- отдача уносит морду с дороги шляпки
			-- Проводил шляпку глазами вверх и вниз.
			k:pose(boom + 0.4, boom + 0.6, boom + 0.68, boom + 1.05, { neck = 0.3, head = 0.12, ears = 0.6, tilt = 0.12 * k.dir })
			k:pose(boom + 1.05, boom + 1.12, boom + 1.16, boom + 1.45, { neck = -0.1, ears = -0.4, shut = 1 })
			k:look(boom + 1.1, "thing", 1)
			k:finish(boom + 1.5)
			return Bow.done(k)
		end
		if k.s == "candy_baku" then
			-- Пожиратель снов: ткнул в щёку, гриб пыхнул, а он втянул облачко хоботом. Раздулся, терпит, чихнул розовым.
			local goal = c - toward * 2.5 + V3(0, 2.7, 0)
			local x, z = Acts.stand(k, "trunk", goal, 0, 5.5, 0.86)
			local a = Acts.walk(k, t, x, z, 1, 0.9, 0)
			local hit = a + 0.95
			for i, p in { a + 0.05, a + 0.38 } do -- тычет хоботом: раз, два
				body.lean(p, toward, 0.07 * i, 12, 5)
				k:cue(p, "toss", 0.3)
			end
			breath(a + 0.3, hit - 0.08, hit, 1)
			puff(hit, 1.1)
			local sip = hit + 0.95
			k:touch("trunk", a - 0.45, a, sip, sip + 0.35, function(now: number): Vector3
				if now < hit then
					return goal - toward * 0.8 * abs(sin(9.5 * (now - a))) * (1 - ease((now - hit + 0.3) / 0.2))
				end
				local u = now - hit -- водит хоботом по облачку и всасывает
				return goal - toward * (1 + 0.5 * ease(u / 0.3)) + V3(0.9 * sin(7 * u), 0.7 + 0.5 * sin(9 * u), 0) * ease(u / 0.2)
			end, 0.85)
			for i = 0, 4 do -- клубы тянутся к хоботу и тают в нём
				local p = hit + 0.2 + 0.14 * i
				Touch.burst(k, p, function(): Vector3
					return k:now("trunk") + V3(0.6 * sin(5 * i), 0.4, 0) + toward * 0.9
				end, "mist", 2, 0.8)
			end
			k:look(hit, "", 0)
			-- Глоток за глотком круглеет: грудь вперёд, щёки, загривок; потом балансирует на цыпочках.
			for i = 0, 2 do
				local p = hit + 0.2 + 0.25 * i
				k:pose(p, p + 0.12, p + 0.14, p + 0.28, { neck = 0.1, pitch = 0.04, chest = 0.08, ears = 0.6 })
			end
			local full = sip + 0.75
			k:pose(hit + 0.15, sip, full, full + 0.2, { chest = 0.2, pitch = 0.09, lift = 0.03, neck = 0.14, spread = 0.8, shut = 0.5, tail = 0.6, arms = 0.4 })
			k:curve(sip - 0.1, full + 0.1, "roll", function(now: number): number
				return 0.09 * sin(8 * (now - sip)) * hill(now, sip - 0.1, sip + 0.1, full - 0.1, full + 0.1)
			end)
			k:curve(sip, full + 0.3, "tilt", function(now: number): number
				return 0.06 * sin(33 * now) * ease((now - sip) / 0.7) * hill(now, sip, sip + 0.1, full, full + 0.3)
			end)
			local boom = Acts.sneeze(k, full - 0.35, 1.5)
			for i, q in { { "mist", 7, 1.1 }, { "spore", 3, 0.7 }, { "spore", 3, 1.2 }, { "spore", 2, 1.7 } } do
				Touch.burst(k, boom + 0.03 * i, function(): Vector3
					return k:now("trunk") + toward * (0.3 * i)
				end, q[1], q[2], q[3])
			end
			body.lean(boom + 0.05, toward, 0.36, 10, 2.8)
			table.insert(flies, { at = boom + 0.07, time = 0.62, turns = 1, axis = own:VectorToObjectSpace(V3(1, 0, 0)) })
			k:cue(boom + 0.69, "chomp", 0.6)
			local stop = Acts.recoil(k, boom + 0.05, 1.8)
			k:pose(boom + 0.4, boom + 0.55, boom + 0.75, boom + 1.1, { ears = 0.8, tilt = 0.3 * k.dir, flash = 0.5 })
			k:look(boom + 0.4, "thing", 0.9)
			k:finish(max(stop + 0.35, boom + 0.85))
			return Bow.done(k)
		end
		-- Щупальца по очереди тычут в щёки: слева, справа, а он только морщится.
		if k.s == "candy_kraken" then
			local x, z = Acts.stand(k, "tentAL", c - toward * 2.4 + V3(0, 2.6, 0), 0, 5.5, 0.84)
			local a = Acts.walk(k, t, x, z, 1, 0.9, 0) + 0.15
			for i = 0, 3 do
				local side = if i % 2 == 0 then -1 else 1
				local p = a + 0.42 * i
				local cheek = c + V3(2.3 * side, 2.2, 0) - toward * 1.3
				k:touch(if side < 0 then "tentAL" else "tentAR", p - 0.32, p, p + 0.05, p + 0.36, function(now: number): Vector3
					local far = if now < p then ease((p - now) / 0.16) else ease((now - p) / 0.3)
					return cheek + V3(1.3 * side, 0.9, 0) * far - toward * 1.1 * far
				end, 0.95)
				body.lean(p, V3(-side, 0, 0), 0.08 + 0.03 * i, 12, 4)
				k:cue(p, "peck", 0.35)
				k:pose(p - 0.2, p - 0.02, p + 0.05, p + 0.3, { tilt = -0.2 * side, roll = 0.05 * side, chestY = -0.1 * side })
			end
			breath(a + 0.2, a + 1.3, a + 1.65, 0.8)
			t = a + 1.35
		end
		-- Обычный: стукнул по шляпке, чем умеет.
		local high = clamp(k:tip("nose").Y * 0.7, 2.9, 4.4)
		local goal = c - toward * ((if high < 3.4 then 2.75 else 2.75 - 0.5 * (high - 3.4)) - 0.2) + V3(0, high, 0)
		local first = #k.stops
		local on, how = Acts.strike(k, t, goal, 0, 5.5, 0.7)
		if k.s == "yeti_king" then -- второй кулак широкий: стоит дальше, чтобы не упереться им в ножку гриба
			for i = first + 1, #k.stops do
				k.stops[i][3] += 1.15
			end
		elseif k.s == "toxic_angler" then -- челюсть торчит вперёд лба: после удара отплыл
			local s = k:last()
			k:wait(on + 0.12)
			k:glide(on + 0.5, s[2], s.y or 0, s[3] + 1.3, s.yaw)
		end
		body.lean(on, toward, if how == "ram" or how == "dash" then 0.34 else 0.2, 13, 3)
		body.press(on, on + 0.03, 0.14, 0.04)
		k:cue(on, "toss", 0.5)
		local s = if how == "kick" then on + 0.3 else on + 0.1
		-- Гриб качнулся, зажмурился и набирает воздух. Зверь наклонил голову: что это он?
		local hit = max(on + 0.95, s + 0.8)
		breath(on + 0.28, hit - 0.12, hit, 1)
		k:look(on + 0.1, "thing", 0.9)
		k:pose(on + 0.35, on + 0.6, hit - 0.05, hit + 0.03, { tilt = 0.32 * k.dir, ears = 0.6, neck = -0.06, slide = -0.02 })
		puff(hit, 1.1)
		if k.temper == "brave" or k.temper == "playful" then
			Acts.blown(k, hit + 0.05, hit + 0.5, 0.9)
			local _ = Acts.recoil(k, hit + 0.05, 0.6 + 0.05 * k.h)
		else
			local _ = Acts.startle(k, hit + 0.04, 0.8)
		end
		if k.s == "astral_leviathan" then -- при отскоке хвост хлещет вниз: поджат выше снега
			k:pose(hit + 0.05, hit + 0.17, hit + 0.35, hit + 0.75, { pitch = -0.2, tail = -0.3 })
		end
		local start = hit + 0.75
		local boom = Acts.sneeze(k, start, 1.1)
		k:look(boom + 0.35, "thing", 0.9)
		if k.joke or k.temper == "naughty" then -- гриб от чиха сам чихнул, шляпка подлетела
			breath(boom + 0.12, boom + 0.42, boom + 0.5, 0.8)
			puff(boom + 0.5, 0.7)
			table.insert(flies, { at = boom + 0.5, time = 0.62, turns = 1, axis = own:VectorToObjectSpace(V3(1, 0, 0)) })
			k:cue(boom + 0.5, "sneeze", 0.5)
			k:pose(boom + 0.5, boom + 0.6, boom + 0.95, boom + 1.2, { ears = 0.9, neck = 0.12, flash = 0.5 })
			k:finish(boom + clamp(k.long - boom - 1.4, 0.6, 1.2))
			return Bow.done(k)
		end
		body.lean(boom + 0.03, toward, 0.12, 12, 4)
		k:finish(boom + 0.45)
		return Bow.done(k)
	end),
}
