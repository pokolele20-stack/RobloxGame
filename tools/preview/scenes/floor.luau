-- Пол лагеря числами, без картинок: персонаж шаг за шагом обходит всё, куда может дойти от своей площадки. floor:1 — один игрок, floor:8 — все площадки заняты.
-- В журнал: сколько мест пройдено, сколько дыр, как далеко дошёл, насколько видимый пол выше опоры под ногами.
local count = tonumber("--ARG") or 1
for i = 2, count do
	env.players[i] = person("Сосед" .. i, { Plot = i, Team = "storm_wolf:normal:3,frost_jerboa:normal:2", Nests = "", NestSlots = 3, Tread = 1, Sled = "sled_start" }, nil)
end
State.set(state({ settings = {} }))
Hud.init() Windows.init() Camp.build() Hud.quiet(false)
frame(1 / 30, true) task.wait()
local STEP, KNEE, BODY = 2, 1.9, Vector3.new(1.8, 2.8, 1.8) -- шаг сетки, выше этой ступени без прыжка не подняться, тело над коленями
local rule = RaycastParams.new() rule.RespectCanCollide = true rule.FilterDescendantsInstances = { char }
local function under(x, y, z) local hit = WS:Raycast(Vector3.new(x, y, z), Vector3.new(0, -400, 0), rule) return hit and hit.Position.Y end
local home = State.campSpawn().Position
local from = { x = math.floor(home.X / STEP), z = math.floor(home.Z / STEP), y = under(home.X, 4, home.Z) }
local seen, queue, holes, walls, far, low, high = { [from.x .. ":" .. from.z] = true }, { from }, 0, 0, 0, 0, 0
local began, at = os.clock(), 1
local places = {}
while at <= #queue do
	local p = queue[at] at += 1
	if at % 4000 == 0 then task.wait() end
	local X, Z = p.x * STEP, p.z * STEP
	table.insert(places, Vector3.new(X, p.y, Z))
	far, low, high = math.max(far, math.abs(X)), math.min(low, Z), math.max(high, Z)
	for _, go in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local nx, nz = p.x + go[1], p.z + go[2]
		local key = nx .. ":" .. nz
		if not seen[key] then
			local body = CFrame.new(X, p.y + KNEE + BODY.Y / 2, Z)
			if WS:Blockcast(body, BODY, Vector3.new(go[1] * STEP, 0, go[2] * STEP), rule) then walls += 1 continue end
			seen[key] = true
			local y = under(nx * STEP, p.y + KNEE, nz * STEP)
			if y and y > -1 then table.insert(queue, { x = nx, z = nz, y = y }) else holes += 1 end
		end
	end
end
print(`обошёл {#places} мест через {STEP} студа ({math.floor(#places * STEP * STEP)} кв. студов), дыр {holes}, упёрся в стены {walls} раз, x до {far}, z от {low} до {high}, {math.floor((os.clock() - began) * 10) / 10} с`)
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
assert(holes == 0 and open == 0, "из лагеря можно выпасть")
return "[]"
