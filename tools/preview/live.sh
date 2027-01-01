#!/usr/bin/env bash
# Печатает вставку для записи в облаке: файл вида из рабочей папки вместо того, что лежит в черновике. Черновик выкладывать не надо, пока меняется один файл.
# LIVE=CandyKraken bash tools/preview/strip.sh … ; то же понимает tools/test/mountride.sh.
[ -n "${LIVE:-}" ] || exit 0
f="$(dirname "$0")/../../src/client/mounts/$LIVE.luau"
echo "do local new = (function() local script = Client.mounts.$LIVE"
cat "$f"
echo "end)() local old = require(Client.mounts.$LIVE) table.clear(old) for k, v in new :: any do old[k] = v end end"
