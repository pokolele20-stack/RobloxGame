-- Ездок для проверок гонки: видит дорогу как человек и ошибается как человек. Чистый файл: его берут и tools/test/duel.luau, и облачные проверки (строка --RACER).
-- react 0 и err 0: безошибочный, им проверяется, что трасса проходима. react: сколько секунд нужно, чтобы разобрать один ряд и решить, err: доля неверных решений, когда времени хватает.
-- Рядов в секунду больше, чем он успевает разобрать: ошибок прибавляется.
-- Ряды разбираются по одному, рука дрожит тем сильнее, чем медленнее реакция. Быстрый тянет до последнего мига, медленный отворачивает заранее.
return function(Sim)
	local LANE, LOOK = 18, 2.2
	local HARD = { block = true, roller = true, bar = true }
	local Racer = {}
	-- rand: откуда брать случай, 0..1.
	function Racer.new(react, err, rand)
		return { react = react, err = err, rand = rand, care = 3.8 + rand(), free = 0, last = 0, plans = {}, reading = nil, ramp = 0, edge = nil }
	end
	local function gauss(b)
		return math.sqrt(-2 * math.log(math.max(1e-9, b.rand()))) * math.cos(6.2831853 * b.rand())
	end
	local function after(s, d) -- ближайший ряд дальше d
		local first
		for index = math.max(0, math.floor(d / 200)), math.floor((s.d + s.v * LOOK) / 200) do
			for _, it in Sim.chunk(s, index) do
				if HARD[it.kind] and it.d > d + 7 and it.d < s.d + s.v * LOOK and (not first or it.d < first) then first = it.d end
			end
		end
		return first
	end
	local function items(s, d)
		local out = {}
		for index = math.floor((d - 7) / 200), math.floor((d + 7) / 200) do
			for _, it in if index >= 0 then Sim.chunk(s, index) else {} do
				if HARD[it.kind] and math.abs(it.d - d) < 7 then table.insert(out, it) end
			end
		end
		return out
	end
	-- Что делать с рядом: полоса и прыжок или пригнуться.
	local function decide(b, s, d, from, gap, sure)
		local wait, best, cost, act = (d - s.d) / math.max(s.v, 30), nil, 1e9, nil
		local row = items(s, d)
		for _, it in row do
			if it.kind == "bar" then act = "duck" end
		end
		if not act then
			for lane = -1, 1 do
				local open = true
				for _, it in row do
					for k = -1, if b.react == 0 then 1 else -1 do -- безошибочный знает, где каток будет всё время, пока мимо него едут
						local at = s.t + wait + (if b.react == 0 then k * 0.07 else 0)
						if math.abs(Sim.itemX(it, at) - lane * LANE) < it.r + 2.2 + 0.4 then open = false end
					end
				end
				local far = math.abs(lane - from) + b.rand() * 0.2
				if b.react == 0 then -- безошибочный берёт полосу, где просторнее
					for _, it in row do
						far += math.max(0, 14 - math.abs(Sim.itemX(it, s.t + wait) - lane * LANE)) * 0.6
					end
				end
				if open and far < cost then best, cost = lane, far end
			end
			if not best then act = "jump" end
			-- Безошибочный через каток, который вот-вот сменит сторону, прыгает: он ниже прыжка.
			if best and b.react == 0 and wait > 0.3 then
				for _, it in row do
					if it.kind == "roller" and math.abs(Sim.itemX(it, s.t + wait) - best * LANE) < it.r + b.care then act, best = "jump", nil break end
				end
			end
		end
		if not sure and b.rand() < b.err + 0.4 * math.clamp((b.react + 0.25) / gap - 0.65, 0, 1) * math.min(1, b.react * 9) then -- ошибся: не та полоса или руки не дошли
			if act then act = nil else best = math.floor(b.rand() * 3) - 1 end
		end
		local moving = false
		for _, it in row do moving = moving or it.kind == "roller" end
		return { d = d, lane = best, act = act, moving = moving }
	end
	function Racer.input(b, s)
		local input = { steer = 0, jump = false, duck = false, nitro = false }
		local plans = b.plans
		while plans[1] and s.d > plans[1].d + 5 do table.remove(plans, 1) end
		-- Читает следующий ряд, пока едет к этому. В уме держит не больше двух.
		if not b.reading and #plans < 2 then
			local d = after(s, math.max(b.last, s.d - 4))
			if d then b.reading, b.free = d, s.t + b.react * (0.75 + 0.5 * b.rand()) end
		elseif b.reading and s.t >= b.free then
			local d, gap = b.reading, (b.reading - math.max(b.last, s.d)) / math.max(s.v, 30)
			b.reading = nil
			b.last = d
			if d > s.d then
				local from = if plans[#plans] and plans[#plans].lane then plans[#plans].lane else s.lane
				local plan = decide(b, s, d, from, gap)
				local slow = b.react
				plan.go = if plan.act == "jump" then 0.31 + slow * 0.22 + gauss(b) * slow * 0.22 elseif plan.act == "duck" then 0.2 + slow * 0.4 + gauss(b) * slow * 0.25 else 0.22 + slow * 1.1 + gauss(b) * slow * 0.25
				if slow == 0 and plan.lane then plan.go = 9 end
				table.insert(plans, plan)
			end
		end
		-- Каток уже близко: ещё раз смотрит, где он будет.
		local first = plans[1]
		if first and first.moving and not first.done and (first.d - s.d) / math.max(s.v, 30) < (if b.react == 0 then 0.55 else 0.34 + b.react) and (b.react == 0 and (first.d - s.d) / math.max(s.v, 30) > 0.3 or not first.again) then
			local new = decide(b, s, first.d, s.lane, 1, true)
			first.again, first.lane, first.act = true, new.lane, new.act
			first.go = if new.act then 0.31 + b.react * 0.22 else 9
		end
		for i, plan in plans do
			local wait = (plan.d - s.d) / math.max(s.v, 30)
			if plan.act then
				if plan.act == "jump" and s.air and not s.fly and i == 1 and wait < 0.8 and wait > plan.go and not plan.down then
					input.duck, plan.down = true, true -- следующий прыжок рядом: вниз раньше времени
				elseif not plan.done and wait <= plan.go and not (plan.act == "jump" and s.air) then
					plan.done = true
					input.jump, input.duck = plan.act == "jump", plan.act == "duck"
				end
			elseif plan.lane and i == 1 and s.lane ~= plan.lane and wait <= plan.go + 0.13 * math.max(0, math.abs(plan.lane - s.lane) - 1) and s.t - (b.turned or -9) > 0.05 then
				input.steer, b.turned = math.sign(plan.lane - s.lane), s.t
			end
		end
		-- Трамплин: быстрый прыгает с самого края, рывок в полёте.
		local sharp = b.react < 0.25
		if sharp then
			for index = math.floor(s.d / 200), math.floor((s.d + s.v) / 200) do
				for _, it in Sim.chunk(s, index) do
					if it.kind == "ramp" and it.d > s.d and b.ramp ~= it.d and (it.d - s.d) / s.v < 0.2 + 0.05 * gauss(b) and not s.air then
						b.ramp, input.jump = it.d, true
					end
				end
			end
		end
		input.nitro = s.energy >= 0.95 or s.energy > 0.45 and s.fly and sharp
		return input
	end
	return Racer
end
