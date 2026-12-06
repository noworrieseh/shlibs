# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.mtime

test_mtime() {
    : > f
    touch -t 202001020304.05 f
    fs.file.mtime f t
    case $(uname) in
        Darwin) e=$(date -j -f '%Y%m%d%H%M.%S' 202001020304.05 +%s) ;;
        *)      e=$(date -d '2020-01-02 03:04:05' +%s) ;;
    esac
    assert_eq "$e" "$t"
}

test_failures() {
    assert_rc 1 "fs.file.mtime nosuch"
    : > f
    assert_rc 2 "fs.file.mtime f 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > f
    case $TEST_SHELL in zsh) _b=250 ;; *) _b=25000 ;; esac
    assert_perf "$_b" 20 'fs.file.mtime f v'
}
