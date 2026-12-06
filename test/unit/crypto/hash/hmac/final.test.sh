# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.hmac.bytes
# import: crypto.hash.hmac.init
# import: crypto.hash.hmac.update
# import: crypto.hash.hmac.final
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_matches_one_shot() {
    data.array.local K M O W
    h 0b0b0b0b K; h 4869205468657265 M     # "Hi There"
    crypto.hash.hmac.init K st; crypto.hash.hmac.update st M
    crypto.hash.hmac.final st O; assert_eq 0 $?
    crypto.hash.hmac.bytes K M W; assert_eq "$(hx W)" "$(hx O)"
}
test_bad() {
    data.array.local K O; h 01 K
    crypto.hash.hmac.init K st
    assert_rc 2 'crypto.hash.hmac.final st notarray'
    assert_rc 2 'crypto.hash.hmac.final st'
}
test_perf() {
    data.array.local K O; h 01 K
    case $TEST_SHELL in bash) _budget=25000 ;; zsh) _budget=10000 ;; *) _budget=50000 ;; esac   # three blocks
    assert_perf "$_budget" 3 'crypto.hash.hmac.init K st; crypto.hash.hmac.final st O' 'init and final'
}
