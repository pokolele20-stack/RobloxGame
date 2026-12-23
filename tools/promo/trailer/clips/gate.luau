-- Старт: йети перелетает ворота, сани уходят, упряжка обходит первый камень.
setup({ "inferno_dragon:normal:16", "sun_lion:gold:13", "storm_wolf:normal:16" }, "sled_husky")
Camp.build()
RunView.begin(true, 1, State.data.stats)
roll(5.6, true)
return tapeOut()
