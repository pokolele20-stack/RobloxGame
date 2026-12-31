--!strict
-- Кто сидит в яйце: живой глаз в пробоине и лапа, рог или клюв, которым зверь толкает скорлупу изнутри. Модели hatch_* лепит tools/sculpt/kit_hatch.py, красит этот файл.
-- Новому зверю нужна строка в WHO: цвет глаза, шкуры и когтя, чем толкает, щелью ли зрачок. Без строки берутся цвета по умолчанию.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)

local Eye = {}
local V3, CF, A, rnd = Vector3.new, CFrame.new, CFrame.Angles, math.random
local clamp, exp, sin, max, min = math.clamp, math.exp, math.sin, math.max, math.min
local BLACK = Color3.new()

-- { глаз, шкура, коготь, чем толкает, зрачок щелью }
local WHO: { [string]: { any } } = {
	frost_jerboa = { "5FF0FF", "93A9E6", "FFB3CB", "paw" },
	snow_markhor = { "FFB327", "BCCFEC", "7FD4FF", "horn", true },
	frost_narwhal = { "FFD84A", "3B78BD", "FFF7E2", "horn" },
	frost_mammoth = { "FFC62E", "46639C", "FFE9BF", "horn" },
	leaf_pangolin = { "F3FF6B", "2F9A4C", "FFF6DE", "claw" },
	moss_shoebill = { "FFE23F", "587294", "E3A553", "beak" },
	grove_tortoise = { "FFC42E", "417A6B", "EFE0B4", "claw", true },
	spirit_stag = { "FFF27A", "1F8060", "B5742C", "hoof" },
	crystal_nautilus = { "FFE860", "D63F5C", "FF9A5F", "arm", true },
	prism_mantis = { "FFE95A", "27B86A", "EE3F36", "leg" },
	crystal_dimetrodon = { "FFE34D", "1F9C70", "FFF0D0", "claw", true },
	crystal_dragon = { "FFE14A", "1590A6", "FFF0C9", "claw", true },
	sand_moloch = { "3DFBE0", "F7893A", "5A2140", "claw", true },
	dune_secretary = { "FFE95A", "FFAE78", "5A6FAE", "beak" },
	dune_ammit = { "48FFEE", "2A8A88", "FFF1D0", "paw", true },
	sun_lion = { "66F6FF", "F0A03A", "FFF6E0", "paw" },
	candy_glaucus = { "FFE250", "3FB2F2", "FF6CB8", "arm" },
	candy_baku = { "FFCF4A", "7B6FE4", "FFE6D2", "paw" },
	candy_hippocampus = { "FF5FB0", "35B7A6", "FFA932", "hoof" },
	candy_kraken = { "6DFFE2", "C2215C", "FFE9D2", "arm", true },
	ember_tarsier = { "FF7A12", "5B4A63", "FFF4DC", "paw" },
	lava_babirusa = { "86F0FF", "96452F", "FFE0AA", "horn" },
	magma_therizino = { "D9FF5C", "674258", "FF6D1F", "claw", true },
	inferno_dragon = { "FFE84A", "4A2440", "FFE9BD", "claw", true },
	shroom_armadillo = { "FFD23C", "F58AA6", "FFF0CF", "claw" },
	toxic_angler = { "FFD42E", "22707A", "FF86C0", "arm" },
	toxic_hydra = { "FFCF2E", "208A6C", "F6ECC8", "claw", true },
	night_panther = { "7DFFD9", "33285E", "EFE6FF", "paw", true },
	moon_moth = { "FFD84A", "7A62C9", "FBF4FF", "leg" },
	star_anomalocaris = { "5DFFC0", "2B2E78", "EC4A7F", "leg" },
	nebula_quetzal = { "8EF4FF", "2B3A80", "FFB52B", "beak" },
	astral_leviathan = { "FFE27A", "322F86", "FF6F9F", "arm", true },
	storm_wolf = { "FFE14A", "34458C", "F1F5FF", "paw" },
	phoenix = { "7DFCFF", "C4202C", "FFC93C", "beak" },
	shatter_bull = { "FFE14A", "F6EBDD", "FFB72B", "hoof", true },
	prism_ceratops = { "FFD92E", "1C1A26", "F4DDE8", "hoof", true },
	hoop_cobra = { "FF5A2C", "3F2C8C", "FFB72B", "arm" },
	yeti_king = { "9DFBFF", "A3C6F4", "3A4678", "paw" },
	celestial_qilin = { "FFDF2E", "52C9A0", "FFC02E", "hoof", true },
	void_tarasque = { "FFC53A", "9786CC", "FFF3DF", "claw", true },
	walrus_pup = { "8FD8FF", "9C5A45", "7A3B45", "paw" },
}
function Eye.who(id: string): { any }
	return WHO[id] or { "FFE14A", "7296D4", "FFF1D2", "paw" }
end

-- Последнее место пальца или мыши на экране и когда оно было.
local finger: Vector2?, moved = nil, -9
Eye.clock = 0 -- часы сцены, их двигает Eye.step
function Eye.point(at: Vector2)
	finger, moved = at, Eye.clock
end
local function heard(input: InputObject)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.MouseButton1 then
		Eye.point(Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset())
	end
end
UserInputService.InputBegan:Connect(heard)
UserInputService.InputChanged:Connect(heard)

type Piece = { part: BasePart, node: string, at: Vector3, color: Color3, neon: boolean }
local function take(id: string, k: number, colors: { [string]: Color3 }, parent: Instance, skip: string?): (Model, { Piece })
	local model = Instance.new("Model")
	model.Name = id
	local list: { Piece } = {}
	for _, source in (ReplicatedStorage :: any).Models[id]:GetChildren() do
		local node: string?, slot: string? = string.match(source.Name, "^(%w-)__(%w+)")
		if source:IsA("BasePart") and node and slot and node ~= skip then
			local p = source:Clone()
			p.Size *= k
			p.CastShadow = false
			local neon = slot == "GlowIris" or slot == "GlowWhite"
			p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Color = colors[slot] or p.Color
			p.CFrame = CF(0, -500, 0)
			p.Parent = model
			table.insert(list, { part = p, node = node, at = source.Position * k, color = colors[slot], neon = neon })
		end
	end
	model.Parent = parent
	return model, list
end

---------------------------------------------------------------------------
-- Глаз
---------------------------------------------------------------------------
-- out: насколько глаз ближе к поверхности, чем обычно. near: 0 его нет, 1 прижался к пробоине. wide: насколько раскрыт (1 обычно, 1.3 удивлён, 0.4 щурится).
function Eye.new(e: any, k: number, out: number?): any
	local who = Eye.who(e.r.s)
	local fur = Color3.fromHex(who[2])
	local colors = { GlowMain = fur, GlowDark = fur:Lerp(BLACK, 0.82), GlowIris = Color3.fromHex(who[1]), GlowWhite = Color3.new(1, 1, 1) }
	local model, list = take("hatch_eye", k, colors, e.props, if who[5] then "Pupil" else "Slit")
	return { e = e, k = k, out = out or 0, model = model, list = list, near = 0, nearV = 0, want = 0, lid = 0, wide = 1, blink = 1.2, shut = 0, look = Vector2.zero, aim = Vector2.zero, idle = 0, tone = -1, frown = if e.pet.rarity >= 3 then 0.2 else 0 }
end
function Eye.blink(o: any, long: number?)
	o.shut, o.blink = long or 0.13, 1.2 + rnd() * 2
end
-- hole: место пробоины в мире, -Z наружу. light: свет внутри, им подсвечена шкура. back: цвет нутра, в него зверь уходит, когда отодвигается.
function Eye.step(o: any, dt: number, hole: CFrame, light: Color3, back: Color3)
	Eye.clock += dt
	o.nearV += ((o.want - o.near) * 90 - o.nearV * 15) * dt
	o.near = clamp(o.near + o.nearV * dt, 0, 1.12)
	-- Ближе 0.4 его ещё не видно: проступает из темноты нутра и так же в неё уходит.
	if o.near < 0.4 then
		if o.on then
			o.on = false
			for _, p in o.list do
				table.insert(Rig.moveParts, p.part)
				table.insert(Rig.moveFrames, CF(0, -500, 0))
			end
		end
		return
	end
	if not o.on then
		o.on, o.lid = true, 0
	end
	-- Веки: моргает сам, на стук жмурится.
	o.blink -= dt
	if o.blink < 0 then
		Eye.blink(o)
	end
	o.shut -= dt
	local open = if o.shut > 0 or o.near < 0.55 then 0 else o.wide
	o.lid += (open - o.lid) * (1 - exp(-dt * (if open < o.lid then 34 else 15)))
	-- Куда смотрит: на палец, а если его давно нет, осматривается.
	local cam = Env.camera()
	local pos = hole * V3(0, 0, (0.34 - o.out + o.k * 1.02) + (1 - o.near) * 0.35) -- дальше нельзя: лицо ушло бы в нутро яйца, и из него торчало бы светлое кольцо
	if finger and Eye.clock - moved < 2.6 then
		local at, seen = cam:WorldToViewportPoint(pos)
		if seen then
			local to = (finger - Vector2.new(at.X, at.Y)) / max(200, cam.ViewportSize.Y * 0.42)
			o.aim = if to.Magnitude > 1 then to.Unit else to
		end
	else
		o.idle -= dt
		if o.idle < 0 then
			o.idle = 0.45 + rnd() * 0.9
			o.aim = if rnd() < 0.4 then Vector2.zero else Vector2.new(rnd() * 2 - 1, (rnd() * 2 - 1) * 0.6)
		end
	end
	o.look = o.look:Lerp(o.aim, 1 - exp(-dt * 16))
	-- Лицо повёрнуто между «наружу» и «на зрителя», зрачок доводит остальное.
	local out, to = hole.LookVector, (cam.CFrame.Position - pos).Unit
	local face = CFrame.lookAt(pos, pos + out * 0.45 + to * 0.55) * A(-o.look.Y * 0.1, o.look.X * 0.1, sin(Eye.clock * 1.3) * 0.03)
	local gaze = A(-o.look.Y * 0.36, o.look.X * 0.44, 0) -- палец справа на экране: глаз смотрит на зрителя, для него это влево, плюс
	local upper, lower = A(-0.3 + 1.05 * o.lid, 0, 0), A(0.24 - 0.92 * o.lid, 0, 0)
	local tone = clamp((o.near - 0.42) / 0.4, 0, 1)
	local dark = back:Lerp(BLACK, 0.7)
	if math.abs(tone - o.tone) > 0.02 or o.light ~= light or tone < 1 then
		o.tone, o.light = tone, light
		for _, p in o.list do
			p.part.Color = (if p.neon then p.color else p.color:Lerp(light, 0.16)):Lerp(if p.neon then dark else back, 1 - tone)
		end
	end
	for _, p in o.list do
		local turn = if p.node == "LidU" then CFrame.Angles(0, 0, o.frown * (o.side or 1)) * upper elseif p.node == "LidD" then lower elseif p.node == "Face" or p.node == "Ball" then CFrame.identity elseif p.node == "Glint" then A(-o.look.Y * 0.12, o.look.X * 0.14, 0) else gaze
		table.insert(Rig.moveParts, p.part)
		table.insert(Rig.moveFrames, if p.node == "Glint" and o.lid < 0.3 then CF(0, -500, 0) else face * turn * CF(p.at))
	end
end

---------------------------------------------------------------------------
-- Лапа
---------------------------------------------------------------------------
function Eye.arm(e: any, k: number): any
	local who = Eye.who(e.r.s)
	local model, list = take("hatch_" .. who[4], k, { GlowMain = Color3.fromHex(who[2]), GlowClaw = Color3.fromHex(who[3]) }, e.props)
	return { k = k, kind = who[4], model = model, list = list, t = 9, spin = 0 }
end
-- Удар наружу: вылетает, держится и шарит, уходит. Возвращает, насколько высунута.
function Eye.reach(o: any, dt: number, hole: CFrame): number
	o.t += dt
	local t = o.t
	local out = if t < 0.09 then t / 0.09 elseif t < o.hold then 1 + 0.12 * exp(-(t - 0.09) * 9) * sin((t - 0.09) * 40) else 1 - min(1, (t - o.hold) / 0.24) ^ 2
	if t > o.hold + 0.24 then
		if o.on then
			o.on = false
			for _, p in o.list do
				table.insert(Rig.moveParts, p.part)
				table.insert(Rig.moveFrames, CF(0, -500, 0))
			end
		end
		return 0
	end
	o.on = true
	local w = clamp((t - 0.2) / 0.3, 0, 1) * (if t < o.hold then 1 else 0)
	local at = hole * A(0.1 + 0.16 * sin(t * 13) * w, 0.26 * sin(t * 9) * w, o.spin + 0.2 * sin(t * 7) * w) * CF(0, 0, 0.35 * o.k + 2.7 * o.k * (1 - out))
	if o.kind == "hoof" then
		at *= CF(0, 0.5 * o.k, -0.9 * o.k) * A(-0.75, 0, 0) -- копыто торцом похоже на кубик: выставлено дальше и опущено, видно ногу
	end
	for _, p in o.list do
		table.insert(Rig.moveParts, p.part)
		table.insert(Rig.moveFrames, at * CF(p.at))
	end
	return out
end

return Eye
