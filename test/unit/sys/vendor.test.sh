# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.vendor

test_names_a_vendor() {
    run 'sys.vendor'
    assert_nonempty "$OUTL"
    case $OUTL in
        unknown) assert_eq 1 "$RC" ;;
        *)       assert_eq 0 "$RC" ;;
    esac
}

test_lower_case() {
    sys.vendor _v
    case $_v in *[ABCDEFGHIJKLMNOPQRSTUVWXYZ]*) fail "not lower case: $_v" ;; esac   # [A-Z] takes in lower case in a UTF-8 locale (bash 3.2)
}

test_apple_on_macos() {
    [ "$(uname -s)" = Darwin ] || return 0
    assert_out apple 'sys.vendor'
}

test_into_variable() {
    sys.vendor _v
    assert_eq "$(sys.vendor)" "$_v"
}

test_cached() {
    sys.vendor _a
    __sys_vendor_v=sentinel
    sys.vendor _b
    assert_eq sentinel "$_b"
}

test_bad_variable_name() {
    assert_rc 2 'sys.vendor 1bad'
    assert_rc 2 'sys.vendor "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 50 'sys.vendor _v'   # cached: no process
}

# The first call: $OSTYPE or a sysfs read on macOS and Linux, so usually no process.
test_perf_first_call() {
    assert_perf 10000 10 'unset __sys_vendor_v; sys.vendor _v'
}
