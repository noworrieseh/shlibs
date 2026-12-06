# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.mode

test_mode() {
    : > f
    chmod 640 f; fs.file.mode f m; assert_eq 640 "$m" "640"
    chmod 4755 f; fs.file.mode f m; assert_eq 4755 "$m" "4755"
}

test_symlink_itself() {
    : > f; chmod 600 f; ln -s f l
    fs.file.mode l m
    assert_ne 600 "$m"
}

test_failures() {
    assert_rc 1 "fs.file.mode nosuch"
    : > f
    assert_rc 2 "fs.file.mode f 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > f
    case $TEST_SHELL in zsh) _b=250 ;; *) _b=25000 ;; esac
    assert_perf "$_b" 20 'fs.file.mode f v'
}
