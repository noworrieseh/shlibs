# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.mtime
# import: ext.fs.settimes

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

# __fs_file_statns fills the nanoseconds within each time; __fs_file_statall the same, except in zsh, which has none
# from zstat (there the four are empty).
test_statns_and_statall_nanoseconds() {
    : > n
    ext.fs.settimes 1600000000.25 1600000100.5 n || return 0    # no tool here sets a fraction
    __fs_file_statns n; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1600000000 "$__fst_atime"; assert_eq 250000000 "$__fst_atime_ns"
    assert_eq 1600000100 "$__fst_mtime"; assert_eq 500000000 "$__fst_mtime_ns"
    assert_match "$__fst_ctime_ns" '^[0-9]+$'; assert_match "$__fst_btime_ns" '^[0-9]+$'
    __fs_file_statall n; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1600000100 "$__fst_mtime"
    case $SHLIBS_SHELL in
        zsh) assert_eq '' "$__fst_mtime_ns" ;;
        *) assert_eq 500000000 "$__fst_mtime_ns" ;;
    esac
}

test_perf() {
    : > f
    case $TEST_SHELL in zsh) _b=250 ;; *) _b=25000 ;; esac
    assert_perf "$_b" 20 'fs.file.mtime f v'
}
