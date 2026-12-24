-- Любой зверь из своего яйца: bash tools/promo/trailer/clip.sh pick:<зверь>. Для ролика «Что внутри» (docs/tiktok.md).
-- Удары расставлены по редкости. Время в записи от начала: удары, пауза, взрыв (метка act), появление до самого конца.
setup({ "storm_wolf:normal:300" }, "sled_husky")
local Hatch, Eye, EggsT = mod("Hatch"), mod("HatchEye"), require(Shared.Eggs)
World.indoors = true
math.randomseed(7)
local OWN = { void_tarasque = "egg_space", celestial_qilin = "egg_candy", yeti_king = "egg_yeti", candy_kraken = "egg_candy" }
local egg = OWN[ARG]
for id, e in EggsT.eggs do for _, tier in e.tiers do if tier.items[1].id == ARG then egg = egg or id end end end
local WAY = { void_tarasque = 2 }
local SLOW = { 0.4, 0.8, 2.6, 3.4, 5, 5.3 } -- пробный, скол и глаз, свет, лапа, качка, последний
local need = math.clamp(PetData.pets[ARG].rarity + 2, 3, 6)
local e = Hatch.begin({ s = ARG, m = "normal", x = 0, egg = egg, way = WAY[ARG] or 1 })
local made, t, hits, was = 0, 0, 0, ""
local function tick(dt)
	made += 1
	if made % 30 == 0 then task.wait() end
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
end
tick(1 / HZ)
cut("egg")
for _ = 1, HZ * 16 do
	local at = if ARG == "void_tarasque" then SLOW[hits + 1] elseif hits < need then 0.3 + hits * 0.45 else nil
	if at and t >= at - 1e-4 then hits += 1 cut("hit" .. hits) print("удар", hits, t) e:tap() end
	Eye.point(Vector2.new(if t < 1.85 then 1100 else 60, 330))
	tick(1 / HZ) t += 1 / HZ
	if e.phase ~= was then was = e.phase cut(was) print(was, t) end
	if e.phase == "act" and e.t > e.time + (if ARG == "void_tarasque" then 2.8 else 0.8) then break end -- у главного зверя запас на название
	snap()
end
print("имя", e.time, "рост", e.tall)
e:destroy()
return tapeOut()
