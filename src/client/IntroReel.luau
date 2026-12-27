--!strict
-- Начало игры: запись упряжки. Звери бегут на пружинах, назад их не пустить, поэтому настоящее движение пишется ровными шагами чуть впереди показа, а на отмотке читается обратно.
local Rig = require(script.Parent.Rig)

local Reel = {}
Reel.__index = Reel
local STEP = 1 / 30

-- drive(q): что подать упряжке в этот миг истории: d, y, скорость, настроение, x, скорость вбок.
export type Drive = (q: number) -> (number, number, number, any, number, number)
function Reel.new(party: any, from: number, drive: Drive, marks: { { any } }?): any
	local rigs = { party.sled }
	for _, p in party.pets do
		table.insert(rigs, p.rig)
	end
	local ropes = table.clone(party.lines)
	for _, p in party.pets do
		table.insert(ropes, p.rope)
	end
	local self: any = setmetatable({ party = party, rigs = rigs, ropes = ropes, from = from, rows = {}, drive = drive, marks = marks or {}, frame = CFrame.identity }, Reel)
	return self
end
-- Дописывает до мига q. Возвращает, сколько шагов сделал.
function Reel.reach(self: any, q: number): number
	local made = 0
	q = math.max(q, self.from)
	while self.from + (#self.rows - 1) * STEP < q + STEP do
		local at = self.from + #self.rows * STEP
		local party = self.party
		for _, m in self.marks do
			if m[1] >= at - STEP and m[1] < at then
				m[2](party)
			end
		end
		local d, y, v, mood, x, vx = self.drive(at)
		local before = #Rig.moveParts
		party:update(STEP, d, x, y, v, vx, mood)
		local row: any = { frame = party.frame }
		for i, rig in self.rigs do
			local rots = table.create(#rig.nodes)
			for j, node in rig.nodes do
				rots[j] = node.rot
			end
			row[i] = { rig.root, rots }
		end
		row.ropes = {}
		for i, rope in self.ropes do
			row.ropes[i] = { 0, rope.Size }
		end
		-- Верёвки party только что положила в очередь: их места там.
		for i = #Rig.moveParts, before + 1, -1 do
			local k = table.find(self.ropes, Rig.moveParts[i] :: any)
			if k then
				row.ropes[k][1] = Rig.moveFrames[i]
			end
			Rig.moveParts[i], Rig.moveFrames[i] = nil, nil -- на экран попадёт то, что поставит show
		end
		table.insert(self.rows, row)
		made += 1
	end
	return made
end
-- Ставит упряжку такой, какой она была в миг q.
function Reel.show(self: any, q: number)
	self:reach(q)
	local x = math.max(0, (q - self.from) / STEP)
	local i = math.min(math.floor(x) + 1, #self.rows - 1)
	local u = math.min(x - i + 1, 1)
	local a, b = self.rows[i], self.rows[i + 1]
	for k, rig in self.rigs do
		local one, two = a[k], b[k]
		for j, node in rig.nodes :: { any } do
			node.rot = (one[2][j] :: CFrame):Lerp(two[2][j], u)
		end
		rig:place((one[1] :: CFrame):Lerp(two[1], u))
	end
	for k, rope in self.ropes do
		local one, two = a.ropes[k], b.ropes[k]
		if one[1] ~= 0 and two[1] ~= 0 then
			local size: Vector3 = one[2]:Lerp(two[2], u)
			if math.abs(rope.Size.Z - size.Z) > 0.02 then
				rope.Size = size
			end
			table.insert(Rig.moveParts, rope)
			table.insert(Rig.moveFrames, (one[1] :: CFrame):Lerp(two[1], u))
		end
	end
	self.frame = a.frame:Lerp(b.frame, u)
	self.party.frame = self.frame
end
-- Миг последней записанной строки: здесь упряжка и стоит на самом деле, отсюда её берёт заезд.
function Reel.head(self: any): number
	return self.from + (#self.rows - 1) * STEP
end
function Reel.seat(self: any): CFrame
	return self.frame * CFrame.new(self.party.seat)
end

return Reel
