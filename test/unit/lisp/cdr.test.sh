# import: lisp
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_all_but_the_first_element() {
    lisp.list L a b c
    lisp.cdr L D
    assert_eq "b|c|" "$(contents D)"
}

test_an_empty_list_gives_an_empty_list() {
    lisp.list L
    lisp.cdr L D
    array.length D n
    assert_eq 0 "$n"
}

test_an_absent_list_gives_an_empty_list() {
    lisp.cdr NOPE D
    array.length D n
    assert_eq 0 "$n"
}

test_replaces_the_destination() {
    lisp.list L a b c
    lisp.list D x y z
    lisp.cdr L D
    assert_eq "b|c|" "$(contents D)"
}

test_destination_may_be_the_source() {
    lisp.list L a b c
    lisp.cdr L L
    assert_eq "b|c|" "$(contents L)"
}

test_any_text_is_kept() {
    lisp.list L a 'b c' '' "x
y"
    lisp.cdr L D
    assert_eq "b c||x
y|" "$(contents D)"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.cdr L'
    assert_rc 2 "lisp.cdr 'bad name' D"
    assert_rc 2 "lisp.cdr L 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { lisp.list L x y z; lisp.cdr L D; array.join D , o; echo "$o"; }
    assert_out "y,z" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # array.slice copies element by element in the default
        *)  _budget=500 ;;
    esac
    assert_perf "$_budget" 500 'lisp.cdr L D'
}
