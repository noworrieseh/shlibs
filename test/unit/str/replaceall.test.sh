# import: str.replaceall

ra() { V=$1; str.replaceall V "$2" "$3"; RC=$?; }

test_replaces_every_match() { ra a-b-c - +; assert_eq 0 "$RC"; assert_eq a+b+c "$V"; }
test_longest_match_at_each_position() {
    ra abc123def456 '[0-9]*' X;  assert_eq abcX "$V" "[0-9]* runs to the end"
    ra abc123def456 '[0-9]' X;   assert_eq abcXXXdefXXX "$V"
    ra 'a1b22c' '[0-9][0-9]' X;  assert_eq a1bXc "$V"
}
test_non_overlapping() { ra aaaa aa X; assert_eq XX "$V"; ra aaa aa X; assert_eq Xa "$V"; }
test_replacement_is_not_searched_again() { ra aXb X XX; assert_eq aXXb "$V"; ra aa a aa; assert_eq aaaa "$V"; }
test_replacement_is_literal() { ra abab b '&\1'; assert_eq 'a&\1a&\1' "$V"; }
test_no_match_leaves_the_variable_and_returns_1() { ra abc z X; assert_eq 1 "$RC"; assert_eq abc "$V"; }
test_empty_pattern_never_matches() { ra abc '' X; assert_eq 1 "$RC"; assert_eq abc "$V"; }
test_star() { ra abc '*' X; assert_eq X "$V"; ra '' '*' X; assert_eq 0 "$RC"; assert_eq X "$V"; }
test_hash_and_percent_are_literal() { ra 'a#b#' '#' X; assert_eq aXbX "$V"; ra '%a%' '%' X; assert_eq XaX "$V"; }
test_newlines() { V="a
a"; str.replaceall V a b; assert_eq "b
b" "$V"; }
test_bad_arguments() {
    assert_rc 2 'str.replaceall 1bad a b'
    assert_rc 2 'str.replaceall V a'
    assert_rc 2 'str.replaceall V a b c'
}
test_any_variable_name_works() { __str_replaceall_s=a-b; str.replaceall __str_replaceall_s - +; assert_eq a+b "$__str_replaceall_s"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 "V=a-b-c-d; str.replaceall V - +"
}
