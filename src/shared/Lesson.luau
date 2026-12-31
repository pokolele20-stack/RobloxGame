--!strict
-- Обучение препятствиям: какие бывают уроки, где на трассе встанет следующий и как его правильно проехать.
-- Чистый Luau: по нему Sim решает, что первый удар прощён, и сервер решает то же самое. Рисует дорожку src/client/Teach.luau.
local Balance = require(script.Parent.Balance)
local Hills = require(script.Parent.Hills)
local Pieces = require(script.Parent.Pieces)
local Strike = require(script.Parent.Strike)
local Track = require(script.Parent.Track)
local Zones = require(script.Parent.Zones)

local L = {}
local LANE = Balance.LANE
L.SHOWS = 2 -- столько показов, и урок окончен, даже если игрок так и не справился
L.LEAD = 2.8 -- за сколько секунд до препятствия урок начинается
L.AHEAD = 1600 -- на столько вперёд уроки расставляются: соседей там убирают раньше, чем их построит TrackView
local BEFORE, AFTER = L.LEAD, 0.9 -- сколько секунд пустой дороги до урока и после него
-- Большие препятствия миров (Pieces.OF) и их уроки.
L.OF = { ball = "ball", thin = "thin", fall = "fall", roots = "roots", beam = "beam", glass = "crack", pit = "pit", column = "column", jelly = "jelly", wheel = "wheel", sink = "slab", flame = "flame", caps = "cap", vine = "vine", portal = "portal", float = "float" } :: { [string]: string }
L.IDS = { "steer", "duck", "ramp", "hill", "giant", "ball", "thin", "fall", "roots", "beam", "crack", "pit", "column", "jelly", "wheel", "slab", "flame", "cap", "vine", "portal", "float" }
-- Подсказки без правил: только картинка и клавиша (Teach.tip). aim: пассажир учится кидать.
L.TIPS = { "mark", "egg", "swap", "pan", "tow", "trip", "fork", "turn", "pull" }

export type Plan = { id: string, from: number, to: number }
-- Урок в заезде. first: первый показ, удар прощается. hit: задел. void: проехал неуязвимым, такой показ не считается.
export type Lesson = { id: string, from: number, to: number, first: boolean, hit: boolean, void: boolean }
-- Что сделать саням в точке d: lane это перейти на полосу, act это jump, duck или то, что случится само: pull, bounce, ramp, warp.
export type Step = { d: number, lane: number?, act: string?, item: Track.Item? }

-- Чего игрок ещё не знает: урок → сколько раз его уже показали. settings: прежние карточки обучения (l_*), их прохождение засчитано.
function L.left(learned: { [string]: number }, settings: { [string]: boolean }): { [string]: number }
	local out = {}
	for _, id in L.IDS do
		local n = learned[id] or (if settings["l_" .. id] then L.SHOWS else 0)
		if n < L.SHOWS then
			out[id] = n
		end
	end
	return out
end
-- Кто ездил раньше уроков: всё, что лежит ближе его рекорда, он уже проезжал.
function L.passed(best: number): { [string]: number }
	local out = {}
	for zone, kinds in Pieces.OF do
		if best > Zones.list[zone].start + 3000 then
			for _, which in kinds do
				out[L.OF[which]] = L.SHOWS
			end
		end
	end
	if best > 3000 then
		out.steer, out.duck, out.ramp, out.giant = L.SHOWS, L.SHOWS, L.SHOWS, L.SHOWS
	end
	if best > Hills.list[1].foot + 200 then
		out.hill = L.SHOWS
	end
	return out
end

-- Урок, который начинается в этом куске трассы. has: нужен ли такой, last: раньше этого места дорога занята прошлым.
function L.find(seed: number, index: number, stop: number?, has: (string) -> boolean, last: number): Plan?
	local from = index * Track.CHUNK
	local pace = Balance.paceAt(from)
	local plan: Plan? = nil
	local piece = Track.piece(seed, index)
	local hill = Hills.over(from, from + Track.CHUNK)
	if piece then
		if has(L.OF[piece.which]) then
			plan = { id = L.OF[piece.which], from = piece.from, to = piece.to }
		end
	elseif hill and hill.a >= from and hill.a < from + Track.CHUNK and has("hill") then
		plan = { id = "hill", from = hill.a, to = hill.land }
	elseif has("steer") or has("duck") or has("ramp") then
		for _, item in Track.chunk(seed, index, false, stop) do
			local id = if item.kind == "block" then "steer" elseif item.kind == "bar" then "duck" elseif item.kind == "ramp" and not item.model then "ramp" else nil
			if id and has(id) then
				local to = item.d + (if id == "ramp" then 58 else 0)
				local a, b = item.d - pace * BEFORE, to + pace * AFTER
				if a > last and L.alone(seed, a, b, id) then
					plan = { id = id, from = item.d, to = to }
					break
				end
			end
		end
	end
	if not plan or plan.from - pace * L.LEAD < last or stop and plan.to > stop - 100 then
		return nil
	end
	return plan
end
-- Рядом с обычным препятствием нет ни большого, ни великана, ни горки, ни ворот, ни дикого зверя, ни чужой пропасти.
function L.alone(seed: number, a: number, b: number, id: string): boolean
	for index = math.max(0, a // Track.CHUNK - 2), b // Track.CHUNK do
		local piece = Track.piece(seed, index)
		if piece and piece.from < b and piece.to > a then
			return false
		end
		for _, item in Track.chunk(seed, index) do
			if item.kind == "gap" and id ~= "ramp" and item.d - 18 < b and item.d + (item.move :: number) > a then
				return false
			end
		end
	end
	for _, w in Track.wildOf(seed) do
		if w.pet ~= "" and b > w.d - 100 and a < w.d + Balance.paceAt(w.d) * 8 then
			return false
		end
	end
	for _, z in Zones.list do
		if z.start > 0 and b > z.start - 100 and a < z.start + 100 then
			return false
		end
	end
	return not Track.giantAt(Track.giantsOf(seed), a, b) and not Hills.over(a, b) and not Track.forkOver(seed, a, b) and not Track.turnOver(seed, a, b)
end
-- Сколько дороги вокруг урока освобождается от соседей. Горка и так пустая.
function L.room(plan: Plan): (number, number)
	local pace = Balance.paceAt(plan.from)
	return plan.from - pace * BEFORE, plan.to + pace * AFTER
end

-- Верный проезд. items: предметы урока, lane: полоса сейчас, d и v: где сани и как быстро едут, giant: удар великана, если урок о нём.
local BY = 0.5 -- на полосе надо быть через столько секунд после рывка
local EARLY = 1.9 -- первый поворот урока заранее: дорога до него пустая, и дорожка гнётся сразу, как появилась
local GAP = 0.54 -- два рывка подряд ближе этого выбросили бы друга за борт (Sim.SWERVE)
L.JUMP, L.DUCK = 0.42, 0.35 -- за сколько секунд до препятствия прыгать и пригибаться
function L.route(id: string, items: { Track.Item }, lane: number, d: number, v: number, giant: Strike.Live?): { Step }
	local steps: { Step } = {}
	local now, after = lane, d
	local function step(at: number, to: number?, act: string?, item: Track.Item?)
		table.insert(steps, { d = at, lane = to, act = act, item = item })
		now = to or now
	end
	local function go(to: number, by: number)
		local n = math.abs(to - now)
		local lead = if #steps == 0 then EARLY else BY
		for i = 1, n do
			step(math.max(by - v * (lead + GAP * (n - i)), after), now + math.sign(to - now))
			after = steps[#steps].d + v * GAP
		end
	end
	local function near(free: (number) -> boolean): number
		for _, off in { 0, 1, -1, 2, -2 } do
			if math.abs(now + off) <= 1 and free(now + off) then
				return now + off
			end
		end
		return now
	end
	local function only(kind: string, model: string?): { Track.Item }
		local out = {}
		for _, item in items do
			if item.kind == kind and (not model or item.model == model) and item.d + (if kind == "thin" then item.move :: number else 0) > d - 8 then
				table.insert(out, item)
			end
		end
		table.sort(out, function(a: Track.Item, b: Track.Item)
			return a.d < b.d
		end)
		return out
	end
	-- Полоса, на которой в этих предметах ничего нет.
	local function free(list: { Track.Item }, from: number, to: number): (number) -> boolean
		return function(at: number): boolean
			for _, item in list do
				if item.d > from and item.d < to and math.abs(item.x - at * LANE) < 9 then
					return false
				end
			end
			return true
		end
	end
	local function lanes(list: { Track.Item }) -- по ряду за раз
		local i = 1
		while list[i] do
			local at = list[i].d
			go(near(free(list, at - 6, at + 6)), at)
			after = math.max(after, at + 8)
			while list[i] and list[i].d < at + 6 do
				i += 1
			end
		end
	end

	if id == "steer" then
		lanes(only("block"))
	elseif id == "ball" or id == "column" then
		local list = only(id)
		if list[1] then
			go(near(free(list, 0, math.huge)), list[1].d)
		end
	elseif id == "vine" then
		lanes(only("vine"))
	elseif id == "thin" then
		-- Крепкая полоса одна, глыбу на ней перепрыгивают.
		for _, rock in only("block") do
			go(math.round(rock.x / LANE), rock.d - v * 0.6)
			step(rock.d - v * L.JUMP, nil, "jump")
		end
	elseif id == "fall" then
		for _, tree in only("fall") do
			if now * (tree.phase :: number) < 0 then
				go(0, tree.d - v * 0.2)
			end
			step(tree.d - v * L.JUMP, nil, "jump")
		end
	elseif id == "roots" or id == "beam" or id == "duck" then
		for _, item in items do
			if item.kind == "log" then
				step(item.d - v * L.JUMP, nil, "jump")
			elseif item.kind == "bar" then
				step(item.d - v * L.DUCK, nil, "duck", item)
			end
		end
	elseif id == "crack" then
		for _, item in only("crack") do
			go(math.round(item.x / LANE), item.d)
			after = math.max(after, item.d + 8)
		end
	elseif id == "pit" then
		for _, item in only("pit") do
			local from = item.d - (item.move :: number)
			local side = if now ~= 0 then now else 1
			if now ~= 0 and d < from then
				step(from, 0, "pull")
			end
			if now == 0 then
				step(math.max(item.d - v * 0.38, d), side)
			end
		end
	elseif id == "jelly" then
		for _, item in only("bounce") do
			go(math.round(item.x / LANE), item.d)
			step(item.d, nil, "bounce")
		end
	elseif id == "wheel" then
		for _, item in only("wheel") do
			go(near(function(at)
				return at ~= 0
			end), item.d - Pieces.ARM)
			step(item.d - 19 - v * 0.16, nil, "jump")
		end
	elseif id == "slab" then
		-- Плита держит 0,76 с: полосу меняют раньше.
		local list = only("thin")
		local last = list[#list]
		local at = if last then math.max(list[1].d + v * 0.33, list[1].d) else 0
		while last and at < d do
			at += v * GAP
		end
		while last and at < last.d + (last.move :: number) - v * 0.3 do
			step(at, if now == 0 then 1 else 0)
			at += v * GAP
		end
	elseif id == "flame" then
		for _, item in only("flame") do
			if item.phase == 99 then
				go(math.round(item.x / LANE), item.d)
				after = math.max(after, item.d + 8)
			end
		end
	elseif id == "cap" then
		for _, item in only("cap") do
			go(math.round(item.x / LANE), item.d)
		end
	elseif id == "portal" then
		for _, item in only("portal", "good") do
			go(math.round(item.x / LANE), item.d)
			step(item.d, math.round((item.move :: number) / LANE), "warp")
		end
		if #steps == 0 then
			lanes(only("block"))
		end
	elseif id == "float" or id == "ramp" then
		for _, item in only("ramp") do
			step(item.d, nil, id, item)
		end
		if id == "float" then -- в невесомости дорожка идёт по монетам
			for _, coin in only("coin") do
				if coin.y > 5 and math.round(coin.x / LANE) ~= now then
					step(coin.d - v * 0.2, math.round(coin.x / LANE))
				end
			end
		end
	elseif id == "giant" and giant then
		if giant.how == "wind" then
			go(1, d) -- ветер сдувает влево: держаться правее
		elseif giant.how ~= "steer" then
			local blow = giant.blows[#giant.blows] -- волна бежит навстречу: прыгать там, где с ней встретимся
			local wait = ((blow.a + blow.b) / 2 + (blow.at - giant.t) * blow.run - d) / (v + blow.run)
			if wait > 0 then
				step(d + v * (wait - (if giant.how == "duck" then L.DUCK else L.JUMP)), nil, giant.how)
			end
		else
			local spot = Strike.free(giant, now * LANE, 0.5)
			if spot then
				go(math.round(spot / LANE), d)
			end
		end
	end
	return steps
end

-- Дорожка по ходу урока. Пересчитывается, только когда сани едут не так, как было задумано: сменили ход или полосу по-своему.
export type Guide = { steps: { Step }, lane: number, v: number, id: string }
type Sled = { d: number, v: number, lane: number, air: boolean, low: boolean, giant: Strike.Live? }
function L.guide(l: { id: string }, items: { Track.Item }, s: Sled, old: Guide?): Guide
	if old and old.id == l.id then
		local steps = old.steps
		while steps[1] and s.d >= steps[1].d do
			old.lane = (table.remove(steps, 1) :: Step).lane or old.lane
		end
		if steps[1] and steps[1].lane == s.lane and s.lane ~= old.lane then
			old.lane = s.lane -- повернул раньше, чем показано
			table.remove(steps, 1)
		end
		if s.air or s.low or l.id ~= "giant" and s.lane == old.lane and math.abs(s.v - old.v) < old.v * 0.04 then
			return old
		end
	end
	return { steps = L.route(l.id, items, s.lane, s.d, s.v, s.giant), lane = s.lane, v = s.v, id = l.id }
end
-- Предметы урока. chunk: откуда брать куски, у Sim они уже разбужены.
function L.items(l: Plan, chunk: (number) -> { Track.Item }): { Track.Item }
	local out = {}
	for index = math.max(0, (l.from - 60) // Track.CHUNK), (l.to + 60) // Track.CHUNK do
		for _, item in chunk(index) do
			if item.d > l.from - 8 and item.d < l.to + 8 then
				table.insert(out, item)
			end
		end
	end
	return out
end

return L
