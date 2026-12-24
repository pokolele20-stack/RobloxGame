--!strict
-- Появления всех зверей: собирает файлы групп из acts. Новый зверь без записи не появится. Как ставить появление, написано в docs/hatch.md.
local ActKit = require(script.Parent.ActKit)
local acts = script.Parent.acts
local all: { [string]: ActKit.Act } = {}
for _, group in { require(acts.snow), require(acts.crystal), require(acts.candy), require(acts.shroom), require(acts.rare) } :: { { [string]: ActKit.Act } } do
	for id, act in group do
		all[id] = act
	end
end
return all
