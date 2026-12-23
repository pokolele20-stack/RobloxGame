--!strict
-- Картинка зверя, яйца или вещи для окон: наклейка с белым кантом.
local Ui = require(script.Parent.Ui)

local PetIcon = {}

-- unknown: ещё не виденный зверь, виден только силуэт.
function PetIcon.pet(parent: Instance, species: string, mutation: string, pos: UDim2, size: UDim2, unknown: boolean?): ImageLabel
	local view = Ui.sticker(parent, `{species}.{mutation}`, pos, size)
	view.Name = "Pet"
	if unknown then
		view.ImageColor3 = Ui.INK
	end
	return view
end

-- Яйцо, сани или другой предмет.
function PetIcon.thing(parent: Instance, id: string, pos: UDim2, size: UDim2): ImageLabel
	return Ui.sticker(parent, id, pos, size)
end

-- Предмет из сумки или монеты. px: сторона квадрата.
function PetIcon.item(parent: Instance, id: string, pos: UDim2, px: number)
	Ui.sticker(parent, if id == "coins" then "coin" else id, pos, UDim2.fromOffset(px, px))
end

return PetIcon
