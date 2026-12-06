# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.replaceallsub

ra() { V=$1; str.replaceallsub V "$2" "$3"; RC=$?; }

test_replaces_every_occurrence() { ra a-b-c - +; assert_eq 0 "$RC"; assert_eq a+b+c "$V"; }
test_longer_sub() { ra 'a...b...c' '...' ' ... '; assert_eq 'a ... b ... c' "$V"; ra ' x=1  y=1 ' ' y=1 ' ' y=2 '; assert_eq ' x=1  y=2 ' "$V"; }
test_non_overlapping() { ra aaaa aa X; assert_eq XX "$V"; ra aaa aa X; assert_eq Xa "$V"; }
test_replacement_is_not_searched_again() { ra aXb X XX; assert_eq aXXb "$V"; ra aa a aa; assert_eq aaaa "$V"; }
test_sub_is_literal() {
    ra 'a*b*c' '*' -;           assert_eq a-b-c "$V" "*"
    ra 'a?b' '?' -;             assert_eq a-b "$V" "?"
    ra 'a[b]c[b]' '[b]' X;      assert_eq aXcX "$V" "[b]"
    ra 'abc' '[b]' X;           assert_eq 1 "$RC" "[b] is not a bracket expression"; assert_eq abc "$V"
    ra 'a|b(c)' '|' ' | ';      assert_eq 'a | b(c)' "$V" "|"
    ra 'a\b\c' '\' /;           assert_eq a/b/c "$V" "backslash"
}
test_hash_and_percent_are_literal() { ra '#a#b' '#' X; assert_eq XaXb "$V"; ra '%a%' '%' X; assert_eq XaX "$V"; }
test_replacement_is_literal() {
    ra abab b '&\1';    assert_eq 'a&\1a&\1' "$V" "& and backslash"
    ra a.b . '"q"';     assert_eq 'a"q"b' "$V" "double quotes"
    ra a.b . "'q'";     assert_eq "a'q'b" "$V" "single quotes"
    ra a.b . '$HOME';   assert_eq 'a$HOMEb' "$V" "dollar"
}
test_empty_replacement_removes() { ra a,b,c , ''; assert_eq abc "$V"; ra aaa a ''; assert_eq 0 "$RC"; assert_eq '' "$V"; }
test_no_occurrence_leaves_the_variable_and_returns_1() { ra abc z X; assert_eq 1 "$RC"; assert_eq abc "$V"; }
test_empty_sub_never_occurs() { ra abc '' X; assert_eq 1 "$RC"; assert_eq abc "$V"; ra '' '' X; assert_eq 1 "$RC"; assert_eq '' "$V"; }
test_empty_value() { ra '' a X; assert_eq 1 "$RC"; assert_eq '' "$V"; }
test_spaces_and_newlines() {
    ra ' a  b ' ' ' _;  assert_eq _a__b_ "$V" "spaces kept"
    V="a
b"; str.replaceallsub V "
" ' '; assert_eq 'a b' "$V" "newline"
}
test_bad_arguments() {
    assert_rc 2 'str.replaceallsub 1bad a b'
    assert_rc 2 'str.replaceallsub V a'
    assert_rc 2 'str.replaceallsub V a b c'
}
# any name works but the reserved __str_* ones (the functions' own locals)
test_any_variable_name_works() {
    for _n in s out REPLY ras; do
        eval "$_n=a-b"; str.replaceallsub "$_n" - +
        eval "_v=\$$_n"; assert_eq a+b "$_v" "$_n"
    done
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 10 to 25 us (one expansion in bash and zsh, a cut per occurrence in sh)
    assert_perf 250 500 "V=a-b-c-d; str.replaceallsub V - +"
}
