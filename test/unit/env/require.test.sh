# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.require

test_all_set() {
    A=1; B=2
    assert_ok "env.require A B"
}

test_missing_named_together() {
    A=1; B=; unset C
    run "env.require A B C"
    assert_eq 1 "$RC"
    assert_contains "$ERR" 'env.require: not set: B C'
}

test_quiet() {
    unset C
    run "env.require -q C"
    assert_eq 1 "$RC"
    assert_eq '' "$ERR"
}

test_bad_arguments() {
    assert_rc 2 "env.require"
    assert_rc 2 "env.require 'bad name'"
    assert_rc 2 "env.require -x A"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    A=1; B=2; C=3
    assert_perf 500 500 'env.require A B C'
}
