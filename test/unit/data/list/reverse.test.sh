# import: data.list
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_reverses_into_the_destination() {
    data.list.list L a b c
    data.list.reverse L D
    assert_eq "c|b|a|" "$(contents D)"
}

test_reverses_in_place() {
    data.list.list L a b c
    data.list.reverse L L
    assert_eq "c|b|a|" "$(contents L)"
}

test_empty_list_stays_empty() {
    data.list.list L
    data.list.reverse L D
    data.array.length D n
    assert_eq 0 "$n"
}

test_replaces_the_destination() {
    data.list.list L a b
    data.list.list D x y z
    data.list.reverse L D
    assert_eq "b|a|" "$(contents D)"
}

test_any_text_is_kept() {
    data.list.list L 'a b' '' "x
y"
    data.list.reverse L D
    assert_eq "x
y||a b|" "$(contents D)"
}

test_bad_arguments() {
    data.list.list L a
    assert_rc 2 'data.list.reverse L'
    assert_rc 2 "data.list.reverse 'bad name' D"
    assert_rc 2 "data.list.reverse L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=2500 ;;   # data.array.slice plus data.array.reverse in the default
        *)  _budget=1000 ;;
    esac
    assert_perf "$_budget" 500 'data.list.reverse L D'
}
