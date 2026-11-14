# import: lisp
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_creates_a_list() {
    lisp.list L a b c
    assert_eq "a|b|c|" "$(contents L)"
}

test_an_empty_list() {
    lisp.list L
    array.length L n
    assert_eq 0 "$n"
}

test_replaces_an_existing_list() {
    lisp.list L x y z
    lisp.list L a b
    assert_eq "a|b|" "$(contents L)"
}

test_any_text_is_kept() {
    lisp.list L 'a b' '' "x
y" '*' '$(x)'
    assert_eq "a b||x
y|*|\$(x)|" "$(contents L)"
}

test_bad_name() {
    assert_rc 2 "lisp.list 'bad name' a"
    assert_rc 2 "lisp.list '' a"
}

test_works_under_shlibs_compat() {
    f() { lisp.list L a b c; array.join L - o; echo "$o"; }
    assert_out "a-b-c" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=1000 ;;   # array.clear plus array.push in the default
        *)  _budget=250 ;;
    esac
    assert_perf "$_budget" 500 'lisp.list L a b c'
}
