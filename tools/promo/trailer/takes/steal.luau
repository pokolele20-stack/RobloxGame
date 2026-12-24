-- Погоня за вором яиц (steal.mjs): один зайчик в упряжке, йети бежит следом. Седока и груз ставит сцена.
setup({ "frost_jerboa:normal:900" }, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v, hold.side = 22, 58, 1
place(1, 1250)
wipe(1300, 2100)
run(3.5, 60, false, bare)
run(8, HZ, true, bare)
return tapeOut()
