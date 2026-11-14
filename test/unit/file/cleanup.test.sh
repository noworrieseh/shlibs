# import: file.cleanup

# Each case runs a small script in a new shell of the kind under test, because cleanup happens when
# that shell exits.
script() {
    printf '. "%s/shlibs"\nshlibs.import file.cleanup\n%s\n' "$TEST_ROOT" "$1" > s.sh
    case $TEST_SHELL in
        sh)    /bin/sh s.sh ;;
        bash3) /bin/bash s.sh ;;
        zsh)   zsh s.sh ;;
        *)     bash s.sh ;;
    esac
}

test_files_and_directories_removed_at_exit() {
    mkdir -p d/sub; : > d/sub/x; : > f
    script 'file.cleanup d f'
    assert_fails "[ -e d ]"
    assert_fails "[ -e f ]"
}

test_relative_paths_are_fixed_when_registered() {
    mkdir a b; : > b/f
    script 'cd a; file.cleanup ../b/f; cd ..; mkdir -p a/../b'
    assert_fails "[ -e b/f ]"
}

test_existing_exit_trap_still_runs() {
    : > f
    script 'trap "echo trap-ran > trap.out" EXIT; file.cleanup f'
    assert_eq trap-ran "$(cat trap.out)"
    assert_fails "[ -e f ]"
}

test_runs_after_an_error_exit() {
    : > f
    script 'file.cleanup f; exit 3'
    assert_fails "[ -e f ]"
}

test_root_and_empty_refused() {
    assert_rc 2 "file.cleanup /"
    assert_rc 2 "file.cleanup ''"
    assert_rc 2 "file.cleanup"
}

# ---- performance ------------------------------------------------------------

# Registration only (the first call also reads the traps: one subshell, once).
test_perf() {
    : > f
    file.cleanup "$TEST_DIR/f"
    assert_perf 250 200 'file.cleanup "$TEST_DIR/f"'
}
