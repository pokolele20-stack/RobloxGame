--!nonstrict
-- Фонарь на крюке: лампа качается, гаснет и вспыхивает. Кто с ним как: кошки ловят зайчика, копытные провожают лампу головой, тяжёлые задувают, птицы перестукиваются, рукастые щёлкают.

local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp, abs = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp, math.abs
local ease, hill = Kit.ease, Kit.hill
local HOOK = V3(0, 10.2, -0.14) -- на чём висит лампа (оси вещи)
local GLASS = V3(0, 7.75, -0.14) -- середина стекла
local W0 = 4.2 -- сколько раз качается

type Life = { ride: ((number) -> CFrame?)?, hits: { { any } }, off: { { number } }?, flash: { number }?, twirl: { number }?, shy: { number }?, done: number? }
-- Лампа живая. hits { секунда, сила, куда (оси сцены)? }: качнули; off { с, по }: не горит; flash: вспышки; twirl { с, по, оборотов }: крутится на крюке; shy { с, по }: дрожит от страха.
-- Возвращает, где сейчас точка лампы, данная в осях вещи.
local function alive(k: any, b: any, o: Life): (number, Vector3?) -> Vector3
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local first = o.hits[1][1]
	local function side(q: { any }): Vector3 -- сзади столб: туда лампе качаться некуда, уходит вбок
		local d = (k.thing:VectorToObjectSpace(q[3] or away) * V3(1, 0, 1)).Unit
		return if d.Z > 0.25 then V3(if d.X >= 0 then 1 else -1, 0, 0) else d
	end
	local ways = {}
	for i, q in o.hits do
		ways[i] = side(q)
	end
	local function lamp(t: number): CFrame
		local away = if o.ride then o.ride(t) else nil -- лампу унесли: место крюка (оси вещи)
		if away then
			return CF(-HOOK) * away
		end
		local v = Vector3.zero
		for i, q in o.hits do
			local u = t - q[1]
			if u > 0 then
				v += ways[i] * (0.4 * q[2] * exp(-0.85 * u) * sin(W0 * u) * min(1, u * 8))
			end
		end
		local turn = 0
		if o.twirl then
			turn = 2 * pi * o.twirl[3] * ease((t - o.twirl[1]) / (o.twirl[2] - o.twirl[1]))
		end
		if o.shy and t > o.shy[1] then
			local s = hill(t, o.shy[1], o.shy[1] + 0.1, o.shy[2] - 0.2, o.shy[2])
			v += V3(0.05 * s * sin(t * 47), 0, 0)
			turn += 0.12 * s * sin(t * 41)
		end
		v = V3(v.X, 0, if v.Z > 0.05 then 0.05 - 0.4 * (v.Z - 0.05) else v.Z)
		return A(-v.Z, turn, v.X)
	end
	lamp = b:once(lamp)
	k:toy("Lamp", function(t: number): (CFrame, Vector3?)
		return if t < first then CFrame.identity else lamp(t), nil
	end)
	local function where(t: number, p: Vector3?): Vector3
		return k.thing * (HOOK + (if t < first then CFrame.identity else lamp(t)) * ((p or GLASS) - HOOK))
	end
	local function dark(t: number): number
		for _, q in o.off or {} do
			if t >= q[1] and t < q[2] then
				return 1
			end
		end
		return 0
	end
	local function flare(t: number): number
		local f = 0
		for _, q in o.flash or {} do
			f = max(f, hill(t, q - 0.03, q + 0.03, q + 0.1, q + 0.34))
		end
		return f
	end
	local function glass(t: number): CFrame
		return (k.thing :: CFrame).Rotation * (if t < first then CFrame.identity else lamp(t)).Rotation + where(t)
	end
	local W = V3(2.62, 2.3, 2.62)
	b:put("disc", W, "39406B", function(t: number): (any, any) -- погас: стекло тёмное
		return if dark(t) > 0 then glass(t) else nil, nil
	end)
	b:put("disc", W, "FFF7C8", function(t: number): (any, any) -- вспышка
		local f = flare(t)
		return if f > 0.05 and dark(t) == 0 then glass(t) else nil, 1 + 0.16 * f
	end, 0, true)
	b:put("ball", 6.4, "FFE58A", function(t: number): (any, any) -- сияние вокруг вспышки
		local f = flare(t)
		return if f > 0.05 and dark(t) == 0 then where(t) else nil, 0.4 + 0.6 * f
	end, 0.72, true)
	local last = o.done or k.long
	b:light(8.5, "FFE08A", function(t: number): (Vector3?, number?, number?) -- круг света на снегу едет за лампой, гаснет и вспыхивает вместе с ней
		local s = hill(t, first, first + 0.3, last - 0.6, last)
		if s < 0.02 or dark(t) > 0 then
			return nil
		end
		local p, f = where(t), flare(t)
		local c = k:at(0, 0, 0)
		return V3(c.X + 2.4 * (p.X - c.X), 0, c.Z + 2.4 * (p.Z - c.Z)), (0.7 + 0.3 * s) * (1 + 0.25 * f) * clamp(p.Y / GLASS.Y, 0.8, 1.5), 0.2 + 0.8 * f
	end)
	return where
end

-- У кого морда шире, чем кажется по носу: на сколько дальше от стекла держать нос, чтобы челюсть и лоб не вошли в лампу. ! у выросшего.
local AWAY: { [string]: number } = {
	["celestial_qilin!"] = 1.1, celestial_qilin = 0.5, ["frost_mammoth!"] = 1, snow_markhor = 1.1,
	phoenix = 0.5, void_tarasque = 0.6, frost_narwhal = 0.5, crystal_dimetrodon = 0.8, crystal_dragon = 0.4, grove_tortoise = 0.5, ["grove_tortoise!"] = 1.2, ["toxic_hydra!"] = 0.8, ["sand_moloch!"] = 0.6, ["magma_therizino!"] = 0.5, ["spirit_stag!"] = 0.3, ["frost_narwhal!"] = 0.5,
}
local function away(k: any): number
	return AWAY[if k.big then k.s .. "!" else k.s] or 0
end
-- Отошёл от лампы. Кому и так тесно, тот отходит дальше: потом он кивает и нагибается.
local AFTER: { [string]: number } = { ["toxic_hydra!"] = 1.8, ["void_tarasque!"] = 1.8, void_tarasque = 1, ["grove_tortoise!"] = 1.8, crystal_dimetrodon = 0.8, magma_therizino = 0.8 }
local function aside(k: any, t: number, gap: number, neck: number?): number
	return Craft.aside(k, t, gap + (AFTER[if k.big then k.s .. "!" else k.s] or 0), neck)
end
-- Заметил. Лампа висит у самой морды: пока решается, отступает, чтобы вскинуть голову и не ткнуться в стекло.
local function begin(k: any, share: number): number
	local t = share * Craft.notice(k)
	local z = Craft.room(k, 0, 0.26, 0.3 + 1.6 * away(k))
	if k.s == "void_tarasque" and not k.big then -- погладят, задерёт морду, и бивни в лампе: сразу полшага назад
		z = max(z, 1.1)
	end
	if z < 0.25 then
		return t
	elseif k.air then
		k:wait(0.05)
		k:glide(0.5, 0, 0, z)
	else
		Craft.walk(k, 0.05, z)
	end
	return max(t, k:last()[1])
end

local BACK = V3(0, 0, 1)
-- Точка стекла со стороны зверя.
-- Касание у лампы. last: с этого мига цель стоит, лампа дальше летит сама (на рог зверя тоже, и голова гналась бы за собой).
local function near(k: any, plan: any, where: any, last: number?): (number) -> Vector3
	local y = plan.at.Y
	local r = plan.at.Z - k:at(0, 0, 0).Z
	return function(now: number): Vector3
		local t = if last then min(now, last) else now
		return where(t, k.thing:PointToObjectSpace(k:at(0, 0, 0)) * V3(1, 0, 1) + V3(0, y, 0)) + r * BACK
	end
end
-- Чем достаёт до лампы. nil: не дотянуться.
local function reach(k: any, ways: { string }?): any
	local plan, p = Craft.find(k, { y = 6.5, top = 8.9, ways = ways, r = 1.45 + 0.4 * away(k), calm = true })
	if plan.cost > 5 or (plan.miss or 0) > 0.5 then
		return nil
	end
	plan = table.clone(plan)
	plan.at = p
	plan.z += 0.7 * away(k)
	if k.air and k.big then
		plan.z += 0.035 * k.h -- челюсть у них шире, чем кажется из покоя
	end
	return plan
end
-- Кому голову у фонаря девать некуда: лампа вошла бы в рога и чёлку. Топает рядом, и лампа качается. ! у выросшего.
local STOMP: { [string]: boolean } = { ["void_tarasque!"] = true, void_tarasque = true, ["grove_tortoise!"] = true, crystal_dimetrodon = true, snow_markhor = true }
local function pound(k: any, t: number): number
	local go = Craft.walk(k, t, max(k:last()[3], Craft.room(k, 0, -0.2, if k.s == "snow_markhor" then 2.6 elseif k.big then 1.2 else 0.5)))
	local h = go + 0.75
	k:rear(go + 0.05, h - 0.25, h, if #k.legs > 4 then 0.14 else 0.3)
	k:cue(h, "thud", 1.5)
	k:snow(h, V3(0, 0, k:last()[3] + k:front(1).a.Z), 0.13 * k.h, 0.8)
	if k.s == "snow_markhor" then -- рога длинные, стоит дальше всех: лампу качает ветер от взмаха головой
		k:pose(h - 0.35, h - 0.05, h + 0.1, h + 0.4, { neck = 0.22, ears = -0.5 })
		k:cue(h - 0.04, "gust", 0.7)
	end
	return h
end
-- Толкнул фонарь: лампу, а кому высоко, столб, и она закачалась. Возвращает миг, когда свободен, миг удара и была ли это лампа.
local function shove(k: any, t: number, ways: { string }?): (number, number, boolean, any)
	if STOMP[if k.big then k.s .. "!" else k.s] then
		local h = pound(k, t)
		return h + 0.1, h, false, nil
	end
	local plan = reach(k, ways)
	if plan then
		local h = Craft.come(k, t, plan, 0.42 + 0.006 * k.h)
		if k.air then
			k:glide(h + 0.05, 0, plan.y, plan.z)
		end
		return h + 0.1, h, true, plan
	end
	local m = Craft.bump(k, t, { y = 1.6, top = 5 - 2 * away(k), hold = 0.08 })
	return m.free, m.hit, false, nil
end

---------------------------------------------------------------------------
-- Кто с ним как
---------------------------------------------------------------------------
local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки и прыгуны: качнул лампу, по снегу побежал зайчик. Прыг на него, мимо, ещё раз, а он уже на носу.
function SCENE.paw(k, b)
	local t = begin(k, 0.8)
	local free, h, _, plan = shove(k, t)
	local where = nil
	local hop = k.kind == "hop"
	local two = (k.hurry or 0) < 0.8
	local r = clamp(0.24 * k.h, 1.5, 3)
	aside(k, free, if hop then 2.2 else 1.2, -0.25)
	local home = k:last()
	local go = max(home[1], h + 0.55)
	local z0 = home[3]
	local l = k:front(-1)
	local reachZ = if hop then z0 - 0.12 * k.h else z0 + l.a.Z - 0.42 * k.len
	local wide = min(abs(l.a.X) + 0.1 * k.h, 0.3 * k.h)
	local s = k.dir
	local hits = { go + 0.62 }
	if two then
		table.insert(hits, go + 1.42)
	end
	local nose = hits[#hits] + 0.42 -- зайчик сел на нос
	local out = nose + 1.15 -- чихнул
	where = alive(k, b, { hits = { { h, 1 }, { out + 0.3, 0.3 } }, flash = { h, out + 0.3 } })
	if plan then
		Craft.taps(k, plan, { h }, near(k, plan, where, h + 0.04))
	end
	k:cue(h, "peck", 0.9)
	local function spot(t: number): Vector3 -- бегает по снегу перед лапами, от удара отскакивает
		local a = V3(s * wide, 0.12, reachZ)
		local from = k:at(0, 0.12, 0)
		if t < go + 0.25 then
			return from:Lerp(a, ease((t - h - 0.1) / (go + 0.15 - h)))
		end
		local p = a + V3(0.05 * k.h * sin(t * 9), 0, 0.04 * k.h * cos(t * 7))
		if two and t > hits[1] - 0.05 then
			p = p:Lerp(V3(-s * wide, 0.12, reachZ), ease((t - hits[1] + 0.05) / 0.22))
		end
		return p
	end
	b:put("disc", V3(r, 0.2, r), "FFCB2E", function(t: number): (any, any)
		local v = min(ease((t - h) / 0.2), 1 - ease((t - nose + 0.32) / 0.12))
		return if v > 0.02 then spot(t) else nil, V3(max(v, 0.05), 1, max(v, 0.05))
	end, 0, true)
	k:look(h + 0.15, "", 0)
	k:curve(h + 0.2, go + 0.3, "look", function(t: number): number
		return -clamp(0.1 * (spot(t).X - 0), -0.35, 0.35) * hill(t, h + 0.2, h + 0.4, go, go + 0.3)
	end)
	k:pose(h + 0.25, h + 0.5, go + 0.1, go + 0.3, { neck = -0.24, lift = -0.05, ears = 0.6, tail = 0.4 }) -- припал
	for i, at in hits do
		local d = if i == 1 then s else -s
		if hop then
			k:leap(at - 2 * math.sqrt(2 * (1.2 + 0.08 * k.h) / Kit.G) - k.body.sink, 0.5 * d * wide, z0 - 0.02 * k.h, 0, 1.2 + 0.08 * k.h)
			k:pose(at - 0.2, at, at + 0.12, at + 0.3, { arms = -0.4, neck = -0.24, tilt = 0.12 * d })
		else
			local busy = {}
			for _, q in { -1, 1 } do
				local leg = k:front(q)
				busy[leg] = true
				local to = V3(0.62 * d * wide + 0.42 * leg.a.X, 0, reachZ)
				k:paw(leg, at - 0.5, at + 0.36, { { at - 0.17, function(now: number): Vector3
					return k:home(leg, now) + V3(0.4 * (to.X - leg.a.X), 0.85 * k.len, -0.3 * k.len)
				end, -0.7 }, { at, to, 0, hit = true }, { at + 0.1, to, 0 } })
			end
			k:rear(at - 0.5, at - 0.2, at, 0.3, busy)
			k:pose(at - 0.1, at + 0.03, at + 0.12, at + 0.34, { neck = -0.28, look = -0.2 * d, lift = -0.03, tail = 0.4 })
		end
		k:cue(at, "thud", 0.7)
		k:snow(at, V3(0.62 * d * wide, 0, reachZ), 0.12 * k.h, 0.7)
	end
	for i, look in { { 1, 0 }, { 2.1, 0.66 } } do -- искра и ореол вокруг неё
	b:put("ball", clamp(0.15 * k.h, 1.05, 2.4) * look[1], if i == 1 then "FFCB2E" else "FFE58A", function(t: number): (any, any) -- на носу
		if t < nose or t > out + 0.3 then
			return nil, nil
		end
		local n = b:tip("nose") + V3(0, 0.03 * k.h, 0)
		return if t > out then b:fly(n, where, out, out + 0.3, 0.1 * k.h, t) else n, 1 + 0.12 * sin(t * 16)
	end, look[2], true)
	end
	k:pose(hits[#hits] + 0.12, nose + 0.1, nose + 0.12, nose + 0.35, { neck = 0.14, look = 0.2 * s, ears = 0.4 }) -- где он?
	k:pose(nose + 0.15, nose + 0.4, out - 0.25, out - 0.1, { neck = 0.16, head = -0.2, tilt = 0.16 * s, ears = -0.3, lift = -0.02 }) -- скосил глаза на нос
	k:pose(out - 0.32, out - 0.08, out - 0.04, out + 0.04, { neck = 0.3, head = 0.16, jaw = -0.3, shut = 0.8 })
	k:pose(out - 0.03, out + 0.06, out + 0.12, out + 0.4, { neck = -0.24, head = -0.12, shut = 1, ears = -0.7, lift = -0.03 })
	k:cue(out, "sneeze", 0.8)
	b:burst(out, function()
		return b:tip("nose")
	end, 10, "spark", { speed = 11 })
	Ways.joy(k, out + 0.45, out + 1.1)
	return Ways.shed(k, b, out + 0.5)
end
SCENE.hop = SCENE.paw

-- Копытные: зацепил лампу рогом, она пошла маятником, голова за ней туда и сюда. Остановил её носом, фонарь подмигнул.
function SCENE.hoof(k, b)
	local t = begin(k, 0.8)
	local free, h, high, plan = shove(k, t, { "brow", "nose" })
	local stop = h + 2.25
	local back = free
	if high then -- чтобы лампа не достала рога
		aside(k, free, 0.9, 0)
		back = k:last()[1]
	end
	local z1 = k:last()[3]
	local side = V3(k.dir, 0, 0)
	local where = alive(k, b, { hits = { { h, 1.25, side }, { stop, -0.2, side } }, flash = { h, h + 0.75, h + 1.5, stop + 0.55, stop + 0.8 } })
	if plan then
		Craft.taps(k, plan, { h }, near(k, plan, where))
	end
	k:cue(h, "peck", 1)
	local c = k:at(0, 0, 0)
	k:look(h + 0.05, "", 0)
	k:curve(back - 0.2, stop - 0.1, "look", function(now: number): number -- провожает лампу
		local p = where(now)
		return -1.5 * math.atan2(p.X, z1 - c.Z) * hill(now, back - 0.2, back + 0.1, stop - 0.4, stop - 0.1)
	end)
	k:curve(back - 0.2, stop - 0.1, "tilt", function(now: number): number
		return -0.5 * math.atan2(where(now).X, z1 - c.Z) * hill(now, back - 0.2, back + 0.1, stop - 0.4, stop - 0.1)
	end)
	for i = 0, 1 do
		k:cue(h + 0.75 * (i + 1), "peck", 0.5)
		Craft.step(k, h + 0.75 * i + 0.55, if i == 0 then k.dir else -k.dir, 0.22)
	end
	k:pose(back - 0.1, back + 0.15, stop - 0.4, stop - 0.15, { neck = if high then 0.02 else 0.2, ears = 0.6, tail = 0.3 })
	local wink = stop + 0.55
	k:pose(stop + 0.3, wink, wink + 0.5, wink + 0.8, { neck = -0.3, chest = -0.03, lift = -0.03, ears = 0.4, tail = 0.3 }) -- поклонился в ответ
	Craft.step(k, stop + 0.2, k.dir, 0.5, 0.2)
	k:cue(stop + 0.4, "thud", 0.5)
	return Ways.shed(k, b, wink + 0.75)
end

-- Тяжёлые: набрал воздуха и дунул. Погас! Глянул на хозяина, ткнул лампу, загорелась ярче прежнего.
function SCENE.heavy(k, b)
	local t = begin(k, 0.7)
	local antler = k.s == "grove_tortoise" and k.big
	if antler then -- повернётся к хозяину во всю шею, и рога метут по лампе: стоит дальше и косится вполовину
		local look = k.look
		k.look = function(self: any, at: number, target: any, share: number?)
			look(self, at, target, if target == "owner" then 0.3 else share)
		end
	end
	local go = Craft.walk(k, t, max(0, Craft.room(k, 0, 0.1, 0.9 + (if antler then 2 elseif k.s == "void_tarasque" then 0.7 else 0))))
	local h = go + 0.7 -- дунул
	local look = h + 0.95
	local z = max(k:last()[1], look + 0.7)
	k:wait(z)
	local free, hit, high, plan = shove(k, z)
	local where = alive(k, b, { hits = { { h, 0.7 }, { hit, 0.8 } }, off = { { h + 0.16, hit } }, flash = { hit, hit + 0.45, hit + 0.8 } })
	Ways.blow(k, b, h, where)
	if k.s == "frost_mammoth" then
		Craft.show(k, "trunk", h - 0.6, h - 0.1, hit - 0.3, hit - 0.02, function(now: number): Vector3 -- потом держит свёрнутым: опущенный лёг бы на снег
			return Craft.at(k, now) * V3(0, (0.62 - 0.14 * ease((now - h - 0.5) / 0.4)) * k.h, k:tip("nose").Z - 0.16 * k.h)
		end, 1.3)
	end
	b:spray(h + 0.2, h + 0.95, 0.12, where, 3, "steam", { speed = 5, size = 0.8 }) -- дымок
	k:look(h - 0.4, "thing", 0.8)
	k:pose(h + 0.72, h + 0.9, h + 1.1, h + 1.3, { neck = 0.14, ears = 0.8, lift = 0.01 }) -- ой
	k:look(look + 0.1, "owner", 0.95)
	k:pose(look + 0.2, look + 0.4, z - 0.1, z + 0.2, { neck = if antler then 0.16 elseif k:has("trunk") then 0.05 else -0.14, ears = -0.5, lift = -0.03, tail = -0.2 })
	k:look(z, "", 0)
	if plan then
		Craft.taps(k, plan, { hit }, near(k, plan, where))
	end
	k:cue(hit, "peck", 0.9)
	b:burst(hit, where, 12, "spark", { speed = 12, spread = 80 })
	Ways.start(k, hit + 0.06, 0.6)
	aside(k, free, 0.7, 0.1)
	Ways.joy(k, hit + 0.7, hit + 1.4)
	return Ways.shed(k, b, hit + 1.1)
end

-- Низкие: ткнул столб, с крюка на макушку свалился ком снега. Вынырнул, отряхнулся, а фонарь мигает, смеётся.
function SCENE.low(k, b)
	local t = begin(k, 0.8)
	local h, free
	if STOMP[if k.big then k.s .. "!" else k.s] then
		h = pound(k, t)
		free = h + 0.1
		k:cue(h - 0.05, "roar", 0.8) -- и рявкнул: с лампы слетает снег
		k:pose(h - 0.3, h - 0.05, h + 0.35, h + 0.6, { jaw = 0.5, neck = 0.1 })
	else
		local m = Craft.bump(k, t, { y = 1.4, top = 4.5 - 2 * away(k), hold = 0.1 })
		h, free = m.hit, m.free
	end
	local fall = h + 0.72
	local where = alive(k, b, { hits = { { h, 0.9 } }, flash = { h, fall + 0.5, fall + 0.72, fall + 0.94, fall + 1.16 } })
	k:cue(h, "thud", 0.7)
	local r = clamp(0.36 * k.h, 2, 4)
	local top = k.thing * V3(0, 11.6, 0.2)
	local off = fall + 1.0
	local function crown(): Vector3
		return b:tip("brow") + V3(0, 0.12 * r, 0.05 * r)
	end
	for i, d in { V3(0, 0, 0), V3(0.36, -0.12, 0.1), V3(-0.34, -0.1, -0.05) } do -- ком: сел на голову шапкой
		b:put("ball", r * (1 - 0.18 * i), if i == 1 then "F4F9FF" else "D3E4F6", function(now: number): (any, any)
			if now < h + 0.1 or now > off then
				return nil, nil
			end
			return (if now < fall then b:fly(top, crown, h + 0.1, fall, 0.6, now) else crown()) + r * d, ease((now - h - 0.1) / 0.12)
		end)
	end
	k:pose(h + 0.2, h + 0.45, fall - 0.05, fall, { neck = 0.24, head = 0.1, ears = 0.4 }) -- глянул вверх
	k:look(h + 0.1, "", 0)
	k:pose(fall - 0.02, fall + 0.06, fall + 0.2, fall + 0.5, { neck = -0.24, lift = -0.09, shut = 1, ears = -0.8, tail = -0.4 }) -- хлоп
	k:cue(fall, "thud", 0.6)
	b:burst(fall, crown, 16, "snow")
	k:pose(fall + 0.35, fall + 0.6, off - 0.1, off + 0.05, { neck = 0.1, tilt = 0.3 * k.dir, ears = 0.3 })
	k:look(fall + 0.35, "owner", 0.8)
	k:look(off - 0.1, "", 0)
	aside(k, free + 0.05, 0.9, 0.2)
	Craft.wring(k, off - 0.12, off + 0.75, 1.1)
	b:spray(off, off + 0.55, 0.08, crown, 9, "snow", { speed = 15, spread = 100 })
	k:cue(off, "leaves", 0.7)
	Ways.joy(k, off + 0.7, off + 1.3)
	return Ways.shed(k, b, off + 0.75)
end

-- Рукастые: щёлк, погас. Щёлк, горит. Щёлк, щёлк, щёлк... и лампа сама как вспыхнет.
function SCENE.hand(k, b)
	local t = begin(k, 0.8)
	local size = k.rig.scale -- йети щёлкает одним пальцем, выросший по крюку сверху, маленький по стеклу: ладонь не доходит, лампа открыта
	local hand = if #k.legs > 0 then k:front(k.dir).side else 1
	local palm = if k.big then V3(-1.15 * hand * size, 12.7 + 1.5 * size, 5.6 * size) else V3(-1.5 * hand * size, 9.7, 2.5 + 4.7 * size) -- палец не посередине ладони и свисает
	local plan = if k.s == "yeti_king" then (Craft.find(k, { y = palm.Y, r = palm.Z, ways = { "paw" } })) else reach(k, { "armL", "nose", "brow" })
	if not plan then
		return SCENE.low(k, b)
	end
	local go = Craft.come(k, t, plan, 0.42)
	local h = { go, go + 0.7, go + 1.24, go + 1.52, go + 1.8 }
	local bang = h[5] + 0.75
	if k.air then
		k:glide(h[5] + 0.2, 0, plan.y, plan.z)
	end
	local where = alive(k, b, { hits = { { h[1], 0.22 }, { h[2], 0.2 }, { h[3], 0.2 }, { h[5], 0.25 }, { bang, 0.7 } }, off = { { h[1], h[2] }, { h[3], h[4] }, { h[5], bang } }, flash = { h[2], h[4], bang, bang + 0.18 } })
	k.aslant = k.s == "yeti_king"
	Craft.taps(k, plan, h, if k.aslant then k:at(0, 0, 0) * V3(1, 0, 1) + palm else near(k, plan, where))
	if k.aslant then
		local mine = if hand > 0 then "R" else "L"
		k:raw(function(now: number, out: { [string]: Vector3 })
			local u = hill(now, h[1] - 0.4, h[1] - 0.15, h[5] + 0.15, h[5] + 0.45)
			local click = 0
			for _, q in h do
				click += hill(now, q - 0.16, q - 0.05, q + 0.03, q + 0.16)
			end
			out["FingersA" .. mine], out["FingersA" .. mine .. "2"] = V3(((if k.big then 1.35 else 1.7) - 0.3 * click) * u, 0, 0), V3(((if k.big then 1.3 else 1.5) - 0.25 * click) * u, 0, 0)
		end)
	end
	for _, q in h do
		k:cue(q, "peck", 0.9)
	end
	k:look(h[1], "", 0)
	k:pose(h[1] + 0.12, h[1] + 0.3, h[2] - 0.35, h[2] - 0.15, { tilt = 0.35 * k.dir, ears = 0.4 })
	k:pose(h[2] + 0.1, h[2] + 0.22, h[3] - 0.25, h[3] - 0.1, { tilt = -0.35 * k.dir, ears = 0.4 })
	k:pose(h[5] + 0.12, h[5] + 0.35, bang - 0.1, bang, { neck = -0.1, head = 0.1, tilt = 0.2 * k.dir }) -- заглянул: сломалась?
	Ways.start(k, bang + 0.02, 1.6)
	k:cue(bang, "toss", 0.9)
	b:burst(bang, where, 18, "spark", { speed = 16, spread = 90 })
	k:pose(bang + 0.05, bang + 0.2, bang + 0.6, bang + 0.9, { arms = if k.s == "yeti_king" then 0 else 0.9, shut = 1 })
	aside(k, bang + 0.08, 0.8, 0.2)
	Ways.joy(k, bang + 0.85, bang + 1.4)
	return Ways.shed(k, b, bang + 0.8)
end

-- Птицы перестукиваются: тук-тук, и лампа мигнула дважды. Тук-тук-тук, и она трижды, последний раз во всю силу.
function SCENE.bird(k, b)
	local t = begin(k, 0.7)
	local plan = reach(k, { "nose" })
	local free, h
	local m = nil
	if plan then
		h = Craft.come(k, t, plan, 0.4)
		if k.air then
			k:glide(h + 3, 0, plan.y, plan.z)
		end
	else
		m = Craft.bump(k, t, { y = 2, top = 5.4, hold = 0.3, ways = { "nose" }, wind = 0.24 })
		h = m.hit
	end
	local one = { h, h + 0.27 }
	local ask = h + 0.62
	local two = { h + 1.4, h + 1.67, h + 1.94 }
	local back = two[3] + 0.4
	local blink = { back, back + 0.27, back + 0.58 }
	free = blink[3]
	local where = alive(k, b, { hits = { { h, 0.3 }, { two[1], 0.2 }, { two[3], 0.2 }, { free, 0.5 } }, flash = { ask, ask + 0.27, blink[1], blink[2], blink[3], blink[3] + 0.12 }, off = { { ask - 0.12, ask - 0.03 }, { ask + 0.17, ask + 0.24 }, { back - 0.12, back - 0.03 }, { back + 0.17, back + 0.24 }, { back + 0.45, back + 0.55 } } })
	local all = table.clone(one)
	for _, q in two do
		table.insert(all, q)
	end
	if plan then
		Craft.taps(k, plan, all, near(k, plan, where))
	elseif m then
		local spot = { tilt = m.tilt, drop = 0, chain = m.chain, point = m.tool, miss = 0 }
		Craft.taps(k, spot :: any, { all[2], all[3], all[4], all[5] }, m.p)
	end
	for _, q in all do
		k:cue(q, "peck", 0.9)
	end
	k:look(h, "", 0)
	local s = k.dir
	k:pose(one[2] + 0.12, ask, ask + 0.36, two[1] - 0.2, { tilt = 0.45 * s, look = 0.22 * s, ears = 0.7, neck = 0.06 }) -- слушает одним глазом
	k:pose(two[3] + 0.12, back, back + 0.4, blink[3], { tilt = -0.45 * s, look = -0.22 * s, ears = 0.7, neck = 0.06 })
	k:cue(blink[3], "toss", 0.7)
	b:burst(blink[3], where, 14, "spark", { speed = 13, spread = 90 })
	aside(k, if k.s == "phoenix" then two[3] + 0.08 else blink[3] + 0.05, 0.9, 0.2) -- фениксу хохолок не повернуть: отходит раньше
	Ways.joy(k, blink[3] + 0.15, blink[3] + 1)
	return Ways.shed(k, b, blink[3] + 0.75)
end

-- Парящие танцуют с лампой: качнул её, она влево, он влево. Бочка, и лампа тоже кувыркнулась на крюке.
function SCENE.fly(k, b)
	local t = begin(k, 0.7)
	local wide = k.s == "astral_leviathan" -- челюсть накрыла бы лампу: дует на неё издали
	local plan = if wide then nil else reach(k)
	local free, h = 0, 0
	if plan then
		free, h = shove(k, t)
	elseif wide then
		local go = t + 0.45 + 0.008 * k.h
		k:wait(t)
		k:glide(go, 0, 0.03 * k.h, max(Craft.room(k, 0, 0, 1.4 + 0.16 * k.h), k:at(0, 0, 0).Z + 3.2 + 0.05 * k.h - k:tip("nose").Z))
		h = go + 0.45
		free = h + 0.3
		k:glide(free, 0, 0.03 * k.h, k:last()[3])
		k:pose(go - 0.1, h - 0.15, h - 0.08, h + 0.05, { neck = 0.12, jaw = -0.3, spread = 0.6 })
	else
		local m = Craft.bump(k, t, { y = 1.6, top = 5 - 2 * away(k), hold = 0.08 })
		free, h = m.free, m.hit
	end
	local side = V3(k.dir, 0, 0)
	local spin = h + 2.35
	local over = spin + (if k.big then 1.25 else 0.8)
	local where = alive(k, b, { hits = { { h, 1.1, side }, { over, 0.3, side } }, twirl = { spin + 0.1, over + 0.15, 2 }, flash = { h, over } })
	if plan then
		Craft.taps(k, plan, { h }, near(k, plan, where))
	end
	if wide then
		Ways.blow(k, b, h, function(now: number): Vector3
			return where(now)
		end)
	else
		k:cue(h, "peck", 0.9)
	end
	k:look(h + 0.1, "", 0)
	local c = k:at(0, 0, 0)
	local z = max(k:last()[3], Craft.room(k, 0, 0, 1 + 0.12 * k.h + (if k.s == "toxic_angler" then 2.5 else 0)))
	local high = max(Craft.clear(k), 0.1 * k.h)
	k:wait(free)
	k:glide(free + 0.5, 0, 0.1 * k.h, z)
	local move = k.over
	k.over = function(now: number, p: any) -- плывёт вбок за лампой и кренится с ней
		if move then
			move(now, p)
		end
		local u = hill(now, free, free + 0.4, spin - 0.3, spin)
		if u > 0 then
			local x = where(now).X - c.X
			p.at = CF(0.09 * k.h * x * u, 0, 0) * p.at * A(0, 0, -0.17 * x * u)
		end
	end
	k:glide(spin - 0.45, 0, 0.1 * k.h, z)
	k:glide(spin + 0.05, 0, high, z)
	k:glide(over, 0, high, z)
	if k.s ~= "crystal_dragon" then
		Craft.roll(k, spin, over, k.dir)
	else
		k:pose(spin - 0.1, spin + 0.2, over - 0.1, over + 0.2, { neck = 0.25, spread = 1, beat = 0.6, tail = 0.5 })
	end
	k:cue(spin + 0.1, "gust", 0.6)
	k:cue(over, "toss", 0.6)
	b:burst(over, where, 12, "spark", { speed = 12, spread = 90 })
	k:pose(free, free + 0.3, spin - 0.2, spin, { spread = 0.6, tail = 0.4, ears = 0.4 })
	return Ways.shed(k, b, over + 0.25)
end

-- Щупальца: левое толкнуло, правое поймало, всё шире. Отпустил, и лампа закрутилась.
function SCENE.tent(k, b)
	local t = begin(k, 0.7)
	local plan = reach(k, { "tentAL", "nose" })
	if not plan or plan.point ~= "tentAL" then
		return SCENE.fly(k, b)
	end
	local h = Craft.come(k, t, plan, 0.5)
	local beat = pi / W0 -- лампа возвращается к середине
	local many = 4
	local last = h + (many - 1) * beat
	k:glide(last + 0.15, 0, plan.y, plan.z)
	local hits = {}
	for i = 0, many - 1 do
		table.insert(hits, { h + i * beat, if i == 0 then 0.6 else 0.45, V3(if i % 2 == 0 then 1 else -1, 0, 0) })
	end
	local where = alive(k, b, { hits = hits, twirl = { last + 0.1, last + 1.1, 3 }, flash = { h, h + beat, h + 2 * beat, last, last + 1 } })
	local c = k.thing:PointToObjectSpace(k:at(0, 0, 0))
	for i = 0, many - 1 do
		local at = h + i * beat
		local s = if i % 2 == 0 then -1 else 1
		k:touch(if s < 0 then "tentAL" else "tentAR", at - 0.42, at, at + 0.1, at + 0.45, function(now: number): Vector3
			return where(now, V3(c.X, GLASS.Y, c.Z)) + V3(s * 1.35, 0, 0.35)
		end, 1.5)
		k:cue(at, "peck", 0.8)
		k:pose(at - 0.2, at, at + 0.15, at + 0.5, { roll = 0.1 * s, tilt = 0.2 * s, shift = 0.02 * s })
	end
	k:pose(h - 0.4, h, last, last + 0.4, { spread = 0.5 })
	k:look(h, "", 0)
	k:cue(last + 0.1, "gust", 0.6)
	b:burst(last + 1, where, 12, "spark", { speed = 12, spread = 90 })
	aside(k, last + 0.2, 0.9, 0.1)
	Ways.joy(k, last + 0.5, last + 1.3)
	return Ways.shed(k, b, last + 1.15)
end

-- Мотылёк летит на свет: круги всё теснее, прижался к стеклу. Лампа моргнула, он замер, она зажглась ярче.
local function moth(k: any, b: any): any
	local t = begin(k, 0.35)
	local plan = Craft.plan(k, "nose", V3(0, 7.9, k:at(0, 0, 0).Z + 1.7), 0.3)
	plan.at = V3(0, 7.9, k:at(0, 0, 0).Z + 1.7)
	local laps = if (k.hurry or 0) > 0.6 then 1 else 2
	local z = t + 1.1 * laps + 0.3
	local h = z + 0.4
	-- Вьётся восьмёрками перед лампой, а не вокруг неё: погладят на той стороне, и путь домой лежал бы сквозь стекло
	local c, wide = k:at(0, 0, 0), 1.5 + 0.35 * k.h
	k:wait(t)
	k:glide(t + 0.5, 0, plan.y + 0.05 * k.h, plan.z + 0.16 * k.h)
	k:glide(z, 0, plan.y + 0.05 * k.h, plan.z + 0.16 * k.h)
	k.over = function(now: number, p: any)
		local v = (now - t) / (z - t)
		local u = hill(v, 0, 0.2, 0.8, 1)
		if u > 0 then
			local a = 2 * pi * laps * ease(v) * k.dir
			local x = wide * sin(a) * u
			p.at = CF(x, 0.35 * wide * sin(2 * a) * u, 0.3 * wide * u) * p.at * A(0, math.atan2(x, plan.z - c.Z + 0.46 * wide), -0.3 * cos(a) * u * k.dir)
		end
	end
	k:glide(h, 0, plan.y, plan.z)
	local off = h + 0.95
	k:glide(off + 0.75, 0, plan.y, plan.z)
	local where = alive(k, b, { hits = { { h, 0.15 } }, off = { { off, off + 0.55 } }, flash = { h, off + 0.55, off + 0.72 } })
	Craft.lay(k, "nose", plan, h - 0.35, h, off + 0.1, off + 0.4, near(k, plan, where))
	k:look(z, "", 0)
	k:cue(h, "peck", 0.5)
	b:spray(h + 0.2, off - 0.1, 0.3, where, 2, "heart", { size = 1.1 })
	k:pose(h, h + 0.3, off, off + 0.15, { shut = 0.9, spread = 0.8, tail = 0.3 }) -- греется, глаза закрыты
	k:pose(off + 0.1, off + 0.25, off + 0.5, off + 0.62, { ears = 0.8, neck = 0.06, fold = 0.5 })
	k:cue(off + 0.55, "toss", 0.6)
	b:burst(off + 0.55, where, 16, "spark", { speed = 14, spread = 90 })
	Ways.start(k, off + 0.57, 0.9)
	aside(k, off + 0.75, 0.8, 0.2)
	Ways.joy(k, off + 1, off + 1.7)
	return Ways.shed(k, b, off + 1.35)
end

-- Выросший навис над фонариком, морда подсвечена снизу. Р-р-р! Фонарик задрожал и погас со страху. Великану неловко: тихонько ткнул носом, и свет вернулся.
local function scare(k: any, b: any): any
	local t = begin(k, 0.5)
	local go
	if k.air then
		go = t + 0.7
		k:wait(t)
		k:glide(go, 0, 0.12 * k.h, max(0, Craft.room(k, 0, 0, 0.9)))
	else
		go = Craft.walk(k, t, max(0, Craft.room(k, 0, 0.1, 0.9)))
	end
	local r = go + 0.78 -- рык
	local off = r + 0.5
	local sorry = off + 0.55
	local z = max(k:last()[1], sorry + 0.35)
	if k.air then
		k:glide(z, 0, 0.12 * k.h, k:last()[3])
	else
		k:wait(z)
	end
	local free, hit, high, plan = shove(k, z, if k.s == "yeti_king" then { "paw" } elseif k:has("trunk") then { "trunk", "nose" } else { "nose", "brow", "chin" })
	if k:has("trunk") then
		Craft.show(k, "trunk", off + 0.1, off + 0.5, hit - 0.3, hit - 0.02, function(now: number): Vector3
			return Craft.at(k, now) * V3(0, 0.46 * k.h, k:tip("nose").Z - 0.14 * k.h)
		end, 1.3)
	end
	local where = alive(k, b, { hits = { { r, 0.5 }, { hit, 0.35 } }, shy = { r + 0.05, off + 0.5 }, off = { { r + 0.2, r + 0.27 }, { r + 0.38, r + 0.42 }, { off, hit } }, flash = { hit, hit + 0.4, hit + 0.62 } })
	k:look(go - 0.3, "", 0)
	local arm = if k.s == "yeti_king" then 0 else 1 -- он на руках стоит
	local wing = if k.kind == "bird" or k.kind == "fly" then 0.75 else 0.4
	k:pose(go - 0.15, r - 0.2, r - 0.12, r + 0.05, { neck = 0.3, head = 0.12, pitch = 0.04, chest = 0.05, ears = 0.5, tail = 0.4, spread = 1, arms = 0.8 * arm, beat = wing }) -- вырос над ним
	k:pose(r - 0.1, r + 0.08, off - 0.05, off + 0.3, { neck = if arm == 0 then 0.1 else -0.12, head = 0.1, jaw = if arm == 0 then -0.4 else -1, slide = -0.05, ears = -0.9, tail = 0.5, spread = 1, arms = arm, beat = wing })
	if k.kind == "hoof" then -- на дыбы и копытами оземь
		k:rear(go, r - 0.24, r, 0.28)
		k:snow(r, k:at(0, 0, k:last()[3] + k:front(1).a.Z), 0.14 * k.h, 0.8)
	elseif k:has("trunk") then -- хобот трубой
		Craft.show(k, "trunk", go, r - 0.05, off, off + 0.35, function(now: number): Vector3
			return Craft.at(k, now) * V3(0, 1.02 * k.h, k:tip("nose").Z - 0.1 * k.h)
		end, 1.3)
	end
	k:curve(r, off + 0.2, "look", function(now: number): number
		return 0.05 * sin((now - r) * 44) * hill(now, r, r + 0.1, off - 0.1, off + 0.2)
	end)
	k:cue(r, "roar", 1.3)
	if k:has("trunk") then
		k:cue(r, "trumpet", 0.8)
	end
	b:spray(r + 0.02, off - 0.1, 0.08, function(now: number)
		return CFrame.lookAt(b:bite(), where(now)) * A(-pi / 2, 0, 0)
	end, 4, "steam", { speed = 22, spread = 16, gravity = 0, size = 1.1 })
	k:pose(off + 0.1, off + 0.3, off + 0.5, off + 0.75, { neck = 0.12, ears = 0.8, tilt = 0.2 * k.dir }) -- ой
	k:look(sorry, "owner", 0.9)
	k:pose(sorry + 0.05, sorry + 0.3, z, z + 0.25, { neck = if k:has("trunk") then 0.05 else -0.12, ears = -0.5, lift = -0.02, tail = -0.3 })
	k:look(z, "", 0)
	if plan then
		Craft.taps(k, plan, { hit }, near(k, plan, where))
	end
	k:cue(hit, "peck", 0.7)
	b:burst(hit, where, 14, "spark", { speed = 12, spread = 90 })
	b:spray(hit + 0.15, hit + 0.8, 0.22, where, 2, "heart", { size = 1.5 })
	aside(k, free + (if k.s == "yeti_king" then 0.45 else 0.1), 0.8, 0.1)
	Ways.joy(k, hit + 0.65, hit + 1.3)
	return Ways.shed(k, b, hit + 1)
end

-- Хобот накрыл лампу, как колпачок: темно. Снял: светло! Ещё раз. А на третий она вспыхнула сама, прямо в глаза.
local function cap(k: any, b: any): any
	local t = begin(k, 0.6)
	local plan = reach(k, { "trunk" })
	if not plan then
		return SCENE.heavy(k, b)
	end
	local h = Craft.come(k, t, plan, 0.6)
	local up = h + 0.75
	local two = up + 0.95
	local out = two + 0.7
	local bang = out + 0.75
	local where = alive(k, b, { hits = { { h, 0.12 }, { two, 0.12 }, { bang, 0.4 } }, off = { { h, up }, { two, out } }, flash = { up, out, bang, bang + 0.2 } })
	local function top(now: number): Vector3
		return where(now, V3(0, 9.25, HOOK.Z)) + V3(0, 0, 0.7)
	end
	for i, q in { { h, up }, { two, out } } do
		Craft.lay(k, "trunk", plan, q[1] - 0.45, q[1], q[2] - 0.02, q[2] + 0.35, top)
		k:cue(q[1], "peck", 0.7)
		k:cue(q[2], "yip", 0.6 + 0.2 * i)
		k:pose(q[1] - 0.05, q[1] + 0.2, q[2] - 0.1, q[2], { tilt = 0.2 * k.dir, ears = -0.3 })
		k:pose(q[2], q[2] + 0.1, q[2] + 0.4, q[2] + 0.6, { ears = 1, neck = 0.08, jaw = -0.4 })
		b:burst(q[2], where, 10, "spark", { speed = 10, spread = 90 })
	end
	Craft.show(k, "trunk", out + 0.35, out + 0.6, bang + 0.5, bang + 0.95, function(now: number): Vector3
		return Craft.at(k, now) * V3(0, 0.5 * k.h, k:tip("nose").Z - 0.14 * k.h)
	end, 1.3)
	k:look(h, "", 0)
	k:look(up + 0.15, "owner", 0.8)
	k:look(two - 0.4, "", 0)
	k:cue(bang, "toss", 0.8)
	b:burst(bang, where, 18, "spark", { speed = 15, spread = 100 })
	Ways.start(k, bang, 1.6)
	k:pose(bang, bang + 0.1, bang + 0.5, bang + 0.8, { shut = 1, ears = -0.6 })
	aside(k, bang + 0.05, 0.9, 0.15)
	Ways.joy(k, bang + 0.7, bang + 1.3)
	return Ways.shed(k, b, bang + 0.8)
end

-- Олень поддел лампу лбом, она взлетела и повисла на роге: рог светится. Покрасовался, мотнул головой, и лампа улетела обратно на крюк.
local function horn(k: any, b: any): any
	local s = k.dir
	local point = if s > 0 then "hornR" else "hornL"
	local t = begin(k, 0.6)
	local free, h, high, plan = shove(k, t, { "nose", "brow" })
	aside(k, free, 1.1, 0)
	local on = h + 0.6 -- повисла
	local show = on + 0.45
	local flick = max(show + 1.3, k:last()[1])
	local back = flick + 0.6
	local hook = k.thing * HOOK
	local function tine(): Vector3
		return b:tip(point)
	end
	local where = alive(k, b, { hits = { { h, if high then 0 else 0.2 }, { back, 1 } }, flash = { h, on, show + 0.5, back }, ride = function(now: number): CFrame?
		if now < h or now > back then
			return nil
		end
		local p = if now < on then b:fly(hook, tine, h, on, 0.12 * k.h + 1.5, now) elseif now > flick then b:fly(tine, hook, flick, back, 0.1 * k.h + 1.5, now) else tine()
		p += V3(0.24 * k.h * s * (hill(now, h, h + 0.3, on - 0.3, on) + hill(now, flick, flick + 0.3, back - 0.3, back)), 0, 0) -- летит сбоку от морды, а не сквозь неё
		local u = now - on
		local swing = if u < 0 then 0 else exp(-1.1 * u) + 0.25
		return CF(k.thing:PointToObjectSpace(p)) * A(0.4 * swing * sin(u * 7), 0, 0.45 * swing * cos(u * 6.3) * min(1, max(0, u * 6)))
	end })
	if plan then
		Craft.taps(k, plan, { h }, near(k, plan, where, h - 0.001))
	end
	k:cue(h, "peck", 1)
	k:cue(h + 0.02, "toss", 0.7)
	k:cue(on, "peck", 0.8)
	k:cue(flick, "toss", 0.8)
	k:cue(back, "peck", 1)
	b:put("ball", clamp(0.3 * k.h, 3, 8), "FFE58A", function(now: number): (any, any) -- рог светится
		local v = hill(now, on, on + 0.12, flick, flick + 0.1)
		return if v > 0.05 then tine() - V3(0, 1.5, 0) else nil, v * (1 + 0.06 * sin(now * 12))
	end, 0.74, true)
	b:burst(on, tine, 14, "spark", { speed = 10, spread = 100 })
	b:spray(on + 0.2, flick, 0.2, tine, 3, "spark", { speed = 7, spread = 90 })
	k:look(h + 0.05, "", 0)
	k:pose(h + 0.02, h + 0.12, on - 0.12, on, { neck = 0.16, ears = 0.7 })
	k:pose(on - 0.05, on + 0.07, on + 0.15, on + 0.4, { neck = -0.08, tilt = 0.14 * s, lift = -0.02, ears = -0.3 }) -- клац
	k:look(show - 0.05, "owner", 0.55)
	k:look(flick - 0.4, "", 0)
	k:pose(show - 0.1, show + 0.2, flick - 0.45, flick - 0.25, { neck = 0.02, chest = 0.06, tail = 0.5, ears = 0.6 }) -- смотрите, корона
	k:pose(flick - 0.35, flick - 0.1, flick - 0.06, flick + 0.05, { neck = 0.16, tilt = -0.2 * s })
	k:pose(flick - 0.04, flick + 0.08, flick + 0.2, flick + 0.5, { neck = -0.2, tilt = 0.12 * s, tail = 0.3 })
	b:burst(back, where, 14, "spark", { speed = 13, spread = 90 })
	Ways.joy(k, back + 0.15, back + 0.9)
	return Ways.shed(k, b, back + 0.55)
end

-- Топнул: фонарь погас. Топнул: зажёгся! Топ-топ-топ, и он мигает в такт.
local function stomp(k: any, b: any): any
	local t = begin(k, 0.5)
	local go = Craft.walk(k, t, max(0, Craft.room(k, 0, 0.15, 0.6 + away(k))))
	local z = k:last()[3]
	local hits = {}
	local function hop(at: number, high: number): number
		if k.kind == "hoof" then
			local h = at + 0.62
			k:rear(at, h - 0.22, h, 0.26 + 0.05 * high)
			return h
		end
		return k:leap(at, 0, z, 0, (0.5 + 0.06 * k.h) * high)
	end
	local many = if (k.hurry or 0) > 0.5 then 1 else 2
	hits[1] = hop(go + 0.1, 1.3)
	hits[2] = hop(hits[1] + 0.75, 1)
	for i = 1, many do
		hits[i + 2] = hop(hits[i + 1] + (if i == 1 then 0.55 else 0.16), 0.7 + 0.5 * (i - 1))
	end
	local last = hits[#hits]
	local off = { { hits[1], hits[2] } }
	if many == 2 then
		table.insert(off, { hits[3], hits[4] })
	else
		table.insert(off, { hits[3], hits[3] + 0.35 })
		last += 0.35
	end
	local shakes = {}
	for i, h in hits do
		table.insert(shakes, { h, 0.35 + 0.1 * i, V3(if i % 2 == 0 then 1 else -1, 0, 0) })
		k:cue(h, "thud", 1.6)
		k:cue(h + 0.02, "gust", 0.3)
		k:snow(h, V3(0, 0, z + (if #k.legs > 0 then k:front(1).a.Z else 0)), 0.13 * k.h, 0.8)
		k:pose(h - 0.02, h + 0.07, h + 0.14, h + 0.4, { lift = -0.045, neck = -0.08, ears = -0.5 })
	end
	local where = alive(k, b, { hits = shakes, off = off, flash = { hits[2], last, last + 0.2 } })
	k:look(go, "", 0)
	k:pose(hits[1] + 0.12, hits[1] + 0.35, hits[2] - 0.55, hits[2] - 0.35, { neck = 0.12, tilt = 0.32 * k.dir, ears = 0.7 }) -- это я?
	k:cue(hits[2] + 0.05, "yip", 0.7)
	k:cue(last + 0.05, "yip", 0.9)
	b:burst(last, where, 18, "spark", { speed = 15, spread = 90 })
	Ways.joy(k, last + 0.3, last + 1.1)
	return Ways.shed(k, b, last + 0.75)
end

-- Квезаль встаёт в круг света, три позы на три вспышки. Лампа перегорела, она глянула строго, и та зажглась ярче.
local function quetzal(k: any, b: any): any
	local t = begin(k, 1)
	k.aslant = true
	local z = max(1, Craft.room(k, 0, 0.3, 1.6))
	local go = Craft.walk(k, t, z)
	local plan = reach(k, { "nose" })
	local tap = 0
	if plan then
		tap = Craft.come(k, t, plan, 0.4)
		k:wait(tap + 0.12)
		go = Craft.walk(k, tap + 0.12, z)
	end
	local one, two, three = go + 0.75, go + 1.85, go + 2.95
	local off = three + 0.35
	local on = off + 1.35
	local s = k.dir
	local where = alive(k, b, { hits = { { if plan then tap else one, 0.4 }, { on, 0 } }, flash = { one, one + 0.12, two, two + 0.12, three, three + 0.12, on, on + 0.2 }, off = { { off, off + 0.12 }, { off + 0.2, off + 0.28 }, { off + 0.36, on } } })
	if plan then
		Craft.taps(k, plan, { tap }, near(k, plan, where))
		k:cue(tap, "peck", 0.8)
	end
	k:look(go - 0.2, "", 0)
	k:pose(one - 0.45, one - 0.12, one + 0.35, one + 0.62, { spread = 1, beat = 0.85, neck = 0.2, tilt = 0.25 * s, tail = 0.3, chest = 0.06 }) -- крылья настежь
	k:pose(two - 0.45, two - 0.12, two + 0.35, two + 0.62, { pitch = -0.1, hinge = 1, tail = 0.9, neck = 0.3, look = 0.7 * s, fold = 0.6 }) -- хвост веером, взгляд вбок
	k:pose(three - 0.45, three - 0.12, three + 0.2, three + 0.45, { roll = -0.08 * s, look = -0.9 * s, tilt = -0.3 * s, neck = 0.16, spread = 0.8, beat = -0.45, tail = 0.4 }) -- через плечо
	for _, q in { one, two, three } do
		k:cue(q, "toss", 0.7)
		b:burst(q, where, 8, "spark", { speed = 10, spread = 90 })
		Craft.step(k, q - 0.4, s, 0.3)
	end
	b:spray(off + 0.4, on - 0.1, 0.16, where, 2, "steam", { speed = 5 })
	k:pose(off + 0.2, off + 0.5, on - 0.35, on - 0.2, { neck = -0.14, head = -0.16, chest = 0.05, ears = -0.5 }) -- строго
	k:look(off + 0.15, "thing", 0.9)
	k:pose(on - 0.25, on - 0.12, on - 0.05, on + 0.15, { neck = 0.12, jaw = -0.5, beat = 0.3 })
	k:cue(on - 0.15, "yip", 0.9)
	k:cue(on, "toss", 1)
	b:burst(on, where, 20, "spark", { speed = 17, spread = 100 })
	Ways.joy(k, on + 0.3, on + 1.2)
	return Ways.shed(k, b, on + 1)
end

-- Шутка: свет вылез из лампы, сел на нос и сидит. Скосил глаза, дунул, и тот вернулся.
local function firefly(k: any, b: any): any
	local t = begin(k, 0.7)
	local free, h, _, plan = shove(k, t)
	aside(k, free, 0.9, 0.1)
	local go = max(k:last()[1] - 0.2, h + 0.5)
	local sit = go + 1
	local puff = sit + 1.35
	local back = puff + 0.55
	local where = alive(k, b, { hits = { { h, 0.8 }, { back, 0.4 } }, off = { { go, back } }, flash = { back, back + 0.3 } })
	if plan then
		Craft.taps(k, plan, { h }, near(k, plan, where))
	end
	k:cue(h, "peck", 0.9)
	local function nose(): Vector3
		return b:tip("nose") + V3(0, 0.05 * k.h, 0)
	end
	b:put("ball", clamp(0.13 * k.h, 0.9, 2), "FFD23C", function(now: number): (any, any)
		if now < go or now > back then
			return nil, nil
		elseif now < sit then
			return b:fly(where, nose, go, sit, 1.2, now) + V3(0.6 * sin((now - go) * 13), 0.4 * sin((now - go) * 17), 0) * hill(now, go, go + 0.2, sit - 0.25, sit), nil
		elseif now > puff then
			return b:fly(nose, where, puff, back, 1.4, now), nil
		end
		return nose(), 1 + 0.14 * sin(now * 9)
	end, 0, true)
	if k:has("trunk") then
		Craft.show(k, "trunk", go, go + 0.5, back, back + 0.5, function(now: number): Vector3 -- свёрнут: опущенный лёг бы на снег
			return Craft.at(k, now) * V3(0, 0.42 * k.h, k:tip("nose").Z - 0.12 * k.h)
		end, 1.3)
	end
	k:look(go, "", 0)
	k:pose(sit - 0.5, sit - 0.1, sit + 0.1, sit + 0.4, { neck = 0.14, ears = 0.6 })
	k:pose(sit + 0.05, sit + 0.35, puff - 0.4, puff - 0.2, { head = -0.24, neck = 0.18, tilt = 0.14 * k.dir, ears = -0.3 })
	k:pose(puff - 0.35, puff - 0.1, puff - 0.05, puff + 0.05, { neck = 0.22, jaw = -0.25 })
	k:pose(puff - 0.04, puff + 0.06, puff + 0.2, puff + 0.45, { neck = -0.14, jaw = -0.3, shut = 0.6 })
	k:cue(puff, "gust", 0.6)
	b:burst(back, where, 12, "spark", { speed = 12, spread = 90 })
	Ways.joy(k, back + 0.1, back + 0.8)
	return Ways.shed(k, b, back + 0.6)
end


return {
	lantern = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "nebula_quetzal" then
			return quetzal(k, b)
		elseif k.s == "moon_moth" then
			return moth(k, b)
		elseif k.big then
			if k.kind == "paw" then
				return scare(k, b)
			elseif k:has("trunk") then
				return cap(k, b)
			elseif k:has("hornR") then
				return horn(k, b)
			elseif k.kind == "hoof" or k.kind == "hop" or k.kind == "low" then
				return stomp(k, b)
			end
		elseif k.joke then
			return firefly(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
