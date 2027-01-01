--!nonstrict
-- Ест из миски у входа: подшагивает, пока морда не окажется над ней, приседает, если шеи не хватает, и жуёт у самого края.
-- Посреди еды поднимает голову и облизывается. Годится любому виду, у которого в Points есть точка морды.
local Shared = game:GetService("ReplicatedStorage").Shared
local Yard = require(Shared.Yard)
local Kit = require(script.Parent.Kit)
local V3, CF = Vector3.new, CFrame.new
local sin, max, min, clamp, abs, sqrt = math.sin, math.max, math.min, math.clamp, math.abs, math.sqrt
local FOOD, EDGE = 1.15, 1.15 -- высота корма и полширины миски
-- Кому шеи не хватает: на сколько studs ниже присесть (замерено: tools/lab, двор 14 с этим видом).
local DEEP: { [string]: number } = { spirit_stag = 1.3, moon_moth = 1.6, crystal_dragon = 1, frost_jerboa = 0.4, ember_tarsier = 0.5, candy_kraken = 0.6, sun_lion = 0.4, shroom_armadillo = 0.3 }
local HORN: { [string]: boolean } = { shatter_bull = true, prism_ceratops = true } -- рога впереди морды: ест с ближнего края, иначе они над гнёздами у дороги
-- Кобра ест со сложенным капюшоном: иначе на опущенной шее он накрывает голову зонтом. Куда лепесток смотрит в покое (правый).
local HOOD: { [string]: Vector3 } = {
	HoodA = V3(0.467, 0.877, -0.118), HoodB = V3(0.809, 0.573, -0.13), HoodC = V3(0.972, 0.147, -0.182), HoodD = V3(0.917, -0.304, -0.258), HoodE = V3(0.649, -0.67, -0.36),
	VeilA = V3(0.396, 0.918, -0.014), VeilB = V3(0.727, 0.685, -0.039), VeilC = V3(0.937, 0.339, -0.087), VeilD = V3(0.985, -0.08, -0.152), VeilE = V3(0.837, -0.495, -0.233),
}
local NAPE = V3(0.4, -0.9, 0.05).Unit -- вдоль загривка к спине
local BITE = 11 -- радиан в секунду жуёт

return function(info: any): any
	info.dish = CF(Yard.BOWL)
	local k = Kit.new(info)
	k.floor = k.flat
	local point = if k:has("trunk") then "trunk" elseif k:has("chin") then "chin" else "nose"
	local list = k:chain(point)
	if not k:has(point) or #list == 0 or k.s == "star_anomalocaris" then
		return nil
	end
	local c = k:at(0, 0, 0)
	local goal = V3(c.X, FOOD + 0.1, c.Z + (if HORN[k.s] then 1 else 0.25) * EDGE)
	local tip = k:tip(point)
	local root = k.rig.nodes[k.rig.index[list[#list]]].home
	local long = (tip - root).Magnitude
	-- Насколько опустить плечи, чтобы опущенная шея доставала, и куда при этом встать. Крупный приседает всегда.
	local low = clamp(root.Y - goal.Y - 0.86 * long, if k.h > 8 and not k.air and #k.legs > 2 then 0.17 * k.len else 0, if k.air then k:room() else 0.34 * k.len)
	low = min(low + (DEEP[k.s] or 0), if k.air then max(low, k:room()) else 0.42 * k.len)
	local dy = root.Y - low - goal.Y
	local flat = sqrt(max((0.35 * long) ^ 2, (0.92 * long) ^ 2 - dy * dy))
	local z = clamp(goal.Z - root.Z + flat, -4.5, 1.5)
	if not k.air and #k.legs > 0 then
		z = max(z, c.Z + EDGE + 0.5 - k.foot.toe) -- лапы остаются перед миской
	end
	local t = k:notice(true)
	k:look(0, "thing", 0.9)
	if abs(z) > 0.15 then
		t = k:go(t - 0.2, 0, z, 0, 0.8)
	end
	local stop = k.long - max(1.3, abs(z) / (k.body.speed * 0.6) * 1.25 + 0.5)
	local a = t + 0.55
	if stop - a < 1 then
		return nil
	end
	local mid = a + 0.52 * (stop - a)
	local rest = if stop - a > 2.4 then 0.55 else 0 -- посреди еды поднимает голову, жуёт и облизывается
	local function raised(now: number): number
		return if rest > 0 then Kit.hill(now, mid - rest, mid - 0.2, mid + 0.2, mid + rest) else 0
	end
	local function bite(now: number): number
		return 0.5 - 0.5 * math.cos((now - a) * BITE)
	end
	k:touch(point, a - 0.7, a, stop, stop + 0.5, function(now: number)
		local up = raised(now)
		return goal + V3(0.3 * sin((now - a) * 2.3), 0.3 * bite(now) * (1 - up) + 0.3 * k.h * up, 0.12 * sin((now - a) * 3.1) + 0.06 * k.h * up)
	end, if (DEEP[k.s] or 0) >= 1 then 1.9 else 1.2)
	k:curve(a - 0.1, stop + 0.1, "jaw", function(now: number)
		return -0.3 * bite(now) * (1 - 0.6 * raised(now)) * clamp(min((now - a + 0.1) / 0.2, (stop + 0.1 - now) / 0.2), 0, 1)
	end)
	for at = a + 0.25, stop, 2 * 6.283 / BITE do
		if raised(at) < 0.3 then
			k:cue(at, "chomp", 0.6)
		end
	end
	if rest > 0 then
		k:pose(mid - rest, mid - 0.2, mid + 0.2, mid + rest, { look = 0.3 * k.dir, ears = 0.3 })
	end
	if low > 0.05 then
		k:pose(t, a, stop, stop + 0.5, { lift = -low / k.h, pitch = if (DEEP[k.s] or 0) >= 1 then -0.16 else 0 })
	end
	if k.s == "hoop_cobra" then
		local turns: { [string]: Vector3 } = {}
		for name, rest in HOOD do
			for side, x in { L = -1, R = 1 } :: { [string]: number } do
				local from, to = rest.Unit * V3(x, 1, 1), NAPE * V3(x, 1, 1)
				turns[name .. side] = from:Cross(to).Unit * math.acos(clamp(from:Dot(to), -1, 1))
			end
		end
		k:raw(function(now: number, out: { [string]: Vector3 })
			local shut = Kit.hill(now, t - 0.3, a, stop, stop + 0.6)
			if shut > 0.001 then
				for name, turn in turns do
					out[name] = V3(CFrame.fromAxisAngle(turn.Unit, turn.Magnitude * shut):ToEulerAnglesYXZ())
				end
			end
		end)
	end
	k:look(t, "", 0)
	k:move("yard_wag", a + 0.3, stop - a - 0.3, 0.45)
	k:finish(stop + 0.35)
	return k:done()
end
