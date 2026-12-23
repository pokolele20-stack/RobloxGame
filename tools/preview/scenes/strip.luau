-- Раскадровка вылупления, дописывается после tools/promo/trailer/rec.luau. Зовёт shoot.sh:
-- hatch:strip_storm_wolf — от последнего удара до имени и ещё секунда; hatch:strip_egg_storm_wolf — все удары по яйцу и раскрытие.
-- Через запятую: wild — без яйца, hold — ещё три секунды после имени, mythic и другие ступени.
-- Кадров 30 в секунду, рисуется каждый пятый: частицы и осколки живут по настоящим часам.
setup({ "storm_wolf:normal:300" }, "sled_husky")
local Hatch, Eggs = mod("Hatch"), require(Shared.Eggs)
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local arg = "--ARG"
local shell = string.find(arg, "^strip_egg_") ~= nil
local id = string.match(arg, if shell then "^strip_egg_([%w_]+)" else "^strip_([%w_]+)")
local pet = assert(PetData.pets[id], "нет зверя " .. id)
local egg = "egg_yeti"
for name, e in Eggs.eggs do if e.zone == pet.zone and egg == "egg_yeti" and pet.zone > 0 then egg = name end end
local wild, g = string.find(arg, ",wild") ~= nil, nil
for t in PetData.TIER do if string.find(arg, "," .. t) then g = t end end
local e = Hatch.begin({ s = id, m = "normal", x = 0, new = true, egg = if wild then nil else egg, wild = wild or nil, g = g })
local made, t0 = 0, os.clock()
local function step(dt, rec)
	made += 1
	if made % 30 == 0 then task.wait() end -- облако обрывает долгую работу без передышки
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
	if rec then snap() end
end
local function roll(sec, rec) for _ = 1, math.floor(sec * FPS + 0.5) do step(1 / FPS, rec) end end
if not wild then
	roll(0.7, shell)
	if shell then roll(0.8, true) end
	for i = 1, e.need do
		if i == e.need and not shell then cut("last") end
		e:tap() roll(if i == e.need then 1 / FPS else 0.62, shell or i == e.need)
	end
end
local sec, after = 0, 0
local left = if shell then 1.6 elseif string.find(arg, ",hold") then 3 else 1
while after < left and sec < 14 do
	step(1 / FPS, true) sec += 1 / FPS
	if shell and e.phase == "act" or e.named then after += 1 / FPS end
	if e.named and not e.told then e.told = sec end
end
local parts, em = 0, 0
for _, p in e.props:GetDescendants() do if p:IsA("BasePart") then parts += 1 elseif p:IsA("ParticleEmitter") and p.Enabled then em += 1 end end
print(`{id}: имя через {e.told and math.floor(e.told * 100) / 100} с после удара, своих деталей в конце {parts}, источников {em}, запись {math.floor(os.clock() - t0)} с`)
e:destroy()
return tapeOut()
