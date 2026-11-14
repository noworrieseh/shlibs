# import: env.shell

test_shell() {
    env.shell r
    assert_eq "$TEST_SHELL" "$r"
    assert_out "$TEST_SHELL" "env.shell"
    assert_rc 2 "env.shell 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 1000 'env.shell r'
}
