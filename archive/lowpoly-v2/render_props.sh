#!/usr/bin/env bash
# FBX, описание и рендер всех (или названных) моделей: по одной на процесс, два процесса сразу.
cd "$(dirname "$0")/../.."
ids=("$@"); [ $# -gt 0 ] || mapfile -t ids < <(python3 -c 'import sys;sys.path.insert(0,"tools/models");from props_spec import M;print("\n".join(M))')
printf '%s\n' "${ids[@]}" | xargs -P2 -I{} sh -c 'python3 -I tools/models/props_blend.py {} 2>&1 | grep -E "^MODEL|Error|error" || echo "FAIL {}"'
