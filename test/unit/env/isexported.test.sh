# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.isexported

test_isexported() {
    export EX1=v; NX1=v; unset UX1
    assert_ok "env.isexported EX1"
    assert_fails "env.isexported NX1"
    assert_fails "env.isexported UX1"
    assert_ok "env.isexported PATH"
    assert_rc 2 "env.isexported 'bad name'"
}

test_prefix_of_another_name_does_not_count() {
    export EXPORTED_LONGER=1; SHORT=1
    unset EXPORTED
    EXPORTED=1
    assert_fails "env.isexported EXPORTED"
}

test_value_that_looks_like_an_export_line() {
    NOTEXP=1
    export DECOY='
declare -x NOTEXP="1"
export NOTEXP=1'
    assert_fails "env.isexported NOTEXP"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    export EXP=1
    case $TEST_SHELL in zsh|bash) _b=250 ;; *) _b=25000 ;; esac
    assert_perf "$_b" 50 'env.isexported EXP'
}
