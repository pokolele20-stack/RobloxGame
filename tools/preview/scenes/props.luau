-- Все предметы набора вблизи, без зверей: shoot.sh props:1 … props:8 миры, props:9 лагерь, props:10 яйца и мелочи.
local Rig = mod("Rig")
local Zones = require(Shared.Zones)
local n = tonumber("--ARG") or 1
local ids = {}
if n <= 8 then
	for _, k in { "a", "b", "c", "side", "side2", "bit1", "bit2", "o1", "o2", "r", "s", "gate", "big" } do table.insert(ids, Zones.list[n].id .. "_" .. k) end
elseif n == 9 then
	ids = { "board", "cabin", "lodge", "campfire", "cave", "fence", "garage", "lantern", "podium", "sign", "stall", "start_gate", "mount_a", "mount_b", "mill_1", "mill_2", "mill_3", "mill_4" }
else
	ids = { "egg_snow", "egg_pine", "egg_crystal", "egg_desert", "egg_candy", "egg_lava", "egg_shroom", "egg_space", "egg_yeti", "nest", "coin", "chest", "potion_speed", "potion_coins", "potion_luck", "treat", "tuft", "boost", "ramp", "flag", "flag_gold", "pine_arch" }
end
env.view = Vector2.new(640, 480)
World.zone(math.min(n, 8)) for _ = 1, 90 do World.update(1 / 30) end
Lighting.ClockTime = 14
local cam = WS.CurrentCamera
cam.FieldOfView = 40
for i, id in ids do
	if not Rig.exists(id) then continue end
	local base = CFrame.new(i * 900, 0, 0)
	local floor = Instance.new("Part") floor.Size = Vector3.new(700, 1, 700) floor.Anchored = true floor.CFrame = base * CFrame.new(0, -0.5, 0) floor.Color = Zones.list[math.min(n, 8)].side floor.Parent = Rig.root
	local m = Rig.static(id, nil, base, nil, Rig.root)
	local box, size = m:GetBoundingBox()
	local r = math.max(size.Y, size.X * 0.75, size.Z * 0.75)
	local from = if string.find(id, "_side") then Vector3.new(1, 0.45, -0.5) else Vector3.new(-0.75, 0.42, -1) -- вал снимаем с дороги, а не с тыла
	cam.CFrame = CFrame.lookAt(box.Position + from.Unit * r * 1.75, box.Position)
	shot(id, "3d")
end
return done()
