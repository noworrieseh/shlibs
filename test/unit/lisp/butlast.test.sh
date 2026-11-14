# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_all_but_the_last_element() {
    lisp.list L a b c
    lisp.butlast L D
    assert_eq "a|b|" "$(contents D)"
}

test_a_one_element_list_gives_an_empty_list() {
    lisp.list L only
    lisp.butlast L D
    array.length D n
    assert_eq 0 "$n"
}

test_an_empty_list_gives_an_empty_list() {
    lisp.list L
    lisp.butlast L D
    array.length D n
    assert_eq 0 "$n"
}

test_destination_may_be_the_source() {
    lisp.list L a b c
    lisp.butlast L L
    assert_eq "a|b|" "$(contents L)"
}

test_any_text_is_kept() {
    lisp.list L 'a b' '' "x
y" last
    lisp.butlast L D
    assert_eq "a b||x
y|" "$(contents D)"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.butlast L'
    assert_rc 2 "lisp.butlast 'bad name' D"
    assert_rc 2 "lisp.butlast L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'lisp.butlast L D'
}
