# import: path.isabs

test_absolute() {
    assert_ok "path.isabs /"
    assert_ok "path.isabs /a/b"
    assert_ok "path.isabs //a"
}

test_relative() {
    assert_fails "path.isabs a"
    assert_fails "path.isabs ./a"
    assert_fails "path.isabs '~/a'"
    assert_fails "path.isabs ''"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'path.isabs /a/b'
}
