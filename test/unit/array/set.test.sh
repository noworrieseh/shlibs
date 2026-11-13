# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_replaces_an_element() {
    array.declare a x y z
    array.set a 1 NEW
    assert_eq "x|NEW|z|" "$(contents a)"
}

test_index_equal_to_the_length_appends() {
    array.declare a x y
    array.set a 2 z
    assert_eq "x|y|z|" "$(contents a)"
}

test_negative_index_counts_from_the_end() {
    array.declare a x y z
    array.set a -1 LAST
    assert_eq "x|y|LAST|" "$(contents a)"
}

test_index_beyond_the_end_fails_and_changes_nothing() {
    array.declare a x y
    array.set a 5 z
    assert_eq 1 "$?"
    array.set a -3 z
    assert_eq 1 "$?"
    assert_eq "x|y|" "$(contents a)"
}

test_values_may_hold_any_text() {
    array.declare a one
    array.set a 0 'say "hi" $HOME * `x` it'\''s'
    array.get a 0 v
    assert_eq 'say "hi" $HOME * `x` it'\''s' "$v"
    array.set a 0 ''
    array.get a 0 v
    assert_eq '' "$v"
}

test_set_on_an_empty_array_appends() {
    array.declare a
    array.set a 0 first
    assert_eq "first|" "$(contents a)"
}

test_bad_arguments_are_rejected() {
    array.declare a x
    assert_rc 2 "array.set 'bad name' 0 v"
    assert_rc 2 "array.set a abc v"
    assert_rc 2 "array.set a '' v"
}

test_works_under_shlibs_compat() {
    f() { array.declare a p q; array.set a 1 Q; array.set a 2 r; contents a; }
    assert_out "p|Q|r|" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare a x y z
    assert_perf 100 500 'array.set a 1 NEW'
}
