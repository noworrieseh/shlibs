# import: file.isnewer

test_newer() {
    : > old
    touch -t 202001010000 old
    : > new
    assert_ok "file.isnewer new old"
    assert_fails "file.isnewer old new"
}

test_missing() {
    : > a
    assert_ok "file.isnewer a nosuch"
    assert_fails "file.isnewer nosuch a"
    assert_rc 2 "file.isnewer a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > a; : > b
    assert_perf 100 500 'file.isnewer a b'
}
