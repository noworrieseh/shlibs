# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

setup() { data.array.declare A a b; data.array.declare B c 'd e'; }

test_appends_in_order() { data.array.concat C A B; assert_eq "a|b|c|d e|" "$(contents C)"; }
test_keeps_existing_destination() { data.array.declare C x; data.array.concat C A; assert_eq "x|a|b|" "$(contents C)"; }
test_source_may_be_destination() { data.array.concat A A; assert_eq "a|b|a|b|" "$(contents A)"; }
test_empty_source_creates_destination() { data.array.declare E; data.array.concat C E; data.array.length C n; assert_eq 0 "$n"; }
test_elements_keep_any_text() {
    data.array.declare S 'a b' '*' '' '$(x)'
    data.array.concat C S
    assert_eq "a b|*||\$(x)|" "$(contents C)"
}
test_missing_source_fails() { assert_rc 1 'data.array.concat C NOPE'; }
test_bad_arguments() {
    assert_rc 2 'data.array.concat C'
    assert_rc 2 "data.array.concat 'bad name' A"
    assert_rc 2 "data.array.concat C 'bad name'"
}
test_works_under_shlibs_compat() { f() { data.array.concat C A B; data.array.get C 2 r; echo "$r"; }; assert_out c 'shlibs.compat f'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=2500 ;;   # one call per element in the portable emulation: about 1000 us
        bash3) _budget=500 ;; # about 250 us
        *) _budget=250 ;;     # about 190 us in bash, 100 us in zsh
    esac
    assert_perf "$_budget" 200 'data.array.concat C A B'
}
