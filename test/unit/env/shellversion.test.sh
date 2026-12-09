# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.shellversion

test_version() {
    local _rc
    env.shellversion r
    _rc=$?
    case $TEST_SHELL in
        sh)
            # dash has no version variable, so the loader records an empty one
            assert_eq 1 "$_rc"
            assert_empty "$r"
            ;;
        zsh) assert_eq 0 "$_rc"; assert_eq "$ZSH_VERSION" "$r" ;;
        ksh) assert_eq 0 "$_rc"; assert_eq "$KSH_VERSION" "$r" ;;   # ksh93: the same text as ${.sh.version}
        *)   assert_eq 0 "$_rc"; assert_eq "$BASH_VERSION" "$r" ;;
    esac
}

test_bad_outvar() {
    assert_rc 2 "env.shellversion 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 1000 'env.shellversion r'
}
