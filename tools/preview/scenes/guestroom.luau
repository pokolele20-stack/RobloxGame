-- Числа: хватает ли сценам места среди вещей игрока. Все виды, дворы 1..3 и случайный (4), разные минуты: какая сцена вышла,
-- на сколько круги сцены (way.room, зверь и гость) задевают вещи, соседей и забор. guestroom:1 только двор 1.
local Yard, Rules, Walk, Decor = mod("Yard"), require(Shared.Yard), require(Shared.Walk), require(Shared.Decor)
local now, got = 1000, nil
Yard.now = function() return now end
Net.Send = function(name, ...) if name == "Yard.Pet" then got = { ... } end end
local plans = walkPlan(Yard, function() return now end)
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = {}, team = {}, tread = 4, runs = 20, hatched = 20 }))
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local yard = require(Shared.Plots).yard(1)
local cam = WS.CurrentCamera cam.CameraType = Enum.CameraType.Scriptable
me.attrs.Best, me.attrs.Rebirths, me.UserId = 4e6, 4, 1
local function thick() local r, list = Random.new(7), {} for _ = 1, 400 do if #list < 40 then local t = { id = Decor.order[r:NextInteger(1, #Decor.order)], cx = r:NextInteger(0, 17), cz = r:NextInteger(0, 27), r = r:NextInteger(0, 3) } if Decor.free(list, t) then table.insert(list, t) end end end return Decor.pack(list) end
local names = {} for s in Rules.ROLE do table.insert(names, s) end table.sort(names)
local only = tonumber(string.match("--ARG", "%d"))
local cost = {}
for d = only or 1, only or 4 do
	me.attrs.Decor = if d == 4 then thick() else Decor.pack(Decor.START[d])
	local full, other, close, bad, worst, told = 0, 0, 0, 0, -99, {}
	for _, s in names do
		local role = Rules.ROLE[s]
		local home = s .. ":normal:10" for r, o in { chief = "sun_lion", guard = "moss_shoebill", imp = "frost_jerboa" } do if r ~= role then home ..= "," .. o .. ":normal:10" end end
		me.attrs.Home, me.attrs.Yard = home, nil
		Yard.drop(me)
		for try = 0, 3 do
			for _ = 1, 30 do now += 0.37 cam.CFrame = CFrame.lookAt((yard * CFrame.new(0, 75, -30)).Position, (yard * CFrame.new(0, 0, 45)).Position) Camp.update(1 / 30, true) Yard.tick(1 / 30) end
			local y = Yard.all[me]
			local pet = y.by[role]
			if not pet then continue end
			local a = try * 2.4
			local at = pet.at.Position + Vector3.new(math.sin(a), 0, math.cos(a)) * 9
			char:PivotTo(CFrame.new(at.X, 3, at.Z))
			got = nil
			local s0 = os.clock() Yard.pet(me, role) table.insert(cost, (os.clock() - s0) * 1000)
			local n = if got then got[3] else nil
			if n == Rules.CLOSE then close += 1 elseif n == 1 then full += 1 elseif n then other += 1 end
			if n and n > 0 then
				local way, stop = Yard.way, Rules.clock(y.stop.mark, now).stop
				local rooms = way.room or { Vector3.new(way.spot.X, 1.2, way.spot.Y) }
				local cf = CFrame.new(got[4], 0, got[5]) * CFrame.Angles(0, got[6], 0)
				local deep, what = -99, ""
				for _, r in rooms do
					local p = cf * Vector3.new(r.X, 0, r.Z)
					for _, o in y.F.boxes do local x, z = math.max(0, math.abs(p.X - o.x) - o.hx), math.max(0, math.abs(p.Z - o.z) - o.hz) local k = r.Y - math.sqrt(x * x + z * z) if k > deep then deep, what = k, o.t.id end end
					for _, k in y.tracks do if k.role ~= role and Walk.here(k, stop) then
						local x, z, w = Walk.place(k, stop)
						for _, c in k.body.discs do local q = r.Y + c[2] - (Vector3.new(p.X - x - c[1] * math.sin(w), 0, p.Z - z - c[1] * math.cos(w))).Magnitude if q > deep then deep, what = q, k.s end end
					end end
					local out = math.max(math.abs(p.X) + r.Y - 33, 1 + r.Y - p.Z, p.Z + r.Y - 133) if out > deep then deep, what = out, "забор" end
				end
				worst = math.max(worst, deep)
				if deep > 0.3 then bad += 1 table.insert(told, string.format("%s %d %s %.1f", s, n, what, deep)) end
			end
			Yard.quit() y.stop = nil
			for _ = 1, 3 do Yard.tick(1 / 30) end
		end
		task.wait()
	end
	print(string.format("двор %d: полная %d, короткая %d, на месте %d; задевает глубже 0,3: %d, глубже всего %.2f. %s", d, full, other, close, bad, worst, string.sub(table.concat(told, ", "), 1, 700)))
end
table.sort(cost) print(string.format("нажатие: обычно %.1f мс, до %.1f", cost[#cost // 2 + 1], cost[#cost]))
return done()
