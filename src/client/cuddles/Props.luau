--!strict
-- Вещи и снег в сценах двора: рыбина, мяч, комья из-под лап. Берутся из запаса и туда возвращаются: кончилась сцена, на снегу пусто.
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)

local Props = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local min, max, sqrt, sin, cos = math.min, math.max, math.sqrt, math.sin, math.cos
local G = 42
local AWAY = CF(0, -300, 0)
Props.G = G
type Piece = { part: BasePart, rest: CFrame, size: Vector3, was: Vector3 }
export type Prop = { id: string, list: { Piece }, at: CFrame, k: Vector3, gone: number?, floor: number }
local RAY: { [string]: Color3 } = { ray_gold = Color3.fromHex("FFE27A"), ray_fire = Color3.fromHex("FF8A2E") }
local spare: { [string]: { Prop } } = {}
local falling: { Prop } = {}

local function lay(o: Prop, at: CFrame, k: Vector3)
	for _, p in o.list do
		local size = p.size * k
		if (size - p.was).Magnitude > 0.004 then
			p.part.Size, p.was = size, size
		end
		table.insert(Rig.moveParts, p.part)
		table.insert(Rig.moveFrames, at * CF(p.rest.Position * k) * p.rest.Rotation)
	end
end
-- Вещь сцены. Уберётся сама, когда сцена закроется.
function Props.new(c: any, id: string): Prop
	local kept = spare[id]
	local o: Prop? = kept and table.remove(kept)
	if not o then
		local list = {}
		if RAY[id] then -- огненный луч: размер задаёт сцена
			local part = Make.wedge(Vector3.one, CFrame.identity, RAY[id], Rig.root)
			part.Material = Enum.Material.Neon
			table.insert(list, { part = part, rest = CFrame.identity, size = Vector3.one, was = Vector3.one })
		end
		for _, part in if RAY[id] then {} else Rig.static(id, nil, CFrame.identity, nil, nil):GetChildren() do
			if part:IsA("BasePart") then
				part.CastShadow = string.sub(id, 1, 4) ~= "hp1_"
				table.insert(list, { part = part, rest = part.CFrame, size = part.Size, was = part.Size })
			end
		end
		o = { id = id, list = list, at = AWAY, k = Vector3.one, gone = nil, floor = 0 }
	end
	local new = o :: Prop
	new.gone, new.floor = nil, c.base.Y
	table.insert(c.props, new)
	Props.hide(new)
	return new
end
-- k: размер числом или по осям. Выпавшую вещь сцена больше не держит.
function Props.put(o: Prop, at: CFrame, k: any)
	if o.gone then
		return
	end
	local size = if typeof(k) == "Vector3" then k elseif k then V3(k, k, k) else Vector3.one
	o.at, o.k = at, size
	lay(o, at, size)
end
function Props.hide(o: Prop)
	if o.at ~= AWAY then
		Props.put(o, AWAY)
	end
end
-- Ладонь гостя. Он мог уже уйти.
function Props.palm(c: any, side: string): CFrame?
	local model = c.man and c.double and c.double.model
	local hand = model and model:FindFirstChild(side .. "Hand")
	local arm = model and model:FindFirstChild(side .. " Arm") -- R6
	return if hand then hand.CFrame elseif arm then arm.CFrame * CF(0, -0.9, 0) else nil
end
-- Рука разжалась или сцена кончилась: падает на снег и тает.
function Props.drop(o: Prop)
	if not o.gone then
		o.gone = 0
		table.insert(falling, o)
	end
end
function Props.close(c: any)
	for _, o in c.props do
		Props.drop(o)
	end
	table.clear(c.props)
	c.bits = nil
end
local FALL = 0.45
function Props.step(dt: number)
	for i = #falling, 1, -1 do
		local o = falling[i]
		local t = (o.gone :: number) + dt
		o.gone = t
		if t < FALL and o.at ~= AWAY then
			local y = max(min(o.at.Y, o.floor + 0.5), o.at.Y - G / 2 * t * t)
			lay(o, CF(o.at.X, y, o.at.Z) * o.at.Rotation, o.k * (1 - (t / FALL) ^ 3))
		else
			table.remove(falling, i)
			o.at = AWAY
			lay(o, AWAY, Vector3.one)
			local kept = spare[o.id] or {}
			spare[o.id] = kept
			if #kept < 60 then
				table.insert(kept, o)
			else
				for _, p in o.list do
					p.part:Destroy()
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Комья снега и зёрна: летят честной дугой, чистая функция времени, у всех игроков одинаково.
---------------------------------------------------------------------------
-- { секунда, откуда, скорость, размер, лежит ли потом, вещь }. Место в осях сцены.
export type Bit = { [any]: any }
function Props.bits(c: any, list: { Bit })
	local all = {}
	for i, k in list do
		local v: Vector3, y = k[3], (k[2] :: Vector3).Y
		all[i] = { k = k, o = nil, land = (v.Y + sqrt(v.Y * v.Y + 2 * G * max(0, y - 0.1))) / G, spin = V3(3 + i * 1.7 % 5, 2 + i * 2.3 % 6, 0), id = k[6] or if i % 2 == 0 then "hp1_bit" else "hp1_chip" }
	end
	c.bits = all
end
function Props.fly(b: any, t: number): Vector3
	local u = math.clamp(t - b.k[1], 0, b.land)
	return b.k[2] + b.k[3] * u - V3(0, G / 2 * u * u, 0)
end
local AHEAD, MANY = 1.5, 4 -- вещи достаёт заранее и по нескольку за кадр
function Props.snow(c: any, t: number)
	local new = 0
	for _, b in c.bits or {} do
		local since = t - b.k[1]
		if since < -AHEAD or b.done then
			continue
		end
		if not b.o then
			if new >= MANY and since < 0 then
				continue
			end
			new += 1
			b.o = Props.new(c, b.id)
		end
		if b.held or since < 0 then
			continue
		end
		local s = b.k[4] * min(1, since / 0.06)
		if since > b.land then
			if b.k[5] then
				b.done = true
			else
				s *= max(0.02, 1 - (since - b.land) / 0.35)
			end
		end
		if since > b.land + 0.4 then
			Props.hide(b.o)
			b.done = true
		else
			local u = min(since, b.land)
			Props.put(b.o, c.base * CF(Props.fly(b, t)) * A(b.spin.X * u, b.spin.Y * u, 0), s)
		end
	end
end
-- Веер комьев из-под лап: место, куда летят, сколько, скорость, размер, раствор.
function Props.spray(list: { Bit }, t: number, x: number, z: number, dx: number, dz: number, n: number, speed: number, size: number, wide: number?)
	for i = 1, n do
		local a = ((i * 0.618) % 1 - 0.5) * (wide or 1.6)
		local s = speed * (0.55 + 0.6 * ((i * 0.377) % 1))
		table.insert(list, { t + 0.09 * ((i * 0.71) % 1), V3(x + 0.8 * a, 0.3, z), V3((dx * cos(a) - dz * sin(a)) * s, s * (0.55 + 0.5 * ((i * 0.29) % 1)), (dz * cos(a) + dx * sin(a)) * s), size * (0.5 + 0.7 * ((i * 0.53) % 1)) })
	end
end
-- Скорость, с которой вещь из a придёт в b ровно через time.
function Props.throw(a: Vector3, b: Vector3, time: number): Vector3
	return (b - a) / time + V3(0, G / 2 * time, 0)
end
return Props
