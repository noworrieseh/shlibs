# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.unset

test_unset() {
    A=1; export B=2
    env.unset A B
    assert_eq unset "${A-unset}"
    assert_eq unset "${B-unset}"
    assert_eq '' "$(sh -c 'printf %s "${B-}"')"
}

test_already_unset_is_fine() {
    unset A
    assert_ok "env.unset A"
}

test_nothing_unset_on_a_bad_name() {
    A=1
    assert_rc 2 "env.unset A UID"
    assert_eq 1 "$A"
    assert_rc 2 "env.unset"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'X=1; env.unset X'
}
