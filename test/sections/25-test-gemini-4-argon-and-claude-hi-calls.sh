#!/usr/bin/env bash
# Independent core test section.
# 'agyr test' sends Hi only on gemini-4-hydrogen-high while keeping the Argon and Claude quota columns.
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$TEST_DIR/lib.sh"

echo "== test: Hi on gemini-4-hydrogen-high only (Argon and Claude columns kept)"
setup
out="$(AGYR_COLOR=never "$ACCT" test 2>/dev/null)"; rc=$?
eq "test without argon: exit 0" "0" "$rc"
eq "test without argon: 1 Hi per account (3 total)" "3" "$(hi_count)"
eq "test without argon: all 3 Hi calls use gemini-4-hydrogen-high" "3" "$(hi_lines | grep -c -- '--model gemini-4-hydrogen-high')"
eq "test without argon: no argon Hi calls" "0" "$(hi_lines | grep -c -- '--model gemini-4-argon-low')"
eq "test without argon: no claude Hi calls" "0" "$(hi_lines | grep -c -- '--model claude-sonnet-5-5-low')"
hasnt "test without argon: no ARGON column" "ARGON" "$out"
hasnt "test without argon: no CLAUDE column" "CLAUDE" "$out"

setup
out="$(FAKE_ARGON_TOKENS="tok-acc2" AGYR_COLOR=never "$ACCT" test 2>/dev/null)"; rc=$?
eq "test with argon: exit 0" "0" "$rc"
eq "test with argon: 3 Hi calls total" "3" "$(hi_count)"
eq "test with argon: 3 calls to gemini-4-hydrogen-high" "3" "$(hi_lines | grep -c -- '--model gemini-4-hydrogen-high')"
eq "test with argon: 0 calls to gemini-4-argon-low" "0" "$(hi_lines | grep -c -- '--model gemini-4-argon-low')"
eq "test with argon: 0 calls to claude-sonnet-5-5-low" "0" "$(hi_lines | grep -c -- '--model claude-sonnet-5-5-low')"
eq "test with argon: acc1 got 1 Hi call" "1" "$(hi_lines | grep -cF 'tok-acc1|')"
eq "test with argon: acc2 got 1 Hi call" "1" "$(hi_lines | grep -cF 'tok-acc2|')"
eq "test with argon: acc3 got 1 Hi call" "1" "$(hi_lines | grep -cF 'tok-acc3|')"
has "test with argon: ARGON WEEK column in header" "ARGON WEEK" "$out"
has "test with argon: ARGON RESETS column in header" "ARGON RESETS" "$out"
has "test with argon: CLAUDE 5H column in header" "CLAUDE 5H" "$out"
has "test with argon: CLAUDE RESETS column in header" "CLAUDE RESETS" "$out"
row1="$(grep '  acc1 ' <<<"$out")"
row2="$(grep '  acc2 ' <<<"$out")"
row3="$(grep '  acc3 ' <<<"$out")"
has "test with argon: acc2 Argon before>after (45%>45%)" "45%>45%" "$row2"
has "test with argon: acc2 Claude 5H before>after (100%>100%)" "100%>100%" "$row2"
has "test with argon: acc1 shows - for Argon" " - " "$row1"
has "test with argon: acc3 shows - for Argon" " - " "$row3"

setup
out="$(FAKE_ARGON_TOKENS="tok-acc2" FAKE_ARGON_5H=1 AGYR_COLOR=never "$ACCT" test 2>/dev/null)"; rc=$?
eq "test with argon 5h: exit 0" "0" "$rc"
has "test with argon 5h: ARGON 5H column in header" "ARGON 5H" "$out"
has "test with argon 5h: acc2 Argon 5H before>after (65%>65%)" "65%>65%" "$(grep '  acc2 ' <<<"$out")"
help_out="$("$ACCT" help test)"
has "help test: mentions gemini-4-hydrogen-high" "gemini-4-hydrogen-high" "$help_out"
hasnt "help test: does not mention gemini-4-argon-low" "gemini-4-argon-low" "$help_out"
hasnt "help test: does not mention claude-sonnet-5-5-low" "claude-sonnet-5-5-low" "$help_out"

exit 0
