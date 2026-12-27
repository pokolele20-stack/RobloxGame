-- Смена мест на горке: два экрана и сервер за сетью с дрожью. Ленту пишет то один, то другой, и физика у всех троих обязана совпасть до бита.
-- Друг по дороге пропадает в любой миг: сани и лента остаются у того, кто есть. python3 tools/test/bundle.py tools/test/swaptape.luau && luau out/test.luau
local Balance, Sim, Track, Tape, PT, Hills, Zones = require("Balance"), require("Sim"), require("Track"), require("Tape"), require("PairTape"), require("Hills"), require("Zones")
local Foe = require("Foe")
Foe.EVERY = { 2, 5 } -- чаще, чем в игре: на 24 секунды должно хватить
local foes = 0
local swaps, runs, dry, late, lost, kept, waits = 0, 0, 0, 0, 0, 0, {}
local none = function() end
local function same(a, b, what)
	assert(a.d == b.d and a.x == b.x and a.coins == b.coins and a.lead == b.lead and a.hands == b.hands and a.foeId == b.foeId and a.aid == b.aid and a.t == b.t and a.caught == b.caught, `{what}: {a.d} и {b.d}, {a.t} и {b.t}, смен {a.hands} и {b.hands}`)
end

for n = 1, 72 do
	local rand = Track.rng(n * 977)
	local fps = { ({ 30, 60, 144, 240 })[n % 4 + 1], ({ 60, 30, 75, 144 })[(n // 4) % 4 + 1] }
	local home = 1 + n % 8
	local stats = Balance.runStats(Zones.list[home].need * 4 + 500, { runners = 10 }, Balance.sledList[1 + n % 8])
	local function new() local s = Sim.new(n * 91, stats, false, nil, home) s.d = Hills.list[home * 2 - 1].from - (if n % 3 == 0 then 1400 else 500) if n % 3 == 0 then Foe.begin(s) end return s end
	-- Кто из троих что знает. sides[i].write: пишет ленту сам, иначе проигрывает reel.
	local sides = { { s = new(), write = true, tape = Tape.new(), next = 0 }, { s = new(), write = false, reel = PT.new(), tape = Tape.new(), next = 0 } }
	local server = { s = new(), wheel = 1, next = 1, log = {} }
	local ping, shake = 0.03 + rand() * 0.17, (n % 3) * 0.06 -- дрожь
	local mail, clock = {}, 0
	local quitAt = if n % 2 == 0 then 0.5 + rand() * 9 else math.huge -- когда пропадает тот, кто не хозяин
	local freeze = if n % 6 == 5 then 2 + rand() * 4 else math.huge -- связь одного замирает на полсекунды
	local gone = nil
	local last = { 0, 0, 0, 0 } -- Roblox доставляет по порядку
	local function post(way, f)
		local at = clock + ping + rand() * shake + (if clock > freeze and clock < freeze + 0.5 then freeze + 0.5 - clock else 0)
		at = math.max(at, last[way] + 1e-6) last[way] = at -- по порядку
		table.insert(mail, { at, f })
	end
	local function deliver(i, part, b) -- сервер принял кусок от стороны i
		if server.wheel ~= i then return end
		assert(part == server.next, `сервер ждал {server.next}, пришёл {part}`)
		server.next += 1
		local hands = server.s.hands
		for k = 0, Tape.frames(b) - 1 do
			local dt, input = Tape.read(b, k)
			Tape.ride(server.s, dt, input)
			if server.s.hands ~= hands then assert(k == Tape.frames(b) - 1, "после смены в куске остались кадры") end
		end
		local d = Tape.place(b)
		assert(math.abs(d - server.s.d) < 1e-2 * math.max(1, d / 1e4), `место в куске {d}, у сервера {server.s.d}`)
		local other = 3 - i
		if gone ~= other then post(2 + other, function() PT.push(sides[other].reel, part, b) end) end
		if server.s.hands ~= hands then
			if gone ~= other then server.wheel = other end
			swaps += 1
		end
	end
	local function send(i)
		local me = sides[i]
		local part, b = Tape.cut(me.tape, me.s)
		post(i, function() deliver(i, part, b) end)
	end
	local asked = {}
	local function vanish(i)
		gone = i
		post(i, function() -- сервер узнал: руль у того, кто остался
			local stay = 3 - i
			if server.wheel == i then
				server.wheel = stay
				local part = server.next
				post(2 + stay, function() local me = sides[stay] me.alone = true if not me.write then me.take = part PT.drop(me.reel, part) end end)
			else post(2 + stay, function() sides[stay].alone = true end) end
		end)
	end
	local over = if n % 3 == 0 then 38 else 24 -- смена не должна прийтись на самый конец
	while clock < over do
		clock += 1 / 480
		if clock > quitAt and not gone then vanish(if n % 4 == 0 then 2 else 1) end
		table.sort(mail, function(p, q) return p[1] < q[1] end)
		while mail[1] and mail[1][1] <= clock do table.remove(mail, 1)[2]() end
		for i, me in sides do
			if gone == i or clock < me.next then continue end
			me.next += 1 / fps[i]
			local dt, s = 1 / fps[i], me.s
			if s.caught or s.done then continue end
			local hill = Hills.at(s.d)
			if me.write and not me.film then
				local input = { steer = Sim.toward(s, 18 * math.sin(clock * 1.7 + n)), jump = rand() < 0.4 / fps[i], nitro = s.energy > 0.8 }
				-- Второй согласен, когда сам уже на горке, а право вписать обмен приходит от сервера.
				if hill and not asked[hill.id] and not me.alone then asked[hill.id] = true post(2 + i, function() me.deal = hill.id end) end
				if hill and me.deal == hill.id and Sim.canSwap(s) then input.swap, me.deal = 1, nil end
				if me.regain then input.swap, me.regain = 2, nil end
				if s.foe and s.foe.t > Foe.HIT and Foe.open(s.foe) and n % 2 == 1 then input.help = Foe.FACE end
				local before = s.foe
				local hands = s.hands
				local long, eaten = Tape.write(me.tape, dt, dt, input)
				Tape.ride(s, long, eaten)
				assert(not (s.foe and s.swap), "глыба и смена мест вместе")
				if s.foe and not before then foes += 1 end
				if s.swap and Hills.flying(s.d) and not me.alone then
					send(i)
					local part, b = PT.flight(me.tape, s)
					post(i, function() deliver(i, part, b) end)
					me.reel, me.film = PT.new(), true
					me.reel.part = part
					PT.push(me.reel, part, b)
				elseif Tape.full(me.tape, true) or s.hands ~= hands or s.caught or s.done then send(i) end
			else
				local hands = s.hands
				if s.swap and Hills.flying(s.d) then me.film = true end
				local hill = Hills.at(s.d) or Hills.list[1]
				local rate = if me.film then PT.tempo((s.d - hill.lip) / (hill.land - hill.lip), me.write, PT.left(me.reel), hill.land - hill.lip, s.v) else 1
				PT.step(me.reel, s, dt * rate, none, me.film ~= nil)
				if me.film and s.hands ~= hands then
					me.film = nil
					if me.write then -- отдал поводья
						me.write = false
						me.reel.since = 0
						if me.alone then me.take = PT.part(me.reel) end
						me.dry = clock + 1.5
						if PT.left(me.reel) < 0.05 then dry += 1 end
					elseif not me.take then -- поймал поводья
						PT.rest(me.reel, s)
						me.write, me.tape = true, Tape.new()
						me.tape.part = PT.part(me.reel)
						me.deal = nil
					end
				end
				if me.take and not me.write and PT.part(me.reel) >= me.take then
					PT.rest(me.reel, s)
					me.write, me.film, me.regain, me.tape = true, nil, true, Tape.new()
					me.tape.part = me.take
					me.take = nil
					kept += 1
				end
				if not me.write and not gone and not me.film then late = math.max(late, server.s.t - s.t) end
			end
		end
	end
	for _, me in sides do if me.write and me.tape.n > 0 and sides[gone or 0] ~= me then
		local i = table.find(sides, me) send(i)
	end end
	table.sort(mail, function(p, q) return p[1] < q[1] end)
	while mail[1] do table.sort(mail, function(p, q) return p[1] < q[1] end) table.remove(mail, 1)[2]() end
	for i, me in sides do
		if gone == i then continue end
		if not me.write then
			for _ = 1, 4000 do local h = me.s.hands PT.step(me.reel, me.s, 1 / 60, none) if me.s.caught or me.s.done then break end end
			PT.rest(me.reel, me.s)
		end
		same(server.s, me.s, `заезд {n}, сторона {i}, пропал {gone}, пинг {ping}`)
	end
	if gone then lost += 1 assert(server.s.t > 12 or server.s.caught or server.s.done, `заезд {n} встал: {server.s.t}`) end
	runs += 1
end
print(`заездов {runs}, смен руля {swaps}, глыб {foes}, с пропавшим другом {lost}, поводья подхвачены {kept}, после посадки не было запаса {dry} раз, отставание до {math.floor(late * 100) / 100} с`)
assert(swaps > 30 and kept > 5 and foes > 8, "мало случаев")
