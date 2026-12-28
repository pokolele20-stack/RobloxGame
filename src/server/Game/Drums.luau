--!strict
-- Барабаны у костра: сервер следит только за тем, кто на каком месте. Ритм идёт по часам, его считают клиенты (Shared/Drums).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared").Drums)
local Places = require(script.Parent.Places)

local Drums = {}
local seats: { [number]: Player } = {}
local function use(player: Player, kind: string, a: number)
	if kind ~= "play" or a < 1 or a > Rules.SEATS or a % 1 ~= 0 or seats[a] then
		return
	end
	local at = Rules.seat(a).Position
	if not Places.near(player, at + Vector3.new(0, 3, 0), Rules.REACH) then
		return
	end
	seats[a] = player
	Places.set(player, "drums", "play", a, Rules.walk(Places.far(player, at)))
end
local function gone(player: Player)
	for i, one in seats do
		if one == player then
			seats[i] = nil
		end
	end
end
function Drums.Init()
	Places.add("drums", { use = use, gone = gone })
end
return Drums
