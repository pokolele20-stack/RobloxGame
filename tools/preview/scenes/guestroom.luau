-- Числа: хватает ли сценам с разбегом места. Для каждой ступени двора и разных минут дня: куда легла дорога, на сколько она задевает вещи, зверей, шар, забор.
local Yard, Land = mod("Yard"), mod("YardLand")
local Rules, Zones = require(Shared.Yard), require(Shared.Zones)
local now, got = 14.3, nil
Yard.now = function() return now end
Net.Send = function(name, ...) if name == "Yard.Pet" then got = { ... } end end
State.set(state({ speed = 9e6, best = 1, rebirths = 0, coins = 3.1e6, pets = {}, team = {}, tread = 4, runs = 20, hatched = 20 }))
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local yard = require(Shared.Plots).yard(1)
WS.CurrentCamera.CameraType = Enum.CameraType.Scriptable
local ways = { { "storm_wolf", 9, "WolfBall" }, { "night_panther", 8, "PantherTreat" }, { "phoenix", 8, "PhoenixTreat" }, { "frost_jerboa", 8, "JerboaTreat" }, { "snow_markhor", 8, "MarkhorTreat" }, { "leaf_pangolin", 8, "PangolinTreat" } }
-- guestroom:2 вторая ступень, guestroom:2t ещё и с быком и коброй в упряжке: они выходят гулять во двор.
local only, crew = tonumber(string.match("--ARG", "%d")), string.find("--ARG", "t") ~= nil
if crew then me.attrs.Team = "shatter_bull:normal:20,hoop_cobra:normal:20,shatter_bull:gold:20,hoop_cobra:ice:20" end
local walks, near = 0, -99
local Bluff = require(Shared.Bluff)
local front = yard:PointToObjectSpace((Bluff.frame(1) * CFrame.new(0, 0, Bluff.STAIRS.low)).Position).Z
local ledge, lens = 999, 999
for level = only or 1, only or 3 do
	for _, w in ways do
		local s, n = w[1], w[2]
		local way = require(Client.cuddles[w[3]])
		local role = Rules.ROLE[s]
		local rest = {} for _, o in { "moss_shoebill", "frost_jerboa", "storm_wolf" } do if Rules.ROLE[o] ~= role then table.insert(rest, o .. ":normal:10") end end
		me.attrs.Best, me.attrs.Rebirths, me.attrs.Home, me.UserId = 1, ({ 0, 1, 3 })[level], s .. ":normal:10," .. table.concat(rest, ","), 1
		Yard.drop(me)
		local worst, bad, many, told, hid, hides, no = -99, 0, 0, "", 0, 0, 0
		for try = 0, 23 do
			local d = Rules.LONG / 240
			for _ = 1, if try == 0 then 40 else 10 do now += d WS.CurrentCamera.CFrame = CFrame.lookAt((yard * CFrame.new(0, 45, -35)).Position, (yard * CFrame.new(0, 0, 45)).Position) World.update(d) Camp.update(d, true) Yard.tick(d) end
			local y = Yard.all[me]
			local pet = y and y.by[role]
			local hill = false
			for ahead = 0, 2, 0.5 do if pet and way.far then local x, z = Rules.place(role, (pet.c + ahead) % Rules.LONG) hill = hill or Rules.high(x, z) > Rules.FLOOR + 0.1 end end -- там кнопки нет
			if pet and not hill then
				local a = try * 2.4
				local at = pet.at.Position + Vector3.new(math.sin(a), 0, math.cos(a)) * 8
				char:PivotTo(CFrame.new(at.X, 3, at.Z))
				got = nil
				if Yard.fits(y, pet, way) then Yard.pet(me, role, n) else no += 1 end
				if got then
					many += 1
					local here, turn = Vector3.new(got[4], 0, got[5]), got[6]
					local deep, what = -99, ""
					for _, r in way.room or { Vector3.new(0, 3, 0), Vector3.new(way.spot.X, 2, way.spot.Y) } do
						local p = here + CFrame.Angles(0, turn, 0) * Vector3.new(r.X, 0, r.Z)
						local function hit(x, z, wide, name) local d = wide + r.Y - Vector3.new(p.X - x, 0, p.Z - z).Magnitude if d > deep then deep, what = d, name end end
						for i, k in Land.solid(y) do hit(k[1], k[2], math.max(k[3], k[5] or 0) * 0.5, "вещь" .. i) end
						ledge = math.min(ledge, front - p.Z - r.Y) -- до лестницы уступа, где стройка и шар
						for _, o in y.pets do if o ~= pet then local q = y.base:PointToObjectSpace(o.at.Position) if o.role ~= "visit" then local a, b = Rules.place(o.role, Rules.rest(o.role, o.c)) q = Vector3.new(a, 0, b) elseif o.c >= 0 then q = o.path(o.rest(o.c) % Rules.LONG).at.Position end local was = deep hit(q.X, q.Z, o.rig.height * 0.35, o.s) if o.role == "visit" then walks += 1 near = math.max(near, o.rig.height * 0.35 + r.Y - Vector3.new(p.X - q.X, 0, p.Z - q.Z).Magnitude) end end end
						local out = math.max(math.abs(p.X) + r.Y - Rules.HALF, 3 + r.Y - p.Z, p.Z + r.Y - Rules.TO + 3)
						if out > deep then deep, what = out, "забор" end
					end
					-- Сколько секунд между камерой и сценой стоит огонь, вещь или другой зверь.
					local base = y.base * CFrame.new(got[4], Rules.high(got[4], got[5]), got[5]) * CFrame.Angles(0, turn, 0)
					local shut, by = 0, ""
					local tall = { { 22.5, 36, 2.2, "огонь", 9 }, level > 1 and { -26.5, 14.5, 2.8, "обруч", 7 } or nil }
					for i, k in Land.solid(y) do if k[4] > 2.4 then table.insert(tall, { k[1], k[2], math.min(k[3], k[5] or 99) * 0.5, "вещь" .. i, k[4] }) end end
					for _, o in y.pets do if o ~= pet then local a, b = Rules.place(o.role == "visit" and "imp" or o.role, Rules.rest(o.role == "visit" and "imp" or o.role, o.c)) if o.role ~= "visit" then table.insert(tall, { a, b, o.rig.height * 0.3, o.s, o.rig.height }) end end end
					for t = 0, way.long, 0.1 do
						local cf = mod("Cuddle").camera({ way = Yard.way or way, base = base, t = t, flip = Yard.flip } :: any)
						local eye = y.base:PointToObjectSpace(cf.Position)
						lens = math.min(lens, front - eye.Z)
						local dir = y.base:VectorToObjectSpace(cf.LookVector)
						for _, w in tall do
							local along = ((Vector3.new(w[1], 0, w[2]) - eye) * Vector3.new(1, 0, 1)):Dot((dir * Vector3.new(1, 0, 1)).Unit)
							local side = ((Vector3.new(w[1], 0, w[2]) - eye) * Vector3.new(1, 0, 1)):Cross((dir * Vector3.new(1, 0, 1)).Unit).Magnitude
							if along > -w[3] and along < 11 and side < w[3] + 0.12 * math.max(0, along) then shut += 0.1 by ..= if string.find(by, w[4], 1, true) then "" else w[4] .. " " break end
						end
					end
					if shut > 0.25 then hid += 1 hides += shut told ..= string.format(" (%.0f,%.0f заслонено %.1f с: %s)", here.X, here.Z, shut, by) end
					if deep > 0.8 then bad += 1 told ..= string.format(" [%.0f,%.0f %s %.1f]", here.X, here.Z, what, deep) end
					worst = math.max(worst, deep)
				end
				Yard.quit()
				for _ = 1, 3 do Yard.tick(1 / 30) end
				if y.scene then y.scene = nil end y.stop = nil
			end
		end
		print(string.format("ступень %d %s: сцен %d, не предложено %d, задевает больше 0,8: %d, худшее %.1f, заслонено %d сцен, %.1f с%s", level, w[3], many, no, bad, worst, hid, hides, string.sub(told, 1, 900)))
	end
end
print("ступень: до лестницы уступа сцене", ledge, "камере", lens)
print("ступень: гулял зверь из упряжки, проверок", walks, "ближе всего к сцене", near)
return done()
