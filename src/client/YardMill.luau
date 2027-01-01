--!strict
-- Общая дорожка питомцев на настиле: одна на всех зверей игрока, ростом по самому крупному. Здесь модель, полотно, преграды,
-- лакомство на удочке и место камеры, пока зверь вбегает. Кто и как на неё бежит: YardDoor.jog, кого сейчас тренируют: атрибут Jog у хозяина.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kerb = require(Shared:WaitForChild("Kerb"))
local Plots = require(Shared:WaitForChild("Plots"))
local Rules = require(Shared:WaitForChild("Yard"))
local Walk = require(Shared:WaitForChild("Walk"))
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)

local Mill = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin, pi = math.clamp, math.max, math.min, math.sin, math.pi
local HIGH = 0.8 -- верх настила
-- Что кому по вкусу, остальным кусок мяса.
Mill.FOOD = { frost_jerboa = "treat_nut", snow_markhor = "treat_hay", leaf_pangolin = "treat_honey", storm_wolf = "treat_bone", phoenix = "treat_corn", night_panther = "treat_fish" } :: { [string]: string }
type Rod = { s: string, parts: { Part }, bait: Rig.Rig, show: number, tip: Vector3, hang: Vector3, v: Vector3, want: Vector3, size: number }
export type Unit = {
	plot: number, deck: Kerb.Mill, id: string, rig: Rig.Rig, at: CFrame, folder: Folder, touch: Part, wide: number, slid: number, rod: Rod?, faint: number, owed: number,
	prompt: ProximityPrompt?, click: ClickDetector?,
}
local of: { [any]: Unit } = {}
local SLAT = { run_1 = Color3.fromHex("B06A36"), run_2 = Color3.fromHex("434D72"), run_3 = Color3.fromHex("FFC53A"), run_4 = Color3.fromHex("3E3858") }

-- Во сколько раз крупнее модели: по самому большому из живущих дома.
function Mill.size(player: any): number
	return Kerb.fit(Rules.home((player:GetAttribute("Home") :: string?) or ""))
end
function Mill.get(player: any): Unit?
	return of[player]
end
function Mill.drop(player: any)
	local u = of[player]
	if u then
		of[player] = nil
		if u.rod then
			u.rod.bait:destroy()
		end
		u.rig:destroy()
		u.folder:Destroy()
	end
end
function Mill.build(player: any, plot: number, tread: number, k: number, parent: Instance): Unit
	Mill.drop(player)
	local deck = Kerb.mill(Plots.side(plot), k)
	local id = "run_" .. math.ceil(tread / 2)
	local at = Plots.yard(plot) * CF(deck.x, HIGH, deck.z) * A(0, -deck.dir * pi / 2, 0)
	local f = Instance.new("Folder")
	f.Name = "Mill"
	local function hard(size: Vector3, place: CFrame): Part
		local p = Make.part(size * k, at * (CF(place.Position * k) * place.Rotation), Color3.new(1, 1, 1), f)
		p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
		return p
	end
	-- На неё можно взойти: тело, заход клином, впереди пульт со столбами.
	hard(V3(9.6, 2.2, 17.2), CF(0, 1.1, 0))
	hard(V3(9.6, 9, 2), CF(0, 6.7, -7.4))
	local slope: any = Instance.new("WedgePart")
	slope.Anchored, slope.CanCollide, slope.CanQuery, slope.CanTouch, slope.Transparency, slope.CastShadow = true, true, false, false, 1, false
	slope.Size, slope.CFrame, slope.Parent = V3(8, 2.2, 4.2) * k, at * CF(V3(0, 1.1, 10.6) * k) * A(0, pi, 0), f
	local touch = Make.anchor(at * CF(0, 5 * k, 0), f)
	touch.Name, touch.Size, touch.CanQuery = "Touch", V3(9, 9, 17) * k, true
	f.Parent = parent
	local rig = Rig.new(id, Rig.tall(id) * k)
	rig:place(at)
	-- Рейки полотна едут на одну и начинают сначала: у барабанов под ними то и дело открывалась бы щель. В ней лежит такая же рейка.
	for _, z in { -7.35, 7.5 } do
		local p = Make.part(V3(7.7, 0.3, 1.7) * k, at * CF(0, 2.02 * k, z * k), SLAT[id], rig.model)
		p.CastShadow = false
	end
	local u: Unit = { plot = plot, deck = deck, id = id, rig = rig, at = at, folder = f, touch = touch, wide = 13 * k + 4, slid = 0, rod = nil, faint = 0, owed = 0, prompt = nil, click = nil }
	of[player] = u
	return u
end

-- Удочка: комель в борту, пружинит, на леске лакомство перед самым носом. Чем мельче зверь, тем она ближе к нему.
local BITS = 7
local RED, WOOD, LINE = Color3.fromHex("E8414F"), Color3.fromHex("D08C4A"), Color3.fromHex("FFF0D2")
local function cast(u: Unit, s: string, size: number): Rod
	local parts: { Part } = {}
	for i = 1, BITS + 1 do
		local thick = if i > BITS then 0.07 + 0.01 * size else (0.34 - 0.032 * i) * size ^ 0.5
		local p = Make.part(V3(1, thick, thick), CF(0, -500, 0), if i > BITS then LINE elseif i % 3 == 1 then RED else WOOD, u.folder, nil, Enum.PartType.Cylinder)
		p.CastShadow = i <= BITS
		parts[i] = p
	end
	local id = Mill.FOOD[s] or "treat"
	return { s = s, parts = parts, bait = Rig.new(id, clamp(0.9 * size, 0.8, 2.6)), show = 0, tip = Vector3.zero, hang = Vector3.zero, v = Vector3.zero, want = Vector3.zero, size = size }
end
local function join(p: Part, a: Vector3, b: Vector3)
	local d = b - a
	local long = max(d.Magnitude, 0.01)
	p.Size = V3(long, p.Size.Y, p.Size.Z)
	p.CFrame = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis) * A(0, pi / 2, 0)
end
local function fish(u: Unit, pet: any, on: boolean, dt: number)
	local rod = u.rod
	if rod and (rod.s ~= pet.s or not on and rod.show <= 0) then
		rod.bait:destroy()
		for _, p in rod.parts do
			p:Destroy()
		end
		rod, u.rod = nil, nil
	end
	if not rod then
		if not on then
			return
		end
		rod = cast(u, pet.s, clamp(pet.rig.height / 6, 0.8, 2))
		u.rod = rod
		if pet.jog and pet.c - pet.jog.on > 2 then -- строят, когда на ней давно бегут
			(rod :: Rod).show = 1
		end
	end
	local r = rod :: Rod
	r.show = clamp(r.show + (if on then dt else -dt) / 0.45, 0, 1)
	local k, size = u.deck.k, r.size
	local body = pet.track.body
	-- Где нос: по коробке тела, а не по кости: голова на бегу качается, лакомство от неё не дёргается.
	local nose = V3(0, 2.2 * k + 0.62 * body.tall, -(Kerb.stand(u.deck, body) + body.nose + 0.7 + 0.6 * size))
	local head = pet.rig.index.Head and u.at:PointToObjectSpace(pet.rig:node("Head").Position)
	if head and pet.jog and pet.c + pet.jog.cut > pet.jog.on then
		r.want = if r.want == Vector3.zero then V3(0, head.Y, nose.Z) else r.want:Lerp(V3(0, head.Y, nose.Z), min(1, dt * 1.5))
	end
	nose = if r.want == Vector3.zero then nose else r.want
	nose = V3(0, nose.Y, max(nose.Z, -6 * k)) -- за пульт не улетает
	local t = os.clock()
	local up = 1 - (1 - r.show) ^ 3
	local foot = V3(u.deck.dir * 4.25 * k, 2.3 * k, clamp(nose.Z + 3 * size, -5.4 * k, 6 * k))
	local tip = nose + V3(0.15 * size, (1.7 + 0.5 * size) + 0.12 * size * sin(t * 7), 0.25 * size)
	tip = (foot + V3(u.deck.dir * 0.6, 4 * size, 3 * size)):Lerp(tip, up)
	-- Лакомство висит на леске маятником.
	local rest = tip - V3(0, 1.7 + 0.5 * size, 0)
	if r.hang == Vector3.zero then
		r.hang = rest
	end
	local h = min(dt, 0.05)
	r.v += ((rest - r.hang) * 60 - r.v * 5 + V3(1.4 * sin(t * 3.1), 0, 2 * sin(t * 2.3)) * size) * h
	r.hang += r.v * h
	local far = tip - r.hang
	r.hang = tip - far.Unit * (1.7 + 0.5 * size)
	local mid = foot:Lerp(tip, 0.45) + V3(u.deck.dir * 0.9 * size, 0.42 * (tip - foot).Magnitude, 0.5 * size)
	local last = foot - (mid - foot).Unit * 0.5
	for i = 1, BITS do
		local w = i / BITS
		local p = foot * (1 - w) ^ 2 + mid * 2 * w * (1 - w) + tip * w ^ 2
		join(r.parts[i], u.at * last, u.at * p)
		last = p
	end
	join(r.parts[BITS + 1], u.at * tip, u.at * r.hang)
	r.bait:place(u.at * CF(r.hang - V3(0, r.bait.height * 0.9, 0)) * A(r.v.Z * 0.03, t * 0.8, -r.v.X * 0.03))
end

-- Кадр дорожки. pet: кто на ней или бежит к ней.
function Mill.step(u: Unit, pet: any?, dt: number)
	local jog = pet and pet.jog
	if jog then
		local s = (pet :: any).c + jog.cut
		local slid = jog.belt(s)
		if slid ~= u.slid then
			u.slid = slid
			u.rig:shift("Belt", CF(0, 0, slid % (1.5 * u.deck.k)))
			u.rig:place(u.at)
		end
	end
	if jog and jog.mill == u.deck then
		fish(u, pet, jog.halt == nil and (pet :: any).c + jog.cut > jog.on - 0.8, dt)
	elseif u.rod then
		u.rod.bait:destroy()
		for _, p in u.rod.parts do
			p:Destroy()
		end
		u.rod = nil
	end
end

-- Камера, пока зверь вбегает: спереди сбоку, со стороны двора. Калитка за кадром слева, заход виден целиком.
function Mill.shot(u: Unit, s: string, size: number?, view: Vector2): (CFrame, number)
	local m, body = u.deck, Walk.body(s, size)
	local k, fov = m.k, 58
	local tan = math.tan(math.rad(fov / 2))
	local half = tan * view.X / view.Y
	local off = Kerb.stand(m, body)
	local a, b = off - body.back * 0.9, if view.X < view.Y then off + body.nose + 2 else 7.2 * k + 5 -- от хвоста до хозяина перед пультом, на узком экране один зверь
	local far = max(body.tall * 1.05 / tan, (b - a) * 0.5 / half, 5.2 * k + 7.5)
	local mid = (a + b) / 2
	local belt = HIGH + 2.2 * k
	local function at(x: number, y: number, z: number): Vector3
		return V3(m.x + m.dir * x, y, m.z + z)
	end
	-- Над калиткой висит гирлянда: отойти дальше неё нельзя, крупного снимает шире. Столб арки не закрывает ни морды, ни лакомства.
	local deep = min(far, m.z - Rules.TO - 1.5)
	fov = min(76, math.deg(math.atan(tan * far / deep)) * 2)
	local eye = at(mid + far * 0.06, belt + 0.62 * body.tall + 1.2, -deep)
	local see = at(mid, belt + 0.45 * body.tall, 0)
	return u.at * A(0, m.dir * pi / 2, 0) * CF(-m.x, -HIGH, -m.z) * CFrame.lookAt(eye, see), fov
end
-- Куда отходит хозяин: перед пульт, лицом к зверю.
function Mill.coach(u: Unit): Vector3
	local m = u.deck
	return u.at * V3(-m.dir * 1.5, 3, -8.4 * m.k - 2.6)
end
return Mill
