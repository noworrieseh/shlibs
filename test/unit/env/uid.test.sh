# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.uid

test_uid() {
    env.uid u
    assert_eq "$(id -u)" "$u"
    assert_out "$(id -u)" "env.uid"
    assert_rc 2 "env.uid 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash|ksh) _budget=5000 ;;   # dash and ksh93 have no EUID: one id -u process, about 1.4 ms
        *)  _budget=250 ;;
    esac
    assert_perf "$_budget" 500 'env.uid u'
}
