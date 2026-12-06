# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.get

test_set_value() {
    X='a b'
    env.get X r
    assert_eq 0 $?
    assert_eq 'a b' "$r"
    assert_out 'a b' "env.get X"
}

test_set_but_empty_is_not_unset() {
    X=
    r=x; env.get X r
    assert_eq 0 $?
    assert_eq '' "$r"
}

test_unset() {
    unset X
    r=x; env.get X r
    assert_eq 1 $?
    assert_eq '' "$r"
}

test_default() {
    unset X
    env.get -d dflt X r
    assert_eq 0 $?
    assert_eq dflt "$r"
    X=
    env.get -d dflt X r
    assert_eq '' "$r"
}

test_bad_arguments() {
    assert_rc 2 "env.get 'bad name'"
    assert_rc 2 "env.get X 'bad name'"
    assert_rc 2 "env.get -d"
    assert_rc 2 "env.get -q X"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    X=value
    assert_perf 500 500 'env.get X r'
}
