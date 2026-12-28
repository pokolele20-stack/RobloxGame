-- Пол лагеря числами, без картинок: персонаж шаг за шагом обходит всё, куда может дойти от своей площадки. floor:1 — один игрок, floor:8 — все площадки заняты.
-- В журнал: сколько мест пройдено, сколько дыр, откуда не выбраться, как далеко дошёл, насколько видимый пол выше опоры под ногами.
local count = tonumber("--ARG") or 1
for i = 2, count do
	env.players[i] = person("Сосед" .. i, { Plot = i, Team = "storm_wolf:normal:3,frost_jerboa:normal:2", Nests = "", NestSlots = 3, Tread = 1, Sled = "sled_start",
		Best = if i % 3 == 0 then 0 else 40000, Rebirths = if i % 3 == 1 then 3 else 0 }, nil) -- дворы всех трёх ступеней
end
State.set(state({ settings = {} }))
for _, p in env.players do p.attrs.Camp = "13:0:12" end -- на уступах стоит всё, что строится
me.attrs.Camp = "13:0:12"
Hud.init() Windows.init() Camp.build() Hud.quiet(false)
for _ = 1, if count > 1 then 400 else 120 do frame(1 / 30, true) end task.wait() -- дворы строятся по частям
local lake = Client:FindFirstChild("Lake") and mod("Lake") -- места грузятся после входа
if lake then
	State.data.intro = true
	lake.init()
	for _ = 1, 400 do lake.update(1 / 30) if lake.ready then break end end
	print("озеро построено", lake.ready)
	if Client:FindFirstChild("Place") then
		local place = mod("Place")
		for _, n in { "Doze", "Hill", "Tower", "Drums", "Spring", "Bluff" } do if Client:FindFirstChild(n) then mod(n).init() end end
		place.init()
		for _ = 1, 600 do place.update(1 / 30) if place.ready then break end end
		if Client:FindFirstChild("Bluff") then for _ = 1, 600 do mod("Bluff").tick(1 / 30) end end
		print("остальные места построены", place.ready)
	end
	task.wait()
end
local STEP, KNEE, BODY = 2, 1.9, Vector3.new(1.8, 2.8, 1.8) -- шаг сетки, выше этой ступени без прыжка не подняться, тело над коленями
local rule = RaycastParams.new() rule.RespectCanCollide = true rule.FilterDescendantsInstances = { char }
local function under(x, y, z) local hit = WS:Raycast(Vector3.new(x, y, z), Vector3.new(0, -400, 0), rule) return hit and hit.Position.Y end
local home = State.campSpawn().Position
local from = { x = math.floor(home.X / STEP), z = math.floor(home.Z / STEP), y = under(home.X, 4, home.Z) }
-- Обход. up: на сколько персонаж перелезает: сам или прыжком. Возвращает места, дыры, упоры в стены и места, откуда домой уже не выбраться.
local began = os.clock()
-- Луч, пущенный изнутри детали, её не видит: место, где тело стоит внутри твёрдого, это стена, а не пол.
local probe = Instance.new("Part") probe.Anchored, probe.CanCollide, probe.CanQuery, probe.Size, probe.Parent = true, false, false, Vector3.new(1, 1.6, 1), WS
local solid = OverlapParams.new() solid.RespectCanCollide = true solid.FilterDescendantsInstances = { char }
local function inside(x, y, z) probe.CFrame = CFrame.new(x, y + KNEE + 0.9, z) return #WS:GetPartsInPart(probe, solid) > 0 end
local function walk(ups)
	local seen, queue, holes, walls = { [from.x .. ":" .. from.z] = from }, { from }, 0, 0
	from.back = {}
	local at = 1
	while at <= #queue do
		local p = queue[at] at += 1
		if at % 2000 == 0 then task.wait() end
		local X, Z = p.x * STEP, p.z * STEP
		for _, go in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = p.x + go[1], p.z + go[2]
			local key, y = nx .. ":" .. nz, nil
			for _, up in ups do
				local body = CFrame.new(X, p.y + up + BODY.Y / 2, Z)
				if not WS:Blockcast(body, BODY, Vector3.new(go[1] * STEP, 0, go[2] * STEP), rule) then y = under(nx * STEP, p.y + up, nz * STEP) or -99 break end
			end
			if not y then walls += 1 continue end
			local next = seen[key]
			if not next then
				if y <= -1 then holes += 1 seen[key] = { back = {} } continue end
				if inside(nx * STEP, y, nz * STEP) then walls += 1 continue end
				next = { x = nx, z = nz, y = y, back = {} }
				seen[key] = next
				table.insert(queue, next)
			end
			table.insert(next.back, p)
		end
	end
	local free, list = { [from] = true }, { from }
	for _, p in list do for _, q in p.back do if not free[q] then free[q] = true table.insert(list, q) end end end
	return queue, holes, walls, #queue - #list, free
end
local queue, holes, walls, stuck, free = walk({ KNEE })
local places, far, low, high = {}, 0, 0, 0
for _, p in queue do
	table.insert(places, Vector3.new(p.x * STEP, p.y, p.z * STEP))
	far, low, high = math.max(far, math.abs(p.x * STEP)), math.min(low, p.z * STEP), math.max(high, p.z * STEP)
end
print(`обошёл {#places} мест через {STEP} студа ({math.floor(#places * STEP * STEP)} кв. студов), дыр {holes}, упёрся в стены {walls} раз, x до {far}, z от {low} до {high}, {math.floor((os.clock() - began) * 10) / 10} с`)
-- Прыжком он попадает и туда, куда не дойти пешком: за изгородь, между стволами. Выбраться должен отовсюду.
local jumped, deep2, _, caught, out = walk({ KNEE, 6.6 })
print(`пешком не вернуться из {stuck} мест, с прыжком доступно {#jumped} мест, дыр {deep2}, застрял в {caught}`)
if stuck > 0 then
	local lost = {}
	for _, p in queue do if not free[p] and #lost < 12 then table.insert(lost, `{p.x * STEP} {math.round(p.y * 10) / 10} {p.z * STEP}`) end end
	print(`где не вернуться: {table.concat(lost, ", ")}`)
end
for _, p in jumped do if not out[p] then print("застрял:", p.x * STEP, p.y, p.z * STEP) break end end
-- Видимый пол против опоры: детали делаются видимыми для луча.
local flats = {}
for _, p in WS:GetDescendants() do if p:IsA("BasePart") and not p:IsA("MeshPart") and p.Transparency < 0.4 and p.Size.X * p.Size.Z > 30 and not p:IsDescendantOf(char) then p.CanQuery = true table.insert(flats, p) end end
local only = RaycastParams.new() only.FilterType = Enum.RaycastFilterType.Include only.FilterDescendantsInstances = flats
local deep, sunk, worst = 0, 0, nil
for i, p in places do
	local hit = WS:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0), only)
	local gap = if hit then hit.Position.Y - p.Y else -9
	if math.abs(gap) > 0.12 then sunk += 1 end
	if math.abs(gap) > math.abs(deep) then deep, worst = gap, p end
end
print(`видимый пол расходится с опорой в {sunk} местах, больше всего на {math.floor(deep * 100) / 100} у {worst}`)
-- Стены: из лагеря во все стороны на высоте тела и в прыжке луч во что-то упирается.
local open = 0
for i = 0, 1439 do for _, y in { 2, 8, 30, 80 } do
	local a = math.rad(i / 4)
	if not WS:Raycast(Vector3.new(0, y, 60), Vector3.new(math.cos(a), 0, math.sin(a)) * 700, rule) then open += 1 end
end end
print(`лучей наружу без преграды: {open} из 5760`)
assert(holes == 0 and deep2 == 0 and open == 0, "из лагеря можно выпасть")
assert(caught == 0, "есть место, откуда не выбраться")
return "[]"
