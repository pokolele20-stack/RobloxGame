--!strict
-- Горячее яйцо как предмет: скорлупа из кусков (модели shell_*), жар, трещины, пар и разлёт. Кто его держит и куда оно летит, решает EggRide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Art = require(script.Parent.Art)
local Grip: { [string]: string } = require(script.Parent.EggGrip) :: any
local Path = require(script.Parent.Path)
local Shells = require(script.Parent.Shells)

local Shell = {}
local MODELS = ReplicatedStorage:WaitForChild("Models")
local V3, A = Vector3.new, CFrame.Angles
local sin, exp, clamp, rnd = math.sin, math.exp, math.clamp, math.random
local HOT, WHITE, EMBER = Color3.fromHex("FF6A12"), Color3.new(1, 1, 1), Color3.fromHex("A8330C")
local BLAZE = Color3.fromHex("FFE08A") -- вот-вот лопнет
Shell.TALL = 2.1 -- рост вместе с украшением: примерно туловище друга
local MID = 3.2 -- середина скорлупы, в мерках лепки: она 5 в ширину и 6,5 в высоту
Shell.R, Shell.H = 0.77, 1.02 -- половина ширины и половина высоты: за них держатся ладони, на них яйцо лежит

type Bit = { part: BasePart, at: Vector3, size: Vector3, node: string, gone: boolean? }
type Web = { part: BasePart, at: Vector3, size: Vector3, slot: string }
type Chunk = { parts: { { part: BasePart, rel: CFrame } }, at: CFrame, v: Vector3, spin: Vector3, t: number }
export type Shell = { model: Model, grip: string, skin: string, way: any, bits: { Bit }, webs: { [number]: { Web } }, core: BasePart, glow: Highlight, level: number, at: CFrame, chunks: { Chunk }, light: PointLight, steam: ParticleEmitter, ember: ParticleEmitter, heat: number, hot: number, t: number, open: boolean, beam: BasePart? }

function Shell.new(egg: string): Shell
	local name = "shell_" .. string.sub(egg, 5)
	local source = MODELS:WaitForChild(name) :: Model
	local k = Shell.TALL / (source:GetAttribute("Size") :: Vector3).Y
	local model = Instance.new("Model")
	model.Name = "hot_" .. name
	local bits: { Bit }, webs: { [number]: { Web } } = {}, {}
	local core: BasePart = nil :: any
	for _, p in source:GetChildren() do
		local node: string?, slot: string? = string.match(p.Name, "^(%w-)__(%w+)")
		if not p:IsA("BasePart") or not node then
			continue
		end
		local web, level = string.match(node, "^V(%d)L(%d)$")
		if web and web ~= "1" then
			continue
		end
		local q = p:Clone()
		q.Size *= k
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
		local at = (p.Position - V3(0, MID, 0)) * k
		if web then
			local n = tonumber(level) :: number
			q.CastShadow = false
			q.Material, q.Color = Enum.Material.Neon, if slot == "Dark" then EMBER else HOT:Lerp(WHITE, 0.35)
			webs[n] = webs[n] or {}
			table.insert(webs[n], { part = q, at = at, size = q.Size, slot = slot :: string })
			continue
		end
		if node == "Core" then
			-- Нутро светится сквозь щели между кусками.
			q.Material, q.Color, q.CastShadow = Enum.Material.Neon, HOT, false
			core = q
		else
			q.CastShadow = slot == "Skin"
		end
		table.insert(bits, { part = q, at = at, size = q.Size, node = node })
		q.Parent = model
	end
	-- Лепка раскрашена картинкой, цвет детали поверх неё не виден: жар ложится на яйцо отдельным слоем.
	local glow = Instance.new("Highlight")
	glow.FillColor, glow.FillTransparency, glow.OutlineTransparency, glow.DepthMode = HOT, 0.5, 1, Enum.HighlightDepthMode.Occluded
	glow.Parent = model
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = HOT, 13, 1.4, false
	light.Parent = core
	-- Пар и искры остаются позади: на ходу их сносит к хранителю.
	local steam = Make.emitter(core, { color = WHITE, color2 = Color3.fromHex("FFE2C4"), size = 1.1, life = 0.8, speed = 4, smoke = true, rate = 18, gravity = -16, tex = Art.smoke })
	local ember = Make.emitter(core, { color = Color3.fromHex("FFE08A"), color2 = HOT, size = 0.35, life = 0.6, speed = 7, rate = 9, gravity = -8, glow = 1, tex = Art.ember })
	model.Parent = Rig.root
	local out: Shell = { model = model, grip = Grip[egg], skin = Grip["skin_" .. string.sub(egg, 5)], way = Shells[egg].ways[1], bits = bits, webs = webs, core = core, glow = glow, level = 0, at = CFrame.identity, chunks = {}, light = light, steam = steam, ember = ember, heat = 0.5, hot = 0, t = 0, open = false }
	Shell.crack(out, 1) -- раскалённая жилка видна всегда: по ней понятно, что яйцо горячее
	return out
end

-- Докуда скорлупа доходит в сторону out: туда ложится ладонь. out от самого яйца, до поворота трещиной к зрителю.
local function cell(row: string, i: number, j: number): number
	local n = (i * 24 + j % 24) * 2
	return 0.4 + tonumber(string.sub(row, n + 1, n + 2)) :: number / 100
end
function Shell.reach(e: Shell, out: Vector3): number
	local i = clamp((math.asin(clamp(out.Y, -1, 1)) / math.pi + 0.5) * 12, 0, 12)
	local j = (math.atan2(out.X, out.Z) / math.pi * 12) % 24
	local i0, j0 = math.min(math.floor(i), 11), math.floor(j)
	local a, b = i - i0, j - j0
	return (cell(e.grip, i0, j0) * (1 - b) + cell(e.grip, i0, j0 + 1) * b) * (1 - a) + (cell(e.grip, i0 + 1, j0) * (1 - b) + cell(e.grip, i0 + 1, j0 + 1) * b) * a
end

-- Где сама скорлупа, без ширины ладони: в 7,5 градуса на шаг. Первый вызов разворачивает строку в числа.
local skins: { [string]: { number } } = {}
function Shell.skin(e: Shell, out: Vector3): number
	local all = skins[e.skin]
	if not all then
		all = table.create(1200, 0)
		for n = 1, 1200 do
			all[n] = 0.4 + tonumber(string.sub(e.skin, n * 2 - 1, n * 2)) :: number / 100
		end
		skins[e.skin] = all
	end
	local i = math.round((math.asin(clamp(out.Y, -1, 1)) / math.pi + 0.5) * 24)
	return all[i * 48 + math.round(math.atan2(out.X, out.Z) / math.pi * 24) % 48 + 1]
end

-- Во сколько раз сплющено яйцо по каждой оси.
function Shell.grow(press: number?): Vector3
	local p = clamp(press or 0, -0.3, 0.45)
	return V3(1 + p * 0.45, 1 - p, 1 + p * 0.45)
end
-- at: середина яйца. press: насколько его сплющило по высоте, 0 нет. big: во сколько раз крупнее, пока далеко.
function Shell.put(e: Shell, at: CFrame, press: number?, big: number?)
	at *= A(0, e.way.turn, 0) -- трещиной туда, куда друг лицом
	e.at = at
	local p = clamp(press or 0, -0.3, 0.45)
	local grow = Shell.grow(p) * (big or 1)
	local still = math.abs(p) < 0.004 and not big
	for _, b in e.bits do
		if not b.gone then
			table.insert(Rig.moveParts, b.part)
			table.insert(Rig.moveFrames, at * CFrame.new(if still then b.at else b.at * grow))
			b.part.Size = if still then b.size else b.size * grow
		end
	end
	for _, w in e.webs[e.level] or {} do
		table.insert(Rig.moveParts, w.part)
		table.insert(Rig.moveFrames, at * CFrame.new(if still then w.at else w.at * grow))
		w.part.Size = if still then w.size else w.size * grow
	end
end

-- Кусок отрывается и летит сам. ride: скорость саней, kick: сила.
local function chunk(e: Shell, list: { Bit }, ride: Vector3, kick: number)
	local mid = e.at * list[1].at
	local out = e.at:VectorToWorldSpace(list[1].at)
	out = if out.Magnitude > 0.05 then out.Unit else Vector3.yAxis
	local parts = {}
	for _, b in list do
		b.gone = true
		b.part.CastShadow = false
		table.insert(parts, { part = b.part, rel = CFrame.new(-mid) * (e.at * CFrame.new(b.at)) })
	end
	table.insert(e.chunks, { parts = parts, at = CFrame.new(mid), v = ride + (out * (9 + rnd() * 9) + V3(0, 7 + rnd() * 8, 0)) * kick, spin = V3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 22, t = 0 })
end
local function group(e: Shell, only: { string }?): { [string]: { Bit } }
	local out: { [string]: { Bit } } = {}
	for _, b in e.bits do
		if b.part ~= e.core and not b.gone and (not only or table.find(only, b.node)) then
			out[b.node] = out[b.node] or {}
			table.insert(out[b.node], b)
		end
	end
	return out
end
-- Скорлупа разбита до степени level, от 1 до 6: старые трещины сменяются новыми, куски отлетают, в дыре видно раскалённое нутро. ride: скорость саней.
function Shell.crack(e: Shell, level: number, ride: Vector3?)
	if level <= e.level then
		return
	end
	for n = e.level + 1, level do
		if ride and e.way.levels[n] then
			for _, list in group(e, e.way.levels[n].drop) do
				chunk(e, list, ride, 0.7)
			end
		end
	end
	for _, w in e.webs[e.level] or {} do
		w.part.Parent = nil
	end
	e.level = level
	for _, w in e.webs[level] or {} do
		if w.slot ~= "Far" and (level > 1 or w.slot ~= "Dark") then
			w.part.Parent = e.model
		end
	end
end

-- Жаркий столб над яйцом на дороге, как над обычными яйцами: каюр издали видит, на какой оно полосе. k: 1 виден, 0 погас.
function Shell.beam(e: Shell, k: number)
	if k <= 0 then
		if e.beam then
			e.beam:Destroy()
			e.beam = nil
		end
		return
	end
	local beam = e.beam
	if not beam then
		local made = Make.part(V3(90, 3, 3), CFrame.identity, HOT, e.model, Enum.Material.Neon, Enum.PartType.Cylinder)
		made.CastShadow = false
		beam, e.beam = made, made
	end
	assert(beam)
	beam.CFrame = CFrame.new(e.at.Position + V3(0, 43, 0)) * A(0, 0, math.pi / 2)
	beam.Transparency = 1 - 0.34 * k
end
-- heat: 0 тёплое, 1 вот-вот лопнет. Скорлупа рыжеет и дышит светом.
function Shell.step(e: Shell, dt: number, heat: number)
	e.t += dt
	e.heat += (heat - e.heat) * (1 - exp(-dt * 6))
	local glow = clamp(0.2 + 0.18 * e.heat + (0.06 + 0.12 * e.heat) * sin(e.t * (5 + 7 * e.heat)), 0, 0.5)
	e.glow.FillTransparency = if e.open then math.min(1, e.glow.FillTransparency + dt * 5) else 1 - glow
	e.light.Brightness = if e.open then math.max(0, e.light.Brightness - dt * 16) else 1 + 3 * glow + 3 * e.hot
	for i = #e.chunks, 1, -1 do
		local c = e.chunks[i]
		c.t += dt
		if c.t > 1.9 then
			for _, one in c.parts do
				one.part:Destroy()
			end
			table.remove(e.chunks, i)
			continue
		end
		c.v -= V3(0, 62 * dt, 0)
		local p = c.at.Position + c.v * dt
		local floor = Path.frame(Path.START_Z - p.Z).Position.Y + 0.25
		if p.Y < floor and c.v.Y < 0 then
			p = V3(p.X, floor, p.Z)
			c.v = V3(c.v.X * 0.6, -c.v.Y * 0.35, c.v.Z * 0.6)
			c.spin *= 0.6
		end
		c.at = CFrame.new(p) * A(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt) * c.at.Rotation
		for _, one in c.parts do
			table.insert(Rig.moveParts, one.part)
			table.insert(Rig.moveFrames, c.at * one.rel)
			if c.t > 1.4 then
				one.part.Transparency = math.max(one.part.Transparency, (c.t - 1.4) / 0.5)
			end
		end
	end
end

-- Перед самым хлопком нутро и трещины раскаляются добела. k: 0 обычный жар, 1 вот-вот.
function Shell.blaze(e: Shell, k: number)
	if math.abs(k - e.hot) < 0.04 then
		return
	end
	e.hot = k
	e.core.Color = HOT:Lerp(BLAZE, k)
	for _, w in e.webs[e.level] or {} do
		w.part.Color = (if w.slot == "Dark" then EMBER else HOT:Lerp(WHITE, 0.35)):Lerp(BLAZE, k)
	end
end
-- Скорлупы уже нет, а свет из неё ещё гаснет.
function Shell.shine(e: Shell, at: CFrame)
	e.core.CFrame = at
end
-- Скорлупа разлетается. ride: скорость, с которой летит всё вместе (сани), kick: сила.
function Shell.burst(e: Shell, ride: Vector3, kick: number)
	if e.open then
		return
	end
	e.open = true
	e.steam.Enabled, e.ember.Enabled = false, false
	e.light.Brightness, e.light.Range = 7, 18
	e.core.Transparency = 1
	for _, list in e.webs do
		for _, w in list do
			w.part:Destroy()
		end
	end
	table.clear(e.webs)
	e.level = 0
	for _, list in group(e) do
		chunk(e, list, ride, kick)
	end
end
-- Проглочено или спрятано: предмета больше не видно.
function Shell.hide(e: Shell)
	e.model.Parent = nil
end
function Shell.destroy(e: Shell)
	e.model:Destroy()
	for _, c in e.chunks do
		for _, one in c.parts do
			one.part:Destroy()
		end
	end
	table.clear(e.chunks)
end

return Shell
