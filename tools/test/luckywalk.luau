-- Счастливое яйцо: числа движения на всех восьми и кадры для tools/preview/luckysheet.py film.
-- python3 tools/test/bundle.py tools/test/luckywalk.luau && luau out/test.luau            числа
-- luau out/test.luau -a film | OUT=папка python3 -I tools/preview/luckysheet.py frames       позы в json
require("Cf")
local Lucky = require("LuckyEgg")
local V = Vector3.new
local CAP = { snow = V(0, 5.05, 0), pine = V(0, 5.05, 0), crystal = V(0.027, 4.966, 0.008), desert = V(0, 5.05, 0), candy = V(0, 4.55, 0), lava = V(0, 5.05, 0), shroom = V(0, 5.05, 0), space = V(0, 5.05, 0) }
local TAIL = { pine = V(-2.9, 5.0, 0.1), desert = V(-1.5, 3.1, 1.5), lava = V(-1.4, 3.0, 1.3), space = V(-1.7, 3.2, 1.2) }
local ORDER = { "snow", "pine", "crystal", "desert", "candy", "lava", "shroom", "space" }
local ACTS = { "stand", "notice", "run", "caught", "sit", "nest" }
local FPS = 60

-- Кадры действия: act, что было до него, сколько секунд, как едет точка под яйцом.
local PLAN = {
	stand = { lead = 3.8, time = 1.9 },
	notice = { lead = 1.9, time = 1.75, at = { 0, 0.1, 0.4, 0.55, 0.68, 0.82, 0.98, 1.4 } },
	run = { lead = 2.5, time = 1.1, speed = 5.5, own = true },
	caught = { lead = 2.6, time = 2.6, own = true, high = 2.4 },
	sit = { lead = 1.9, time = 1.6 },
	nest = { lead = 2.6, time = 1.6, own = true, high = 2.4, from = "caught", act = "sit" }, -- из рук сразу в гнездо
}
local function play(world, act, see)
	local plan = PLAN[act]
	local egg = Lucky.new(world, { Cap = CAP[world], Tail = TAIL[world] })
	local d, dt, high = 0, 1 / FPS, 0
	if plan.own then
		for _ = 1, 30 do egg:step(dt, CFrame.new(0, 0, 0)) end
		egg:act(plan.from or act)
	end
	for i = 1, math.round((plan.lead + plan.time) * FPS) do
		local t = i / FPS
		d += (plan.speed or 0) * math.min(1, t / 0.5) * dt
		high = if plan.high then plan.high * math.min(1, t / 0.35) * (if plan.from then math.clamp((plan.lead + 0.35 - t) / 0.4, 0, 1) else 1) else 0
		if plan.from and t >= plan.lead then egg:act(plan.act) end
		if not plan.own and t >= plan.lead and egg.now ~= act then egg:act(act) end
		if act == "notice" and egg.now == "notice" and egg.t > 1.25 then egg:act("stand") plan = { lead = plan.lead, time = plan.time, own = true } end
		local root = CFrame.new(0, high, -d)
		egg:step(dt, root)
		see(t, egg, root, t >= plan.lead)
	end
end

local function pivots(world)
	return { Body = V(0, 0, 0), Cap = CAP[world], Tail = TAIL[world], LegL = V(-0.95, 2.3, 0), LegR = V(0.95, 2.3, 0), FootL = V(-1.15, 0.55, 0), FootR = V(1.15, 0.55, 0) }
end
-- Узлы позы строками: место точки вращения и поворот.
local function nodes(egg, world)
	local out, all = {}, pivots(world)
	for name, at in egg.pose do
		local p = (at * CFrame.new(all[name])).Position
		local n = { string.format("%.4f,%.4f,%.4f", p.X, p.Y, p.Z) }
		for _, x in at.m do table.insert(n, string.format("%.4f", x)) end
		table.insert(out, string.format('"%s":[%s]', name, table.concat(n, ",")))
	end
	return out
end

if (...) == "rest" then -- как яйцо сидит в гнезде: по этой позе tools/sculpt/shells.py ставит ноги скорлупе
	PLAN.sit.time = 5
	local rows = {}
	for _, world in ORDER do
		local egg
		play(world, "sit", function(_, now) egg = now end)
		local out = nodes(egg, world)
		table.sort(out)
		table.insert(rows, string.format('"%s": {%s}', world, table.concat(out, ", ")))
	end
	print("{" .. table.concat(rows, ",\n ") .. "}")
	return
end
-- Rig.place в игре ставит узлы от корпуса: поза через apply обязана выйти той же. Отдаёт худшее расхождение.
local function rigged(egg, world, k)
	local all, by, worst = pivots(world), {}, 0
	egg.pivots = all
	egg:apply({ scale = k, shift = function(_, name, at) by[name] = at end })
	for name, at in egg.pose do
		local got = if name == "Body" then by.Body else by.Body * CFrame.new(all[name] * k) * by[name]
		for _, p in { V(0, 0, 0), V(1, 2, 3) } do
			local want = (at * (all[name] + p)) * k
			worst = math.max(worst, (got * (p * k) - want).Magnitude)
		end
	end
	return worst
end

if (...) == "film" then
	local COUNT = tonumber((select(2, ...))) or 8 -- второе слово: сколько кадров в действии
	for _, world in ORDER do
		for _, act in ACTS do
			if act == "nest" then continue end
			local plan, k = PLAN[act], 0
			local shoe = Lucky.SHOES[world]
			local time = if act ~= "run" then plan.time elseif shoe.glide then 1.2 else 1.55 / 0.56 / plan.speed / shoe.cad -- бег: ровно один круг
			play(world, act, function(t, egg, root)
				local want = plan.lead + (if plan.at then plan.at[k + 1] or 9 else k * time / (COUNT - (if act == "sit" then 1 else 0)))
				if k < COUNT and t >= want - 1e-6 then
					k += 1
					local out = nodes(egg, world)
					table.insert(out, string.format('"t":%.2f,"d":%.3f', t - plan.lead, -root.Position.Z))
					print(world .. " " .. act .. " {" .. table.concat(out, ",") .. "}")
				end
			end)
		end
	end
	return
end

for _, act in ACTS do
	for _, world in ORDER do
		local k = Lucky.SHOES[world]
		local off, slip, low, short, long, jump, lean, high, belly = 0, 0, 9, 9, 0, 0, 0, 0, 9
		local who, lowt = "", 0
		local was, wasPose, wasRoot = {}, nil, nil
		play(world, act, function(t, egg, root, on)
			for i, f in egg.foot do
				local name = if i == 1 then "FootL" else "FootR"
				local s = if i == 1 then -1 else 1
				local at = root * egg.pose[name]
				local toe, heel = at * V(s * 1.15, 0, -k.toe), at * V(s * 1.15, 0, k.heel)
				if on or act == "sit" then
					if math.min(toe.Y, heel.Y) < low then lowt = t - PLAN[act].lead end
					low = math.min(low, toe.Y, heel.Y)
				end
				local hold = if f.pitch < 0 then toe else heel
				if f.mode == "down" and was[i] and was[i].mode == "down" and egg.now ~= "sit" and on then
					local before = if f.pitch < 0 then was[i].toe else was[i].heel
					slip = math.max(slip, (V(hold.X, 0, hold.Z) - V(before.X, 0, before.Z)).Magnitude * FPS)
				end
				if on and act == "stand" and f.mode == "swing" then off = math.max(off, math.abs((egg.pose.Body * V(0, 4.05, 0)).X + s * 1.15)) end
				was[i] = { mode = f.mode, toe = toe, heel = heel }
				local hip, ankle = root * egg.pose.Body * V(s * 0.95, 2.3, 0), at * V(s * 1.15, 0.55, 0)
				if on then short, long = math.min(short, (hip - ankle).Magnitude), math.max(long, (hip - ankle).Magnitude) end
			end
			if on then
				local b = egg.pose.Body
				lean = math.max(lean, math.deg(math.acos(math.clamp(b.UpVector.Y, -1, 1))))
				high, belly = math.max(high, (b * V(0, 1.75, 0)).Y - 1.75), math.min(belly, (b * V(0, 1.75, 0)).Y)
			end
			if wasPose then
				for name, at in egg.pose do
					local pivot = if name == "Cap" then CAP[world] elseif name == "Tail" then TAIL[world] else V(0, 2, 0)
					local j = (at * pivot - wasPose[name] * pivot).Magnitude
					if j > jump then jump, who = j, name .. string.format(" %.2f", t - PLAN[act].lead) end
				end
			end
			wasPose, wasRoot = table.clone(egg.pose), root
		end)
		print(string.format("%-6s %-7s едет %.2f/с  подошва %+.2f (%.2f)  нога %.2f…%.2f  рывок %.2f %-10s  крен %2.0f°  выше %+.2f  низ яйца %.2f  вес мимо опоры %.2f", act, world, slip, low, lowt, short, long, jump, who, lean, high, belly, off))
	end
end
for _, world in ORDER do
	local bad = 0
	for _, act in ACTS do
		play(world, act, function(_, egg) bad = math.max(bad, rigged(egg, world, 1.3)) end)
	end
	assert(bad < 1e-3, world .. ": Rig ставит узлы не туда, " .. bad)
end
print("Rig: узлы там же, где в позе")
