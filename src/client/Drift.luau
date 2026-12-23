--!strict
-- Снег сцены спасения: клубы, комья, следы и борозда. Всё живёт по времени движения: в замедлении висит, на стоп-кадре стоит.
local Make = require(script.Parent.Make)

local Drift = {}
local V = Vector3.new
local rnd = math.random
local SNOW = Color3.fromHex("E8ECF6") -- снег на самом Бо, он белый в любом мире
local LUMPS = 54 -- комьев сразу; кончились, берётся самый старый

type Lump = { part: Part, at: Vector3, v: Vector3, spin: CFrame, age: number, life: number, size: Vector3, floor: number, cf: CFrame }
type Print = { parts: { BasePart }, age: number }
export type Drift = { folder: Folder, anchor: Part, puffs: { [string]: ParticleEmitter }, lumps: { Lump }, next: number, prints: { Print }, dent: Color3, soil: { Color3 } }

-- Виды частиц. Клубы полупрозрачные и не светятся: белое на белом засветило бы кадр.
local KINDS: { [string]: Make.Burst } = {
	-- cloud и puff поднимаются с дороги: их цвет ставит мир
	cloud = { color = SNOW, size = 7, life = 0.8, speed = 26, spread = 86, smoke = true, glow = 0, drag = 2.2 }, -- стелется по земле кольцом
	wave = { color = SNOW, size = 7, life = 0.8, speed = 26, spread = 86, smoke = true, glow = 0, drag = 2.2 }, -- кольцо удара за телами
	puff = { color = SNOW, size = 3.2, life = 0.7, speed = 15, spread = 70, smoke = true, glow = 0, gravity = 14, drag = 1 },
	dust = { color = SNOW, size = 1.1, life = 1.3, speed = 13, smoke = true, glow = 0, gravity = 26, drag = 0.6 }, -- сыплется с плеч
	breath = { color = Color3.new(1, 1, 1), size = 1.6, life = 0.7, speed = 11, spread = 16, smoke = true, glow = 0.1, drag = 1.6 },
	leaf = { color = Color3.fromHex("D9622B"), color2 = Color3.fromHex("B3261E"), size = 1.1, life = 1.6, speed = 12, glow = 0, gravity = 16, drag = 1.4 },
	berry = { color = Color3.fromHex("D8232A"), size = 0.8, life = 1.3, speed = 14, glow = 0, gravity = 60 },
}

-- ground: цвет полотна мира. Следы темнее него, комья и пыль с дороги светлее.
function Drift.new(parent: Instance, ground: Color3): Drift
	local _, _, value = ground:ToHSV()
	local pale = ground:Lerp(SNOW, if value > 0.8 then 0.55 else 0.35)
	local folder = Instance.new("Folder")
	folder.Name = "Drift"
	folder.Parent = parent
	local anchor = Make.anchor(CFrame.new(0, -400, 0), folder)
	local puffs = {}
	for name, o in KINDS do
		o = table.clone(o)
		if name == "cloud" or name == "puff" then
			o.color = pale
		end
		puffs[name] = Make.emitter(anchor, o)
	end
	local lumps = {}
	for i = 1, LUMPS do
		local part = Make.part(Vector3.one, CFrame.new(0, -400, 0), SNOW, folder, nil)
		part.CastShadow = false
		table.insert(lumps, { part = part, at = Vector3.zero, v = Vector3.zero, spin = CFrame.identity, age = 9, life = 1, size = Vector3.one, floor = 0, cf = CFrame.identity })
	end
	return { folder = folder, anchor = anchor, puffs = puffs, lumps = lumps, next = 1, prints = {}, dent = ground:Lerp(Color3.new(), 0.24), soil = { pale, ground } }
end

-- Один источник на вид: переставили и выпустили, частицы остаются в мире. Верх at это куда летят.
function Drift.puff(f: Drift, name: string, at: CFrame, count: number)
	f.anchor.CFrame = at
	f.puffs[name]:Emit(count)
end
-- Кольцо по земле.
function Drift.ring(f: Drift, at: CFrame, radius: number, count: number, each: number)
	for i = 1, count do
		local turn = i / count * math.pi * 2
		Drift.puff(f, "cloud", at * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0.6, -radius) * CFrame.Angles(-1.1, 0, 0), each)
	end
end

-- Комья: count штук из at со скоростью v и разлётом wide. own: снег с самого Бо, а не с дороги.
function Drift.throw(f: Drift, at: Vector3, v: Vector3, wide: number, count: number, size: number, floor: number, own: boolean?)
	for i = 1, count do
		local l = f.lumps[f.next]
		l.part.Color = if own then SNOW else f.soil[i % 2 + 1]
		f.next = f.next % LUMPS + 1
		local s = size * (0.45 + 0.9 * rnd() ^ 2)
		l.at, l.v = at + V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * wide * 0.18, v + V(rnd() - 0.5, rnd() * 0.9 - 0.2, rnd() - 0.5) * wide
		l.age, l.life, l.floor = 0, 0.9 + rnd() * 0.7, floor
		l.size = V(s * (1 + rnd() * 0.5), s * (0.6 + rnd() * 0.4), s)
		l.spin, l.cf = CFrame.Angles(rnd() * 5, rnd() * 5, 0), CFrame.Angles(rnd() * 6, rnd() * 6, 0)
	end
end

local function dent(f: Drift, size: Vector3, at: CFrame, round: boolean?): BasePart
	local p = Make.part(size, if round then at * CFrame.Angles(0, 0, math.pi / 2) else at, f.dent, f.folder, nil, if round then Enum.PartType.Cylinder else nil)
	p.CastShadow = false
	return p
end
-- След: вмятина от ладони или ступни с пальцами. at лежит на дороге, вперёд это куда смотрят пальцы.
function Drift.print(f: Drift, at: CFrame, palm: boolean)
	local r = if palm then 5.4 else 6
	local parts = { dent(f, V(0.14, r, r), at, true), dent(f, V(0.13, r * 0.8, r * 0.8), at * CFrame.new(0, 0, r * 0.42), true) }
	for i = -1.5, 1.5 do
		table.insert(parts, dent(f, V(0.12, 1.9, 1.9), at * CFrame.new(i * r * 0.27, 0, -r * (0.68 - 0.05 * i * i)), true))
	end
	table.insert(f.prints, { parts = parts, age = 0 })
end
-- Борозда: полоса от прошлой точки до этой, рваная по ширине.
function Drift.groove(f: Drift, from: Vector3, to: Vector3, wide: number)
	local at = CFrame.lookAt((from + to) / 2, to)
	local long = (to - from).Magnitude
	table.insert(f.prints, { parts = { dent(f, V(wide * (0.7 + 0.3 * rnd()), 0.12, long + 0.6), at * CFrame.new((rnd() - 0.5) * wide * 0.2, 0, 0)), dent(f, V(wide * (0.3 + 0.3 * rnd()), 0.16, long + 1), at * CFrame.new((rnd() - 0.5) * wide * 0.4, 0, 0)) }, age = 0 })
end

-- На склейке комья прошлого плана пропадают: иначе ближний закрыл бы новый кадр.
function Drift.hush(f: Drift)
	for _, l in f.lumps do
		if l.age <= l.life then
			l.age = l.life
		end
	end
end

function Drift.step(f: Drift, dt: number, rate: number)
	for _, e in f.puffs do
		e.TimeScale = math.clamp(rate, 0, 1)
	end
	for i = #f.prints, 1, -1 do -- след держится 1,2 с и за 0,8 с тает
		local p = f.prints[i]
		p.age += dt
		if p.age > 1.2 then
			for _, part in p.parts do
				if p.age > 2 then
					part:Destroy()
				else
					part.Transparency = (p.age - 1.2) / 0.8
				end
			end
			if p.age > 2 then
				table.remove(f.prints, i)
			end
		end
	end
	for _, l in f.lumps do
		if l.age > l.life then
			continue
		end
		l.age += dt
		if l.age > l.life then
			l.part.CFrame = CFrame.new(0, -400, 0)
			continue
		end
		l.v -= V(0, 95 * dt, 0)
		l.at += l.v * dt
		if l.at.Y < l.floor and l.v.Y < 0 then
			l.at, l.v = V(l.at.X, l.floor, l.at.Z), V(l.v.X * 0.4, -l.v.Y * 0.25, l.v.Z * 0.4)
		end
		l.cf *= CFrame.identity:Lerp(l.spin, math.min(1, dt * 1.6))
		l.part.Size = l.size * math.min(1, (l.life - l.age) * 4)
		l.part.CFrame = l.cf + l.at
	end
end

function Drift.destroy(f: Drift)
	f.folder:Destroy()
end

return Drift
