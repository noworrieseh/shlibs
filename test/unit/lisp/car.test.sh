# import: lisp
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_first_element() {
    lisp.list L a b c
    lisp.car L v
    assert_eq a "$v"
}

test_prints_without_an_output_variable() {
    lisp.list L a b
    assert_out a 'lisp.car L'
}

test_empty_list_fails_and_clears_the_variable() {
    lisp.list L
    v=STALE
    lisp.car L v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_absent_list_is_empty() {
    v=STALE
    lisp.car NOPE v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_any_text_is_an_element() {
    lisp.list L 'a b' '' "x
y" '$(x)' '*'
    lisp.car L v
    assert_eq 'a b' "$v"
}

test_bad_arguments() {
    lisp.list L a
    assert_rc 2 "lisp.car 'bad name'"
    assert_rc 2 "lisp.car L 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { lisp.list L x y; lisp.car L v; echo "$v"; }
    assert_out x 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'lisp.car L v'
}
