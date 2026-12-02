#!/usr/bin/env bash
# Independent core test section: TOTAL row summing quota across accounts and evaluating burn pace before reset.
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$TEST_DIR/lib.sh"

echo "== list TOTAL row and pace evaluation"

# 1. Default 3-account pool: 5H 60+70+80=210%/300% (30% used), WEEK 50+60+70=180%/300% (40% used)
# fake-agy sets r5 = now + 3600 (4h elapsed, 1h left) -> 90% burned in 4h -> proj 23% -> spare 187/300 = ~62% spare at reset
# rw = now + 259200 (4d elapsed, 3d left) -> 120% burned in 4d -> proj 90% -> spare 90/300 = ~30% spare at reset
setup
"$ACCT" list >/dev/null 2>&1
out="$("$ACCT" list -c)"
tot_row="$(grep 'TOTAL (3)' <<<"$out")"
has "total row present with measured account count" "TOTAL (3)" "$tot_row"
has "total GEMINI 5H shows 210%/300% (30% used)" "210%/300% (30% used)" "$tot_row"
has "total GEMINI WEEK shows 180%/300% (40% used)" "180%/300% (40% used)" "$tot_row"
has "total STATUS evaluates both 5H and WK spare at reset" "5H: ~62% left | WK: ~30% left (at reset)" "$tot_row"
has "Pace 5H line shows clear burn rate and verdict" "Pace 5H: 90%/300% (30%) used in 4h (~23%/h) -> ~187%/300% (~62%) left at reset in 1h (won't finish before reset)" "$out"
has "Pace WK line shows clear burn rate and verdict" "Pace WK: 120%/300% (40%) used in 4d (~30%/d) -> ~90%/300% (~30%) left at reset in 3d (won't finish before reset)" "$out"
has "separator printed right above TOTAL row" "├" "$(grep -B1 'TOTAL (3)' <<<"$out" | head -n 1)"
eq "all table rows including TOTAL have equal width" "1" "$(grep '^│ ' <<<"$out" | while IFS= read -r l; do echo "${#l}"; done | sort -u | wc -l | tr -d ' ')"

# 2. 10-account pool reaches up to 1000%
setup
rm -f "$AGY_HOME/accounts/"*.token "$AGY_HOME/accounts/state.json"
for i in $(seq -w 1 10); do
  a="a$i"
  # tokens ending in 0..9 -> 5h base 50..140? wait: fake-agy 5h = 50+10n, so n=5 gives 100%
  echo "tok-$a-5" >"$AGY_HOME/antigravity-oauth-token"
  "$ACCT" save "$a" >/dev/null
done
"$ACCT" use a01 >/dev/null
FAKE_P5=85 "$ACCT" list >/dev/null 2>&1
out="$("$ACCT" list -c)"
tot10="$(grep 'TOTAL (10)' <<<"$out")"
has "10 accounts: TOTAL (10) label" "TOTAL (10)" "$tot10"
has "10 accounts: GEMINI 5H sums to 850%/1000% (15% used)" "850%/1000% (15% used)" "$tot10"
has "10 accounts: GEMINI WEEK sums to 900%/1000% (10% used)" "900%/1000% (10% used)" "$tot10"

FAKE_P5=100 "$ACCT" list >/dev/null 2>&1
out="$("$ACCT" list -c)"
tot10_full="$(grep 'TOTAL (10)' <<<"$out")"
has "10 accounts at 100%: GEMINI 5H shows 1000%/1000% (0% used)" "1000%/1000% (0% used)" "$tot10_full"

# 3. Locked accounts are included in TOTAL
setup
"$ACCT" list >/dev/null 2>&1
"$ACCT" lock acc2 >/dev/null
out="$("$ACCT" list -c)"
tot_locked="$(grep 'TOTAL (3)' <<<"$out")"
has "locked account still counted in TOTAL (3)" "210%/300% (30% used)" "$tot_locked"
eq "locked pool: every row including TOTAL has equal width" "1" "$(grep '^│ ' <<<"$out" | while IFS= read -r l; do echo "${#l}"; done | sort -u | wc -l | tr -d ' ')"
"$ACCT" unlock acc2 >/dev/null

# 4. High burn rate: finishes before reset
setup
# Fake pool with 20% left in 5h (4h elapsed, 1h left -> 80% used in 4h = 20%/h -> 20% left finishes in 1h <= 1h? make 15% left!)
# With FAKE_P5=15: 85% used in 4h (14400s), 15% left -> eta = 15*14400/85 = 2541s (~42m) <= 3600s left -> finishes ~42m before rst
FAKE_P5=15 "$ACCT" list >/dev/null 2>&1
out="$("$ACCT" list -c)"
tot_fast="$(grep 'TOTAL (3)' <<<"$out")"
has "high 5H burn: reports finishes before rst" "5H: out in ~42m | WK: ~30% left at rst" "$tot_fast"
has "high 5H burn: Pace 5H details runs out before reset" "Pace 5H: 255%/300% (85%) used in 4h (~64%/h) -> runs out in ~42m (~17m before reset in 1h)" "$out"
out_mid="$(AGYR_RESPONSIVE=1 AGYR_COLUMNS=108 "$ACCT" list -c)"
has "responsive 108: high 5H burn keeps readable mid status" "5H: out ~42m | WK: ~30% left" "$out_mid"

# 5. Weekly limit disabled (-1 / off): 5H counts 0 usable out of 100, does not inflate 5H burn
setup
FAKE_WEEKLY_HIT_TOKENS="tok-acc2" "$ACCT" list >/dev/null 2>&1
out="$("$ACCT" list -c)"
tot_off="$(grep 'TOTAL (3)' <<<"$out")"
has "weekly hit acc2: GEMINI 5H shows 140%/300% (53% used)" "140%/300% (53% used)" "$tot_off"
has "weekly hit acc2: GEMINI WEEK shows 120%/300% (60% used)" "120%/300% (60% used)" "$tot_off"
has "weekly hit acc2: Pace 5H notes active capacity denominator" "60%/200% (30% of active) used" "$out"

# 6. Idle (0% used on both) and depleted (0% left on both) and unmeasured (TOTAL (0))
setup
out="$("$ACCT" list -c)"
tot_none="$(grep 'TOTAL (0)' <<<"$out")"
has "unmeasured pool: TOTAL (0) with no data" "no data" "$tot_none"

FAKE_P5=0 FAKE_WEEKLY_HIT_TOKENS="tok-acc1 tok-acc2 tok-acc3" "$ACCT" list >/dev/null 2>&1
out="$("$ACCT" list -c)"
tot_dep="$(grep 'TOTAL (3)' <<<"$out")"
has "all depleted: 0%/300% (100% used)" "0%/300% (100% used)" "$tot_dep"
has "all depleted: STATUS says depleted (100% used)" "depleted (100% used)" "$tot_dep"

# 7. Wide / --claude mode includes Claude totals
setup
"$ACCT" list >/dev/null 2>&1
out="$("$ACCT" list -cw)"
tot_w="$(grep 'TOTAL (3)' <<<"$out")"
has "list -cw: CLAUDE 5H total shown (300%/300%)" "300%/300% (0% used)" "$tot_w"

# 8. Responsive tiers (full, compact, vertical) and color stripping
out_vert="$(AGYR_RESPONSIVE=1 AGYR_COLUMNS=50 "$ACCT" list -c)"
has "responsive 50: TOTAL block shows 5H total" "210%/300% (30% used)" "$out_vert"
has "responsive 50: TOTAL block shows WK total" "180%/300% (40% used)" "$out_vert"
for w in 200 120 80 50 40 30; do
  out="$(AGYR_RESPONSIVE=1 AGYR_COLUMNS=$w "$ACCT" list -c)"
  has "responsive $w: TOTAL row/block present" "TOTAL" "$out"
  over=0
  while IFS= read -r line; do
    if [ "${#line}" -gt "$w" ]; then over=1; fi
  done <<<"$out"
  eq "responsive $w: no line wider than $w" "0" "$over"
done

out_plain="$("$ACCT" list -c)"
out_color="$(AGYR_COLOR=always "$ACCT" list -c)"
eq "color codes on TOTAL row preserve exact alignment when stripped" "$out_plain" "$(strip <<<"$out_color")"

exit 0
