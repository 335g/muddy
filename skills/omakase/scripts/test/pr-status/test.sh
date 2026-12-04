#!/usr/bin/env bash
# pr-status.sh の層1。fixture を入力に、判定と終了コードを突き合わせる。
#   fixture は実出力（raw-merged.json）と同じ形から作り、状態の値だけを変えている。
#   単体で走らせる: bash skills/omakase/scripts/test/pr-status/test.sh
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$DIR/../../pr-status.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fail=0
pass=0
check() { # <name> <expected-line> <expected-exit> <fixture-or-file>
  local name="$1" want="$2" want_code="$3" input="$4" got got_code
  got=$(bash "$SCRIPT" --from-json "$input" 2>/dev/null | head -1)
  got_code=$?
  if [ "$got" = "$want" ] && [ "$got_code" = "$want_code" ]; then
    pass=$((pass + 1)); printf 'ok   %s\n' "$name"
  else
    fail=$((fail + 1)); printf 'FAIL %s: got "%s" (exit %s), want "%s" (exit %s)\n' "$name" "$got" "$got_code" "$want" "$want_code"
  fi
}

# fixture を 1 フィールドだけ差し替える。jq は使わない（前提を増やさない）。
variant() { # <base> <key> <value> <out>
  python3 - "$1" "$2" "$3" "$4" <<'PY'
import json, sys
base, key, value, out = sys.argv[1:5]
data = json.load(open(base))
data[key] = json.loads(value) if value in ("true", "false", "null") else value
json.dump(data, open(out, "w"), indent=2, ensure_ascii=False)
PY
}

check "ready"                   "READY"                  0 "$DIR/ready.json"
check "waiting-checks-running"  "WAITING checks-running" 1 "$DIR/waiting-checks-running.json"
check "blocked-checks-failed"   "BLOCKED checks-failed"  2 "$DIR/blocked-checks-failed.json"
check "merged"                  "DONE merged"            0 "$DIR/raw-merged.json"

variant "$DIR/ready.json" isDraft true "$TMP/draft.json"
check "blocked-draft"           "BLOCKED draft"          2 "$TMP/draft.json"

variant "$DIR/ready.json" mergeable CONFLICTING "$TMP/conflict.json"
check "blocked-conflict"        "BLOCKED conflict"       2 "$TMP/conflict.json"

variant "$DIR/ready.json" mergeStateStatus BEHIND "$TMP/behind.json"
check "blocked-stale-base"      "BLOCKED stale-base"     2 "$TMP/behind.json"

variant "$DIR/ready.json" reviewDecision CHANGES_REQUESTED "$TMP/changes.json"
check "blocked-review-threads"  "BLOCKED review-threads" 2 "$TMP/changes.json"

variant "$DIR/ready.json" reviewDecision REVIEW_REQUIRED "$TMP/review.json"
check "waiting-review-required" "WAITING review-required" 1 "$TMP/review.json"

variant "$DIR/ready.json" mergeStateStatus BLOCKED "$TMP/queue.json"
check "waiting-merge-queue"     "WAITING merge-queue"    1 "$TMP/queue.json"

variant "$DIR/ready.json" mergeable UNKNOWN "$TMP/unknown.json"
check "blocked-unknown"         "BLOCKED unknown"        2 "$TMP/unknown.json"

variant "$DIR/ready.json" state CLOSED "$TMP/closed.json"
check "closed"                  "DONE closed"            0 "$TMP/closed.json"

# 判定に要る項目が欠けた出力は unknown に落ちる（gh の版差・gt の未検証形式の受け皿）。
python3 - "$DIR/ready.json" "$TMP/nokey.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
del data["mergeStateStatus"]
json.dump(data, open(sys.argv[2], "w"))
PY
check "missing-key"             "BLOCKED unknown"        2 "$TMP/nokey.json"

# --json は 1 行の JSON を返す。
json_line=$(bash "$SCRIPT" --from-json "$DIR/ready.json" --json 2>/dev/null | head -1)
if printf '%s' "$json_line" | python3 -c 'import json,sys; d=json.load(sys.stdin); sys.exit(0 if d["verdict"]=="READY" else 1)' 2>/dev/null; then
  pass=$((pass + 1)); printf 'ok   json-output\n'
else
  fail=$((fail + 1)); printf 'FAIL json-output: %s\n' "$json_line"
fi

# 判定の優先順: 衝突 > レビュー > CI。両方あるとき衝突が勝つ。
variant "$DIR/blocked-checks-failed.json" mergeable CONFLICTING "$TMP/both.json"
check "conflict-wins-over-ci"   "BLOCKED conflict"       2 "$TMP/both.json"

printf '\nRESULT: %s (%s/%s)\n' "$([ "$fail" -eq 0 ] && echo PASS || echo FAIL)" "$pass" "$((pass + fail))"
[ "$fail" -eq 0 ]
