# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.random

# env.random is an alias of rand.random (lib/rand); its behaviour is tested there.
test_alias_range() {
    env.random 1 6 r
    assert_ok "[ $r -ge 1 ] && [ $r -le 6 ]"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 500 'env.random 1 6 r'
}
