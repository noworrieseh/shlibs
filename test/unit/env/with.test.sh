# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.with

show() { printf '%s|%s' "${W1-unset}" "${W2-unset}"; }
child() { sh -c 'printf %s "${W1-unset}"'; }

test_set_for_the_command_and_restored() {
    W1=old; unset W2
    run "env.with W1=new W2=x -- show"
    assert_eq 'new|x' "$OUT"
    env.with W1=new W2=x -- show >/dev/null
    assert_eq old "$W1"
    assert_eq unset "${W2-unset}"
}

test_exported_to_children() {
    unset W1
    assert_eq inside "$(env.with W1=inside -- child)"
    assert_eq unset "${W1-unset}"
}

test_export_state_restored() {
    W1=notexported
    env.with W1=x -- :
    assert_eq unset "$(child)"
    export W1=exported
    env.with W1=x -- :
    assert_eq exported "$(child)"
}

test_status_of_the_command() {
    env.with W1=1 -- sh -c 'exit 5'
    assert_eq 5 $?
}

test_nested() {
    W1=a
    inner() { printf '%s,' "$W1"; env.with W1=c -- show2; printf ',%s' "$W1"; }
    show2() { printf '%s' "$W1"; }
    run "env.with W1=b -- inner"
    assert_eq 'b,c,b' "$OUT"
    assert_eq a "$W1"
}

test_values_with_equals_and_spaces() {
    run "env.with 'W1=a=b c' -- show"
    assert_eq 'a=b c|unset' "$OUT"
}

test_usage() {
    assert_rc 2 "env.with W1=1 show"
    assert_rc 2 "env.with W1=1 --"
    assert_rc 2 "env.with notapair -- show"
    assert_rc 2 "env.with UID=0 -- show"
    W1=keep
    env.with W1=x 'bad name=y' -- show 2>/dev/null
    assert_eq keep "$W1"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    noop() { :; }
    _b=1000
    assert_perf "$_b" 50 'env.with W1=1 -- noop'
}
