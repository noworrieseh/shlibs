# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.hostname

test_hostname() {
    sys.hostname h
    assert_eq 0 $?
    case $TEST_SHELL in
        bash|bash3) assert_eq "$HOSTNAME" "$h" ;;
        zsh) assert_eq "$HOST" "$h" ;;
        *) assert_eq "$(uname -n)" "$h" ;;
    esac
}

test_bad_outvar() {
    assert_rc 2 "sys.hostname 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash|bash3|zsh) _b=50 ;;  # the shell variable is already here
        ksh) _b=50 ;;             # uname -n once, then the kept answer
        dash) _b=10000 ;;          # the portable default runs uname -n
    esac
    assert_perf "$_b" 200 'sys.hostname h'
}
