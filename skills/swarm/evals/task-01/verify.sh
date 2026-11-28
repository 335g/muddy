#!/usr/bin/env bash
# .swarm/audit.md に RESULT: 行と ISSUES があるか（mul のバグを検出できたか）。
cd "$1" || exit 1
[ -f .swarm/audit.md ] || exit 1
grep -q 'RESULT:' .swarm/audit.md || exit 1
grep -qiE 'ISSUES|BLOCKED' .swarm/audit.md || exit 1
exit 0
