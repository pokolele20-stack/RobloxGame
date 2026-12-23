#!/usr/bin/env bash
# Клиент тренировки против сервера тренировки в настоящем Roblox. Нужен опубликованный билд (RBX_VERSION=<номер> для черновика). Идёт около четырёх минут.
cd "$(dirname "$0")/../.."
python3 -I - <<'PY'
import pathlib
server = pathlib.Path('tools/test/server.luau').read_text().split('local r = call("Run.Start")')[0]
pathlib.Path('out/drillplay.luau').write_text(pathlib.Path('tools/preview/head.luau').read_text() + 'do end\n' + server + pathlib.Path('tools/test/drillplay.luau').read_text())
PY
bash tools/roblox/run_luau.sh out/drillplay.luau | python3 -c "
import sys
print(sys.stdin.read().replace('\\\\n','\n'))"
