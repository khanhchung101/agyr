#!/usr/bin/env bash
# Independent core test section.
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$TEST_DIR/lib.sh"

echo "== list: Claude quota without Argon"
setup
out="$("$ACCT" list -w 2>&1)"; rc=$?
eq "list -w: exit 0" "0" "$rc"
has "list -w: CLAUDE 5H column appears" "CLAUDE 5H" "$out"
has "list -w: CLAUDE WEEK column appears" "CLAUDE WEEK" "$out"
for name in acc1 acc2 acc3; do
  eq "list -w: $name shows both Claude percentages" "2" "$(grep " $name " <<<"$out" | grep -oF '100%' | wc -l | tr -d ' ')"
done

out="$("$ACCT" list)"
hasnt "list: Claude columns are opt-in" "CLAUDE" "$out"
eq "list: both Claude limits are cached without Argon" "100 100" "$(jq -r '.quota.acc1 | [.c5, .cw] | join(" ")' "$AGY_HOME/accounts/state.json")"
calls="$(lines)"
cached="$("$ACCT" list -c -w)"
has "list -c -w: shows cached Claude quota" "CLAUDE WEEK" "$cached"
eq "list -cw: same as list -c -w" "$cached" "$("$ACCT" list -cw)"
eq "ls --wide -c: same as list -c -w" "$cached" "$("$ACCT" ls --wide -c)"
eq "list -c --claude: still includes Claude" "$cached" "$("$ACCT" list -c --claude)"
eq "list -cw --claude: same as list -cw" "$cached" "$("$ACCT" list -cw --claude)"
eq "cached commands: no agy calls" "$calls" "$(lines)"

# An epoch-zero reset is agy's placeholder when Claude has no scheduled reset.
FAKE_CLAUDE_5H_RESET="1970-01-01T00:00:00Z" "$ACCT" list >/dev/null
for width in 200 120; do
  out="$(AGYR_RESPONSIVE=1 AGYR_COLUMNS="$width" "$ACCT" list -cw)"
  cell="$(awk -F '│' '$2 ~ / acc1 / {gsub(/^ +| +$/, "", $5); print $5}' <<<"$out")"
  eq "list -cw ($width cols): Claude 5H percent with no reset time" "100%" "$cell"
done
out="$(AGYR_RESPONSIVE=1 AGYR_COLUMNS=50 "$ACCT" list -cw)"
cell="$(sed -n 's/^ *CLAUDE 5H *//p' <<<"$out" | head -n 1)"
eq "list -cw (50 cols): Claude 5H percent with no reset time" "100%" "$cell"

FAKE_CLAUDE_5H_RESET="1970-01-02T00:00:00Z" "$ACCT" list >/dev/null
out="$("$ACCT" list -cw)"
cell="$(awk -F '│' '$2 ~ / acc1 / {gsub(/^ +| +$/, "", $5); print $5}' <<<"$out")"
eq "list -cw: Claude 5H with an expired reset stays blank" "-" "$cell"

exit 0
