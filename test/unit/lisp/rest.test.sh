# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_returns_all_but_the_first_element() {
    lisp.list L a b c
    lisp.rest L D
    assert_eq "b|c|" "$(contents D)"
}

test_is_the_same_function_as_cdr() {
    lisp.list L a b c
    lisp.rest L D
    lisp.cdr L E
    assert_eq "$(contents E)" "$(contents D)"
}

test_empty_list_gives_an_empty_list() {
    lisp.list L
    lisp.rest L D
    array.length D n
    assert_eq 0 "$n"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.rest L'
    assert_rc 2 "lisp.rest 'bad name' D"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'lisp.rest L D'
}
