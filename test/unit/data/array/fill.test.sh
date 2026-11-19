# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_creates_and_replaces() {
    data.array.fill A a b c
    assert_eq "a|b|c|" "$(contents A)"
    data.array.fill A x
    assert_eq "x|" "$(contents A)"
    data.array.fill A
    assert_eq "" "$(contents A)"
    data.array.length A n
    assert_eq 0 "$n"
}

test_special_values() {
    data.array.fill A 'a b' '' '$(echo hi)' '*'
    assert_eq 'a b||$(echo hi)|*|' "$(contents A)"
}

test_bad_name() {
    assert_rc 2 "data.array.fill 'bad name'"
    assert_rc 2 "data.array.fill 1bad x"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=250 ;;
        *)  _budget=100 ;;
    esac
    assert_perf "$_budget" 100 'data.array.fill A 1 2 3'
}
