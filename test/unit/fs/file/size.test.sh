# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.size

test_size() {
    printf 'hello' > f
    fs.file.size f n
    assert_eq 5 "$n"
    assert_out 5 "fs.file.size f"
}

test_failures() {
    assert_rc 1 "fs.file.size nosuch"
    assert_rc 1 "fs.file.size ''"
    : > f
    assert_rc 2 "fs.file.size f 'bad name'"
}

# ---- performance ------------------------------------------------------------

# one stat process (none in zsh)
test_perf() {
    printf 'x' > f
    case $TEST_SHELL in zsh) _b=250 ;; *) _b=25000 ;; esac
    assert_perf "$_b" 20 'fs.file.size f v'
}
