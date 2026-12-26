--!strict
-- Друг не поймал горячее яйцо, и оно докатилось до хранителя. У каждого из восьми свой короткий ответ.
-- Позу правит PairView через Fate.pose, яйцо и кости, которым нужна точная точка, ведёт Fate.step после шага хранителя.
local Art = require(script.Parent.Art)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Kit = require(script.Parent.DiveKit)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Shell = require(script.Parent.EggShell)
local Sound = require(script.Parent.Sound)

local Fate = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp, max, min, abs = math.sin, math.cos, math.pi, math.clamp, math.max, math.min, math.abs
local ease, gate, kick = Kit.ease, Kit.gate, Kit.kick
local WHITE, WARM, HOT = Color3.new(1, 1, 1), Color3.fromHex("FFE08A"), Color3.fromHex("FF7A1F")

-- p, v: где яйцо и как летело, dir: какой рукой или головой берёт, K: во сколько раз хранитель больше 30 studs.
type Now = { rig: Rig.Rig, shell: Shell.Shell, t: number, p: Vector3, v: Vector3, turn: CFrame, dir: number, K: number, did: { [string]: boolean }, way: any, at: Vector3, spin: CFrame, s: number }
local now: Now? = nil

local function once(f: Now, name: string, at: number): boolean
	if f.t >= at and not f.did[name] then
		f.did[name] = true
		return true
	end
	return false
end
local function puff(at: Vector3, f: Now, count: number, size: number, speed: number)
	Fx.burst(CFrame.new(at), count, { color = WHITE, color2 = Color3.fromHex("FFE9D2"), size = size * f.K, life = 0.7, speed = speed, smoke = true, gravity = -8 })
end
local function sparks(at: Vector3, f: Now, count: number, speed: number)
	Fx.burst(CFrame.new(at), count, { color = WARM, color2 = HOT, size = 1.1 * f.K, life = 0.7, speed = speed, glow = 1, gravity = 45, tex = Art.ember })
end
-- Пасть: чуть ниже носа и глубже.
local function mouth(f: Now): Vector3
	return (Kit.nose(f.rig) * CFrame.new(0, -1 * f.K, 0.9 * f.K)).Position
end
-- Яйцо ещё катится, а его уже берут: свой ход гаснет, цель забирает к себе.
local function come(f: Now, goal: Vector3, span: number, high: number): Vector3
	local u = clamp(f.t / span, 0, 1)
	local free = f.p + f.v * f.t
	local floor = Path.frame(Path.START_Z - free.Z, 0).Position.Y + Shell.R
	free = V3(free.X, max(free.Y, floor), free.Z)
	return free:Lerp(goal, ease(u)) + V3(0, high * sin(pi * u), 0)
end
local function put(f: Now, p: Vector3, turn: CFrame?)
	f.at = p
	f.spin = turn or f.spin
	Shell.put(f.shell, CFrame.new(p) * f.spin)
end
local function gulp(f: Now, loud: number?)
	Shell.hide(f.shell)
	Sound.play("chomp", 0.65, loud or 1)
end
-- Хватает пастью в миг at: разинул, клюнул, захлопнул и запрокинул голову.
local function snap(o: any, t: number, at: number, k: number)
	local wind = gate(t, at - 0.42, at - 0.12, 0.2, 0.12)
	local dip = gate(t, at - 0.2, at + 0.05, 0.18, 0.22)
	o.neck += (0.16 * wind - 0.42 * dip) * k
	o.head += (0.2 * wind - 0.22 * dip) * k
	o.pitch -= 0.13 * dip * k
	o.jaw += (-0.95 - o.jaw) * gate(t, at - 0.4, at - 0.03, 0.22, 0.06) * k
	local back = gate(t, at + 0.14, at + 0.62, 0.2, 0.25)
	o.neck += 0.35 * back * k
	o.head += 0.5 * back * k
	o.jaw += 0.3 * gate(t, at, at + 0.6, 0.05) * k
	o.pitch += 0.06 * back * k
end
local function clasp(f: Now, side: number, at: CFrame, k: number, fist: number)
	f.rig.anim.clasp = if k > 0.01 then { [side] = { at = at, k = k, fist = fist } } else nil
end
local function extra(f: Now, name: string, x: number, y: number?, z: number?)
	f.rig.anim.extra = f.rig.anim.extra or {}
	f.rig.anim.extra[name] = { x, y or 0, z or 0 }
end
-- Ладонь под яйцом: пальцы к саням, тыльная сторона вниз.
local function under(f: Now): CFrame
	return CFrame.new(f.at - V3(0, Shell.R * 0.7, 0)) * (f.rig.root :: CFrame).Rotation * A(1.1, 0, 0)
end

type Kind = { time: number, near: number, pose: (Now, any, any) -> (), step: (Now, number) -> () }
local KIND: { [string]: Kind } = {}

-- Йети: подхватил лапой, оглядел и сунул в шерсть на груди. Похлопал.
KIND.yeti_king = {
	time = 2.6, near = 17,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		local low = gate(t, 0, 0.4, 0.25, 0.3)
		o.pitch -= 0.2 * low
		o.chest -= 0.12 * low
		o.look += 0.3 * f.dir * low
		local peek = gate(t, 0.6, 1.2, 0.2)
		o.head -= 0.42 * peek
		o.look += 0.16 * f.dir * peek
		o.tilt += 0.24 * f.dir * peek
		o.jaw -= 0.3 * gate(t, 1.25, 2.3, 0.15)
		local pat = gate(t, 1.6, 2.2, 0.1)
		o.head += 0.2 * pat
		o.chest += 0.05 * pat * sin((t - 1.6) * 20)
	end,
	step = function(f: Now, dt: number)
		local t, rig = f.t, f.rig
		local fur = rig:node("Chest") * V3(0.8 * f.dir * f.K, 1.2 * f.K, -4.6 * f.K)
		local see = rig:node("Chest") * V3(2.4 * f.dir * f.K, 4.2 * f.K, -8.5 * f.K)
		if t < 1.45 then
			local p = come(f, see, 0.62, 0)
			put(f, p:Lerp(fur, ease((t - 1.12) / 0.3)), f.spin * A(0, dt * 2, 0))
			clasp(f, f.dir, under(f), gate(t, 0.02, 1.5, 0.26, 0.2), 0.45)
			if once(f, "take", 0.4) then
				Sound.play("bo_push", 1.1, 0.7)
				puff(f.at, f, 6, 1.2, 14)
			end
		else
			if once(f, "hide", 1.45) then
				Shell.hide(f.shell)
				puff(fur, f, 8, 1.3, 10)
			end
			clasp(f, f.dir, CFrame.new(fur + (rig.root :: CFrame).LookVector * (1.6 + 1.5 * math.abs(sin((t - 1.5) * 10))) * f.K) * (rig.root :: CFrame).Rotation * A(1.3, 0, 0), gate(t, 1.45, 2.25, 0.12, 0.3), 0.2)
			for i = 0, 1 do
				if once(f, "pat" .. i, 1.66 + 0.31 * i) then
					Sound.play("snow_hit", 0.75, 0.6)
				end
			end
		end
	end,
}
-- Леший: кладёт в крону, как в гнездо. Едет дальше с яйцом на голове.
KIND.forest_leshy = {
	time = 4.6, near = 17,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		local low = gate(t, 0, 0.4, 0.25, 0.3)
		o.pitch -= 0.18 * low
		o.look += 0.3 * f.dir * low
		local bow = gate(t, 0.75, 1.35, 0.25)
		o.head -= 0.35 * bow
		o.tilt -= 0.2 * f.dir * bow
		local proud = gate(t, 1.6, 3.6, 0.3)
		o.head += 0.16 * proud
		o.tilt += 0.1 * proud * sin(t * 4)
	end,
	step = function(f: Now, dt: number)
		local t, rig = f.t, f.rig
		local nest = rig:node("Head") * V3(0, 9.4 * f.K, 0.6 * f.K)
		local over = rig:node("Head") * V3(5 * f.dir * f.K, 9.5 * f.K, -5 * f.K)
		local p = come(f, over, 0.7, 0):Lerp(nest + V3(0, 1.8 * f.K, 0), ease((t - 0.75) / 0.4)):Lerp(nest, ease((t - 1.2) / 0.18))
		put(f, p, if t < 1.3 then f.spin * A(0, dt * 2, 0) else rig:node("Head").Rotation)
		clasp(f, f.dir, under(f), gate(t, 0.02, 1.35, 0.26, 0.35), 0.4)
		if once(f, "take", 0.4) then
			Sound.play("timber", 1.5, 0.5)
		end
		if once(f, "nest", 1.38) then
			Sound.play("vine", 1.1, 0.8)
			Fx.burst(CFrame.new(nest), 12, { color = Color3.fromHex("7CC95A"), color2 = Color3.fromHex("C9E86A"), size = 1.6 * f.K, life = 1.1, speed = 16, gravity = 16, tex = Art.leaf })
		end
	end,
}
-- Диметродон: проглотил целиком и обжёгся. Часто дышит паром.
KIND.crystal_dimetrodon = {
	time = 2.6, near = 15,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		snap(o, t, 0.42, 1)
		local hot = gate(t, 1.25, 2.3, 0.1, 0.25)
		o.jaw -= (0.45 + 0.3 * sin((t - 1.25) * 24)) * hot
		o.head += 0.12 * hot
		o.look += 0.35 * hot * sin((t - 1.25) * 12)
		o.tail += 0.5 * hot
	end,
	step = function(f: Now, dt: number)
		if f.t < 0.44 then
			put(f, come(f, mouth(f), 0.44, 1), f.spin * A(-0.2, 0, 0))
		elseif once(f, "gulp", 0.44) then
			gulp(f)
		end
		for i = 0, 4 do
			if once(f, "pant" .. i, 1.3 + 0.22 * i) then
				puff(Kit.nose(f.rig).Position, f, 6, 1.6, 22)
				if i == 0 then
					Sound.play("steam", 1.1, 0.8)
				end
			end
		end
	end,
}
-- Аммит: разгрыз, скорлупа во все стороны. Облизывается.
KIND.dune_ammit = {
	time = 2.3, near = 15,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		snap(o, t, 0.42, 1)
		local chew = gate(t, 0.62, 1.5, 0.08, 0.15)
		o.jaw -= (0.3 + 0.38 * sin((t - 0.62) * 21)) * chew
		o.tilt += 0.22 * chew * sin((t - 0.62) * 10) * f.dir
		o.look += 0.18 * chew * sin((t - 0.62) * 7)
		o.head += 0.2 * gate(t, 1.55, 2, 0.15)
		o.tail += 0.5 * gate(t, 0.6, 2, 0.2)
	end,
	step = function(f: Now, dt: number)
		if f.t < 0.72 then
			put(f, if f.t < 0.42 then come(f, mouth(f), 0.42, 1) else mouth(f))
			if once(f, "bite", 0.42) then
				Sound.play("chomp", 0.8, 0.8)
			end
		elseif once(f, "crunch", 0.72) then
			local ahead = (f.rig.root :: CFrame).LookVector
			Shell.burst(f.shell, ahead * f.s, 1.7)
			sparks(f.at, f, 20, 30)
			Sound.play("crack", 0.7, 1)
			Sound.play("chomp", 0.6, 0.9)
		end
		for i = 0, 2 do
			if once(f, "chew" .. i, 0.95 + 0.27 * i) then
				Sound.play("chomp", 0.75 + 0.07 * i, 0.6)
				sparks(mouth(f), f, 5, 14)
			end
		end
	end,
}
-- Кракен: щупальце обвило яйцо и отправило в рот. Жуёт, рад.
KIND.candy_kraken = {
	time = 2.9, near = 18,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		o.look += 0.35 * f.dir * gate(t, 0.05, 0.5, 0.2)
		o.jaw += (-0.9 - o.jaw) * gate(t, 0.65, 1.05, 0.2, 0.07)
		o.head += 0.15 * gate(t, 0.6, 1.05, 0.2)
		local chew = gate(t, 1.2, 2.4, 0.1, 0.2)
		o.jaw -= (0.3 + 0.32 * sin((t - 1.2) * 16)) * chew
		o.tilt += 0.16 * chew * sin((t - 1.2) * 8)
		o.lift += 0.03 * chew * sin((t - 1.2) * 16)
	end,
	step = function(f: Now, dt: number)
		local t, rig = f.t, f.rig
		local s = if f.dir > 0 then "R" else "L"
		if t < 1.1 then
			local hold = rig:node("Head") * V3(7 * f.dir * f.K, -1 * f.K, -9 * f.K)
			put(f, come(f, hold, 0.6, 0):Lerp(mouth(f), ease((t - 0.68) / 0.36)), f.spin * A(dt * 3, 0, 0))
			if once(f, "take", 0.34) then
				Sound.play("splat", 1.1, 0.7)
			end
		elseif once(f, "gulp", 1.1) then
			gulp(f)
			puff(mouth(f), f, 8, 1.3, 14)
		end
		local k = gate(t, 0.02, 1.12, 0.24, 0.35)
		if k > 0.01 and rig:has("TentB" .. s .. "3") then
			local names = { "TentB" .. s, "TentB" .. s .. "2", "TentB" .. s .. "3" }
			Kit.chain(rig, names, V3(0, -4.4, 0) * rig.scale, f.at - V3(0, Shell.R, 0), k)
		end
		for i = 0, 2 do
			if once(f, "chew" .. i, 1.35 + 0.38 * i) then
				Sound.play("chomp", 0.8 + 0.06 * i, 0.6)
			end
		end
	end,
}
-- Дракон: подбросил носом, поймал и довольно пыхнул огнём.
KIND.inferno_dragon = {
	time = 2.9, near = 17,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		local dip = gate(t, 0, 0.3, 0.2, 0.1)
		o.neck -= 0.42 * dip
		o.head -= 0.2 * dip
		o.pitch -= 0.1 * dip
		local toss = kick(t, 0.38, 4)
		o.neck += 0.55 * toss
		o.head += 0.5 * toss
		snap(o, t, 1.02, 0.8)
		local burp = kick(t, 1.95, 3.5)
		o.jaw -= 1.1 * burp
		o.head += 0.3 * burp
		o.neck -= 0.2 * burp
		o.beat += 0.5 * burp
	end,
	step = function(f: Now, dt: number)
		local t = f.t
		local nose = Kit.nose(f.rig)
		if t < 0.4 then
			put(f, come(f, nose.Position + V3(0, 1.4 * f.K, 0), 0.4, 0))
		elseif t < 1.02 then
			if once(f, "toss", 0.4) then
				Sound.play("bo_push", 1.3, 0.7)
			end
			local u = (t - 0.4) / 0.62
			put(f, mouth(f) + V3(0, 4 * 7 * f.K * u * (1 - u) + 2.4 * f.K * (1 - u), 0), f.spin * A(0.28, 0, 0))
		elseif once(f, "gulp", 1.02) then
			gulp(f)
		end
		for i = 0, 5 do
			if once(f, "fire" .. i, 1.97 + 0.05 * i) then
				if i == 0 then
					Sound.play("fire", 1.1, 0.9)
				end
				Fx.burst(nose * A(-pi / 2 + 0.25, 0, 0), 9, { color = WARM, color2 = HOT, size = 2.6 * f.K, life = 0.5, speed = 60, spread = 16, glow = 1, tex = Art.glow })
				puff(nose.Position, f, 2, 2, 20)
			end
		end
	end,
}
-- Гидра: боковая голова поймала, другая вырвала, а проглотила средняя.
KIND.toxic_hydra = {
	time = 3.1, near = 17,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		for i, name in { if f.dir > 0 then "BR" else "BL", if f.dir > 0 then "BL" else "BR", "A" } do
			local at = 0.42 + 0.5 * (i - 1)
			local side = if name == "BL" then -1 elseif name == "BR" then 1 else 0
			local wind, dip = gate(t, at - 0.4, at - 0.1, 0.2, 0.1), gate(t, at - 0.16, at + 0.04, 0.14, 0.2)
			local back = gate(t, at + 0.1, at + 0.36, 0.14, 0.2)
			local sulk = if i < 3 then gate(t, 1.75, 2.8, 0.25) else 0
			extra(f, "Neck" .. name, 0.16 * wind - 0.3 * dip + 0.16 * back - 0.12 * sulk, 0, 0)
			extra(f, "Head" .. name, 0.2 * wind - 0.2 * dip + 0.25 * back - 0.1 * sulk, (if side ~= 0 then 0.5 * side else 0) * -sulk, 0.2 * side * dip)
			extra(f, "Jaw" .. name, -0.9 * gate(t, at - 0.38, at - 0.03, 0.2, 0.06) + 0.2 * gate(t, at, at + 0.4, 0.05), 0, 0)
		end
		o.head += 0.3 * gate(t, 1.6, 2.2, 0.15)
	end,
	step = function(f: Now, dt: number)
		local t, rig = f.t, f.rig
		local function teeth(name: string, k: number): Vector3
			return (rig:node(name) * CFrame.new(V3(0, -0.8, -3.1) * rig.scale * k)).Position
		end
		local one, two = teeth(if f.dir > 0 then "HeadBR" else "HeadBL", 0.85), teeth(if f.dir > 0 then "HeadBL" else "HeadBR", 0.85)
		if t < 0.42 then
			put(f, come(f, one, 0.42, 1), f.spin * A(-0.2, 0, 0))
		elseif t < 1.42 then
			-- Из пасти в пасть перелетает рывком, между рывками его держат.
			local p = one:Lerp(two, ease((t - 0.74) / 0.18)):Lerp(teeth("HeadA", 1), ease((t - 1.24) / 0.18))
			put(f, p + V3(0, 2.2 * f.K * (sin(pi * clamp((t - 0.74) / 0.18, 0, 1)) + sin(pi * clamp((t - 1.24) / 0.18, 0, 1))), 0), f.spin * A(0, 0, 0.08))
			for i = 0, 1 do
				if once(f, "bite" .. i, 0.43 + 0.5 * i) then
					Sound.play("chomp", 1 - 0.1 * i, 0.8)
				end
			end
		elseif once(f, "gulp", 1.42) then
			gulp(f)
		end
		if once(f, "burp", 2.05) then
			Sound.play("hic", 0.8, 0.8)
			puff(Kit.nose(rig).Position, f, 8, 1.6, 18)
		end
	end,
}
-- Тараск: наступил. Лапе горячо, трясёт ею.
KIND.void_tarasque = {
	time = 2.2, near = 13,
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		local up, down = gate(t, 0, 0.3, 0.26, 0.1), kick(t, 0.4, 5)
		local name = if f.dir > 0 then "LegFR" else "LegFL"
		local leg = foot[name]
		if leg then
			local shake = gate(t, 0.85, 1.6, 0.15, 0.25)
			local k = max(gate(t, 0, 0.62, 0.12, 0.15), shake)
			leg[1] += (0.6 * up + 0.45 * shake - leg[1]) * k
			leg[2] += (-0.4 * max(up, gate(t, 0.2, 0.62, 0.1, 0.15)) - 0.35 * shake + 0.12 * shake * sin(t * 38) - leg[2]) * k
			leg[3] += (0.35 * up + 0.4 * shake * sin(t * 38 + 1) - leg[3]) * k
		end
		o.pitch += 0.07 * up - 0.16 * down
		o.lift -= 0.05 * down
		o.head -= 0.35 * gate(t, 0.05, 0.7, 0.2)
		o.ears -= 0.6 * gate(t, 0.6, 1.7, 0.1, 0.3)
		o.look += 0.28 * f.dir * gate(t, 0.8, 1.7, 0.2)
		o.jaw -= 0.4 * gate(t, 0.75, 1.5, 0.1)
	end,
	step = function(f: Now, dt: number)
		local rig = f.rig
		local name = if f.dir > 0 then "LegFR3" else "LegFL3"
		local paw = rig:node(if rig:has(name) then name else "Body").Position
		if f.t < 0.4 then
			local road = Path.frame(Path.START_Z - paw.Z, 0)
			local floor = V3(paw.X, road.Position.Y + Shell.R, paw.Z) + road.LookVector * 1.5 * f.K
			put(f, come(f, floor, 0.38, 0), f.spin * A(-0.2, 0, 0))
		elseif once(f, "stamp", 0.4) then
			Shell.burst(f.shell, (rig.root :: CFrame).LookVector * f.s * 0.8, 2)
			sparks(f.at, f, 26, 44)
			puff(f.at, f, 16, 2.2, 30)
			Sound.play("smash", 0.8, 0.9)
			Fx.shake(1.8)
		end
		if once(f, "ow", 0.85) then
			Sound.play("steam", 1.2, 0.7)
			puff(paw, f, 8, 1.4, 12)
		end
	end,
}

function Fate.busy(): boolean
	return now ~= nil
end
-- Куда смотреть, пока он отвечает, и сколько studs в высоту должно быть в кадре. Последнее: сколько секунд он уже занят.
function Fate.focus(): (Vector3?, number, number)
	local f = now
	if not f then
		return nil, 0, 0
	end
	local low = Kit.nose(f.rig).Position:Lerp(f.at, if f.shell.model.Parent and f.t < 1.6 then 0.3 else 0)
	return low - V3(0, 1.5 * f.K, 0), 21 * f.K, f.t
end
-- Хранитель, который бежит следом: середина и рост. Для кадра, где он видит, что яйцо увели.
function Fate.watch(): (Vector3?, number)
	local rig = Guard.rig
	if not rig or not rig.root then
		return nil, 0
	end
	return rig.root.Position + V3(0, rig.height * 0.5, 0), rig.height
end
-- За сколько до середины хранителя он начинает: за миг хвата яйцо как раз доезжает до него.
function Fate.reach(rig: Rig.Rig): number
	local kind = KIND[rig.id] or KIND.dune_ammit
	return kind.near * rig.height / 30 + 24
end
function Fate.start(rig: Rig.Rig, shell: Shell.Shell, at: Vector3, turn: CFrame, v: Vector3)
	Fate.clear()
	local home = rig.root or CFrame.identity
	now = { rig = rig, shell = shell, t = 0, p = at, v = v, turn = turn, dir = if home:PointToObjectSpace(at).X >= 0 then 1 else -1, K = rig.height / 30, did = {}, way = KIND[rig.id] or KIND.dune_ammit, at = at, spin = turn, s = v.Magnitude * 1.6 }
end
-- Пока яйцо в санях, хранитель его видит: удивился, что увели, следит за полётом с открытой пастью, злится на ловлю.
-- Нрав: насколько вскидывает голову, как быстро мотает ею, клонит вбок, работает хвостом и грудью.
local MOOD: { [string]: { number } } = {
	yeti_king = { 0.8, 11, 0.12, 0, 0.12 }, forest_leshy = { 0.6, 6, 0.3, 0, 0.05 }, crystal_dimetrodon = { 0.9, 14, 0.1, 0.6, 0 }, dune_ammit = { 1, 12, 0.18, 0.5, 0 },
	candy_kraken = { 0.7, 8, 0.26, 0, 0 }, inferno_dragon = { 1.1, 10, 0.12, 0.4, 0 }, toxic_hydra = { 0.8, 13, 0.2, 0.4, 0 }, void_tarasque = { 0.6, 9, 0.14, 0.7, 0 },
}
local seen: { mode: string, t: number, at: Vector3, left: number }? = nil
function Fate.see(mode: string, t: number, at: Vector3, left: number)
	seen = { mode = mode, t = t, at = at, left = left }
	-- Кракен тянет к яйцу щупальце. Кости встают на точку после его собственного шага.
	local rig = Guard.rig
	if mode == "air" and not now and rig and rig.id == "candy_kraken" and rig:has("TentBR3") then
		local K = rig.height / 30
		local s = if workspace.CurrentCamera.CFrame:PointToObjectSpace(at).X >= 0 then "L" else "R"
		local side = if s == "R" then 1 else -1
		local to = rig:node("Head") * V3(9 * side * K, (5 + 2.5 * sin(t * 6)) * K, (-13 - 2 * sin(t * 6 + 1)) * K)
		Kit.chain(rig, { "TentB" .. s, "TentB" .. s .. "2", "TentB" .. s .. "3" }, V3(0, -4.4, 0) * rig.scale, to, 0.85 * gate(t, 0.15, 1.5, 0.35, 0.25))
	end
end
-- Безрукие тоже пытаются достать яйцо, каждый по-своему. t: сколько оно в воздухе.
local TRY: { [string]: (Rig.Rig, any, any, number) -> () } = {
	crystal_dimetrodon = function(_, o, _, t) -- клацает раз, второй раз подпрыгивает выше
		snap(o, t, 0.62, 0.7)
		snap(o, t, 1.32, 1)
		o.lift += 0.06 * gate(t, 1.1, 1.3, 0.15, 0.15)
		o.tail += 0.6 * sin(t * 11) * ease(t / 0.3)
	end,
	dune_ammit = function(_, o, foot, t) -- встал на дыбы и гребёт лапами
		local rear = gate(t, 0.3, 1.35, 0.3, 0.22)
		o.pitch += 0.26 * rear
		o.lift += 0.05 * rear
		o.head -= 0.12 * rear
		for i, name in { "LegFL", "LegFR" } do
			local leg = foot[name]
			if leg then
				local paw = sin(t * 12 + i * pi)
				leg[1] += (0.95 + 0.4 * paw - leg[1]) * rear
				leg[2] += (-0.55 + 0.35 * paw - leg[2]) * rear
			end
		end
	end,
	void_tarasque = function(_, o, foot, t) -- привстал и грохнул обеими лапами: вдруг выпадет
		local up, down = gate(t, 0.25, 0.85, 0.35, 0.09), kick(t, 0.92, 4)
		o.pitch += 0.2 * up - 0.14 * down
		o.lift -= 0.04 * down
		o.ears -= 0.5 * up
		for _, name in { "LegFL", "LegFR" } do
			local leg = foot[name]
			if leg then
				leg[1] += (0.7 - leg[1]) * up
				leg[2] += (-0.45 - leg[2]) * up
			end
		end
	end,
	inferno_dragon = function(_, o, _, t) -- бьёт крыльями и вытягивает шею
		local high = gate(t, 0.2, 1.2, 0.3, 0.2)
		o.beat += 0.8 * high
		o.lift += 0.07 * high
		o.neck += 0.3 * high
		snap(o, t, 1.3, 0.9)
	end,
	toxic_hydra = function(rig, o, _, t) -- головы бросаются по очереди и мешают друг другу
		rig.anim.extra = rig.anim.extra or {}
		for i, name in { "BL", "BR", "A" } do
			local at = 0.5 + 0.36 * (i - 1)
			local wind, dart = gate(t, at - 0.3, at - 0.08, 0.18, 0.1), gate(t, at - 0.1, at + 0.12, 0.1, 0.22)
			local side = if name == "BL" then -1 elseif name == "BR" then 1 else 0
			rig.anim.extra["Neck" .. name] = { 0.42 * wind - 0.5 * dart, -0.3 * side * dart, 0 }
			rig.anim.extra["Head" .. name] = { 0.3 * wind + 0.2 * dart, 0, 0.3 * side * dart }
			rig.anim.extra["Jaw" .. name] = { -0.85 * gate(t, at - 0.28, at + 0.08, 0.18, 0.05), 0, 0 }
		end
	end,
}
-- Друг сел с яйцом, и хранитель снова во весь кадр: сцена на полторы секунды, у каждого своя.
-- steal: яйцо увели с дороги. foiled: друг поймал его, когда оно уже почти досталось хранителю.
type Act = (Rig.Rig, any, any, number) -> ()
local function add(rig: Rig.Rig, name: string, x: number, y: number?, z: number?)
	if rig:has(name) then
		rig.anim.extra = rig.anim.extra or {}
		rig.anim.extra[name] = { x, y or 0, z or 0 }
	end
end
-- Лапы: место в осях тела, кулак, вес. Хранитель бежит, поэтому берём стойку корпуса, а не груди.
local function paws(rig: Rig.Rig, l: Vector3, rr: Vector3, k: number, fist: number)
	local K = rig.height / 30
	local body = (rig.root :: CFrame).Rotation + rig:node("Chest").Position
	rig.anim.clasp = if k > 0.01 then {
		[-1] = { at = CFrame.new(body * (l * K)) * body.Rotation * A(0.6, 0, 0), free = true, k = k, fist = fist },
		[1] = { at = CFrame.new(body * (rr * K)) * body.Rotation * A(0.6, 0, 0), free = true, k = k, fist = fist },
	} else nil
end
local function step(foot: any, name: string, k: number, up: number, out: number)
	local leg = foot[name]
	if leg then
		leg[1] += (up - leg[1]) * k
		leg[2] += (out - leg[2]) * k
	end
end
local ACT: { [string]: { steal: Act, foiled: Act } } = {
	yeti_king = {
		steal = function(rig, o, _, t) -- схватился за голову и раскачивается: ограбили
			local on = gate(t, 0.12, 1.15, 0.26, 0.35)
			local rock = sin(t * 9)
			paws(rig, V3(-9.5 + rock, 14.5, -8), V3(9.5 + rock, 14.5, -8), 0.95 * on, 0.1)
			o.jaw -= 0.8 * on
			o.head += 0.24 * on
			o.tilt += 0.2 * on * rock
			o.roll += 0.06 * on * sin(t * 9 - 0.5)
			o.ears -= 0.7 * on
		end,
		foiled = function(rig, o, _, t) -- бьёт себя в грудь то левым, то правым, и ревёт в небо
			local on = gate(t, 0.1, 1.2, 0.22, 0.35)
			local b = sin(t * 19)
			paws(rig, V3(-5, 1.5, -10.5 - 5 * max(0, b)), V3(5, 1.5, -10.5 - 5 * max(0, -b)), 0.95 * on, 1)
			o.chest += 0.22 * on
			o.chestY += 0.16 * on * b
			o.neck += 0.3 * on
			o.head += 0.35 * on
			o.jaw -= 0.95 * on
			o.lift += 0.02 * on * abs(b)
		end,
	},
	forest_leshy = {
		steal = function(rig, o, _, t) -- ладонь козырьком, другая чешет крону: где гнездо?
			local on = gate(t, 0.12, 1.2, 0.26, 0.35)
			local pat = sin(t * 15)
			paws(rig, V3(-10, 14.5 + 1.6 * pat, -9), V3(4.5, 11.5, -14.5), 0.95 * on, 0.1)
			o.pitch -= 0.08 * on
			o.neck += 0.14 * on
			o.look += 0.45 * on * sin((t - 0.2) * 5.5)
			o.tilt += 0.12 * on * sin((t - 0.35) * 5.5)
			o.jaw -= 0.4 * on
		end,
		foiled = function(rig, o, _, t) -- закрыл лицо ладонью и медленно качает головой, вторая рука повисла
			local on = gate(t, 0.1, 1.3, 0.3, 0.4)
			paws(rig, V3(-1.5, 9.5, -11.5), V3(13, -7, -4), 0.95 * on, 0.05)
			o.neck -= 0.25 * on
			o.head -= 0.35 * on
			o.look += 0.24 * on * sin(t * 7)
			o.chest -= 0.1 * on
			o.lift -= 0.03 * on
		end,
	},
	crystal_dimetrodon = {
		steal = function(rig, o, foot, t) -- встал на задние, парус дыбом, по нему бежит дрожь
			local on = gate(t, 0.06, 1.1, 0.22, 0.4)
			for i, name in { "SailA", "SailB", "SailC" } do
				add(rig, name, 0.4 * on, 0, 0.24 * on * sin(t * 24 - i))
			end
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, on, 0.85 + 0.25 * sin(t * 13 + i * 2.4), -0.4)
			end
			o.pitch += 0.34 * on
			o.lift += 0.06 * on
			o.head -= 0.12 * on
			o.jaw -= 0.85 * on
			o.roll += 0.1 * on * sin(t * 8)
			o.tail += 0.9 * on * sin(t * 13)
		end,
		foiled = function(rig, o, _, t) -- клацает вслед раз, другой, третий, и каждый раз мимо
			for i = 0, 2 do
				local at = 0.3 + 0.38 * i
				local cut, dir = gate(t, at - 0.12, at + 0.02, 0.1, 0.16), if i % 2 == 0 then 1 else -1
				o.look += 0.7 * dir * cut
				o.chestY += 0.2 * dir * cut
				o.tilt += 0.3 * dir * cut
				o.neck -= 0.3 * cut
				o.lift += 0.05 * cut
				o.jaw -= 0.9 * gate(t, at - 0.2, at - 0.02, 0.12, 0.05)
			end
			for i, name in { "SailA", "SailB", "SailC" } do
				add(rig, name, -0.25 * gate(t, 0.1, 1.2, 0.2, 0.3), 0, 0.07 * sin(t * 12 - i))
			end
		end,
	},
	dune_ammit = {
		steal = function(rig, o, foot, t) -- вскинулся столбиком, как сурок, лапы поджал, вертит головой: где оно?
			local on = gate(t, 0.1, 1.2, 0.26, 0.35)
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, on, 0.95 + 0.08 * sin(t * 9 + i * 2), 0.1)
			end
			o.pitch += 0.4 * on
			o.lift += 0.05 * on
			o.ears += 0.8 * on
			o.head -= 0.24 * on
			o.look += 0.85 * on * sin((t - 0.2) * 7)
			o.tilt += 0.2 * on * cos((t - 0.2) * 7)
			o.jaw -= 0.15 * on
		end,
		foiled = function(rig, o, foot, t) -- топчется, как капризный пёс, и воет, запрокинув морду
			local on, howl = gate(t, 0.05, 0.75, 0.12, 0.2), gate(t, 0.7, 1.35, 0.22, 0.35)
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, on, 0.55 * max(0, sin(t * 21 + i * pi)), -0.2)
			end
			o.pitch -= 0.1 * on - 0.16 * howl
			o.head += -0.3 * on + 0.55 * howl
			o.neck += 0.5 * howl
			o.jaw -= 0.3 * on + 0.75 * howl
			o.ears -= 0.9 * max(on, howl)
			o.tail += 0.8 * on * sin(t * 18)
		end,
	},
	candy_kraken = {
		steal = function(rig, o, _, t) -- щупальца встали дугой над головой
			local on = gate(t, 0.1, 1.1, 0.28, 0.4)
			for i, name in { "TentBL", "TentBR" } do
				local s = i * 2 - 3
				add(rig, name, 0.9 * on, 0, 0.5 * s * on)
				add(rig, name .. "2", 0.6 * on, 0, 0.25 * sin(t * 13 + i) * on)
				add(rig, name .. "3", 0.7 * on, 0, 0.3 * sin(t * 13 - 0.6 + i) * on)
			end
			o.lift += 0.06 * on
			o.jaw -= 0.8 * on
			o.head += 0.2 * on
		end,
		foiled = function(rig, o, _, t) -- лупит щупальцами по дороге: левым, правым, обоими
			for i, name in { "TentBL", "TentBR" } do
				local raise, slam = 0, 0
				for _, at in { 0.24 + 0.3 * i, 1.2 } do
					raise += gate(t, at - 0.24, at - 0.07, 0.17, 0.06)
					slam += gate(t, at - 0.05, at + 0.05, 0.05, 0.2)
				end
				add(rig, name, 1.1 * raise - 0.5 * slam, 0, 0)
				add(rig, name .. "2", 0.7 * raise - 0.3 * slam, 0, 0)
				add(rig, name .. "3", 0.8 * raise - 0.5 * slam, 0, 0)
				o.lift += 0.04 * slam
				o.tilt += 0.12 * slam * (i * 2 - 3)
			end
			o.head -= 0.2 * gate(t, 0.1, 1.2, 0.2, 0.3)
			o.jaw -= 0.5 * gate(t, 0.1, 1.3, 0.2, 0.3)
		end,
	},
	inferno_dragon = {
		steal = function(_, o, _, t) -- распахнул крылья на всю дорогу и повис на них
			local on = gate(t, 0.08, 0.95, 0.2, 0.4)
			o.beat += (0.75 + 0.12 * sin(t * 26) - o.beat) * on
			o.lift += 0.12 * on
			o.pitch += 0.2 * on
			o.neck += 0.35 * on
			o.head -= 0.12 * on
			o.jaw -= 0.5 * on
			o.tail += 0.4 * on * sin(t * 7)
		end,
		foiled = function(_, o, _, t) -- втянул воздух и выдохнул столб огня в небо
			local draw, fire = gate(t, 0.05, 0.42, 0.3, 0.12), gate(t, 0.5, 1.2, 0.09, 0.35)
			o.neck += -0.3 * draw + 0.7 * fire
			o.head += -0.15 * draw + 0.6 * fire
			o.chest += 0.24 * draw - 0.12 * fire
			o.jaw -= 0.95 * fire
			o.pitch += 0.1 * fire
			o.beat -= 0.5 * fire
		end,
	},
	toxic_hydra = {
		steal = function(rig, o, _, t) -- боковые головы уставились на среднюю: это ты проспала
			local on = gate(t, 0.12, 1.3, 0.2, 0.3)
			for i, name in { "BL", "BR" } do
				local s = i * 2 - 3
				add(rig, "Neck" .. name, 0.3 * on, -0.3 * s * on, 0.24 * s * on)
				add(rig, "Head" .. name, -0.1 * on + 0.1 * on * sin(t * 17 + i), 0.95 * s * on, 0.25 * s * on)
				add(rig, "Jaw" .. name, -0.5 * on * max(0, sin(t * 17 + i * 2)), 0, 0)
			end
			local shy = gate(t, 0.45, 1.3, 0.25, 0.3)
			add(rig, "NeckA", -0.75 * shy, 0, 0.08 * shy * sin(t * 9))
			add(rig, "HeadA", -0.5 * shy, 0.3 * shy * sin(t * 9), 0)
			o.lift -= 0.03 * shy
		end,
		foiled = function(rig, o, _, t) -- перессорились: средняя цапнула левую, правая орёт на обеих
			local bite, yell = gate(t, 0.35, 0.62, 0.14, 0.25), gate(t, 0.5, 1.3, 0.2, 0.35)
			add(rig, "NeckA", 0.1 * bite, 0.6 * bite, 0.35 * bite)
			add(rig, "HeadA", -0.25 * bite, 0.8 * bite, 0.3 * bite)
			add(rig, "JawA", -0.9 * gate(t, 0.15, 0.4, 0.15, 0.05), 0, 0)
			add(rig, "NeckBL", 0.4 * bite, -0.6 * bite, 0.4 * bite)
			add(rig, "HeadBL", 0.5 * bite, 0, 0.3 * sin(t * 26) * bite)
			add(rig, "NeckBR", 0.6 * yell, 0.1 * yell, -0.2 * yell)
			add(rig, "HeadBR", 0.1 * yell, 0.7 * yell, 0.14 * yell * sin(t * 24))
			add(rig, "JawBR", -0.8 * yell, 0, 0)
			o.roll += 0.06 * bite
		end,
	},
	void_tarasque = {
		steal = function(rig, o, foot, t) -- медленно, всей тушей, встал на дыбы, завис и рухнул на дорогу
			local up, down = gate(t, 0.1, 0.78, 0.5, 0.12), kick(t, 0.9, 5)
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, up, 0.8 + 0.1 * sin(t * 7 + i * 2), -0.5)
			end
			o.pitch += 0.36 * up - 0.16 * down
			o.lift += 0.05 * up - 0.05 * down
			o.head -= 0.1 * up
			o.neck -= 0.14 * down
			o.ears -= 0.6 * up
			o.jaw -= 0.4 * up + 0.8 * gate(t, 0.95, 1.3, 0.1, 0.3)
			for i, name in { "Tail", "Tail2", "Tail3" } do
				add(rig, name, 0.34 * gate(t, 0.2 + 0.07 * i, 1.1, 0.35, 0.4), 0, 0)
			end
		end,
		foiled = function(rig, o, foot, t) -- топает по очереди, каждый раз сильнее, земля подпрыгивает
			for i, name in { "LegFL", "LegFR", "LegFL" } do
				local at = 0.32 + 0.4 * (i - 1)
				local up, down = gate(t, at - 0.26, at - 0.07, 0.2, 0.07), kick(t, at, 7)
				step(foot, name, up, 0.5 + 0.12 * i, -0.35)
				o.pitch += (0.05 + 0.02 * i) * up - (0.08 + 0.03 * i) * down
				o.roll += (if i % 2 == 1 then 0.08 else -0.08) * up
				o.lift -= 0.02 * i * down
			end
			o.jaw -= 0.6 * gate(t, 0.9, 1.3, 0.2, 0.3)
			o.head -= 0.2 * gate(t, 0.1, 1, 0.2, 0.3)
		end,
	},
}
-- Что при этом слышно и летит: время, звук, высота и громкость, куда дым или искры.
local BEATS: { [string]: { steal: { any }, foiled: { any } } } = {
	yeti_king = { steal = { { 0.15, "roar", 1.35, 0.35 } }, foiled = { { 0.25, "land", 0.8, 0.5 }, { 0.42, "land", 0.85, 0.5 }, { 0.58, "land", 0.8, 0.5 }, { 0.75, "land", 0.85, 0.5 } } },
	forest_leshy = { steal = { { 0.35, "lane", 0.7, 0.5 }, { 0.75, "lane", 0.75, 0.5 } }, foiled = { { 0.3, "snow_hit", 0.6, 0.4 } } },
	crystal_dimetrodon = { steal = { { 0.1, "steam", 1.5, 0.3 } }, foiled = { { 0.3, "chomp", 1.2, 0.6 }, { 0.68, "chomp", 1.25, 0.6 }, { 1.06, "chomp", 1.3, 0.6 } } },
	dune_ammit = { steal = { { 0.2, "near", 0.7, 0.3 } }, foiled = { { 0.75, "roar", 1.5, 0.4 } } },
	candy_kraken = { steal = { { 0.2, "land", 0.9, 0.4 } }, foiled = { { 0.54, "smash", 0.9, 0.5, "TentBL3" }, { 0.84, "smash", 0.95, 0.5, "TentBR3" }, { 1.2, "smash", 0.8, 0.7, "TentBL3" } } },
	inferno_dragon = { steal = { { 0.1, "snow_throw", 0.5, 0.7 } }, foiled = { { 0.5, "steam", 0.6, 0.9, "fire" }, { 0.62, "", 1, 0, "fire" }, { 0.74, "", 1, 0, "fire" }, { 0.86, "", 1, 0, "fire" }, { 0.98, "", 1, 0, "fire" } } },
	toxic_hydra = { steal = { { 0.25, "hic", 0.8, 0.4 } }, foiled = { { 0.4, "chomp", 1, 0.7 }, { 0.6, "hic", 1.3, 0.5 } } },
	void_tarasque = { steal = { { 0.2, "steam", 0.7, 0.3 }, { 0.9, "smash", 0.7, 0.75, "LegFL3" }, { 0.9, "", 1, 0, "LegFR3" } }, foiled = { { 0.32, "smash", 0.8, 0.4, "LegFL3" }, { 0.72, "smash", 0.75, 0.55, "LegFR3" }, { 1.12, "smash", 0.7, 0.75, "LegFL3" } } },
}
local last, acting, heard = "", false, 0
local WAIT = 0.3
local function act(rig: Rig.Rig, o: any, foot: any, e: any)
	if e.mode ~= "hold" then
		last, heard = e.mode, 0
	end
	local kind = if last == "grab" then "steal" else "foiled"
	if e.mode ~= "hold" or e.t > 1.95 or not ACT[rig.id] or last ~= "grab" and last ~= "catch" then
		if acting then
			acting, rig.anim.extra, rig.anim.clasp = false, nil, nil
		end
		return
	end
	acting, rig.anim.extra = true, nil;
	(ACT[rig.id] :: any)[kind](rig, o, foot, e.t - WAIT) -- пока сюда поворачивается камера
	local K = rig.height / 30
	for i, b in (BEATS[rig.id] :: any)[kind] do
		if i > heard and e.t - WAIT >= b[1] then
			heard = i
			if b[2] ~= "" then
				Sound.play(b[2], b[3], b[4])
			end
			if b[5] == "fire" then
				local nose = Kit.nose(rig)
				Fx.burst(nose, 12, { color = WARM, color2 = HOT, size = 3.4 * K, life = 0.55, speed = 60 * K, spread = 12, glow = 1, tex = Art.ember })
				Fx.burst(nose, 5, { color = WHITE, color2 = Color3.fromHex("8A7F78"), size = 3 * K, life = 0.8, speed = 34 * K, spread = 16, smoke = true, gravity = -10 })
			elseif b[5] and rig:has(b[5]) then
				local at = rig:node(b[5]).Position
				local floor = Path.frame(Path.START_Z - at.Z, 0).Position.Y
				Fx.burst(CFrame.new(at.X, floor + 0.5, at.Z), 14, { color = WHITE, color2 = Color3.fromHex("FFE9D2"), size = 2.4 * K, life = 0.6, speed = 30 * K, smoke = true, gravity = -6 })
				Fx.shake(0.5)
			end
		end
	end
end
local tried = false
-- У кого есть руки, тот тянется за яйцом лапой, а когда его поймали, сжимает пустой кулак.
local ARMED = { yeti_king = true, forest_leshy = true }
local reaching, paw = false, 1
local function grope(rig: Rig.Rig, e: any)
	local k = if e.mode == "air" then ease((e.t - 0.12) / 0.45) elseif e.mode == "catch" then 1 - ease((e.t - 0.1) / 0.45) else 0
	if not ARMED[rig.id] or k <= 0 then
		if reaching then
			reaching, rig.anim.clasp = false, nil
		end
		return
	end
	local K = rig.height / 30
	-- Оси корпуса, а не груди: на бегу грудь наклонена, и «вверх» у неё смотрит в дорогу.
	local body = (rig.root :: CFrame).Rotation + rig:node("Chest").Position
	local p = body:PointToObjectSpace(e.at)
	if not reaching then
		paw = if workspace.CurrentCamera.CFrame:PointToObjectSpace(e.at).X >= 0 then -1 else 1 -- лапой, которую в кадре не закрывает друг
	end
	local side = paw
	-- Не прямая рука: ладонь идёт за яйцом, сколько хватает, и хватает воздух.
	local to = V3(14 * side * K, clamp(p.Y, 11 * K, 16 * K) + 0.9 * K * sin(e.t * 9), -17 * K - 1.6 * K * sin(e.t * 7)) -- плечо в (10, 7, -7), вся рука 24
	local fist = if e.mode == "catch" then ease(e.t / 0.1) else 0.15 + 0.2 * sin(e.t * 8)
	reaching = true
	rig.anim.clasp = { [side] = { at = CFrame.new(body * to) * body.Rotation * A(0.6, 0, 0), free = true, k = 0.92 * k, fist = fist } }
end
local function mind(rig: Rig.Rig, o: any, foot: any)
	local e = seen
	local home = rig.root
	if not e or not home then
		return
	end
	local m = MOOD[rig.id] or MOOD.dune_ammit
	local p = home:PointToObjectSpace(e.at)
	local side = clamp(math.atan2(-p.X, -p.Z), -0.6, 0.6)
	local t = e.t
	grope(rig, e)
	act(rig, o, foot, e)
	local try = TRY[rig.id]
	if try and e.mode == "air" then
		tried = true
		try(rig, o, foot, t)
	elseif tried then
		tried, rig.anim.extra = false, nil
	end
	if e.mode == "grab" then
		-- Отпрянул, потом рывком вперёд.
		local back, lunge = gate(t, 0.18, 0.55, 0.16, 0.2), gate(t, 0.6, 1.3, 0.14, 0.35)
		o.neck += (0.22 * back - 0.16 * lunge) * m[1]
		o.head += (0.3 * back - 0.12 * lunge) * m[1]
		o.jaw -= 0.35 * back + 0.75 * lunge
		o.look += side * 0.6 * max(back, lunge)
		o.tilt += m[3] * back
		o.tail += m[4] * lunge
		o.chest += m[5] * back
		o.pitch -= 0.05 * lunge
	elseif e.mode == "air" then
		-- Глаза и нос за яйцом, пасть открывается по мере того, как оно падает.
		local on = ease(t / 0.25)
		local up = clamp(math.atan2(p.Y - rig.height * 0.6, math.abs(p.Z)), -0.3, 0.5)
		o.look += side * on
		o.head += (up + 0.12) * on * m[1]
		o.pitch -= 0.06 * on -- подался за ним всем телом
		o.neck += (0.1 + 0.14 * gate(t, 0.3, 1.2, 0.3, 0.3)) * on
		o.jaw -= (0.25 + 0.55 * clamp(1 - e.left / 0.9, 0, 1)) * on
		o.tilt += m[3] * on * sin(t * 5)
	elseif e.mode == "catch" then
		-- Не вышло: клацнул впустую, замотал головой, рявкнул.
		local snapAt, no, roar = gate(t, 0, 0.12, 0.05, 0.1), gate(t, 0.2, 0.85, 0.12, 0.2), gate(t, 0.85, 1.4, 0.15, 0.4)
		o.jaw += 0.5 * snapAt - 0.7 * roar
		o.head += (-0.24 * no + 0.2 * roar) * m[1]
		o.look += 0.3 * no * sin((t - 0.2) * m[2])
		o.tilt += m[3] * no * sin((t - 0.26) * m[2])
		o.tail += m[4] * max(no, roar) * sin(t * m[2])
		o.chest += m[5] * roar
	end
end
function Fate.pose(rig: Rig.Rig, o: any, foot: any)
	local f = now
	if not f then
		mind(rig, o, foot)
	end
	if f and f.rig == rig then
		-- Рык и замах гаснут: он занят яйцом.
		local busy = gate(f.t, 0, f.way.time - 0.35, 0.15, 0.3)
		rig.anim.busy = busy
		for _, name in { "head", "neck", "jaw", "look", "tilt" } do
			o[name] *= 1 - 0.85 * busy
		end
		f.way.pose(f, o, foot)
	end
end
-- Кончилось: вернёт true.
function Fate.step(dt: number): boolean
	local f = now
	if not f then
		return true
	elseif not f.rig.model.Parent then
		Fate.clear()
		return true
	end
	f.t += dt
	f.way.step(f, dt)
	if f.t >= f.way.time then
		Fate.clear()
		return true
	end
	return false
end
function Fate.clear()
	seen = nil
	local f = now
	if f then
		now = nil
		f.rig.anim.extra, f.rig.anim.busy, f.rig.anim.clasp = nil, nil, nil
	end
end

return Fate
