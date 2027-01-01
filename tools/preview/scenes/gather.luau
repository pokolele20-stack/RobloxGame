-- Начало заезда: упряжка вбегает из двора и на ходу встаёт в постромки. SCENE=gather strip.sh eye|side1..side6 [_wide]. eye: камера игры, side3: третий зверь сбоку.
local arg = "--ARG"
local who = tonumber(string.match(arg, "side(%d)"))
local Party = mod("Party")
env.view = if string.find(arg, "_wide") then Vector2.new(1280, 720) else Vector2.new(844, 390)
Hud.init()
local SET = {
	a = { "storm_wolf:normal:900", "snow_markhor:normal:300", "sun_lion:normal:200", "frost_jerboa:normal:100", "leaf_pangolin:normal:60", "grove_tortoise:normal:40" },
	b = { "frost_jerboa:normal:1", "snow_markhor:normal:1" },
	c = { "frost_mammoth:normal:900", "crystal_dragon:normal:800", "moss_shoebill:normal:400", "frost_narwhal:normal:300", "yeti_king:normal:200", "void_tarasque:normal:60" },
}
local pets, t = team(SET[string.match(arg, "_set(%a)") or "a"])
State.set(state({ speed = 900, pets = pets, team = t, best = 2400, runs = 4, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky" }))
local party
local old = Party.new
Party.new = function(...) party = old(...) return party end
RunView.begin(false, 977, State.data.stats)
local cam, top, was = WS.CurrentCamera, {}, {}
for k = 1, math.floor(30 * (tonumber(string.match(arg, "_l(%d+)")) or 2)) do
	frame(1 / 30)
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
	snap()
end
for i, p in party.pets do print(i, p.rig.s or p.s, p.row, p.lane, string.format("за кадр до %.2f", top[i])) end
return tapeOut()
