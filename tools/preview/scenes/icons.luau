-- Все звери в ячейках окна: рамка, поза, палитра.
local PetIcon, Ui = mod("PetIcon"), mod("Ui")
env.view = Vector2.new(1500, 940)
local screen = Ui.screen("Icons", 1)
for i, id in PetData.order do
	local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
	local card = Ui.panel(screen, UDim2.fromOffset(4 + col * 134, 4 + row * 134), UDim2.fromOffset(128, 128), { PetData.RARITY[PetData.pets[id].rarity].color, PetData.RARITY[PetData.pets[id].rarity].color }, { radius = 16 })
	PetIcon.pet(card, id, "normal", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(124, 124))
end
shot("icons", "gui")
return done()
