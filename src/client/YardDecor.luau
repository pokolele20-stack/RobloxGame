--!strict
-- Вещи во всех дворах. Что стоит, говорит атрибут игрока Decor; свой двор во время стройки ведёт Build (YardDecor.mine).
-- Строится по одной вещи за кадр, меняется только изменившееся. Новая падает с весом, убранная схлопывается.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Decor = require(Shared.Decor)
local Plots = require(Shared.Plots)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Solids = require(script.Parent.Solids)
local Sound = require(script.Parent.Sound)

local CF, A, V3, hex = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromHex
local CELL, FLOOR = Decor.CELL, 0.45
local SKY, G, LIFT = 26, 210, 3.2 -- откуда падает новая, тяжесть, насколько приподнята взятая
local NEAR, MID, FAR = 130, 230, 420 -- ближе видно всё, дальше то, что выше LOW: чужой двор не должен казаться пустым; на телефоне за MID только крупное
local LOW, TALL = 2.5, 5.5
local WHITE, FLAT = Color3.new(1, 1, 1), V3(1, 0, 1)

type Piece = { part: BasePart, rel: CFrame, size: Vector3, was: Vector3, node: string, sent: { own: CFrame, w: Vector3, k: Vector3, at: CFrame }? } -- sent: где часть стояла в прошлый кадр сцены
type Node = { pivot: Vector3, up: string? } -- ось узла в системе вещи и к чему он прикреплён
-- Как сцена согнула вещь: узел -> поворот и сдвиг вокруг его оси, растяжение по осям вещи. left: сцена кончилась, сколько секунд отыгрывает пружина.
-- own: узлы, которые после сцены возвращаются сами, а не пружиной (мяч катится мимо зверя): зовётся каждый кадр, false: дошёл до места.
type Own = { [string]: (dt: number) -> (boolean, CFrame, Vector3) }
export type Toy = { nodes: { [string]: { turn: CFrame, size: Vector3 } }, left: number?, item: Item, own: Own? }
-- p и v: место в системе двора и скорость, yaw: поворот сейчас, s и sv: сплющенность. hold: держат в руке, gone: сколько секунд схлопывается, wait: ждёт своей очереди упасть.
export type Item = {
	t: Decor.Thing, model: Model?, pieces: { Piece }, solid: Folder?, shade: Part?,
	p: Vector3, v: Vector3, yaw: number, spin: number, s: number, sv: number, lean: Vector3,
	tight: boolean?, rock: number, -- tight: зверям тут тесно, вещь покачивается; rock: насколько раскачалась, 0..1
	wait: number, awake: boolean, fresh: boolean, hold: Vector3?, gone: number?, shown: boolean, tree: { [string]: Node }, toys: { Toy },
}
-- loose: вещи вне расстановки: схлопываются или едут с полки под пальцем. loud: громкость по расстоянию.
type Yard = { base: CFrame, L: string?, list: { Decor.Thing }, items: { Item }, loose: { Item }, folder: Folder, look: number, loud: number }

local YardDecor = { all = {} :: { [any]: Yard } }
local own: { Decor.Thing }? = nil -- расстановка своего двора, пока её ведёт Build
local root = Instance.new("Folder")
root.Name = "YardDecor"

-- Каждая вещь звучит по-своему: какая запись, сказано в YardSound.
function YardDecor.voice(id: string, loud: number?)
	Sound.thing(id, id, "voice", nil, nil, loud)
end

---------------------------------------------------------------------------
-- Модель и опоры
---------------------------------------------------------------------------
-- Модели ещё нет: коробка нужного размера, снежная крышка и тёмная дощечка спереди, чтобы видеть поворот.
YardDecor.COLOR = { play = "35A2FF", rest = "8A4DFF", food = "2FBF5B", light = "FF9A1F", nature = "5FB58A", fence = "B9774A", home = "C8693F", pretty = "FF62B0" } :: { [string]: string }
local function stand(id: string): Model
	local it = Decor.items[id]
	local model = Instance.new("Model")
	local w, d, h, color = it.w * CELL - 0.6, it.d * CELL - 0.6, it.h, hex(YardDecor.COLOR[it.group])
	local lid = math.min(0.7, h * 0.4)
	Make.part(V3(w, h - lid, d), CF(0, (h - lid) / 2, 0), color, model)
	Make.part(V3(w + 0.2, lid, d + 0.2), CF(0, h - lid / 2, 0), hex("F4F8FF"), model)
	if it.kind == "flat" then
		Make.part(V3(w * 0.8, 0.06, d * 0.8), CF(0, h, 0), color, model)
	else
		Make.part(V3(w * 0.5, (h - lid) * 0.6, 0.3), CF(0, (h - lid) * 0.3, -d / 2), color:Lerp(Color3.new(), 0.45), model)
	end
	model:SetAttribute("Size", V3(w, h, d))
	return model
end
-- Вещь в начале координат, лицом к -Z. Её же показывает карточка на полке.
function YardDecor.model(id: string): Model
	local name = "decor_" .. id
	return if Rig.exists(name) then Rig.static(name, nil, CFrame.identity) else stand(id)
end

local function wall(parent: Instance, at: CFrame, x: number, z: number, w: number, d: number, h: number)
	local p = Make.part(V3(w, h, d), at * CF(x, h / 2, z), WHITE, parent)
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
end
-- Вокруг around стоит стена, по top ходят, у inside вход спереди открыт, под under проходят, flat, пруд и сугробы не держат.
local function hard(id: string, at: CFrame, parent: Instance)
	local it, name = Decor.items[id], "decor_" .. id
	local w, d, h = it.w * CELL - 0.7, it.d * CELL - 0.7, it.h
	if Solids[name] then
		Make.support(name, at, 1, parent)
	elseif it.kind == "around" or it.kind == "roll" or it.kind == "top" then
		wall(parent, at, 0, 0, w, d, h)
	elseif it.kind == "under" then
		for side = -1, 1, 2 do
			wall(parent, at, side * (w / 2 - 0.5), 0, 1, math.min(d, 1.5), h)
		end
	elseif it.kind == "inside" and it.group ~= "nature" and it.group ~= "food" then
		for side = -1, 1, 2 do
			wall(parent, at, side * (w / 2 - 0.4), 0, 0.8, d, h)
		end
		if id ~= "tunnel" then
			wall(parent, at, 0, d / 2 - 0.4, w, 0.8, h)
		end
	end
end

-- Вещь встала на игрока: он оказывается рядом, на ближайшей свободной клетке.
local function aside(y: Yard, it: Item)
	local char: any = Env.player.Character
	local body = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local item = Decor.items[it.t.id]
	if not body or item.kind == "flat" or item.kind == "under" or item.kind == "inside" then
		return
	end
	local p, at = y.base:PointToObjectSpace(body.Position), Decor.at(it.t).Position
	local w, d = Decor.size(it.t.id, it.t.r)
	if math.abs(p.X - at.X) < w * CELL / 2 + 0.8 and math.abs(p.Z - at.Z) < d * CELL / 2 + 0.8 and p.Y - 2.5 < FLOOR + item.h then
		local free = Decor.near(y.list, Decor.snap("snowball", 0, p.X, p.Z))
		if free then
			local to = Decor.at(free).Position
			body.CFrame = CF((y.base * CF(to.X, p.Y, to.Z)).Position) * body.CFrame.Rotation
			Fx.puff(CF(body.Position - V3(0, 3, 0)))
		end
	end
end

---------------------------------------------------------------------------
-- Движение одной вещи
---------------------------------------------------------------------------
local function goal(t: Decor.Thing): (Vector3, number)
	return Decor.at(t).Position, t.r * math.pi / 2
end

-- Вещь отвечает зверю. Сцена берёт её (toy), каждый кадр говорит, как согнуты узлы, и отпускает (free): узлы возвращаются пружиной за полсекунды.
-- Одну вещь могут держать двое: их сгибы складываются. Опора под игроком при этом остаётся на месте.
function YardDecor.toy(player: any, thing: Decor.Thing): Toy?
	local y = YardDecor.all[player]
	for _, it in if y then y.items else {} do
		if it.t.id == thing.id and it.t.cx == thing.cx and it.t.cz == thing.cz and it.model and not it.gone then
			local toy: Toy = { nodes = {}, left = nil, item = it }
			table.insert(it.toys, toy)
			return toy
		end
	end
	return nil
end
function YardDecor.bend(toy: Toy, node: string, turn: CFrame, size: Vector3?)
	local n = toy.nodes[node]
	if n then
		n.turn, n.size = turn, size or Vector3.one
	else
		toy.nodes[node] = { turn = turn, size = size or Vector3.one }
	end
end
function YardDecor.free(toy: Toy, own: Own?)
	toy.left = toy.left or 0
	toy.own = own
end
-- Кадр узлов, которые возвращаются сами. Сломались: доигрывает пружина.
local function alone(toy: Toy, dt: number)
	local own = toy.own or {}
	for name, f in own do
		local ok, busy, turn, size = pcall(f, dt)
		if ok and busy then
			YardDecor.bend(toy, name, turn, size)
		else
			(own :: any)[name] = nil
			toy.nodes[name] = nil
		end
	end
	toy.own = if next(own) then own else nil
end
local BACK = 0.6
-- Какая доля сгиба ещё осталась через t секунд после free.
function YardDecor.back(t: number): number
	return if t >= BACK then 0 else math.exp(-7 * t) * math.cos(17 * t) * (1 - t / BACK)
end
-- Насколько узел согнут сейчас всеми сценами сразу.
local function bent(it: Item, name: string): (CFrame, Vector3)
	local turn, size = CFrame.identity, Vector3.one
	for _, toy in it.toys do
		local n = toy.nodes[name]
		if n then
			local t = toy.left
			if t and not (toy.own and toy.own[name]) then
				local k = YardDecor.back(t)
				local axis, angle = n.turn:ToAxisAngle()
				turn *= CF(n.turn.Position * k) * CFrame.fromAxisAngle(axis, angle * k)
				size *= Vector3.one + (n.size - Vector3.one) * k
			else
				turn *= n.turn
				size *= n.size
			end
		end
	end
	return turn, size
end

local moveParts: { BasePart }, moveFrames: { CFrame } = {}, {}
local function pose(it: Item, at: CFrame, whole: Vector3)
	local done: { [string]: CFrame }, wide: { [string]: Vector3 } = {}, {}
	local _, body = bent(it, "Body")
	local function frame(name: string): CFrame
		local own = done[name]
		if not own then
			local node = it.tree[name]
			local turn, size = bent(it, name)
			wide[name] = if name == "Body" then Vector3.one else size
			if node then
				local up = if node.up then frame(node.up) else CFrame.identity
				own = if turn == CFrame.identity then up else up * CF(node.pivot) * turn * CF(-node.pivot)
			else
				own = turn
			end
			done[name] = own
		end
		return own
	end
	local k = whole * body
	for _, piece in it.pieces do
		local own = frame(piece.node)
		local w = wide[piece.node]
		local sent = piece.sent
		if sent and sent.own == own and sent.w == w and sent.k == k and sent.at == at then -- эта часть с прошлого кадра не двигалась
			continue
		end
		local r: CFrame
		if w == Vector3.one then
			r = own * piece.rel
		else
			local node = it.tree[piece.node]
			local pivot = if node then node.pivot else V3()
			r = own * (CF(pivot + (piece.rel.Position - pivot) * w) * piece.rel.Rotation)
		end
		local s = k * w
		local size = piece.size
		if s ~= Vector3.one then
			size *= V3((r.RightVector * s).Magnitude, (r.UpVector * s).Magnitude, (r.LookVector * s).Magnitude)
		end
		if not size:FuzzyEq(piece.was, 1e-4) then
			piece.part.Size, piece.was = size, size
		end
		if sent then
			sent.own, sent.w, sent.k, sent.at = own, w, k, at
		else
			piece.sent = { own = own, w = w, k = k, at = at }
		end
		table.insert(moveParts, piece.part)
		table.insert(moveFrames, if k == Vector3.one then at * r else at * CF(r.Position * k) * r.Rotation)
	end
end
local function put(y: Yard, it: Item)
	local s = math.max(0.03, it.s)
	local fat = 1 / math.sqrt(math.max(0.35, s))
	local k = V3(fat, s, fat)
	local rock = if it.rock > 0 then it.rock * 0.05 * math.sin(os.clock() * 5.2) else 0
	local at = y.base * CF(it.p) * A(it.lean.Z, 0, rock - it.lean.X) * A(0, it.yaw, 0)
	if #it.toys > 0 then
		pose(it, at, k)
		return
	end
	for _, piece in it.pieces do
		local r = piece.rel
		local size = if s == 1 then piece.size else piece.size * V3((r.RightVector * k).Magnitude, (r.UpVector * k).Magnitude, (r.LookVector * k).Magnitude)
		if size ~= piece.was then
			piece.part.Size, piece.was = size, size
		end
		piece.sent = nil
		table.insert(moveParts, piece.part)
		table.insert(moveFrames, at * CF(r.Position * k) * r.Rotation)
	end
end
-- Тень на снегу: чем ниже вещь, тем она плотнее и больше.
local function shade(y: Yard, it: Item)
	local up = it.p.Y - FLOOR
	if up < 0.15 or it.gone then
		if it.shade then
			it.shade:Destroy()
			it.shade = nil
		end
		return
	end
	local part = it.shade or Make.part(V3(1, 0.05, 1), CFrame.identity, hex("3D5A9E"), y.folder)
	it.shade, part.CastShadow = part, false
	local near = 1 - math.clamp(up / SKY, 0, 1)
	local item = Decor.items[it.t.id]
	local k = 0.35 + 0.65 * near
	part.Size = V3((item.w * CELL - 0.4) * k, 0.05, (item.d * CELL - 0.4) * k)
	part.Transparency = 0.85 - 0.4 * near
	table.insert(moveParts, part)
	table.insert(moveFrames, y.base * CF(it.p.X, FLOOR + 0.12, it.p.Z) * A(0, it.yaw, 0))
end
local function snow(y: Yard, it: Item, power: number)
	local item = Decor.items[it.t.id]
	local at = y.base * CF(it.p.X, FLOOR + 0.4, it.p.Z)
	local wide = math.max(item.w, item.d) * CELL / 2
	Fx.burst(at, math.ceil((8 + item.w * item.d * 2) * power), { color = WHITE, size = 1.1 + wide * 0.22, life = 0.55, speed = 10 + wide * 2.4, smoke = true, drag = 3 })
	Fx.burst(at, math.ceil((6 + item.w * item.d) * power), { color = hex("F4F8FF"), size = 0.5, life = 0.6, speed = 14 + wide * 2, gravity = 55, glow = 0.1, spread = 70 })
end
local function hit(y: Yard, it: Item, v: number)
	local item = Decor.items[it.t.id]
	local big = item.w * item.d * item.h
	local power = math.clamp(v / 90, 0, 1.2)
	it.sv = -power * (if item.kind == "flat" then 4 else 11) / (1 + big / 500) -- тяжёлая проседает меньше, лёгкая пружинит
	if power > 0.12 then
		snow(y, it, 0.4 + power)
		if y.loud > 0.05 then
			YardDecor.voice(it.t.id, (0.5 + power * 0.6) * y.loud)
			Sound.play("land", math.clamp(1.3 - big / 260, 0.6, 1.3), (0.25 + power * 0.5) * y.loud)
		end
		for _, other in y.items do -- соседи вздрагивают
			local far = ((other.p - it.p) * FLAT).Magnitude - math.max(item.w, item.d) * CELL / 2
			if other ~= it and other.model and not other.awake and far < 9 then
				other.awake, other.sv = true, -power * math.min(1, big / 120) * 5 * (1 - math.max(0, far) / 9)
			end
		end
		if big > 90 and own and y == YardDecor.all[Env.player] then
			Fx.shake(power * math.min(1.4, big / 180))
		end
	end
end

-- Правда, пока вещь двигается.
local function step(y: Yard, it: Item, dt: number): boolean
	if it.gone then -- тянется вверх, схлопывается, хлопок снега
		local t = it.gone + dt
		it.s = if t < 0.08 then 1 + t / 0.08 * 0.14 else 1.14 * math.max(0, 1 - ((t - 0.08) / 0.13) ^ 2)
		if it.gone < 0.16 and t >= 0.16 then
			snow(y, it, 0.8)
		end
		it.gone = t
		return t < 0.2
	elseif it.wait > 0 then
		it.wait -= dt
		return true
	end
	local to, yaw = goal(it.t)
	local was, held = it.p, it.hold
	if held then -- под пальцем без отставания, запаздывает только наклон
		it.p = V3(held.X, was.Y + (FLOOR + LIFT - was.Y) * (1 - math.exp(-dt * 20)), held.Z)
		it.v = V3()
		local push = (it.p - was) * FLAT / math.max(dt, 1 / 240) * 0.008
		it.lean = it.lean:Lerp(if push.Magnitude > 0.22 then push.Unit * 0.22 else push, 1 - math.exp(-dt * 10))
	else
		local k = 1 - math.exp(-dt * 20)
		local fall = it.v.Y - G * dt
		local up = was.Y + fall * dt
		if up <= FLOOR then
			if it.v.Y < -6 then
				hit(y, it, -fall)
			end
			fall, up = if fall < -55 then -fall * 0.14 else 0, FLOOR
		end
		it.v = V3(0, fall, 0)
		it.p = V3(was.X + (to.X - was.X) * k, up, was.Z + (to.Z - was.Z) * k)
		it.lean = it.lean:Lerp(V3(), k)
	end
	-- Поворот с перелётом и сплющенность: две пружины.
	local far = (yaw - it.yaw + math.pi) % (2 * math.pi) - math.pi
	it.spin += (far * 520 - it.spin * 24) * dt
	it.yaw += it.spin * dt
	it.sv += ((1 - it.s) * 620 - it.sv * 16) * dt
	it.s = math.clamp(it.s + it.sv * dt, 0.55, 1.3)
	it.rock += ((if it.tight then 1 else 0) - it.rock) * (1 - math.exp(-dt * 7))
	if it.tight or it.rock > 0.03 then
		return true
	end
	it.rock = 0
	if not held and it.p.Y <= FLOOR and it.v.Y == 0 and (it.p - to).Magnitude < 0.03 and math.abs(far) + math.abs(it.spin) < 0.03 and math.abs(1 - it.s) + math.abs(it.sv) < 0.03 then
		it.p, it.yaw, it.s, it.sv, it.spin, it.lean = to, yaw, 1, 0, 0, V3()
		return false
	end
	return true
end

---------------------------------------------------------------------------
-- Двор
---------------------------------------------------------------------------
-- Вещь двинулась: опора под игроком убрана, пока она не встанет.
local function wake(it: Item)
	it.awake = true
	if it.solid then
		it.solid:Destroy()
		it.solid = nil
	end
end
local function drop(it: Item)
	for _, o in { it.model, it.solid, it.shade } :: { any } do
		o:Destroy()
	end
end
local function make(t: Decor.Thing, fresh: boolean): Item
	local at, yaw = goal(t)
	return {
		t = t, pieces = {}, p = if fresh then at + V3(0, SKY, 0) else at, v = if fresh then V3(0, -34, 0) else V3(), yaw = yaw, spin = 0, s = 1, sv = 0, lean = V3(), rock = 0,
		wait = 0, awake = true, fresh = fresh, shown = true, tree = {}, toys = {},
	}
end
local function raise(y: Yard, it: Item)
	Sound.ready(it.t.id)
	local model = YardDecor.model(it.t.id)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(it.pieces, { part = part, rel = part.CFrame, size = part.Size, was = part.Size, node = string.match(part.Name, "^(.-)__") or "Body" })
		end
	end
	for name, v in model:GetAttributes() do
		local node = string.match(name, "^P_(.+)$")
		if node then
			it.tree[node] = { pivot = v :: any, up = model:GetAttribute("U_" .. node) :: any }
		end
	end
	for _, piece in it.pieces do -- светящееся (звезда арки) сцена может взять отдельно от тела: узел Glow
		if piece.part.Name == "Body__Glow" then
			piece.node = "Glow"
			it.tree.Glow = { pivot = piece.rel.Position, up = "Body" } :: any
		end
	end
	it.model, model.Parent = model, y.folder
end

local function same(a: Decor.Thing, b: Decor.Thing): boolean
	return a.id == b.id and a.cx == b.cx and a.cz == b.cz and a.r == b.r
end
-- Новая расстановка: стоящее остаётся, тот же вид переезжает, недостающее падает, лишнее схлопывается. live: с движением.
local function set(y: Yard, list: { Decor.Thing }, live: boolean)
	local pool = table.clone(y.items)
	table.move(y.loose, 1, #y.loose, #pool + 1, pool)
	local items: { Item } = {}
	for pass = 1, 2 do
		for i, t in list do
			for at, it in if items[i] then {} else pool do
				if not it.gone and (if pass == 1 then same(it.t, t) else it.t.id == t.id) then
					table.remove(pool, at)
					items[i] = it
					if pass == 2 then
						if it.p.Y <= FLOOR then
							it.v = V3(0, if it.t.r ~= t.r then 17 else 12, 0) -- подскочила и повернулась или переехала
						end
						it.t = t
						wake(it)
					end
					break
				end
			end
		end
	end
	local late = 0
	for i, t in list do
		if not items[i] then
			items[i] = make(t, live)
			items[i].wait = late
			late += 0.045
		end
	end
	y.loose = {}
	for _, it in pool do
		if it.gone or it.model and live and it.shown then
			it.gone, it.hold = it.gone or 0, nil
			wake(it)
			table.insert(y.loose, it)
		else
			drop(it)
		end
	end
	y.items, y.list = items, list
end

local function yardOf(player: any): Yard?
	local plot, y: Yard? = player:GetAttribute("Plot") :: number?, YardDecor.all[player]
	if plot and not y then
		local folder = Instance.new("Folder")
		folder.Name, folder.Parent = "Decor", root
		local new: Yard = { base = Plots.yard(plot), L = nil, list = {}, items = {}, loose = {}, folder = folder, look = 0, loud = 0 }
		YardDecor.all[player] = new
		return new
	end
	return y
end

-- Свой двор ведёт Build. nil: снова атрибут.
function YardDecor.mine(list: { Decor.Thing }?)
	own = list
	local y = yardOf(Env.player)
	if y and list then
		set(y, list, true)
		y.L = nil
	end
end
function YardDecor.item(i: number): Item?
	local y = YardDecor.all[Env.player]
	return y and y.items[i]
end
-- Вещь тащат с полки: в расстановке её ещё нет.
function YardDecor.lift(id: string, r: number, at: Vector3): Item?
	local y = yardOf(Env.player)
	if not y then
		return nil
	end
	local it = make({ id = id, cx = 0, cz = -99, r = r }, false)
	it.p, it.hold, it.s, it.sv = at + V3(0, FLOOR + LIFT, 0), at, 0.7, 6
	raise(y, it)
	table.insert(y.loose, it)
	return it
end
function YardDecor.toss(it: Item)
	it.gone, it.hold = 0, nil
end
-- Взяли стоящую: вытянулась, снег остался внизу.
function YardDecor.grab(it: Item)
	wake(it)
	it.hold, it.sv = it.p * FLAT, 5
	local y = YardDecor.all[Env.player]
	if y then
		snow(y, it, 0.4)
	end
end
-- Зверям у вещи тесно: покачивается, пока это показывает стройка.
function YardDecor.tight(it: Item, on: boolean)
	if it.tight ~= on and not it.gone then
		it.tight = on
		wake(it)
	end
end
-- Нажали: просела и отпружинила.
function YardDecor.poke(it: Item)
	it.awake, it.sv = true, it.sv - 4
end

function YardDecor.init()
	root.Parent = Rig.root
end
-- Преграды вещей, через которые крупный зверь перешагивает: верхом они не держат (CampView).
function YardDecor.low(each: (Instance) -> ())
	for _, y in YardDecor.all do
		for _, it in y.items do
			if it.solid and Decor.items[it.t.id].h <= 9 then
				each(it.solid)
			end
		end
	end
end
function YardDecor.update(dt: number, camp: boolean)
	local eye = Env.camera().CFrame.Position
	local here: { [any]: boolean }, built = {}, false
	root.Parent = if camp then Rig.root else nil
	for _, player in Env.players() do
		here[player] = true
		local y = yardOf(player)
		if not y or not camp then
			continue
		end
		local plot = player:GetAttribute("Plot") :: number?
		local base = if plot then Plots.yard(plot) else y.base
		if base ~= y.base then -- переехал на другую площадку
			y.base = base
			for _, it in y.items do
				wake(it)
			end
		end
		local mine = own ~= nil and player == Env.player
		local far = (eye - (base * CF(0, 0, Plots.LONG / 2)).Position).Magnitude
		y.loud = if mine then 1 else math.clamp(1 - far / NEAR, 0, 1)
		local L = player:GetAttribute("Decor") :: string?
		if not mine and L ~= y.L then
			set(y, Decor.unpack(L), far < NEAR and #y.items > 0)
			y.L = L
		end
		local least = if far < NEAR then 0 elseif far < MID or Env.view().Y >= 500 then LOW else TALL
		local function seen(it: Item): boolean
			return far < FAR and Decor.items[it.t.id].h >= least
		end
		y.look -= dt
		local look = y.look <= 0
		if look then
			y.look = 0.4
		end
		for _, it in y.items do
			if not it.model and not built and (it.fresh or seen(it)) then
				raise(y, it)
				built, it.awake = true, true
			end
			if not it.model then
				continue
			end
			local played = #it.toys > 0
			for i = #it.toys, 1, -1 do
				local toy = it.toys[i]
				toy.left = if toy.left then toy.left + dt else nil
				if toy.own then
					alone(toy, dt)
				end
				if toy.left and toy.left > BACK and not toy.own then
					table.remove(it.toys, i)
				end
			end
			if it.awake then
				local moving = step(y, it, dt)
				put(y, it)
				shade(y, it)
				if not moving then
					it.awake, it.fresh = false, false
					if not it.solid then
						local solid = Instance.new("Folder")
						hard(it.t.id, y.base * Decor.at(it.t), solid)
						aside(y, it)
						solid.Parent, it.solid = y.folder, solid
					end
				end
			elseif played then -- и в тот кадр, когда отпустила последняя: вещь ровно в покое
				put(y, it)
			elseif look and seen(it) ~= it.shown then
				it.shown = not it.shown
				it.model.Parent = if it.shown then y.folder else nil
			end
		end
		for i = #y.loose, 1, -1 do
			local it = y.loose[i]
			if step(y, it, dt) then
				put(y, it)
				shade(y, it)
			else
				drop(it)
				table.remove(y.loose, i)
			end
		end
	end
	for player, y in YardDecor.all do
		if not here[player] then
			y.folder:Destroy()
			YardDecor.all[player] = nil
		end
	end
	if #moveParts > 0 then
		Workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moveParts)
		table.clear(moveFrames)
	end
end

return YardDecor
