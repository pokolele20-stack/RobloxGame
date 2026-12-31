-- Сколько дороги закрывает один зверь: сотни номер зверя, десятки 0 вожаком и 1 вторым рядом, единицы 0 камера каюра и 1 камера пассажира, когда он целится вперёд.
-- Считает tools/promo/trailer/check.js (over), рядом кадры с той же записи.
local WHO = { [0] = "shatter_bull", "hoop_cobra", "inferno_dragon", "celestial_qilin", "phoenix", "astral_leviathan", "void_tarasque", "frost_mammoth", "prism_ceratops" }
local DOME = ARG // 1000 == 1 -- тысячи: 1 сани под куполом
ARG %= 1000
for id, name in { shatter_bull = "Shatter Bull", hoop_cobra = "Hoop Cobra" } do
	PetData.pets[id] = { id = id, zone = 0, rarity = 4, power = 60, size = 16, en = name, ru = name, bond = true, paid = true }
end
local who, second, guest = WHO[ARG // 100], ARG // 10 % 10 == 1, ARG % 10 == 1
local Party, Hills, PairView = mod("Party"), require(Shared.Hills), mod("PairView")
do local old = Party.reach Party.reach = function(pet, a, b) if a == 6 and b == 1 then return if (pet.s == who) == second then 9 else 1 end return old(pet, a, b) end end
local party
local AIM = 0
do local make = Party.new Party.new = function(...) party = make(...) return party end end
local other
if guest then
	local function human(shirt)
		local look = Instance.new("HumanoidDescription")
		for part, hex in { Head = "FFD8A8", LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = "2B2B4A", RightLeg = "2B2B4A" } do look[part .. "Color"] = Color3.fromHex(hex) end
		local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
		m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
		return m
	end
	char.Parent = nil
	me.Character = human("1D74D8") root = me.Character.HumanoidRootPart
	other = human("E0489D") other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
	PairView.init()
end
setup({ who .. ":normal:9000", "storm_wolf:normal:9000" }, "sled_husky", 1e6)
if guest then
	-- Добыча впереди: пассажир смотрит на неё, через упряжку.
	local prey, step = Party.petRig("leaf_pangolin", "normal", 9, 40, nil), PairView.step
	PairView.step = function(dt, st, p, ph, _, calm)
		if ph == "ride" then
			prey.model.Parent = WS
			mod("Animator").step(prey, 1 / 30, mod("Path").frame(st.d + 85, 9 * math.sin(st.t * 0.8), 0), "idle", 0)
		end
		return step(dt, st, p, ph, if ph == "ride" then { rig = prey } else nil, calm)
	end
	local pal = person("Olaf", {}, other) pal.UserId = 22 table.insert(env.players, pal)
	-- Сани у пассажира ведёт лента каюра, здесь её нет: едут сами, по тем же полосам.
	mod("PairTape").step = function(_, st, dt) st.d += st.v * dt st.t += dt st.x += (AIM - st.x) * (1 - math.exp(-5 * dt)) end
	RunView.begin(false, 1, State.data.stats, nil, nil, 1, nil, nil, nil, { drive = false, id = 22, name = "Olaf", team = me.attrs.Team, sled = "sled_husky" })
	PairView.go(1)
	roll(7)
else
	RunView.begin(false, 1, State.data.stats)
	roll(2.6)
end
s.wildNext = 999
local X = { 0, -8, 8 }
local function go(sec, name)
	cut(name)
	for i = 1, math.floor(sec * FPS) do
		AIM = X[math.floor(i / sec / FPS * 2.99) + 1]
		s.lead, s.ghost, s.v = 90, 9, 105
		if DOME then s.dome = math.max(0, 4.45 - i / FPS % 5) end
		press = { steer = math.clamp((AIM - s.x) * 0.3 - s.vx * 0.03, -1, 1) }
		frame(1 / FPS)
		if i % 5 == 0 then snap() end
	end
end
wipe(s.d - 50, s.d + 700)
go(1.5, "разгон") go(3, "прямая")
local h = Hills.list[1]
s.d = h.a - 150 wipe(s.d - 50, h.foot + 200)
roll(0.8)
go((h.foot - s.d) / 105 + 0.4, "горка")
return tapeOut()
