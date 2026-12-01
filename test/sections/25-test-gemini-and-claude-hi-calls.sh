#!/usr/bin/env bash
# Independent core test section.
# 'agyr test' sends Hi on Hydrogen. 'agyr test -w' also sends Hi on Claude.
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$TEST_DIR/lib.sh"

echo "== test: Hi on gemini-4-hydrogen-low (and Claude with -w)"
setup
out="$(AGYR_COLOR=never "$ACCT" test 2>/dev/null)"; rc=$?
eq "test without argon: exit 0" "0" "$rc"
eq "test without argon: 1 Hi per account (3 total)" "3" "$(hi_count)"
eq "test without argon: all 3 Hi calls use gemini-4-hydrogen-low" "3" "$(hi_lines | grep -c -- '--model gemini-4-hydrogen-low')"
eq "test without argon: no argon Hi calls" "0" "$(hi_lines | grep -c -- '--model gemini-4-argon-low')"
eq "test without argon: no claude Hi calls" "0" "$(hi_lines | grep -c -- '--model claude-sonnet-5-5-low')"
hasnt "test without argon: no ARGON column" "ARGON" "$out"
hasnt "test without argon: no CLAUDE column" "CLAUDE" "$out"

setup
out="$(FAKE_ARGON_TOKENS="tok-acc2" AGYR_COLOR=never "$ACCT" test 2>/dev/null)"; rc=$?
eq "test with argon: exit 0" "0" "$rc"
eq "test with argon: 3 Hi calls total" "3" "$(hi_count)"
eq "test with argon: 3 calls to gemini-4-hydrogen-low" "3" "$(hi_lines | grep -c -- '--model gemini-4-hydrogen-low')"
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

setup
out="$(AGYR_COLOR=never "$ACCT" test -w 2>"$T/test.err")"; rc=$?
eq "test -w without argon: exit 0" "0" "$rc"
has "test -w: reports two real requests per account" "2 real requests per account" "$(cat "$T/test.err")"
eq "test -w without argon: 6 Hi calls total" "6" "$(hi_count)"
eq "test -w without argon: 3 calls to gemini-4-hydrogen-low" "3" "$(hi_lines | grep -c -- '--model gemini-4-hydrogen-low')"
eq "test -w without argon: 0 calls to gemini-4-argon-low" "0" "$(hi_lines | grep -c -- '--model gemini-4-argon-low')"
eq "test -w without argon: 3 calls to claude-sonnet-5-5-low" "3" "$(hi_lines | grep -c -- '--model claude-sonnet-5-5-low')"
has "test -w without argon: CLAUDE 5H column in header" "CLAUDE 5H" "$out"
has "test -w without argon: CLAUDE RESETS column in header" "CLAUDE RESETS" "$out"
hasnt "test -w without argon: no ARGON column" "ARGON" "$out"
eq "test -w: all three rows confirm Claude answered" "3" "$(grep -c 'Claude ok in' <<<"$out")"
has "test -w without argon: acc1 Claude 5H before>after (100%>99%)" "100%>99%" "$(grep '  acc1 ' <<<"$out")"
has "test -w without argon: acc2 Claude 5H before>after (100%>99%)" "100%>99%" "$(grep '  acc2 ' <<<"$out")"
has "test -w without argon: acc3 Claude 5H before>after (100%>99%)" "100%>99%" "$(grep '  acc3 ' <<<"$out")"

setup
out="$(FAKE_ARGON_TOKENS="tok-acc2" FAKE_HI_ERROR_TOKENS="tok-acc1 tok-acc2 tok-acc3" FAKE_HI_ERROR_MODEL="gemini-4-argon-low" AGYR_COLOR=never "$ACCT" test -w 2>/dev/null)"; rc=$?
eq "test -w with argon: exit 0" "0" "$rc"
eq "test -w with argon: 6 Hi calls total" "6" "$(hi_count)"
eq "test -w with argon: 3 calls to gemini-4-hydrogen-low" "3" "$(hi_lines | grep -c -- '--model gemini-4-hydrogen-low')"
eq "test -w with argon: 0 calls to gemini-4-argon-low" "0" "$(hi_lines | grep -c -- '--model gemini-4-argon-low')"
eq "test -w with argon: 3 calls to claude-sonnet-5-5-low" "3" "$(hi_lines | grep -c -- '--model claude-sonnet-5-5-low')"
has "test -w with argon: ARGON WEEK column in header" "ARGON WEEK" "$out"
has "test -w with argon: ARGON RESETS column in header" "ARGON RESETS" "$out"
has "test -w with argon: CLAUDE 5H column in header" "CLAUDE 5H" "$out"
has "test -w with argon: CLAUDE RESETS column in header" "CLAUDE RESETS" "$out"
row1="$(grep '  acc1 ' <<<"$out")"
row2="$(grep '  acc2 ' <<<"$out")"
row3="$(grep '  acc3 ' <<<"$out")"
has "test -w with argon: acc2 Argon quota stays at 45%" "45%>45%" "$row2"
has "test -w with argon: acc1 Claude 5H before>after (100%>99%)" "100%>99%" "$row1"
has "test -w with argon: acc2 Claude 5H before>after (100%>99%)" "100%>99%" "$row2"
has "test -w with argon: acc3 Claude 5H before>after (100%>99%)" "100%>99%" "$row3"
has "test -w with argon: acc1 shows - for Argon" " - " "$row1"
has "test -w with argon: acc3 shows - for Argon" " - " "$row3"

setup
out="$(FAKE_HI_ERROR_TOKENS="tok-acc2" FAKE_HI_ERROR_MODEL="claude-sonnet-5-5-low" AGYR_COLOR=never "$ACCT" test -w 2>/dev/null)"; rc=$?
eq "test -w claude hi fails: exit 1" "1" "$rc"
has "test -w claude hi fails: acc2 shows failed (claude)" "failed (claude)" "$(grep '  acc2 ' <<<"$out")"
eq "test -w claude hi fails: the other two still answered" "2" "$(grep -c 'ok in' <<<"$out")"

help_out="$("$ACCT" help test)"
has "help test: mentions gemini-4-hydrogen-low" "gemini-4-hydrogen-low" "$help_out"
hasnt "help test: no Argon model call" "gemini-4-argon-low" "$help_out"
has "help test: mentions claude-sonnet-5-5-low" "claude-sonnet-5-5-low" "$help_out"

exit 0
