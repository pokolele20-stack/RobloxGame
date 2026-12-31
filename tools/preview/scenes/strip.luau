-- Раскадровка вылупления, дописывается после tools/promo/trailer/rec.luau. Зовёт shoot.sh:
-- hatch:strip_storm_wolf — от последнего удара до имени и ещё секунда; hatch:strip_egg_storm_wolf — все удары по яйцу и раскрытие.
-- Через запятую: egg_space — другое яйцо и его мир; wild — без яйца, hold — ещё три секунды после имени, skip — нажали «Пропустить» в начале появления, mythic и другие ступени.
-- way2 — каким из трёх рисунков бьётся скорлупа (без него случайно), fast — удары без пауз.
-- Кадров 30 в секунду, рисуется каждый пятый: частицы и осколки живут по настоящим часам.
setup({ "storm_wolf:normal:300" }, "sled_husky")
local Eye = mod("HatchEye")
local Hatch, Eggs = mod("Hatch"), require(Shared.Eggs)
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local arg = "--ARG"
local shell = string.find(arg, "^strip_egg_") ~= nil
local id = string.match(arg, if shell then "^strip_egg_([%w_]+)" else "^strip_([%w_]+)")
local pet = assert(PetData.pets[id], "нет зверя " .. id)
local egg = "egg_yeti"
for name, e in Eggs.eggs do if e.zone == pet.zone and e.luck == 1 and egg == "egg_yeti" and pet.zone > 0 then egg = name end end
egg = string.match(arg, ",(egg_[%w_]+)") or egg -- ,egg_space: из другого яйца, мир сцены его
local wild, g = string.find(arg, ",wild") ~= nil, nil
for t in PetData.TIER do if string.find(arg, "," .. t) then g = t end end
local e = Hatch.begin({ s = id, m = if string.find(arg, ",radiant") then "radiant" else "normal", x = 0, new = true, egg = if wild then nil else egg, wild = wild or nil, g = g, way = tonumber(string.match(arg, ",way(%d)")) } :: any)
local made, t0 = 0, os.clock()
local peak = 0
local function count() -- пик за сцену: на телефон не больше 260 своих деталей
	local parts = 0
	for _, p in e.props:GetDescendants() do if p:IsA("BasePart") then parts += 1 end end
	peak = math.max(peak, parts)
end
local function step(dt, rec)
	made += 1
	if made % 30 == 0 then task.wait() end -- облако обрывает долгую работу без передышки
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
	if made % 3 == 0 then count() end
	if rec then snap() end
end
local function roll(sec, rec) for _ = 1, math.floor(sec * FPS + 0.5) do step(1 / FPS, rec) end end
if not wild then
	roll(0.7, shell)
	if shell then roll(0.8, true) end
	for i = 1, e.need do
		if i == e.need and not shell then cut("last") bursts = {} end -- залпы прошлых ударов в счёт не идут
		e:tap()
		-- На раскадровке яйца между ударами видно и ответ зверя, а палец ходит по экрану: глаз следит за ним.
		if shell and i < e.need and not string.find(arg, ",fast") then
			for k = 1, FPS * 1.4 do
				Eye.point(Vector2.new(640 + 420 * math.sin(k / 9 + i), 360 + 200 * math.cos(k / 9 + i)))
				step(1 / FPS, true)
			end
		else
			roll(if i == e.need then 1 / FPS elseif shell then 0.22 else 0.62, shell or i == e.need)
		end
	end
end
local sec, after = 0, 0
local left = if shell then 1.6 elseif string.find(arg, ",hold") then 3 else 1
while after < left and sec < 14 do
	step(1 / FPS, true) sec += 1 / FPS
	if e.phase == "act" and e.t > 0.7 and not e.named and string.find(arg, ",skip") then e:hurry() end
	if shell and e.phase == "act" or e.named then after += 1 / FPS end
	if e.named and not e.told then e.told = sec end
end
print(`{id}: имя через {e.told and math.floor(e.told * 100) / 100} с после удара, пик своих деталей {peak}, запись {math.floor(os.clock() - t0)} с`)
e:destroy()
return tapeOut()
