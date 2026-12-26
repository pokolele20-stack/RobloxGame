-- Сцена смены мест без Roblox: python3 tools/test/bundle.py tools/test/swapact.luau; luau out/test.luau <- пишет кадры JSON для out/swapnum.
require("Cf")
local Act, Moves, Hills = require("SwapAct"), require("SwapMoves"), require("Hills")
local V3, A = Vector3.new, CFrame.Angles
-- __OLD и __NEW: мерки двух тел, { сустав в осях родителя, середина детали от сустава, размер }.
local function man(list)
	local joints = {}
	for name, j in list do
		joints[name] = { base = CFrame.new(j[1], j[2], j[3]), low = CFrame.new(j[4], j[5], j[6]), size = V3(j[7], j[8], j[9]) }
	end
	return Act.skel(joints)
end
local skel, mate = man(__OLD), man(__NEW)
local hill = Hills.list[__HILL]
local long = hill.land - hill.lip
local function tilt(t)
	local u = t / 1.3
	local d = hill.lip + u * long
	local pitch = math.atan((Hills.height(d + 3) - Hills.height(d - 3)) / 6)
	local fly = math.clamp(u, 0, 1)
	local rear = 0.1 * math.clamp(fly / 0.04, 0, 1) * math.clamp((1 - fly) / 0.04, 0, 1) + 0.34 * math.sin(math.pi * math.clamp(fly / 0.42, 0, 1)) + 0.2 * math.sin(math.pi * math.clamp((fly - 0.6) / 0.4, 0, 1))
	return A(pitch, 0, 0) * CFrame.new(0, 0.1, 0) * A(rear, 0, 0)
end
local function ons(on) local o = {} for k, p in on do table.insert(o, string.format('"%s":[%.4f,%.4f,%.4f]', k, p.X, p.Y, p.Z)) end return table.concat(o, ",") end
local move = Moves[__WAY]
local out = {}
local function world(t)
	local base = tilt(t)
	return { tilt = tilt, real = base, palms = move.palms, sight = { road = base * V3(0, 6, -40), guard = base * V3(0, 12, 60), hind = base * V3(0, 5, 5.5), rein = base * V3(0.4, 7, -4), mate = base * V3(0, 7, 0) } }
end
local lift = Act.fit(move.new, mate, move.from, move.over, world)
Act.fit(move.old, skel, move.from, move.over, world, lift)
local function n(x) return string.format("%.5f", x) end
local function cf(c) local m, p = c.m, c.Position local s = n(p.X) .. "," .. n(p.Y) .. "," .. n(p.Z) for i = 1, 9 do s ..= "," .. n(m[i]) end return "[" .. s .. "]" end
-- Экранное время: замедление как у PairTape.tempo.
local function pace(tau, old)
	if tau <= 0 then return 0.75 elseif tau >= 1 then return 0.85 end
	local u, v = math.clamp(tau / 0.2, 0, 1), math.clamp((tau - 0.7) / 0.26, 0, 1)
	return (0.75 + 0.1 * tau) / (1 + (if old then __KO else __KN) * u * u * (3 - 2 * u) * (1 - v * v * (3 - 2 * v)))
end
for _, who in { true, false } do
	for _, fps in { __FPS } do
		local t = move.from
		while t < move.over do
			local w = { tilt = tilt, real = tilt(t), palms = move.palms, lift = lift, sight = {} }
			local a, b = Act.mass(move.old, t, w), Act.mass(move.new, t, w)
			local base = tilt(t)
			local function eyes(p, role) return p + V3(0, 1.4 * math.cos(Act.track(role.pitch, t)), 0) end
			w.sight = { road = base * V3(0, 6, -40), guard = base * V3(0, 12, 60), hind = base * V3(0, 5, 5.5), rein = base * V3(0.4, 7, -4), mate = eyes(b, move.new) }
			local fa, ma = Act.pose(move.old, skel, t, w)
			w.sight.mate = eyes(a, move.old)
			local fb, mb = Act.pose(move.new, mate, t, w)
			local row = {}
			for i, f in { fa, fb } do
				local ps = {}
				for _, k in Act.ORDER do table.insert(ps, `"{k}":{cf(f.parts[k])}`) end
				local ts = {}
				for _, k in Act.ORDER do table.insert(ts, `"{k}":{cf(f.turn[k])}`) end
				local ms = {}
				for k, v in (if i == 1 then ma else mb) do table.insert(ms, `"{k}":{n(v)}`) end
				local c = if i == 1 then a else b
				table.insert(row, `\{"root":{cf(f.root)},"p":\{{table.concat(ps, ",")}},"t":\{{table.concat(ts, ",")}},"m":\{{table.concat(ms, ",")}},"on":\{{ons(f.on)}},"c":[{n(c.X)},{n(c.Y)},{n(c.Z)}]}`)
			end
			table.insert(out, `\{"who":{if who then 1 else 2},"fps":{fps},"t":{n(t)},"f":{cf(base)},"o":{row[1]},"n":{row[2]}}`)
			t += pace(t / 1.3, who) / fps
		end
	end
end
print(table.concat(out, "\n"))
