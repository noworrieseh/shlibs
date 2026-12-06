# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.usecolor

test_rules() {
    unset NO_COLOR CLICOLOR_FORCE
    TERM=xterm
    assert_fails "env.usecolor 1 >/dev/null"
    CLICOLOR_FORCE=1
    assert_ok "env.usecolor 1 >/dev/null"
    NO_COLOR=1
    assert_fails "env.usecolor 1 >/dev/null"
    unset NO_COLOR
    CLICOLOR_FORCE=0
    assert_fails "env.usecolor 1 >/dev/null"
    unset CLICOLOR_FORCE
    TERM=dumb
    assert_fails "env.usecolor"
}

test_bad_fd() {
    assert_rc 2 "env.usecolor x"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    unset NO_COLOR CLICOLOR_FORCE
    assert_perf 50 1000 'env.usecolor'
}
