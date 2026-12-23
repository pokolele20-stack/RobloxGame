-- Видно ли дорогу за выросшей упряжкой: те же звери на уровнях 1, 10 и 20. Доля дороги, закрытой телами зверей, и кадры.
local Controls, Sim, Party = mod("Controls"), require(Shared.Sim), mod("Party")
Hud.init()
local XP = { [1] = 0, [10] = PetData.levelXp(10) + 1, [20] = PetData.levelXp(20) + 1 }
local TEAMS = {
	start = { "frost_jerboa", "leaf_pangolin", "snow_markhor" },
	mid = { "frost_mammoth", "storm_wolf", "sun_lion", "snow_markhor", "moss_shoebill" },
	late = { "void_tarasque", "inferno_dragon", "yeti_king", "astral_leviathan", "celestial_qilin" },
}
local party
local make = Party.new
Party.new = function(...) party = make(...) return party end
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local sim
local new = Sim.new
Sim.new = function(...) sim = new(...) return sim end
local lines = {}
for name, ids in TEAMS do
	for level, xp in XP do
		local list = {}
		for i, id in ids do list[i] = `{id}:normal:{xp}` end
		local pets, t = team(list)
		State.set(state({ speed = 9000, pets = pets, team = t, best = 9000, runs = 9 }))
		RunView.begin(false, 977, State.data.stats)
		local hid, all = 0, 0
		for f = 1, 300 do
			sim.lead, sim.ghost = 90, 9
			frame(1 / 30)
			if f > 150 and f % 10 == 0 then
				local cam = WS.CurrentCamera.CFrame
				local eye = cam.Position
				for d = 30, 160, 8 do for x = -21, 21, 7 do
					-- Точка на препятствии впереди морд, луч от неё к камере.
					local at = mod("Path").frame(sim.d + d, x, 3).Position
					local hit = false
					for _, p in party.pets do
						local size, c = (p.rig.full or p.rig.size) * Vector3.new(0.7, 0.9, 0.85), p.rig.frame or p.rig.nodes[1].world
						local a, b = c:PointToObjectSpace(eye) - Vector3.new(0, size.Y / 2, 0), c:PointToObjectSpace(at) - Vector3.new(0, size.Y / 2, 0)
						a, b = a / size * 2, b / size * 2
						local v = b - a
						local u = math.clamp(-a:Dot(v) / v:Dot(v), 0, 1)
						if (a + v * u).Magnitude < 1 then hit = true end
					end
					all += 1 if hit then hid += 1 end
				end end
			end
		end
		table.insert(lines, string.format("%-6s ур. %2d: закрыто %4.1f %%, рост %.1f, длина упряжки %.0f, камера %.0f вверх", name, level, hid / all * 100, party.pets[1].rig.height, party.length, WS.CurrentCamera.CFrame.Position.Y))
		shot(`growth_{name}_{level}`)
		party:destroy()
	end
end
table.sort(lines)
print(table.concat(lines, "\n"))
return done()
