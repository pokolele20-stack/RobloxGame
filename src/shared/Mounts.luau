--!strict
-- Верхом на питомце: на ком можно ездить и как записано у игрока ("Mount"). Пишет сервер (Game/Mounts), рисует клиент (Client/Mount).
local Mounts = {}
Mounts.KIND = { -- вид и его файл в src/client/mounts
	prism_ceratops = "PrismCeratops",
	storm_wolf = "StormWolf",
	frost_mammoth = "FrostMammoth",
	frost_jerboa = "FrostJerboa",
	inferno_dragon = "InfernoDragon",
	hoop_cobra = "HoopCobra",
	yeti_king = "YetiKing",
	grove_tortoise = "GroveTortoise",
	leaf_pangolin = "LeafPangolin",
	walrus_pup = "WalrusPup", crystal_dimetrodon = "CrystalDimetrodon",
	sand_moloch = "SandMoloch",
	dune_ammit = "DuneAmmit",
	shroom_armadillo = "ShroomArmadillo",
	void_tarasque = "VoidTarasque",
	snow_markhor = "SnowMarkhor",
	spirit_stag = "SpiritStag",
	sun_lion = "SunLion",
	night_panther = "NightPanther",
	candy_kraken = "CandyKraken",
	crystal_nautilus = "CrystalNautilus",
	frost_narwhal = "FrostNarwhal",
	candy_hippocampus = "CandyHippocampus",
	toxic_angler = "ToxicAngler",
	candy_glaucus = "CandyGlaucus",
	toxic_hydra = "ToxicHydra",
	star_anomalocaris = "StarAnomalocaris",
	astral_leviathan = "AstralLeviathan",
	shatter_bull = "ShatterBull",
	lava_babirusa = "LavaBabirusa",
	phoenix = "EmberPhoenix",
	moss_shoebill = "MossShoebill",
	nebula_quetzal = "NebulaQuetzal",
	prism_mantis = "PrismMantis",
	dune_secretary = "DuneSecretary",
	crystal_dragon = "CrystalSerpent",
	magma_therizino = "MagmaTherizino",
	ember_tarsier = "EmberTarsier",
	moon_moth = "MoonMoth",
	celestial_qilin = "CelestialQilin",
	candy_baku = "CandyBaku",
} :: { [string]: string }
Mounts.DOWN = 1.4 -- дольше этого не слезает никто: сервер ждёт, прежде чем пустить на место лагеря
-- Экран: чьего зверя сейчас нет во дворе, потому что он под седлом. role: его имя во дворе (Yard.name).
Mounts.away = {} :: { [Player]: { role: string } }
export type Mark = { s: string, m: string, level: number, g: string?, key: string, at: number, role: string } -- key: как питомец записан в "Team" и "Home", at: с какой секунды сервера

function Mounts.key(s: string, m: string, level: number, g: string?): string
	return `{s}:{m}:{level}` .. (if g then ":" .. g else "")
end
function Mounts.write(key: string, at: number, role: string?): string -- role: имя во дворе, по нему его там и прячут
	return string.format("%s@%.2f@%s", key, at, role or "")
end
function Mounts.read(text: string?): Mark?
	local key, at, role = string.match(text or "", "^([^@]+)@([%d%.]+)@?(%w*)$")
	if not key then
		return nil
	end
	local s, m, level, g = string.match(key :: string, "^([%w_]+):(%w+):(%d+):?(%a*)$")
	if not s or not Mounts.KIND[s] then
		return nil
	end
	return { s = s :: string, m = m :: string, level = tonumber(level) or 1, g = if g ~= "" then g else nil, key = key :: string, at = tonumber(at) or 0, role = role or "" }
end
return Mounts
