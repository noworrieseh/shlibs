# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_replaces_an_element() {
    data.array.declare a x y z
    data.array.set a 1 NEW
    assert_eq "x|NEW|z|" "$(contents a)"
}

test_index_equal_to_the_length_appends() {
    data.array.declare a x y
    data.array.set a 2 z
    assert_eq "x|y|z|" "$(contents a)"
}

test_negative_index_counts_from_the_end() {
    data.array.declare a x y z
    data.array.set a -1 LAST
    assert_eq "x|y|LAST|" "$(contents a)"
}

test_index_beyond_the_end_fails_and_changes_nothing() {
    data.array.declare a x y
    data.array.set a 5 z
    assert_eq 1 "$?"
    data.array.set a -3 z
    assert_eq 1 "$?"
    assert_eq "x|y|" "$(contents a)"
}

test_values_may_hold_any_text() {
    data.array.declare a one
    data.array.set a 0 'say "hi" $HOME * `x` it'\''s'
    data.array.get a 0 v
    assert_eq 'say "hi" $HOME * `x` it'\''s' "$v"
    data.array.set a 0 ''
    data.array.get a 0 v
    assert_eq '' "$v"
}

test_set_on_an_empty_array_appends() {
    data.array.declare a
    data.array.set a 0 first
    assert_eq "first|" "$(contents a)"
}

test_bad_arguments_are_rejected() {
    data.array.declare a x
    assert_rc 2 "data.array.set 'bad name' 0 v"
    assert_rc 2 "data.array.set a abc v"
    assert_rc 2 "data.array.set a '' v"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q; data.array.set a 1 Q; data.array.set a 2 r; contents a; }
    assert_out "p|Q|r|" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a x y z
    assert_perf 100 500 'data.array.set a 1 NEW'
}
