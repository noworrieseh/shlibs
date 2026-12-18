# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.isroot

test_isroot() {
    if [ "$(id -u)" = 0 ]; then assert_ok "env.isroot"; else assert_fails "env.isroot"; fi
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash|ksh) _budget=5000 ;;   # dash and ksh93 have no EUID: env.uid runs id -u, about 1.4 ms
        *)  _budget=250 ;;
    esac
    assert_perf "$_budget" 500 'env.isroot'
}
