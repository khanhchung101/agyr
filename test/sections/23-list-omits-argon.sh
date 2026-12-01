#!/usr/bin/env bash
# Independent core test section.
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$TEST_DIR/lib.sh"

echo "== list: omit Argon even when reported or cached"
setup
out="$(FAKE_ARGON_TOKENS=tok-acc2 FAKE_ARGON_5H=1 "$ACCT" list 2>&1)"
hasnt "list: no Argon columns despite reported 5-hour and weekly limits" "ARGON" "$out"
eq "list: Gemini quota is still recorded" "70" "$(jq -r '.quota.acc2.g5' "$AGY_HOME/accounts/state.json")"
hasnt "list -cw: no cached Argon columns" "ARGON" "$("$ACCT" list -cw)"

exit 0
