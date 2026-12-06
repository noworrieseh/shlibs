# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.rand

# env.rand is an alias of rand.rand (lib/rand); its behaviour is tested there.
test_alias_gives_a_number() {
    env.rand r
    case $r in ''|*[!0123456789]*) fail "not a number [$r]" ;; esac
    assert_ok "[ $r -ge 0 ] && [ $r -le 32767 ]"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 500 'env.rand r'
}
