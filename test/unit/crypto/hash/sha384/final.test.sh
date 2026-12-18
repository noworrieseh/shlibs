# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha384.init
# import: crypto.hash.sha384.update
# import: crypto.hash.sha384.final
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_abc_and_spent() {
    data.array.local A O
    h 616263 A
    crypto.hash.sha384.init st; crypto.hash.sha384.update st A
    crypto.hash.sha384.final st O; assert_eq 0 $?
    assert_eq cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 "$(hx O)"
    assert_empty "$st" "the state is spent"
    assert_rc 2 'crypto.hash.sha384.final st O' "a spent state cannot be finished again"
    assert_rc 2 'crypto.hash.sha384.update st A' "nor fed"
}
test_bad() {
    crypto.hash.sha384.init st
    assert_rc 2 'crypto.hash.sha384.final st notarray'
    assert_rc 2 'crypto.hash.sha384.final st'
    st='x'; data.array.local O; assert_rc 2 'crypto.hash.sha384.final st O'
}
test_perf() {
    data.array.local O
    case $TEST_SHELL in
        bash) _budget=18000 ;; zsh) _budget=7000 ;; bash3) _budget=26000 ;; dash|ksh) _budget=31000 ;;   # about 4 times 4.3, 1.7, 6.4 and 7.6 ms
    esac
    assert_perf "$_budget" 5 'crypto.hash.sha384.init st; crypto.hash.sha384.final st O' 'padding and one block'
}
