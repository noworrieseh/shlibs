# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.hmac.bytes
# import: crypto.hash.hmac.init
# import: crypto.hash.hmac.final
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_empty_message() {
    data.array.local K M O W
    h 0102 K
    crypto.hash.hmac.init K st; assert_eq 0 $?
    crypto.hash.hmac.final st O
    crypto.hash.hmac.bytes K M W
    assert_eq "$(hx W)" "$(hx O)" "init then final: the MAC of the empty message"
}
test_bad() {
    data.array.local K
    assert_rc 2 'crypto.hash.hmac.init K'
    assert_rc 2 'crypto.hash.hmac.init nokey st'
}
test_perf() {
    data.array.local K; h 0102 K
    case $TEST_SHELL in bash) _budget=10000 ;; zsh) _budget=5000 ;; *) _budget=25000 ;; esac   # the ipad block
    assert_perf "$_budget" 5 'crypto.hash.hmac.init K st' 'key and one block'
}
