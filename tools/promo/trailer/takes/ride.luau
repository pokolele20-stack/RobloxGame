-- Зверь пустоты везёт сани по снежному миру, король йети гонится сзади: конец ролика «Кто внутри».
setup({ "void_tarasque:normal:9000" }, "sled_comet")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v = 30, 66
place(1, 1250)
wipe(1230, 1900) TV.fill(1230, 1900)
run(3, 60, false, bare)
run(4, HZ, true, bare)
return tapeOut()
