# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.resub

test_replaces_every_match() { assert_out "a-b-c" "str.resub 'a1b22c' '[0-9]+' -"; }
test_groups_and_whole_match() { assert_out "value=key" "str.resub key=value '([a-z]+)=([a-z]+)' '\\2=\\1'"; assert_out "[ab]" "str.resub ab 'a.' '[&]'"; }
test_no_match_is_unchanged() { str.resub abc x y v; assert_eq 0 $?; assert_eq abc "$v"; }
test_anchors() { assert_out "Xbab" "str.resub abab '^a' X"; assert_out "abaX" "str.resub abab 'b\$' X"; }
test_literal_specials_in_replacement() { assert_out "a&b" "str.resub ab 'b' '\\&b'"; assert_out "a/b" "str.resub ab b /b"; }
test_bad_regex() { assert_rc 2 "str.resub abc 'a(' x"; }
test_bad_arguments() { assert_rc 2 "str.resub abc a"; assert_rc 2 "str.resub abc a b 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 25000 20 "str.resub a1b22c '[0-9]+' - v"; }   # sed: two processes in every shell
