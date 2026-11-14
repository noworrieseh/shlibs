# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

setup() { array.declare A a b c d e f; }

test_start_and_length() { array.slice A 1 3 B; assert_eq "b|c|d|" "$(contents B)"; }
test_empty_length_runs_to_the_end() { array.slice A 4 '' B; assert_eq "e|f|" "$(contents B)"; }
test_negative_start() { array.slice A -2 '' B; assert_eq "e|f|" "$(contents B)"; array.slice A -3 1 B; assert_eq "d|" "$(contents B)"; }
test_negative_length() { array.slice A 1 -2 B; assert_eq "b|c|d|" "$(contents B)"; array.slice A 4 -3 B; assert_eq "" "$(contents B)"; }
test_out_of_range_is_clamped() {
    array.slice A 10 2 B; assert_eq "" "$(contents B)"
    array.slice A -10 2 B; assert_eq "a|b|" "$(contents B)"
    array.slice A 5 100 B; assert_eq "f|" "$(contents B)"
}
test_replaces_the_destination() { array.declare B x y z w v u t; array.slice A 0 1 B; assert_eq "a|" "$(contents B)"; }
test_destination_may_be_the_source() { array.slice A 2 2 A; assert_eq "c|d|" "$(contents A)"; }
test_elements_keep_any_text() { array.declare S 'a b' '*' '' '$(x)'; array.slice S 0 '' T; assert_eq "a b|*||\$(x)|" "$(contents T)"; }
test_absent_source_is_empty() { array.slice NOPE 0 '' B; array.length B n; assert_eq 0 "$n"; }
test_bad_arguments() {
    assert_rc 2 "array.slice A 0 1"
    assert_rc 2 "array.slice A x 1 B"
    assert_rc 2 "array.slice A 0 1.5 B"
    assert_rc 2 "array.slice 'bad name' 0 1 B"
    assert_rc 2 "array.slice A 0 1 'bad name'"
}
test_works_under_shlibs_compat() { f() { array.slice A 1 2 B; array.get B 1 r; echo "$r"; }; assert_out c 'shlibs.compat f'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # one eval per element: about 200 us
        *) _budget=250 ;;     # about 90 us
    esac
    assert_perf "$_budget" 200 "array.slice A 1 3 B"
}
