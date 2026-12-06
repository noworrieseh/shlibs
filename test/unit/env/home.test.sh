# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.home

test_home() {
    env.home h
    assert_eq "$HOME" "$h"
}

test_without_HOME() {
    myhome=$(eval "echo ~$(id -un)")
    (HOME=; USER=$(id -un); env.home h; printf %s "$h" > out)
    assert_eq "$myhome" "$(cat out)"
}

test_bad_outvar() {
    assert_rc 2 "env.home 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'env.home h'
}
