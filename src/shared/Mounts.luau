--!strict
-- Верхом на питомце: на ком можно ездить и как записано у игрока ("Mount"). Пишет сервер (Game/Mounts), рисует клиент (Client/Mount).
local Mounts = {}
Mounts.KIND = { -- вид и его файл в src/client/mounts
	storm_wolf = "StormWolf",
	frost_mammoth = "FrostMammoth",
	frost_jerboa = "FrostJerboa",
	prism_ceratops = "PrismCeratops",
	inferno_dragon = "InfernoDragon",
	hoop_cobra = "HoopCobra",
	yeti_king = "YetiKing",
	grove_tortoise = "GroveTortoise",
	leaf_pangolin = "LeafPangolin",
	snow_markhor = "SnowMarkhor",
	spirit_stag = "SpiritStag",
	candy_kraken = "CandyKraken",
	crystal_nautilus = "CrystalNautilus",
	frost_narwhal = "FrostNarwhal",
	candy_hippocampus = "CandyHippocampus",
	candy_glaucus = "CandyGlaucus",
	toxic_angler = "ToxicAngler",
	toxic_hydra = "ToxicHydra",
	star_anomalocaris = "StarAnomalocaris",
	astral_leviathan = "AstralLeviathan",
	shatter_bull = "ShatterBull",
	lava_babirusa = "LavaBabirusa",
	phoenix = "EmberPhoenix",
	moss_shoebill = "MossShoebill",
	dune_secretary = "DuneSecretary",
	crystal_dragon = "CrystalSerpent",
	magma_therizino = "MagmaTherizino",
} :: { [string]: string }
Mounts.DOWN = 1.4 -- дольше этого не слезает никто: сервер ждёт, прежде чем пустить на место лагеря
Mounts.REACH = 18 -- с такого расстояния садятся на зверя, который гуляет сам
-- Экран: чьего зверя сейчас нет ни во дворе, ни на дорожке, потому что он под седлом. mill: он из упряжки, во дворе искать не надо.
Mounts.away = {} :: { [Player]: { key: string, s: string, m: string, g: string?, mill: boolean? } }
export type Mark = { s: string, m: string, level: number, g: string?, key: string, at: number } -- key: как питомец записан в "Team" и "Home", at: с какой секунды сервера

function Mounts.key(s: string, m: string, level: number, g: string?): string
	return `{s}:{m}:{level}` .. (if g then ":" .. g else "")
end
function Mounts.write(key: string, at: number): string
	return string.format("%s@%.2f", key, at)
end
function Mounts.read(text: string?): Mark?
	local key, at = string.match(text or "", "^(.+)@([%d%.]+)$")
	if not key then
		return nil
	end
	local s, m, level, g = string.match(key :: string, "^([%w_]+):(%w+):(%d+):?(%a*)$")
	if not s or not Mounts.KIND[s] then
		return nil
	end
	return { s = s :: string, m = m :: string, level = tonumber(level) or 1, g = if g ~= "" then g else nil, key = key :: string, at = tonumber(at) or 0 }
end
return Mounts
