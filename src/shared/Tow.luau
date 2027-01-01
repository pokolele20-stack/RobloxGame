--!strict
-- Третий едет на ватрушке, привязанной к саням. Он собирает монеты, которые сани пропустили: себе в долю и каюру в силу рывка. Подробно в docs/dive.md.
local Hills = require(script.Parent.Hills)
local Track = require(script.Parent.Track)

local Tow = {}
Tow.GAP = 21 -- столько от саней до ватрушки, когда верёвка натянута
Tow.SIDE = 13 -- столько вбок от саней, когда хранитель близко и ватрушка прижимается к ним
Tow.EGG = -5.5 -- настолько вбок от саней едет, пока у третьего яйцо
Tow.ROPE = 22 -- дальше вбок от саней верёвка не пускает
Tow.GRAB = 7 -- с такого расстояния вбок берёт монету
Tow.SHARE = 4 -- столько монет стоят одного попадания снежком: от этого доля третьего
Tow.PUSH = 10 -- за столько монет каюру прибавляют рывка
Tow.BACK, Tow.FRONT = 240, 25 -- где может лежать монета от серверных саней: у третьего всё приходит с опозданием
Tow.WAIT = 8 -- столько ждём, пока третий загрузит дорогу. Дольше: едут вдвоём
Tow.ASK = 8 -- столько первый ждёт ответа второго
-- Подсечка: ватрушка проносит верёвку перед лапами хранителя. Заряд копится теми же монетами. Подробно в docs/third.md.
Tow.NEED, Tow.SPARE = 12, 3 -- столько монет на заряд и столько зарядов в запасе
Tow.SEEN = 58 -- ближе этого кнопка видна
Tow.FROM, Tow.TO = 8, 50 -- при таком отставании верёвка ловит лапы: раньше он успевает перешагнуть, позже уже схватился за сани
Tow.COOL = 3 -- столько до следующей
-- Можно ли сейчас: у хранителя и саней нет другого дела.
function Tow.open(s: any): boolean
	return not (s.foe or s.giant or s.egg3 or s.swap or s.air or s.caught or s.done or s.quit or s.intro or s.race) and s.held <= 0 and Hills.over(s.d - 60, s.d + 160) == nil and Track.turnOver(s.seed, s.d - 60, s.d + 160) == nil
end
function Tow.catches(lead: number): boolean
	return lead > Tow.FROM and lead < Tow.TO
end
return Tow
