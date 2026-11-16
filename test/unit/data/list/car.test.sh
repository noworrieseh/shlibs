# import: data.list
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_first_element() {
    data.list.list L a b c
    data.list.car L v
    assert_eq a "$v"
}

test_prints_without_an_output_variable() {
    data.list.list L a b
    assert_out a 'data.list.car L'
}

test_empty_list_fails_and_clears_the_variable() {
    data.list.list L
    v=STALE
    data.list.car L v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_absent_list_is_empty() {
    v=STALE
    data.list.car NOPE v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_any_text_is_an_element() {
    data.list.list L 'a b' '' "x
y" '$(x)' '*'
    data.list.car L v
    assert_eq 'a b' "$v"
}

test_bad_arguments() {
    data.list.list L a
    assert_rc 2 "data.list.car 'bad name'"
    assert_rc 2 "data.list.car L 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.list.list L x y; data.list.car L v; echo "$v"; }
    assert_out x 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'data.list.car L v'
}
