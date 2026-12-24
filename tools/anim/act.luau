-- Проба игры телом (src/client/Acting.luau) на одном звере, дописывается в tools/anim/film.py.
local h = rig.height
local a = Acting.new(CFrame.identity)
rig.anim.act = a
local walk = h * 0.28
local T1 = { { 0, 0, h * 1.6, yaw = 0 }, { 0.5, 0, h * 1.6 }, { 1.1, 0, 0, how = "leap", high = h * 0.5 }, { 1.4, 0, -h * 0.25, how = "slide" }, { 3.2, 0, -h * 0.25 },
	{ 5.4, -h * 0.9, -h * 0.9 }, { 6.4, -h * 0.9, -h * 0.9, yaw = 0 }, { 8, -h * 0.9, -h * 0.9, yaw = -1.6 }, { 20, -h * 0.9, -h * 0.9 } }
local where = Acting.path(T1)
for i, m in { { "roar", 1.6, 1.5 }, { "stomp", 8.2, 1 }, { "rear", 9.3, 1.7 }, { "shake", 11.1, 1.1 }, { "howl", 12.3, 2.2 }, { "flare", 14.6, 1.3 }, { "whip", 15.9, 0.9 }, { "crouch", 16.8, 1 }, { "sneeze", 17.8, 1.2 }, { "land", 19, 0.9 } } do
	Acting.add(a, m[1], m[2], m[3], 1, if i % 2 == 0 then 1 else -1)
end
local slip, who, when, jerk, jwho, jwhen = 0, "", 0, 0, "", 0
local mark, past = {}, {}
local t = 0
while t < 20 do
	local dt = 1 / 60
	t += dt
	a.t = t
	local at, mood, speed = Acting.follow(a, rig.anim, where(t))
	Beast.step(rig, dt, at, mood, speed)
	-- Стоящая лапа: щиколотка не уходит вбок и назад.
	for _, l in rig.anim.b.legs do
		local s = a.legs[l.name]
		local node = rig.nodes[rig.index[if l.bones[3] ~= "" then l.bones[3] else l.bones[2]]]
		local p = node.world.Position
		local m = mark[l.name]
		if s and s.on and not a.drag then
			if m and m.p == s.p then
				local d = Vector3.new(p.X - m.at.X, 0, p.Z - m.at.Z).Magnitude / h
				if d > slip and l.bones[3] ~= "" then slip, who, when = d, l.name, t end
			elseif not m then
				mark[l.name] = { p = s.p, at = p, n = 0 }
			end
		else
			mark[l.name] = nil
		end
	end
	for _, n in rig.nodes do
		local p = n.world.Position
		local q = past[n.name]
		if q then
			local v = p - q.p
			if q.v and (v - q.v).Magnitude / h > jerk and t > 0.2 then jerk, jwho, jwhen = (v - q.v).Magnitude / h, n.name, t end
			q.p, q.v = p, v
		else
			past[n.name] = { p = p }
		end
	end
	if math.floor(t * 30) ~= math.floor((t - dt) * 30) then
		local row = {}
		for _, n in rig.nodes do local w = {} for i = 1, 12 do w[i] = string.format("%.3f", n.world[i]) end table.insert(row, table.concat(w, ",")) end
		print("idle|" .. (if rig.eye.Transparency == 1 then "1" else "0") .. "|" .. table.concat(row, ";") .. "|")
	end
end
print(string.format("%-20s скольжение %4.1f%% %-6s в %5.2f   рывок %4.1f%% %-8s в %5.2f", D.id, slip * 100, who, when, jerk * 100, jwho, jwhen))
