--!strict
-- Кого и где поймал хранитель. На этих местах у дороги торчат ноги с табличкой, их откапывают на ходу.
-- Список общий для всех серверов: на пустом сервере тоже видно, что здесь ездят живые люди.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Snow = require(Shared.Snow)
local Track = require(Shared.Track)
local Zones = require(Shared.Zones)

type Mark = Snow.Mark
local Fallen = {}

local LIVE = RunService:IsRunning() and not RunService:IsStudio()
local KEEP = 80 -- сколько последних помнится
local EACH = 2 -- не больше стольких отметок одного игрока на трассе
local ZONE = 5 -- и стольких в одном мире
local APART = 260 -- между соседними
local SHORT = 200 -- ближе к старту не ставится: там дорога учит ездить
local PULL = 180 -- раз в сколько секунд список сверяется с общим

local list: { Mark } = {} -- свежие первыми
local fresh: { Mark } = {} -- ещё не ушли в общий список
local version = 0
local cache: { seed: number, version: number, marks: { Mark } }? = nil

function Fallen.add(name: string, id: number, d: number, x: number)
	if d < SHORT then
		return
	end
	local mark = { n = name, u = id, d = math.floor(d), s = if x < 0 then -1 else 1 }
	table.insert(list, 1, mark)
	table.insert(fresh, 1, mark)
	list[KEEP + 1], fresh[KEEP + 1] = nil, nil
	version += 1
end

-- Свободно ли у края дороги: рядом нет препятствий, ворот, великанов и других отметок.
local function free(seed: number, chunks: { [number]: { Track.Item } }, out: { Mark }, d: number, side: number): boolean
	if d < SHORT or Track.giantAt(Track.giantsOf(seed), d - 30, d + 30) or Track.forkOver(seed, d - 30, d + 30) or Track.turnOver(seed, d - 30, d + 30) then
		return false
	end
	for _, z in Zones.list do
		if z.start > 0 and math.abs(d - z.start) < 160 then
			return false
		end
	end
	for _, m in out do
		if math.abs(m.d - d) < APART then
			return false
		end
	end
	for index = math.floor((d - 70) / Track.CHUNK), math.floor((d + 20) / Track.CHUNK) do
		chunks[index] = chunks[index] or Track.chunk(seed, index)
		for _, item in chunks[index] do
			local wide = if item.kind == "roller" or item.kind == "swing" then item.move or 0 elseif item.kind == "ball" or item.kind == "wheel" then 60 else 0
			local long = if item.kind == "gap" or item.kind == "thin" or item.kind == "cap" then item.move or 0 elseif item.kind == "column" then 50 elseif item.kind == "wheel" then 26 else 0
			if item.kind ~= "coin" and d > item.d - 14 - (if item.kind == "wheel" then long else 0) and d < item.d + 14 + long and math.abs(item.x - side * Snow.SIDE) < item.r + wide + 5 then
				return false
			end
		end
	end
	return true
end

-- Отметки на этой трассе, по порядку от старта. Каждая сдвинута к ближайшему свободному месту.
function Fallen.marks(seed: number): { Mark }
	local old = cache
	if old and old.seed == seed and old.version == version then
		return old.marks
	end
	local out: { Mark }, chunks, own, zones = {}, {}, {} :: { [number]: number }, {} :: { [number]: number }
	for _, m in list do
		local zone = Zones.indexAt(m.d)
		if (own[m.u] or 0) < EACH and (zones[zone] or 0) < ZONE then
			for try = 0, 20 do
				local d = m.d + 24 * math.ceil(try / 2) * (if try % 2 == 0 then 1 else -1)
				if Zones.indexAt(d) == zone and free(seed, chunks, out, d, m.s) then
					table.insert(out, { n = m.n, u = m.u, d = d, s = m.s })
					own[m.u], zones[zone] = (own[m.u] or 0) + 1, (zones[zone] or 0) + 1
					break
				end
			end
		end
	end
	table.sort(out, function(a: Mark, b: Mark): boolean
		return a.d < b.d
	end)
	cache = { seed = seed, version = version, marks = out }
	return out
end

-- Из общего списка берётся только то, что похоже на отметку.
local function clean(value: any): { Mark }
	local out: { Mark } = {}
	for _, m in if type(value) == "table" then value else {} do
		if type(m) == "table" and type(m.n) == "string" and #m.n <= 80 and type(m.u) == "number" and type(m.d) == "number" and m.d == m.d and m.d < 1e6 and (m.s == 1 or m.s == -1) then
			table.insert(out, { n = m.n, u = m.u, d = m.d, s = m.s })
		end
	end
	return out
end

local function sync()
	local store = DataStoreService:GetDataStore("Fallen_1")
	local sent = fresh
	fresh = {}
	local ok, now = pcall(function(): any
		if #sent == 0 then
			return (store:GetAsync("all"))
		end
		return (store:UpdateAsync("all", function(was: any): any
			local all = table.clone(sent)
			table.move(clean(was), 1, KEEP - #all, #all + 1, all)
			return all
		end))
	end)
	if not ok then
		for _, m in sent do
			table.insert(fresh, m)
		end
		return
	end
	-- Пойманные, пока шёл запрос, остаются сверху.
	local all = table.clone(fresh)
	table.move(clean(now), 1, KEEP - #all, #all + 1, all)
	list = all
	version += 1
end

function Fallen.Init()
	if not LIVE then
		return
	end
	task.spawn(function()
		while true do
			sync()
			task.wait(PULL)
		end
	end)
	game:BindToClose(function()
		if #fresh > 0 then
			sync()
		end
	end)
end

return Fallen
