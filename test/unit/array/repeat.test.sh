# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_repeats() { array.repeat Z 4 0; assert_eq "0|0|0|0|" "$(contents Z)"; }
test_zero_count_gives_an_empty_array() { array.repeat Z 0 x; array.length Z n; assert_eq 0 "$n"; }
test_replaces_an_existing_array() { array.declare Z a b c d e; array.repeat Z 2 x; assert_eq "x|x|" "$(contents Z)"; }
test_any_value() { array.repeat Z 2 'a b*'; assert_eq "a b*|a b*|" "$(contents Z)"; array.repeat E 2 ''; array.length E n; assert_eq 2 "$n"; }
test_leading_zeros_are_decimal() { array.repeat Z 08 y; array.length Z n; assert_eq 8 "$n"; }
test_the_result_is_an_array_array() { array.repeat Z 2 q; array.push Z r; array.get Z 2 v; assert_eq r "$v"; }
test_bad_arguments() { assert_rc 2 "array.repeat 'bad name' 2 x"; assert_rc 2 "array.repeat Z -1 x"; assert_rc 2 "array.repeat Z x x"; assert_rc 2 "array.repeat Z '' x"; }
test_works_under_shlibs_compat() { f() { array.repeat Z 3 v; array.get Z 2 r; echo "$r"; }; assert_out v 'shlibs.compat f'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # one eval per element: about 320 us
        *) _budget=250 ;;     # about 90 us
    esac
    assert_perf "$_budget" 200 "array.repeat Z 16 0"
}
