--!strict
-- Начало игры: логово йети. Стоит на месте лагерной пещеры, пока идёт вход, потом убирается.
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local World = require(script.Parent.World)

local Den = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles

Den.LAIR = CF(96, 0, -150) * A(0, 2.5, 0) * CF(0, 0, 10) -- порог: вход в -Z, глубина в +Z
Den.BED = Den.LAIR * CF(0, 0, 47) -- где лежит йети
Den.HOLE = Den.LAIR * CF(34, 0, 17) -- пролом в стене, со стороны дороги
local SPIKES = { { 4, 40.5, 20 }, { -9, 41, 26 }, { 15, 40, 40 }, { -3, 42.4, 46 }, { -20, 37.5, 34 }, { 7, 36, 9 }, { -8, 36, 12 }, { 16, 40, 30 } }

local folder: Folder? = nil
local wall: Model? = nil
local gone: { [Instance]: Instance } = {}
Den.spikes = {} :: { { at: CFrame, model: Model } }

-- Прячет то из лагеря, что стоит на месте логова и на пути к саням.
local function clear(root: Instance)
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and (m.Name == "cave" or m.Name == "fence" and math.abs(m.WorldPivot.X - 55) < 50 and m.WorldPivot.Z < -150) then
			gone[m] = m.Parent :: Instance
		end
	end
	for m in gone do
		m.Parent = nil
	end
end

function Den.build()
	local f = Instance.new("Folder")
	f.Name, f.Parent = "Den", Rig.root
	folder = f
	clear(workspace)
	local L = Den.LAIR
	for _, id in { "den", "den_face", "den_shell" } do
		Rig.static(id, nil, L, nil, f)
	end
	wall = Rig.static("den_wall", nil, L, nil, f)
	for i, s in SPIKES do
		local at = L * CF(s[1], s[2] - 9, s[3]) * A(0, i, 0)
		table.insert(Den.spikes, { at = at, model = Rig.static("den_spike", 6 + (i * 7 % 5), at, nil, f) })
	end
	-- Натасканное добро
	local function put(id: string, x: number, y: number, z: number, turn: number, tip: number?)
		Rig.static(id, nil, L * CF(x, y, z) * A(0, turn, 0) * A(tip or 0, 0, 0), nil, f)
	end
	put("sled_husky", 24, 0, 52, 2.4, 0.5)
	put("sled_start", -26, 2, 46, 0.6, -0.4)
	put("lantern", -20.5, 0, 22, 0.4)
	put("lantern", 18, 0, 57, 2)
	put("chest", -22, 0, 36, -2.6)
	put("flag", -26, 0, 33, 1)
	for _, l in { { -20, 8, 21, 30, "FFB14A", 1.5 }, { 18, 8, 57, 30, "FFB14A", 1.4 }, { -6, 12, 18, 30, "FFC98A", 1 }, { -9, 30, 33, 46, "9FEBFF", 1.2 } } :: { { any } } do
		local spot = Make.anchor(L * CF(l[1], l[2], l[3]), f)
		local lamp = Instance.new("PointLight")
		lamp.Range, lamp.Color, lamp.Brightness, lamp.Parent = l[4], Color3.fromHex(l[5]), l[6], spot
	end
end
-- Цела ли стена.
function Den.whole(on: boolean)
	if wall then
		wall.Parent = if on then folder else nil
	end
end
-- inside: 0 снаружи, 1 в глубине: дневной свет уходит.
function Den.light(inside: number)
	World.indoors, World.gloom = inside > 0.02, 0.45 * math.clamp(inside, 0, 1)
end
function Den.clear()
	Den.light(0)
	if folder then
		folder:Destroy()
	end
	if wall then
		wall:Destroy()
	end
	for m, parent in gone do
		m.Parent = parent
	end
	folder, wall = nil, nil
	table.clear(gone)
	table.clear(Den.spikes)
end

return Den
