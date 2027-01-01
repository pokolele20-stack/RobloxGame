-- Начало заезда: упряжка вбегает из двора и на ходу встаёт в постромки. SCENE=gather strip.sh eye|side1..side6 [_wide]. eye: камера игры, side3: третий зверь сбоку.
local arg = "--ARG"
local who = tonumber(string.match(arg, "side(%d)"))
local Party = mod("Party")
env.view = if string.find(arg, "_wide") then Vector2.new(1280, 720) else Vector2.new(844, 390)
Hud.init()
local SET = {
	a = { "storm_wolf:normal:900", "snow_markhor:normal:300", "sun_lion:normal:200", "frost_jerboa:normal:100", "leaf_pangolin:normal:60", "grove_tortoise:normal:40" },
	b = { "frost_jerboa:normal:1", "snow_markhor:normal:1" },
	d = { "frost_mammoth:normal:300", "astral_leviathan:normal:300", "candy_kraken:normal:300", "dune_secretary:normal:300", "grove_tortoise:normal:300" },
	c = { "frost_mammoth:normal:900", "crystal_dragon:normal:800", "moss_shoebill:normal:400", "frost_narwhal:normal:300", "yeti_king:normal:200", "void_tarasque:normal:60" },
}
local pets, t = team(SET[string.match(arg, "_set(%a)") or "a"])
State.set(state({ speed = 900, pets = pets, team = t, best = 2400, runs = 4, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky" }))
local party
local old = Party.new
Party.new = function(...) party = old(...) return party end
RunView.begin(false, 977, State.data.stats)
-- _num: сколько места между телом зверя (хвост и грива тоже) и санями с седоками, пока он обегает их
local num, room, Stretch, side = string.find(arg, "_num") ~= nil, {}, mod("Stretch"), 0
local function gauge()
	local f, half, long = party.frame, math.max(party.sled.size.X / 2, 2.6), party.sled.size.Z / 2
	side = half
	for i, p in party.pets do
		local r, tall = Stretch[p.rig.id], p.rig.size.Y -- морда, хвост и полоса, дальше которой он на бегу не достаёт
		local w = f:ToObjectSpace(p.rig.at or p.rig:node(1))
		local fx, fz = w.LookVector.X, w.LookVector.Z
		local len = math.sqrt(fx * fx + fz * fz)
		fx /= len fz /= len
		for n = 0, 20 do for _, way in { -1, 1 } do
			local along, out = (r[1] + r[2]) * tall * n / 20 - r[2] * tall, way * r[3] * tall
			local x, z = w.X + fx * along - fz * out, w.Z + fz * along + fx * out
			local dx, dz = math.max(math.abs(x) - half, 0), math.max(math.abs(z) - long, 0)
			local gap = if dx == 0 and dz == 0 then math.abs(x) - half else math.sqrt(dx * dx + dz * dz)
			if gap < (room[i] or { 99 })[1] then room[i] = { gap, party.call or -1, x, z, tall } end
		end end
	end
end
local spun, last = {}, {}
local function spin() for i, p in party.pets do local l = (p.rig.at or p.rig:node(1)).LookVector local w = math.atan2(l.X, l.Z) if last[i] then local d = math.abs((w - last[i] + math.pi) % (2 * math.pi) - math.pi) if d > (spun[i] or { 0 })[1] then spun[i] = { d, party.call or -1 } end end last[i] = w end end
local cam, top, was = WS.CurrentCamera, {}, {}
for k = 1, math.floor(30 * (tonumber(string.match(arg, "_l(%d+)")) or 2)) do
	frame(1 / 30)
	gauge() spin()
	for i, p in party.pets do
		local P = p.rig.at and p.rig.at.Position or p.neck
		top[i] = math.max(top[i] or 0, was[i] and k > 2 and (P - was[i]).Magnitude or 0)
		was[i] = P
	end
	if who then
		local p = party.pets[who]
		local h = math.max(p.rig.height, p.rig.size.Z * 0.75)
		local o = p.rig:node(1).Position
		cam.FieldOfView = 30
		cam.CFrame = CFrame.lookAt(o + Vector3.new((if p.lane > 0 then 1 else -1) * h * 2.9, h * 0.35, 0), o)
	end
	if not num then snap() end
end
for i, p in party.pets do print(i, p.rig.s or p.s, p.row, p.lane, string.format("за кадр до %.2f", top[i])) end
for i, r in spun do print(string.format('поворот %d %s %.0f° за кадр на %.2f', i, party.pets[i].rig.id, math.deg(r[1]), r[2])) end
for i, r in room do print(string.format('просвет %d %s %.2f на %.2f с, x %.1f z %.1f, рост %.1f, сани %.1f', i, party.pets[i].rig.id, r[1], r[2], r[3], r[4], r[5], side)) end
return if num then '' else tapeOut()
