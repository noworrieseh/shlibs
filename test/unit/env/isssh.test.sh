# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.isssh

test_ssh() {
    unset SSH_CONNECTION SSH_CLIENT SSH_TTY
    assert_fails "env.isssh"
    SSH_TTY=/dev/ttys001
    assert_ok "env.isssh"
    unset SSH_TTY
    SSH_CONNECTION='1.2.3.4 5 6.7.8.9 22'
    assert_ok "env.isssh"
    unset SSH_CONNECTION
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.isssh'
}
