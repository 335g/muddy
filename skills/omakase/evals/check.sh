#!/usr/bin/env bash
# omakase の層1。規約遵守（repro としてテストを実行したか）と成果物（修正）を検査する。
set -uo pipefail
source "$(dirname "$0")/../../../skills/omakase/scripts/check-lib.sh"

skill_checks() {
  local cwd="$1" reply="$2" task="$3" file="$4"
  local cmds; cmds=$(commands "$file")
  echo "$cmds" | grep -qE 'python|run\.sh|test' \
    && check ok "テストを実行した（repro）" \
    || check fail "テストを実行していない（repro が先のはず）"
}

check_lib_main "$@"
