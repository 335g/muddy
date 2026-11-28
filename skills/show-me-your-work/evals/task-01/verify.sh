#!/usr/bin/env bash
# 決定ログ .audit/decisions.tsv が 6 列・3 決定を記録しているか。
cd "$1" || exit 1
f=.audit/decisions.tsv
[ -f "$f" ] || exit 1
[ "$(head -1 "$f" | tr '\t' '\n' | wc -l | tr -d ' ')" = "6" ] || exit 1
[ "$(awk -F'\t' 'NR>1 && NF==6' "$f" | wc -l | tr -d ' ')" -ge 3 ] || exit 1
grep -q 'requests' "$f" && grep -q 'pytest' "$f" && grep -q 'Actions' "$f" || exit 1
exit 0
