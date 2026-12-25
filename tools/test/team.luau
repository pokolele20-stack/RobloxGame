-- Упряжка и хранитель в настоящем заезде: новый код против прежнего. Нужно место, где рядом с Client лежит ClientOld.
-- Печатает худшее расхождение костей, верёвок и саней, цену кадра и мусор.
local RS = game:GetService("ReplicatedStorage")
local Scripts = game:GetService("StarterPlayer").StarterPlayerScripts
_G.TestEnv = _G.TestEnv or { player = { attrs = {}, GetAttribute = function() end }, players = {}, view = Vector2.new(1280, 720), gui = Instance.new("Folder") }
local Sim, Balance = require(RS.Shared.Sim), require(RS.Shared.Balance)
local ORDER = require(RS.Shared.PetData).order
local TEAM = {}
for k = 1, 2 do
	TEAM[k] = {}
	for i = 1, 5 do table.insert(TEAM[k], ORDER[(i * 7 + k * 3) % #ORDER + 1]) end
end

local function play(side, zone, names)
	local f = Scripts[side]
	local Rig, Party, Guard, TrackView = require(f.Rig), require(f.Party), require(f.Guard), require(f.TrackView)
	math.randomseed(5)
	local team = {}
	for _, id in names do
		table.insert(team, { s = id, m = "normal", level = 30 })
	end
	local s = Sim.new(4242, { speed = 400, force = 160, cruise = 150, shields = 9, magnet = 6, nitro = 1, basket = 9, coins = 1 }, false, nil, zone)
	local party = Party.new(team, "sled_husky") :: any
	Guard.spawn(zone, 1, 60, true)
	local out, spent, worst, junk, count = {}, { party = 0, guard = 0 }, 0, 0, 0
	for n = 1, 900 do
		local dt = if n % 53 == 0 then 1 / 25 else 1 / 60
		s.lead, s.shields = 40 + 30 * math.sin(n / 200), 9
		Sim.step(s, dt, { steer = if n % 70 == 0 then 1 elseif n % 70 == 35 then -1 else 0, jump = n % 110 == 0, nitro = false })
		local g, c = gcinfo(), os.clock()
		party:update(dt, s.d, s.x, s.y, s.v, s.vx, "run", s, false)
		local c2 = os.clock()
		Guard.chase(dt, s, false)
		local c3 = os.clock()
		g = gcinfo() - g
		if g >= 0 then junk += g count += 1 end
		spent.party += c2 - c
		spent.guard += c3 - c2
		local ropes = {}
		for i, part in Rig.moveParts do ropes[part] = Rig.moveFrames[i] end
		table.clear(Rig.moveParts) table.clear(Rig.moveFrames)
		local row = { party.frame }
		for _, line in party.lines do table.insert(row, ropes[line] or line.CFrame) end
		for _, p in party.pets do
			table.insert(row, ropes[p.rope] or p.rope.CFrame)
			table.insert(row, CFrame.new(p.rope.Size * 0.5))
			table.insert(row, p.rig.root)
			for i = 1, #p.rig.nodes, 3 do table.insert(row, p.rig.nodes[i].world) end
		end
		for _, node in (Guard.rig :: any).nodes do table.insert(row, node.world) end
		out[n] = row
		if n % 90 == 0 then task.wait() end
	end
	party:destroy()
	Guard.clear()
	return out, spent, junk / count
end

for zone, names in TEAM do
	local zone = zone * 3 - 1
	local a, sa, ja = play("ClientOld", zone, names)
	local b, sb, jb = play("Client", zone, names)
	local worst, where, first = 0, "", nil
	for n, row in a do
		for i, cf in row do
			local to = b[n][i]
			local gap = math.max((cf.Position - to.Position).Magnitude / 10, (cf.LookVector - to.LookVector).Magnitude, (cf.UpVector - to.UpVector).Magnitude)
			if gap > 0.003 and not first then first = `кадр {n} строка {i}` end
			if gap > worst then worst, where = gap, `кадр {n} строка {i} из {#row}` end
		end
	end
	print(string.format("мир %d, зверей %d: упряжка %.0f -> %.0f мкс, хранитель %.0f -> %.0f мкс, мусор %.0f -> %.0f КБ за кадр, расхождение %.5f (%s), первое %s", zone, #names, sa.party / 900 * 1e6, sb.party / 900 * 1e6, sa.guard / 900 * 1e6, sb.guard / 900 * 1e6, ja, jb, worst, where, tostring(first)))
end
return 1
