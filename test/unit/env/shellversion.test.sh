# import: env.shellversion

test_version() {
    env.shellversion r
    assert_eq 0 $?
    case $TEST_SHELL in
        zsh) assert_eq "$ZSH_VERSION" "$r" ;;
        *)   assert_eq "$BASH_VERSION" "$r" ;;
    esac
}

test_bad_outvar() {
    assert_rc 2 "env.shellversion 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 1000 'env.shellversion r'
}
