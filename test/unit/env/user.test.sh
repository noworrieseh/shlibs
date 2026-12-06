# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.user

test_user() {
    env.user u
    assert_eq "${USER:-$(id -un)}" "$u"
}

test_fallbacks() {
    (unset USER; LOGNAME=fromlogname; env.user u; printf %s "$u" > out)
    assert_eq fromlogname "$(cat out)"
    (unset USER LOGNAME; env.user u; printf %s "$u" > out)
    assert_eq "$(id -un)" "$(cat out)"
}

test_bad_outvar() {
    assert_rc 2 "env.user 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'env.user u'
}
