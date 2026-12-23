-- Картинки предметов для интерфейса: shoot.sh pics -> out/ui/<имя>.png
local view = Ui.screen("P", 1)
for _, id in { "coin", "egg_snow" } do local f = Ui.box(view, UDim2.new(), UDim2.fromOffset(256, 256)) f.Name = id mod("PetIcon").thing(f, id, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)) end
shot("pics", "gui")
return done()
