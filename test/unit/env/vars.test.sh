# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.vars
# import: data.map

test_map_gets_exported_variables() {
    export SHLIBS_TEST_VARS='a b'
    SHLIBS_TEST_VARS_PLAIN='not exported'
    env.vars M
    data.map.get M SHLIBS_TEST_VARS v
    assert_eq 'a b' "$v"
    data.map.get M PATH p
    assert_nonempty "$p"
    assert_rc 1 'data.map.has M SHLIBS_TEST_VARS_PLAIN'
}

test_values_are_exact() {
    SHLIBS_TEST_VARS='line one
line "two" $HOME'
    export SHLIBS_TEST_VARS
    env.vars M
    data.map.get M SHLIBS_TEST_VARS v
    assert_eq "$SHLIBS_TEST_VARS" "$v"
    assert_rc 0 'data.map.has M SHLIBS_TEST_VARS'
}

test_empty_value() {
    export SHLIBS_TEST_VARS=
    env.vars M
    assert_rc 0 'data.map.has M SHLIBS_TEST_VARS'
    data.map.get M SHLIBS_TEST_VARS v
    assert_eq '' "$v"
}

test_existing_map_keeps_other_keys() {
    data.map.global M
    data.map.set M keep me SHLIBS_TEST_VARS old
    export SHLIBS_TEST_VARS=new
    env.vars M
    data.map.get M keep v
    assert_eq me "$v"
    data.map.get M SHLIBS_TEST_VARS v
    assert_eq new "$v"
}

test_map_is_created() {
    data.map.undeclare M 2>/dev/null
    env.vars M
    assert_rc 0 'data.map.ismap M'
}

test_prints_name_value_lines() {
    export SHLIBS_TEST_VARS='a b'
    SHLIBS_TEST_VARS_PLAIN='not exported'
    local out nl='
'
    out=$(env.vars)
    case "$nl$out$nl" in
        *"${nl}SHLIBS_TEST_VARS=a b$nl"*) ;;
        *) fail "exported variable missing from the printed environment" ;;
    esac
    case "$nl$out$nl" in
        *"${nl}PATH="*) ;;
        *) fail "PATH missing from the printed environment" ;;
    esac
    case "$nl$out$nl" in
        *"SHLIBS_TEST_VARS_PLAIN="*) fail "unexported variable printed" ;;
    esac
}

test_map_form_prints_nothing() {
    assert_eq '' "$(env.vars M)"
}

test_taken_name_that_is_not_a_map() {
    M=scalar
    assert_rc 2 'env.vars M'
    assert_eq scalar "$M"
}

test_readonly_map() {
    data.map.global M
    data.map.readonly M
    assert_rc 1 'env.vars M'
}

test_bad_arguments() {
    assert_rc 2 'env.vars M extra'
    assert_rc 2 "env.vars 'bad name'"
    assert_rc 2 "env.vars ''"
}

test_leaves_no_variables() {
    export SHLIBS_TEST_VARS=1
    env.vars M
    assert_no_vars __env_vars_
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.map.global V
    case $TEST_SHELL in
        bash3) _b=250000 ;;   # the emulated map copies every pair into several variables
        zsh)   _b=50000 ;;
        bash)  _b=100000 ;;   # env.names runs export -p in a subshell
        dash)    _b=100000 ;;
        *)     _b=25000 ;;
    esac
    assert_perf "$_b" 10 'env.vars V'
}
