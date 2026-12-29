--!strict
-- Горка в мире: плиты дороги по склону, тело горки (модели hill_<мир>_*), дно под полётом и дорога, которая рушится за санями.
-- Высоту самой дороги знает Hills, сюда приходит только вид. Землю, вал и деревья вокруг ставит TrackView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Hills = require(Shared:WaitForChild("Hills"))
local Zones = require(Shared:WaitForChild("Zones"))
local Balance = require(Shared:WaitForChild("Balance"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local TrackView = require(script.Parent.TrackView)

local HillView = {}
local HALF = Balance.TRACK_HALF
local STEP = 10 -- длина плиты: на подъёме дорога гнётся, крупные плиты ломали бы её углами
local BUDGET = 0.001
local V = Vector3.new
local hex = Color3.fromHex

-- a и b: цвета плит через одну, dash: штрихи полос, curb: бортик через один. fall: дорога рушится за хранителем или прямо за санями.
type Look = { a: string, b: string, dash: string, curb: { string }, fall: string?, floor: string, deep: number, glow: boolean? }
local LOOK: { Look } = {
	{ a = "BFE6FF", b = "AEDCFA", dash = "FFFFFF", curb = { "FFFFFF", "5FB8FF" }, floor = "A9D0EE", deep = 0 },
	{ a = "D9A066", b = "CE9258", dash = "F4D29A", curb = { "7A4A2A", "8C5A34" }, floor = "4FB84A", deep = 0 },
	{ a = "E6D9FF", b = "D6C4FF", dash = "8F6BFF", curb = { "FFFFFF", "8F6BFF" }, fall = "boss", floor = "8F6BFF", deep = 0 },
	{ a = "FFDF9E", b = "F9D288", dash = "FFF3CF", curb = { "E8B25A", "FFE9B8" }, floor = "D9822B", deep = 0 },
	{ a = "FFF1DC", b = "FFE3C2", dash = "FF8AC9", curb = { "FF8AC9", "FFFFFF" }, floor = "FF8AC9", deep = 0 },
	{ a = "7A5654", b = "6C4A49", dash = "FFB04A", curb = { "3A2529", "FF5A1F" }, fall = "sled", floor = "FF7A1F", deep = 6, glow = true },
	{ a = "E85A9C", b = "DC4C90", dash = "FFE9F6", curb = { "FFE9F6", "36F0D0" }, floor = "27545C", deep = 0 },
	{ a = "F4F6FF", b = "E2E6FA", dash = "FF6B9A", curb = { "FF5C7A", "F4F6FF" }, floor = "2A2C66", deep = 0 },
}

type Piece = { part: BasePart, at: CFrame }
-- Кусок дороги, который падает целиком. d: где лежит, t: сколько уже падает.
type Row = { d: number, parts: { Piece }, mid: CFrame, t: number?, spin: Vector3 }
type Show = { hill: Hills.Hill, look: Look, folder: Folder, rows: { Row }, job: thread?, said: { [string]: boolean } }
local shows: { [number]: Show } = {}
local pool: { Part } = {}
local AWAY = CFrame.new(0, -4000, 0)
local deadline = math.huge
local function breathe()
	if os.clock() > deadline then
		coroutine.yield()
	end
end

local function put(part: BasePart, at: CFrame)
	local i = #Rig.moveParts + 1
	Rig.moveParts[i], Rig.moveFrames[i] = part, at
end

-- Плита из запаса.
local function slab(show: Show, row: Row?, size: Vector3, at: CFrame, color: Color3, shade: boolean?): Part
	local part = table.remove(pool)
	if part then
		part.Size, part.Color, part.CFrame = size, color, at
		part.Material, part.Transparency = Enum.Material.SmoothPlastic, 0
	else
		part = Make.part(size, at, color, show.folder)
	end
	local new = part :: Part
	new.CastShadow = shade == true
	new.Parent = show.folder
	if row then
		table.insert(row.parts, { part = new, at = at })
	end
	return new
end

-- Модель мира, растянутая под размеры этой горки. Лепится под длину и высоту из docs/hills.md.
local function body(show: Show, id: string, at: CFrame, k: Vector3, row: Row?)
	if not Rig.known(id) then
		return
	end
	local model = Rig.static(id, nil, CFrame.identity, nil, nil)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local rest = part.CFrame
			part.Size *= k
			local place = at * CFrame.new(rest.Position * k) * rest.Rotation
			part.CFrame = place
			if row then
				table.insert(row.parts, { part = part, at = place })
			end
		end
	end
	model.WorldPivot = at
	model.Parent = show.folder
end

-- Плиты дороги от a до b. Каждая лежит по хорде между своими концами.
local function road(show: Show, a: number, b: number)
	local look = show.look
	for i = 0, math.round((b - a) / STEP) - 1 do
		breathe()
		local d = a + i * STEP
		local from, to = Path.frame(d), Path.frame(d + STEP)
		local mid = CFrame.lookAt((from.Position + to.Position) / 2, to.Position)
		local long = (to.Position - from.Position).Magnitude
		local even = i % 4 < 2
		local dip = if i % 2 == 0 then 0 else -0.04
		local row: Row = { d = d + STEP / 2, parts = {}, mid = mid, spin = V(math.sin(d) * 1.1, math.cos(d * 1.7) * 0.5, math.sin(d * 2.3) * 1.3) }
		slab(show, row, V(HALF * 2 + 2, 4, long + 1), mid * CFrame.new(0, -2 + dip, 0), TrackView.tone(hex(look.a):Lerp(hex(look.b), 0.5), d, 0), true)
		for lane = -1, 1, 2 do
			if i % 2 == 0 then
				slab(show, row, V(0.9, 0.2, 7), mid * CFrame.new(lane * HALF / 3, 0.02, 0), hex(look.dash))
			end
			slab(show, row, V(3.4, 4.2, long + 0.8), mid * CFrame.new(lane * (HALF + 2.2 - dip), -0.7 + dip, 0), hex(look.curb[if even then 1 else 2]), true)
		end
		table.insert(show.rows, row)
	end
end

local function build(show: Show)
	local h, look = show.hill, show.look
	local id = "hill_" .. Zones.list[h.zone].id
	local size = Hills.size(h.zone)
	-- Дно под полётом: земля во всю ширину дороги, у вулкана лава поглубже.
	local mid = (h.lip + h.land) / 2
	local floor = slab(show, nil, V(HALF * 2 + 10, 4, h.foot - h.a + 24), Path.frame((h.a + h.foot) / 2, 0, -4.4 - look.deep, true), hex(look.floor))
	if look.glow then
		floor.Material = Enum.Material.Neon
	end
	breathe()
	local start = Path.frame(h.a, 0, 0, true)
	body(show, id .. "_up", start, V(1, h.high / size.high, (h.lip - h.a) / size.up))
	breathe()
	body(show, id .. "_pit", Path.frame(mid, 0, 0, true), V(1, 1, (h.land - h.lip) / size.fly))
	breathe()
	body(show, id .. "_land", Path.frame(h.land, 0, 0, true), V(1, (h.high - h.drop) / size.low, (h.foot - h.land) / size.down))
	road(show, h.a, h.lip)
	if look.fall then
		-- Под каждой парой плит своя секция: падают вместе.
		for i = 1, #show.rows - 1, 2 do
			breathe()
			local row = show.rows[i]
			body(show, id .. "_seg", row.mid * CFrame.new(0, 0, -STEP / 2), V(1, 1, (Path.frame(row.d + STEP * 1.5).Position - Path.frame(row.d - STEP / 2).Position).Magnitude / 20), row)
		end
	end
	road(show, h.land, h.foot)
end

local function begin(h: Hills.Hill)
	local folder = Instance.new("Folder")
	folder.Name = "Hill" .. h.id
	folder.Parent = Rig.root
	local show: Show = { hill = h, look = LOOK[h.zone], folder = folder, rows = {}, said = {} }
	show.job = coroutine.create(function()
		build(show)
	end)
	shows[h.id] = show
end

local function drop(show: Show)
	for _, part in show.folder:GetChildren() do
		if part:IsA("Part") and #pool < 260 then
			part.CFrame = AWAY
			part.Parent = Rig.root
			table.insert(pool, part)
		end
	end
	show.folder:Destroy()
	shows[show.hill.id] = nil
end

function HillView.clear()
	for _, show in shows do
		drop(show)
	end
end

local G = 105
-- d: сани, back: где бежит хранитель.
function HillView.update(d: number, dt: number, back: number)
	local h = Hills.over(d - 700, d + 1300)
	if h and not shows[h.id] and d < h.foot + 500 then
		begin(h)
	end
	for _, show in shows do
		local h = show.hill
		if d > h.foot + 500 or d < h.a - 1400 then
			drop(show)
			continue
		end
		if show.job then
			deadline = if d > h.a - 500 then math.huge else os.clock() + BUDGET
			local ok, err = coroutine.resume(show.job)
			if not ok then
				warn(err)
			end
			if coroutine.status(show.job) == "dead" then
				show.job = nil
			end
			continue
		end
		if not show.look.fall or d < h.a then
			continue
		end
		local edge = if show.look.fall == "sled" then d - 34 else back - 4
		local loud = nil :: Row?
		for i, row in show.rows do
			if row.d > h.lip then
				break
			end
			if not row.t then
				if row.d < edge then
					row.t = 0
					loud = if i % 3 == 0 then row else loud
				end
				continue
			end
			local t = (row.t :: number) + dt
			row.t = t
			if t > 2.2 then
				continue
			end
			-- Сперва оседает и дрожит, потом срывается и кувыркается.
			local wait = 0.14
			local fly = math.max(0, t - wait)
			local shake = if t < wait then math.sin(t * 90) * 0.12 else 0
			local at = row.mid * CFrame.new(shake, 0, 0) - V(0, 0.8 * math.min(1, t / wait) ^ 2 + 0.5 * G * fly * fly, 0)
			local move = at * CFrame.Angles(row.spin.X * fly, row.spin.Y * fly, row.spin.Z * fly) * row.mid:Inverse()
			for _, p in row.parts do
				put(p.part, move * p.at)
			end
		end
		if loud then
			Fx.burst(loud.mid * CFrame.new(0, -1, 0), 14, { color = hex(show.look.a), color2 = hex(show.look.curb[2]), size = 4, life = 0.7, speed = 22, smoke = true })
			Sound.play("smash", 0.75)
		end
	end
end

return HillView
