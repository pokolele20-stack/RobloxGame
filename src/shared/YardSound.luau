--!strict
-- Звуки вещей двора: живые записи из библиотеки Roblox, у каждой свой номер. Играет Sound.thing, качает Sound.ready, только когда вещь встала во двор.
-- id: номер записи; at: какие куски играть, секунды (несколько: по очереди вразнобой); vol: выровнено на слух, при силе 1 все одинаково громкие; pitch: высоты на выбор;
-- fade: за сколько секунд до конца куска гаснет, обычно 0,06. Срезы стоят в тишине, поэтому не щёлкают.
export type Take = { id: number, vol: number, pitch: { number }, fade: number?, at: { { number } } }

local YardSound = {}

YardSound.play = {
	snowball = { id = 9119316823, vol = 1.67, pitch = { 0.9, 1, 1.12 }, at = { { 0.867, 1.209 } } }, -- снежный ком: плотный удар по снегу: Snow Impact Big Hits Semi- Deep 2
	flop = { id = 9113479898, vol = 0.47, pitch = { 0.9, 1, 1.1 }, at = { { 0.064, 0.359 } } }, -- мягкая посадка в снег: Body Falls In Snow 2
	kick = { id = 9125965330, vol = 0.91, pitch = { 1, 1.12, 1.25 }, at = { { 0.399, 1.431 } } }, -- снег отброшен лапой: Snow Impact Big Hits Semi- Deep Stomping Jum
	dig = { id = 9119314671, vol = 2.69, pitch = { 0.95, 1.05, 1.18 }, at = { { 2.037, 3.247 } } }, -- копает снег: Snow Burst Creatures Head Pops Out Of Pile 2
	drift = { id = 9119314500, vol = 1.6, pitch = { 0.9, 1, 1.12 }, at = { { 0.247, 0.934 } } }, -- плюх в сугроб: Snow Burst Creatures Head Pops Out Of Pile 1
	skid = { id = 9119317431, vol = 0.81, pitch = { 0.8, 0.9, 1 }, at = { { 0.101, 0.6 } } }, -- юз по снегу: Snow Scrape Multiple Short Slides Crispy 9
	glide = { id = 9114868722, vol = 4.36, pitch = { 0.85, 0.95, 1.08 }, at = { { 4.998, 5.654 } } }, -- скользит по льду: Ice Skates 1
	drum = { id = 9113343298, vol = 1.1, pitch = { 0.94, 1, 1.07 }, at = { { 4.298, 4.688 }, { 5.179, 5.566 }, { 5.646, 6.046 } } }, -- большой барабан: Bass Drum Various Hits 2
	gong = { id = 9114630316, vol = 0.85, pitch = { 0.97, 1, 1.03 }, fade = 1.6, at = { { 0, 3.197 } } }, -- гонг, хвост 3 с: Gong Hit Resonant Trail 1
	piano = { id = 9120219148, vol = 2.9, pitch = { 1 }, at = { { 2.054, 2.721 }, { 4.89, 5.579 }, { 5.606, 6.124 }, { 6.199, 6.796 }, { 6.931, 7.422 } } }, -- пианино: пять нот: Toy Piano Multiple Keys Ascending 1
	ball = { id = 9113380306, vol = 0.63, pitch = { 0.9, 1, 1.1 }, at = { { 0, 0.203 } } }, -- мяч: Beach Ball 13
	tunnel = { id = 9118736388, vol = 1.91, pitch = { 0.92, 1, 1.1 }, at = { { 0.34, 0.597 } } }, -- труба: мягкий хлопок: Rubber Raft Slapping Punching 4
	knit = { id = 9113838783, vol = 9.51, pitch = { 0.9, 1, 1.12 }, at = { { 0.05, 0.772 } } }, -- вязка тянется: Cloth Stretch 9
	box = { id = 9113720101, vol = 0.81, pitch = { 0.92, 1, 1.1 }, at = { { 0, 0.204 } } }, -- картонная коробка: Cardboard Box 8
	wood = { id = 9120883046, vol = 1.29, pitch = { 0.92, 1, 1.1 }, at = { { 0, 0.402 } } }, -- стук по дереву: Wood Hit Boards Hit Wooden Fence 13
	tap = { id = 9125575980, vol = 3.17, pitch = { 0.92, 1.05, 1.2 }, at = { { 0.107, 0.296 } } }, -- коготь или копыто по твёрдому: Gavel Movement Set Down Drop Light Wood Boun
	scratch = { id = 9113597082, vol = 0.92, pitch = { 1.15, 1.3, 1.45 }, at = { { 0.001, 1.098 } } }, -- дерут когтями: Brush Scrub Rubbing On Wood Floor 1
	groan = { id = 9120881074, vol = 4.58, pitch = { 0.9, 1, 1.1 }, at = { { 1.328, 1.786 } } }, -- дерево скрипнуло: Wood Groan Creak Opening Wood Chest Coffin 5
	bowl = { id = 9125781711, vol = 1.42, pitch = { 0.9, 1, 1.12 }, at = { { 0.97, 1.31 } } }, -- миска звякнула: Pot Clank Hit Metal Pan Some Ring Handle Sto
	chew = { id = 9114826247, vol = 8.67, pitch = { 0.88, 1, 1.12 }, at = { { 2.116, 2.846 }, { 4.298, 5 } } }, -- чавканье: Horse Chew 2
	splash = { id = 9117948326, vol = 3.37, pitch = { 0.9, 1, 1.12 }, at = { { 0.066, 0.901 } } }, -- плеск: Puddle Stomps Small Water Splashes 20
	spout = { id = 9120585252, vol = 0.83, pitch = { 0.95, 1.05, 1.15 }, at = { { 0.122, 2.122 } } }, -- большой всплеск, фонтан: Water Splash Big Water Splash Dive In 1
	shower = { id = 9113374356, vol = 1.08, pitch = { 0.95, 1, 1.08 }, at = { { 20.296, 21.602 } } }, -- струя душа: Bathtub Water Turn On With Metal Squeak 1
	fish = { id = 9114447775, vol = 2.25, pitch = { 0.92, 1, 1.1 }, at = { { 0.334, 0.707 } } }, -- мокрая рыба: Fish Flop Gooshy 5
	tink = { id = 9114619050, vol = 2.85, pitch = { 0.94, 1, 1.12 }, fade = 0.5, at = { { 0.028, 1.898 } } }, -- лёд звенит: Glass Tinks 2
	oven = { id = 9117178291, vol = 1.12, pitch = { 0.92, 1, 1.08 }, at = { { 0.534, 0.884 } } }, -- дверца печки: Oven Door Open And Close 1
	bagel = { id = 9113534108, vol = 2.53, pitch = { 0.95, 1.08, 1.2 }, at = { { 0.322, 0.621 } } }, -- бублик упал: Body Pats Cloth Hits 24
	flame = { id = 9114463219, vol = 1.02, pitch = { 0.92, 1, 1.1 }, at = { { 0.183, 1.104 } } }, -- пламя вспыхнуло: Flame Licks 8
	fizz = { id = 9119165930, vol = 1.28, pitch = { 0.92, 1, 1.1 }, at = { { 0.009, 1.37 } } }, -- пламя погасло, шипит: Sizzle Short And Explosive Sear 7
	lamp = { id = 9120484192, vol = 1.5, pitch = { 0.94, 1, 1.08 }, at = { { 0.056, 0.202 } } }, -- фонарь щёлк: Wall Light Switch 2
	leaves = { id = 9114518070, vol = 0.8, pitch = { 0.92, 1, 1.1 }, at = { { 0.248, 1.722 } } }, -- сухие листья: Foliage Movement 2
	bush = { id = 9114518577, vol = 6.08, pitch = { 0.88, 1, 1.1 }, fade = 0.3, at = { { 0.346, 1.75 } } }, -- хвоя, ветки, солома: Foliage Rustle 2
	cloth = { id = 9113840530, vol = 4.7, pitch = { 0.95, 1.08, 1.2 }, at = { { 0.661, 1.843 } } }, -- ткань: ковёр, шатёр: Cloth Whooshes Pass Bys Light And Air Wind 1
	pillow = { id = 9117373366, vol = 0.49, pitch = { 0.9, 1, 1.1 }, at = { { 0.554, 0.836 } } }, -- пуф, лежанка: Pillow Blanket 1
	purr = { id = 9113984347, vol = 1.95, pitch = { 0.8, 0.87 }, at = { { 0.169, 1.3 } } }, -- сонное мурчание вместо храпа: Creature Purring 2
	huff = { id = 9113702967, vol = 6.16, pitch = { 0.75, 0.9, 1.05 }, at = { { 0.001, 0.501 } } }, -- выдох: чих, гриб: Candles Blow Out Airy Breath Exhale 1
	wings = { id = 9120770357, vol = 0.62, pitch = { 0.9, 1, 1.12 }, at = { { 1.847, 2.75 } } }, -- взмах крыльев: Wing Flaps 7
	snail = { id = 1838271536, vol = 0.43, pitch = { 1.016 }, fade = 0.12, at = { { 42.564, 50.368 } } }, -- патефон-улитка: Marching Clowns
} :: { [string]: Take }

-- Что звучит по имени из сцены (cue), когда зверь занят не этой вещью или у вещи нет своего.
YardSound.any = {
	thud = "flop", skid = "skid", toss = "kick", dig = "dig", gust = "wings", leaves = "leaves", chomp = "chew", spout = "spout", sneeze = "huff", peck = "snowball",
} :: { [string]: string }

-- voice: чем вещь звучит сама (встала, тронули пальцем). Остальное: своё вместо any.
YardSound.thing = {
	snowball = { voice = "snowball" },
	drum = { voice = "drum", thud = "drum", peck = "tap" },
	slide = { voice = "wood", thud = "wood", skid = "glide", peck = "tap", tok = "tap" },
	tunnel = { voice = "tunnel", creak = "knit", whoosh = "cloth", steam = "huff", snore = "purr" },
	box = { voice = "box", thud = "box", peck = "box", toss = "cloth" },
	post = { voice = "wood", peck = "scratch", thud = "wood" },
	piano = { voice = "piano", thud = "piano", peck = "piano" },
	nest = { voice = "bush", dig = "bush", peck = "bush", toss = "bush" },
	puff = { voice = "pillow", thud = "pillow", peck = "knit" },
	bowl = { voice = "bowl", peck = "bowl", spout = "splash" },
	pond = { voice = "splash", thud = "splash", skid = "splash", toss = "splash", dig = "splash", peck = "splash" },
	shower = { voice = "shower", spout = "shower", toss = "splash", peck = "tap" },
	stove = { voice = "oven", thud = "oven", peck = "oven", toss = "bagel" },
	lantern = { voice = "lamp", peck = "lamp" },
	fire = { voice = "flame", gust = "flame", toss = "fizz", spout = "fizz" },
	fir = { voice = "bush", leaves = "bush", peck = "scratch" },
	drift = { voice = "drift", thud = "drift" },
	fence = { voice = "wood", thud = "wood", peck = "tap" },
	carpet = { voice = "cloth", skid = "cloth", peck = "cloth", toss = "cloth" },
	slip = { voice = "glide", skid = "glide", peck = "tap" },
	den = { voice = "pillow", peck = "knit", creak = "knit", tok = "wood", snore = "purr" },
	snail = { voice = "tap", peck = "tap" },
	gong = { voice = "gong", peck = "tap" },
	puffer = { voice = "huff", gust = "huff", toss = "bush" },
	hoop = { voice = "knit", peck = "knit" },
	ball = { voice = "ball" },
	tent = { voice = "cloth", peck = "cloth", gust = "cloth", creak = "groan" },
	fish = { voice = "fish", peck = "fish", toss = "fish" },
	fountain = { voice = "tink", peck = "tink", spout = "splash", toss = "splash" },
	leaves = { voice = "leaves", thud = "leaves", toss = "leaves", dig = "leaves", peck = "leaves" },
	bush = { voice = "bush", leaves = "bush", peck = "bush", toss = "bush" },
	pup = { voice = "snowball" },
	arch = { voice = "snowball", thud = "flop" },
	tile = { voice = "tap", thud = "wood", peck = "tap" },
	bench = { voice = "groan", thud = "pillow", peck = "knit" },
	cactus = { voice = "knit", peck = "knit" },
} :: { [string]: { [string]: string } }

return YardSound
