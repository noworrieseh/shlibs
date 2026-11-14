# import: lisp
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_prepends_a_value() {
    lisp.list L b c
    lisp.cons a L D
    assert_eq "a|b|c|" "$(contents D)"
}

test_empty_list_gives_a_one_element_list() {
    lisp.list L
    lisp.cons x L D
    assert_eq "x|" "$(contents D)"
}

test_prepends_in_place() {
    lisp.list L b c
    lisp.cons a L L
    assert_eq "a|b|c|" "$(contents L)"
}

test_replaces_the_destination() {
    lisp.list L b
    lisp.list D x y z
    lisp.cons a L D
    assert_eq "a|b|" "$(contents D)"
}

test_any_text_is_a_value() {
    lisp.list L y
    lisp.cons 'a b' L D
    lisp.cons '' D E
    assert_eq "|a b|y|" "$(contents E)"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 'lisp.cons x L'
    assert_rc 2 "lisp.cons x 'bad name' D"
    assert_rc 2 "lisp.cons x L 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { lisp.list L b; lisp.cons a L D; array.join D , o; echo "$o"; }
    assert_out "a,b" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=2500 ;;   # array.slice plus array.unshift in the default
        *)  _budget=1000 ;;
    esac
    assert_perf "$_budget" 500 'lisp.cons a L D'
}
