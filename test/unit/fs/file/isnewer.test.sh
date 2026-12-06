# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.isnewer

test_newer() {
    : > old
    touch -t 202001010000 old
    : > new
    assert_ok "fs.file.isnewer new old"
    assert_fails "fs.file.isnewer old new"
}

test_missing() {
    : > a
    assert_ok "fs.file.isnewer a nosuch"
    assert_fails "fs.file.isnewer nosuch a"
    assert_rc 2 "fs.file.isnewer a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > a; : > b
    assert_perf 100 500 'fs.file.isnewer a b'
}
