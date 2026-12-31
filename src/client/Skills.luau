--!strict
-- Что даёт зверю ступень: сила и умения, у каждого своя картинка. Список для сцены вылупления и окна питомцев.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Packs = require(Shared:WaitForChild("Packs"))
local L = require(script.Parent.L10n)

export type Skill = { pic: string, name: string, text: string }
local PICS = { { "magnet", "Magnet" }, { "shields", "s_shield" }, { "nitro", "s_nitro" }, { "basket", "egg_snow" }, { "coins", "CoinsX2" } }

local Skills = {}

-- Первой идёт сила, за ней умения.
function Skills.of(tier: string): { Skill }
	local t = PetData.TIER[tier]
	local out: { Skill } = { { pic = "s_power", name = L.t("sk_power", t.mult), text = L.t("sk_power_d", t.mult) } }
	for _, row in PICS do
		local n = t.perk[row[1]]
		if n then
			local key = "sk_" .. row[1] .. (if row[1] == "shields" and n > 1 then "2" else "")
			table.insert(out, { pic = row[2], name = L.t(key), text = L.t(key .. "_d", if row[1] == "coins" then math.round(n * 100) else n) })
		end
	end
	return out
end

-- Сияющий растёт вместе с игроком. Из-за этого его сила не меняется от уровня, и карточка говорит почему.
function Skills.glow(species: string): Skill
	return { pic = "s_power", name = L.t("sk_bond"), text = L.t("sk_bond_d", math.round((PetData.bond(species, "radiant") :: number) * 100)) }
end

-- Свои умения зверя из набора, теми же словами, что в окне покупки. Уровень при покупке не умение.
function Skills.own(species: string): { Skill }
	local out: { Skill } = {}
	for _, pack in Packs.list do
		if pack.pet == species then
			for _, skill in pack.skills do
				if skill.pic ~= "podium" then
					table.insert(out, { pic = skill.pic, name = L.name(skill), text = L.name(skill) })
				end
			end
		end
	end
	return out
end

return Skills
