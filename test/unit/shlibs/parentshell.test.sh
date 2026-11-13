# import: shlibs.parentshell

test_prints_a_shell_name() {
    run 'shlibs.parentshell'
    assert_eq 0 "$RC"
    assert_nonempty "$OUTL"
}

test_output_variable() {
    shlibs.parentshell ps
    assert_nonempty "$ps"
}

test_invalid_variable_name_rejected() {
    assert_rc 2 "shlibs.parentshell 'bad name'"
}
