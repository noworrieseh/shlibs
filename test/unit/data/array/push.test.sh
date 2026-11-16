# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_appends_one_element() {
    data.array.declare a x
    data.array.push a y
    assert_eq "x|y|" "$(contents a)"
}

test_appends_several_in_order() {
    data.array.declare a
    data.array.push a 1 2 3
    assert_eq "1|2|3|" "$(contents a)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a
    data.array.push a 'a b' '' "x
y" '*'
    assert_eq "a b||x
y|*|" "$(contents a)"
}

test_pushing_nothing_changes_nothing() {
    data.array.declare a x
    assert_ok 'data.array.push a'
    assert_eq "x|" "$(contents a)"
}

test_push_to_an_undeclared_array_creates_it() {
    data.array.undeclare fresh
    data.array.push fresh one
    assert_eq "one|" "$(contents fresh)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.push 'bad name' x"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p; data.array.push a q r; contents a; }
    assert_out "p|q|r|" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a
    assert_perf 50 500 'data.array.push a x'
}
