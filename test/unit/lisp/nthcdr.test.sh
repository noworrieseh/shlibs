# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_zero_copies_the_list() {
    lisp.list L a b c
    lisp.nthcdr L 0 D
    assert_eq "a|b|c|" "$(contents D)"
}

test_tail_from_an_index() {
    lisp.list L a b c d
    lisp.nthcdr L 2 D
    assert_eq "c|d|" "$(contents D)"
}

test_past_the_end_gives_an_empty_list() {
    lisp.list L a b
    lisp.nthcdr L 5 D
    array.length D n
    assert_eq 0 "$n"
}

test_negative_index_counts_from_the_end() {
    lisp.list L a b c d
    lisp.nthcdr L -2 D
    assert_eq "c|d|" "$(contents D)"
}

test_destination_may_be_the_source() {
    lisp.list L a b c
    lisp.nthcdr L 1 L
    assert_eq "b|c|" "$(contents L)"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.nthcdr L 0'
    assert_rc 2 "lisp.nthcdr 'bad name' 0 D"
    assert_rc 2 'lisp.nthcdr L x D'
    assert_rc 2 "lisp.nthcdr L 0 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'lisp.nthcdr L 1 D'
}
