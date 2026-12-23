-- Прыжок сбоку: ARG вид прыжка (0 как было, 1..3 варианты). Первая стена с обычной скоростью, вторая втрое медленнее.
local Leap, PartyM = require(Shared.Leap), mod("Party")
Leap.style = ARG
local new = PartyM.new
PartyM.new = function(_, sled)
	local party = new(PartyM.parse("snow_markhor:normal:90,storm_wolf:normal:1"), sled)
	local at = party.sled.size.Z / 2 + 3
	for i, p in party.pets do p.row, p.lane, p.ahead = i, 0, at + p.rig.size.Z * 0.6 at += p.rig.size.Z * 1.25 + 4 end
	return party
end
setup({ "storm_wolf:normal:300" }, "sled_husky")
RunView.begin(true, 1, State.data.stats)
roll(2.6)
local function side(far) look(25, 43, 12, 25, 0, 15.5, 72) end
s.d, s.v, s.x = 600, 110, 0
local jumped = {}
local function go(to, wall, dt, each)
	while s.d < to do
		s.lead, s.x, s.vx = 200, 0, 0
		if s.d > wall - 34 and not jumped[wall] then jumped[wall] = true press.jump = true end
		press.steer = 0
		frame(dt) side(0)
		if each then snap() end
	end
end
go(655, 730, 1 / FPS)
cut("fast") go(850, 730, 1 / FPS, true)
go(872, 950, 1 / FPS)
cut("slow") go(1050, 950, 1 / FPS / 3, true)
return tapeOut()
