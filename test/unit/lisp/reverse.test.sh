# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_reverses_into_the_destination() {
    lisp.list L a b c
    lisp.reverse L D
    assert_eq "c|b|a|" "$(contents D)"
}

test_reverses_in_place() {
    lisp.list L a b c
    lisp.reverse L L
    assert_eq "c|b|a|" "$(contents L)"
}

test_empty_list_stays_empty() {
    lisp.list L
    lisp.reverse L D
    array.length D n
    assert_eq 0 "$n"
}

test_replaces_the_destination() {
    lisp.list L a b
    lisp.list D x y z
    lisp.reverse L D
    assert_eq "b|a|" "$(contents D)"
}

test_any_text_is_kept() {
    lisp.list L 'a b' '' "x
y"
    lisp.reverse L D
    assert_eq "x
y||a b|" "$(contents D)"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.reverse L'
    assert_rc 2 "lisp.reverse 'bad name' D"
    assert_rc 2 "lisp.reverse L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=2500 ;;   # array.slice plus array.reverse in the default
        *)  _budget=1000 ;;
    esac
    assert_perf "$_budget" 500 'lisp.reverse L D'
}
