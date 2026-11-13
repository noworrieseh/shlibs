# import: shlibs.cmdline

# Runs the real command line tool with the shell under test.
test_list_shows_the_libraries() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" list'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Library: array"
    assert_contains "$OUT" "Library: path"
}

test_unknown_command_is_a_usage_error() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" bogus-command'
    assert_ne 0 "$RC"
}

test_no_arguments_shows_the_usage() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs"'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage:"
    assert_contains "$OUT" "shlibs list"
    assert_empty "$ERR" "nothing on stderr"
}

test_help_shows_the_usage() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" --help'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage:"
    assert_contains "$OUT" "shlibs list"
}

# ---- performance ------------------------------------------------------------

# Starts a shell and loads shlibs: process start-up dominates.
test_perf() {
    case $TEST_SHELL in
        sh) _budget=2500000 _n=1 ;;   # loads docopts with the portable defaults: about 0.6 s on macOS
        *) _budget=250000 _n=3 ;;
    esac
    assert_perf "$_budget" "$_n" '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" list' 'shlibs list as a command'
}
