# import: shlibs.map

test_function_calls_its_target() {
    shlibs.map myecho echo
    assert_out "hi there" 'myecho hi there'
}

test_unknown_target_makes_a_stub() {
    shlibs.map nothing unknown
    assert_ok 'nothing'
}

test_arguments_with_spaces_are_kept() {
    xfail_on "bash bash3 sh" "map expands \$@ unquoted, so an argument with spaces is split"
    shlibs.map count_args printf
    run "count_args '%s|' 'a b' c"
    assert_eq "a b|c|" "$OUTL"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 200 'shlibs.map myecho echo'
}
