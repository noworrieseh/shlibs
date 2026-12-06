# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.default

test_default() {
    unset A; B=; C=keep
    env.default A one; assert_eq one "$A"
    env.default B two; assert_eq two "$B"
    env.default C three; assert_eq keep "$C"
}

test_bad_arguments() {
    assert_rc 2 "env.default A"
    assert_rc 2 "env.default 'bad name' x"
    assert_rc 2 "env.default PPID 1"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    C=set
    assert_perf 250 500 'env.default C x'
}
