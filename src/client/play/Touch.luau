--!strict
-- Вещь чувствует тело: шкура зверя точками (Hull) в осях сцены, гибкий столб, который отъезжает от касания и качается обратно, вещица сверху, искры по секундам.
-- Всё держит своё состояние только внутри step: пропустил кадр или зашёл посреди сцены, пружина сама догонит.
local Art = require(script.Parent.Parent.Art)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Hull = require(script.Parent.Hull)

local CF, V3 = CFrame.new, Vector3.new
local sqrt, min, max, clamp, exp, sin, abs = math.sqrt, math.min, math.max, math.clamp, math.exp, math.sin, math.abs
local G = 85

local Touch = { G = G }

-- Точки шкуры в осях сцены на этот кадр. skip: какие кости не считать (узор имени).
local parsed: { [string]: { [string]: { Vector3 } } } = {}
local function hull(s: string): { [string]: { Vector3 } }
	local own = parsed[s]
	if not own then
		own = {}
		for bone, text in (Hull :: any)[s] or {} do
			local list, n = {}, {}
			for q in string.gmatch(text, "%S+") do
				table.insert(n, tonumber(q) :: number / 10)
			end
			for i = 1, #n, 3 do
				table.insert(list, V3(n[i], n[i + 1], n[i + 2]))
			end
			own[bone] = list
		end
		parsed[s] = own
	end
	return own
end
export type Skin = { list: { Vector3 }, fresh: () -> () }
function Touch.skin(k: any, skip: string?): Skin
	local rig, info = k.rig, k.info
	local bones = {}
	for bone, list in hull(k.s) do
		if not (skip and string.find(bone, skip)) and rig.index[bone] then
			table.insert(bones, { rig.nodes[rig.index[bone]], list })
		end
	end
	local out: { Vector3 }, was: CFrame? = {}, nil
	local function fresh()
		local root = info.pet.at
		local world = info.pet.act.base * info.spot
		-- Кости с прошлого кадра: тело с тех пор сдвинулось, точки едут вместе с ним.
		local fix = world:Inverse() * (if was and (was.Position - root.Position).Magnitude < 3 then root * was:Inverse() else CFrame.identity)
		was = root
		table.clear(out)
		for _, b in bones do
			local w = fix * b[1].world
			for _, p in b[2] do
				table.insert(out, w * (p * rig.scale))
			end
		end
	end
	return { list = out, fresh = fresh }
end

-- Точки шкуры в покое, в осях зверя. skip: какие кости не считать.
function Touch.home(k: any, skip: { string }?): { Vector3 }
	local out = {}
	for bone, list in hull(k.s) do
		local i = k.rig.index[bone]
		for _, q in skip or {} do
			if string.find(bone, q) then
				i = nil
			end
		end
		if i then
			for _, p in list do
				table.insert(out, k.rig.nodes[i].home + p * k.rig.scale)
			end
		end
	end
	return out
end
-- На сколько отодвинуть шар радиуса r от точки from по направлению dir, чтобы голова в покое его не задевала (рога, чёлка, глаза).
function Touch.clear(k: any, from: Vector3, dir: Vector3, r: number, most: number): number
	local far = r
	for bone, list in hull(k.s) do
		local i = k.rig.index[bone]
		if i and not string.find(bone, "Leg") and not string.find(bone, "Wing") and not string.find(bone, "Tail") then
			for _, p in list do
				local q = k.rig.nodes[i].home + p * k.rig.scale - from
				local along = q:Dot(dir)
				local off = q:Dot(q) - along * along
				if off < r * r then
					local need = along + sqrt(r * r - off)
					if need < most then
						far = max(far, need)
					end
				end
			end
		end
	end
	return far
end

-- Самое переднее место тела в покое среди точек ниже top и не дальше wide от середины (z в осях зверя, вперёд отрицательное): ближе него к вещи вставать нельзя.
function Touch.front(k: any, top: number, wide: number): number
	local far = 0
	for bone, list in hull(k.s) do
		local i = k.rig.index[bone]
		if i then
			for _, p in list do
				local q = k.rig.nodes[i].home + p * k.rig.scale
				if q.Y < top and abs(q.X) < wide then
					far = min(far, q.Z)
				end
			end
		end
	end
	return far
end

-- Столб на пружине. pivot: ось внизу (оси сцены), long: высота от оси, r: радиус. lean(t): куда он сам хочет стоять (синусы наклона по x и z), nil: прямо.
export type Rod = { a: Vector3, v: Vector3, at: (number) -> Vector3, spot: (number, Vector3) -> Vector3, turn: (number, Vector3?) -> CFrame, kicks: { any }, catch: { any } }
function Touch.rod(k: any, pivot: Vector3, long: number, r: number, skin: Skin?, lean: ((number) -> Vector3)?, stiff: number?, calm: number?): Rod
	local W, D = (stiff or 12) ^ 2, calm or 2.2
	local rod: any = { a = Vector3.zero, v = Vector3.zero, kicks = {}, catch = {} } -- kicks: толчки { секунда, скорость }
	local last: number? = nil
	function rod.at(t: number): Vector3
		if last and t <= last then
			return rod.a
		end
		local dt = if last then min(0.05, t - last) else 1 / 60
		local goal = if lean then lean(t) else Vector3.zero
		local a, v = rod.a, rod.v
		for _, q in rod.kicks do
			if last and last < q[1] and t >= q[1] and t - q[1] < 0.2 then
				v += q[2]
			end
		end
		last = t
		local W, D = W, D
		for _, q in rod.catch do -- ловит: сам подставляется под то, что падает
			if t > q[1] - 0.3 and t < q[1] + 0.03 then
				goal, W, D = q[2], 26 ^ 2, 30
			end
		end
		for _ = 1, 4 do
			v += ((goal - a) * W - v * D) * dt / 4
			a += v * dt / 4
		end
		if skin then
			local before = a
			skin.fresh()
			local own = k.info.pet.act.base * k.info.spot
			local away = pivot - own:PointToObjectSpace(k.rig:node("Body").Position)
			away = V3(away.X, 0, away.Z)
			away = if away.Magnitude > 0.1 then away.Unit else V3(0, 0, -1)
			for _ = 1, 3 do -- тело всегда толкает столб от себя
				local axis = V3(a.X, sqrt(max(0.05, 1 - a.X * a.X - a.Z * a.Z)), a.Z)
				local most = 0
				for _, p in skin.list do
					local q = p - pivot
					local s = q:Dot(axis)
					if s > 1 and s < (rod.long or long) then
						local side = (q - axis * s) * V3(1, 0, 1)
						local along = side:Dot(away)
						local off = (side - away * along).Magnitude
						if off < r then
							local need = along + sqrt(r * r - off * off)
							if need > 0 and need < r * 3 then
								most = max(most, need / s)
							end
						end
					end
				end
				if most < 1e-4 then
					break
				end
				a += away * most
			end
			if a ~= before then
				v += (a - before) / dt * 0.6 -- разгон от толчка, но не весь: упругий
			end
		end
		if a.Magnitude > 0.85 then
			a = a.Unit * 0.85
		end
		rod.a, rod.v = a, if v.Magnitude > 12 then v.Unit * 12 else v
		return a
	end
	-- Точка на столбе: s от оси вверх, d в какую сторону от середины.
	function rod.spot(s: number, d: Vector3): Vector3
		local a = rod.a
		return pivot + V3(a.X, sqrt(max(0.05, 1 - a.X * a.X - a.Z * a.Z)), a.Z) * s + d
	end
	function rod.turn(t: number, own: Vector3?): CFrame
		local a = k.thing:VectorToObjectSpace(own or rod.at(t))
		local flat = sqrt(a.X * a.X + a.Z * a.Z)
		return if flat < 1e-4 then CFrame.identity else CFrame.fromAxisAngle(V3(a.Z, 0, -a.X) / flat, math.asin(min(1, flat)))
	end
	return rod
end

-- Вещица на столбе (шапка) в полёте: летит прямо вверх от того места, где слетела, и садится туда, где столб теперь. Поворот узла pin внутри узла столба.
function Touch.loose(base: Vector3, pin: Vector3, from: CFrame, now: CFrame, y: number, u: number, spin: number): CFrame
	local function frame(turn: CFrame): CFrame
		return CF(base) * turn * CF(pin - base)
	end
	local a, b = frame(from), frame(now)
	local free = CF(0, y, 0) * a:Lerp(b, u * u * (3 - 2 * u)) * CFrame.Angles(0, spin, 0)
	return b:Inverse() * free
end

-- Одна дуга от места до места: по земле ровно, вверх с тяжестью двора, кувырком. Время задаёт высота: Touch.air. u: сколько пролетело.
function Touch.air(a: Vector3, b: Vector3, high: number): number
	local top = max(a.Y, b.Y) + high
	return sqrt(2 * (top - a.Y) / G) + sqrt(2 * (top - b.Y) / G)
end
function Touch.arc(a: CFrame, b: CFrame, time: number, u: number, turns: number): CFrame
	u = clamp(u, 0, 1)
	return CF(a.Position:Lerp(b.Position, u) + V3(0, 0.5 * G * time * time * u * (1 - u), 0)) * a.Rotation:Lerp(b.Rotation, u) * CFrame.Angles(2 * math.pi * turns * u, 0, 0)
end

-- Та же вещица, но держится на звере: at её место и поворот в осях вещи. k: насколько уже там.
function Touch.worn(base: Vector3, pin: Vector3, now: CFrame, at: CFrame): CFrame
	return (CF(base) * now * CF(pin - base)):Inverse() * at
end
-- Кость зверя в осях вещи.
function Touch.bone(k: any, bone: string): CFrame
	local own = k.info.pet.act.base * k.info.spot * k.thing
	return own:Inverse() * k.rig:node(bone)
end

-- Макушка: { кость, место }, куда садится шапка.
function Touch.crown(k: any): { any }
	local bone = if k.rig.index.Head then "Head" else "HeadA"
	local brow = (require(script.Parent.Points) :: any)[k.s].brow
	return { bone, V3(0, brow[3] * 0.86, brow[4] * 0.55) * k.rig.scale }
end

-- Подскоки по секундам: { когда, высота }. Возвращает высоту и сколько пролетело (0..1), nil: лежит. Садится с двумя отскоками.
function Touch.pop(list: { any }, t: number): (number, number?, any)
	for i = #list, 1, -1 do
		local at, high = list[i][1], list[i][2]
		local u = t - at
		if u >= 0 then
			for _ = 1, 3 do
				local time = sqrt(8 * high / G)
				if u < time then
					return 4 * high * (u / time) * (1 - u / time), u / time, if high > 0.6 then list[i] else nil
				end
				u -= time
				high *= 0.16
			end
			return 0, nil, nil
		end
	end
	return 0, nil, nil
end

-- Искры, снежинки, листья в секунду t. where: оси сцены.
local LEAF = { { Color3.fromHex("FFC53A"), Color3.fromHex("F08A24") }, { Color3.fromHex("E8414F"), Color3.fromHex("C7362F") }, { Color3.fromHex("8BCB45"), Color3.fromHex("FFC53A") } }
local LOOK: { [string]: any } = {
	snow = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E3F0FF"), size = 0.9, life = 0.6, speed = 10, smoke = true, spread = 60, gravity = 20 },
	crumb = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DCEBFA"), size = 0.45, life = 0.7, speed = 15, spread = 65, gravity = 50 },
	fluff = { color = Color3.fromHex("A6E6FF"), color2 = Color3.fromHex("3F7DE6"), size = 0.4, life = 0.8, speed = 9, spread = 80, gravity = 14 },
	-- Лист: свой рисунок, воздух его держит (drag), поэтому не камнем вниз, а медленно и поворачиваясь. Цвет берётся по кругу из LEAF.
	leaf = { color = Color3.fromHex("FFC53A"), color2 = Color3.fromHex("FFC53A"), size = 1.1, life = 1.7, speed = 24, spread = 65, gravity = 17, drag = 2.6, glow = 0, tex = Art.leaf },
	spore = { color = Color3.fromHex("C9A6FF"), color2 = Color3.fromHex("FFC9DF"), size = 1.5, life = 0.75, speed = 9, smoke = true, spread = 55, gravity = 1 },
	mist = { color = Color3.fromHex("FFC9DF"), color2 = Color3.fromHex("C9A6FF"), size = 0.6, life = 0.5, speed = 15, smoke = true, spread = 45, gravity = 3 },
	note = { color = Color3.fromHex("FFC53A"), color2 = Color3.fromHex("FF7DB8"), size = 0.6, life = 1, speed = 8, spread = 40, gravity = -4 },
	spark = { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("FFB81F"), size = 0.5, life = 0.4, speed = 20, spread = 80, gravity = 10 },
}
function Touch.burst(k: any, at: number, where: any, kind: string, count: number, size: number?)
	if not k.bursts then
		k.bursts = {}
		local before = k.each
		local last: number? = nil
		k.each = function(t: number)
			if before then
				before(t)
			end
			for i, q in k.bursts do
				if last and last < q[1] and t >= q[1] and t - q[1] < 0.3 then
					local p = k.info.pet.act.base * k.info.spot * (if type(q[2]) == "function" then q[2](t) else q[2])
					if (workspace.CurrentCamera.CFrame.Position - p).Magnitude < 110 then
						local o = table.clone(LOOK[q[3]])
						o.size *= q[5]
						if q[3] == "leaf" then
							local pair = LEAF[i % #LEAF + 1]
							o.color, o.color2 = pair[1], pair[2]
						end
						Fx.burst(CF(p), q[4], o)
					end
				end
			end
			last = t
		end
	end
	table.insert(k.bursts, { at, where, kind, if kind == "leaf" then math.ceil(count * 0.7) else count, size or 1 })
end
-- Звук вещи в секунду at, имя по вещи (нет записи в SoundMap: тишина). off: до какой секунды играть мелодию. Одна вещь не чаще раза в 0,25 с, во всём лагере не больше трёх сразу.
local LOUD: { any } = {}
function Touch.sound(k: any, at: number, name: string, pitch: number, loud: number, off: (() -> number)?)
	if not k.sounds then
		k.sounds = {}
		local before, leave = k.each, k.leave
		local last: number? = nil
		local rest = -9 -- когда звучала в прошлый раз
		k.each = function(t: number)
			if before then
				before(t)
			end
			local due: any = nil
			for _, q in k.sounds do
				if last and last < q[1] and t >= q[1] and t - q[1] < 0.3 and (not due or q[4] > due[4]) then
					due = q
				end
			end
			last = t
			for i = #LOUD, 1, -1 do -- мелодия кончается вместе с заводом
				local q = LOUD[i]
				if q[2] == k and q[3] and t > q[3]() then
					q[1]:Stop()
				end
			end
			if not due or t - rest < 0.25 then
				return
			end
			for i = #LOUD, 1, -1 do
				if not LOUD[i][1].IsPlaying then
					table.remove(LOUD, i)
				end
			end
			local far = (workspace.CurrentCamera.CFrame.Position - (k.info.pet.act.base * k.info.spot * k.thing).Position).Magnitude
			if far < 75 and #LOUD < 3 then
				rest = t
				local s = Sound.play(due[2], due[3], due[4] * (1 - far / 75))
				if s then
					table.insert(LOUD, { s, k, due[5] })
				end
			end
		end
		k.leave = function() -- сцену оборвали: вещь замолкает
			if leave then
				leave()
			end
			for _, q in LOUD do
				if q[2] == k then
					q[1]:Stop()
				end
			end
		end
	end
	table.insert(k.sounds, { at, name, pitch, loud, off })
end
-- Один настоящий лист: с at падает, качаясь, к on ложится на морду (ahead: 0 макушка, 1 кончик носа), в off его стряхнули.
function Touch.leaf(k: any, at: number, on: number, off: number, ahead: number)
	local part: Part? = nil
	local crown = Touch.crown(k)
	local bone = k.rig.index[crown[1]]
	local nose = k:tip("nose") - k.rig.nodes[bone].home
	local spot = (crown[2] :: Vector3):Lerp(nose, ahead) + V3(0, 0.08, 0)
	local gone: CFrame? = nil
	local before, leave = k.each, k.leave
	local function drop()
		if part then
			part:Destroy()
			part = nil
		end
	end
	k.each = function(t: number)
		if before then
			before(t)
		end
		if t < at or t > off + 1 then
			drop()
			return
		end
		if not part then
			part = Make.part(V3(0.62, 0.05, 0.62) * math.clamp(k.h / 7, 1, 1.8), CFrame.identity, LEAF[2][1], Rig.root)
		end
		local head = k.rig.nodes[bone].world * CF(spot) * CFrame.Angles(0, math.pi / 4, 0)
		local place = head
		if t < on then
			local u = (on - t) / (on - at)
			local s = math.sin(5.2 * (on - t))
			place = CF(head.Position + V3(1.5 * s * u, 5.5 * u, 0.6 * math.cos(4 * (on - t)) * u)) * CFrame.Angles(0.5 * u, 3 * u, 0.7 * s * math.min(1, 3 * u)) * head.Rotation
		elseif t > off then
			gone = gone or head
			local u = t - off
			place = CF((gone :: CFrame).Position + V3(1.4 * math.sin(4.5 * u), math.max(k.info.pet.act.base.Y + 0.55 - (gone :: CFrame).Position.Y, 2.5 * u - 9 * u * u), 1.2 * u)) * CFrame.Angles(3 * u, 4 * u, 0.6 * math.sin(6 * u)) * (gone :: CFrame).Rotation
		end
		;(part :: Part).CFrame = place
	end
	k.leave = function()
		if leave then
			leave()
		end
		drop()
	end
end

return Touch
