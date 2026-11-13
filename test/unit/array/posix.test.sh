# import: array

# lib/array has a POSIX sh implementation (the default (no extension) files in lib/array) that uses no arrays,
# [[ ]] or local.  shlibs itself does not load in dash or ksh yet, so test/posix/array.sh
# sources the backend files directly and is run here by each POSIX shell that is installed.

posix_script() { printf '%s' "$TEST_ROOT/test/posix/array.sh"; }

# check_posix_run: RC and OUT are from a run of the script
check_posix_run() {
    assert_eq 0 "$RC" "exit status"
    assert_contains "$OUT" "fail=0"
    case "$OUT" in *FAIL*) fail "the script reported failures: $OUT" ;; esac
}

test_runs_in_posix_mode_of_the_shell_under_test() {
    case $TEST_SHELL in
        zsh)  run 'ARRAY_TEST_ROOT="$TEST_ROOT" "$TEST_SHELL_CMD" -c "emulate sh -c \". $(posix_script)\""' ;;
        *)    run 'ARRAY_TEST_ROOT="$TEST_ROOT" "$TEST_SHELL_CMD" --posix "$(posix_script)"' ;;
    esac
    check_posix_run
}

test_runs_under_the_system_sh() {
    [ -x /bin/sh ] || { skip_on all "no /bin/sh" && return 0; }
    run 'ARRAY_TEST_ROOT="$TEST_ROOT" /bin/sh "$(posix_script)"'
    check_posix_run
}

test_runs_under_dash() {
    command -v dash >/dev/null 2>&1 || { skip_on all "dash is not installed" && return 0; }
    run 'ARRAY_TEST_ROOT="$TEST_ROOT" dash "$(posix_script)"'
    check_posix_run
}

test_runs_under_ksh() {
    command -v ksh >/dev/null 2>&1 || { skip_on all "ksh is not installed" && return 0; }
    run 'ARRAY_TEST_ROOT="$TEST_ROOT" ksh "$(posix_script)"'
    check_posix_run
}
