# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha256.init
# import: crypto.hash.sha256.update
# import: crypto.hash.sha256.final
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_abc_and_spent() {
    data.array.local A O
    h 616263 A
    crypto.hash.sha256.init st; crypto.hash.sha256.update st A
    crypto.hash.sha256.final st O; assert_eq 0 $?
    assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$(hx O)"
    assert_empty "$st" "the state is spent"
    assert_rc 2 'crypto.hash.sha256.final st O' "a spent state cannot be finished again"
    assert_rc 2 'crypto.hash.sha256.update st A' "nor fed"
}
test_bad() {
    crypto.hash.sha256.init st
    assert_rc 2 'crypto.hash.sha256.final st notarray'
    assert_rc 2 'crypto.hash.sha256.final st'
    st='x'; data.array.local O; assert_rc 2 'crypto.hash.sha256.final st O'
}
test_perf() {
    data.array.local O
    case $TEST_SHELL in
        bash) _budget=10000 ;; zsh) _budget=10000 ;; bash3) _budget=15000 ;; dash|ksh) _budget=25000 ;;   # about 4 times 3, 2.2, 3.2 and 4.2 ms
    esac
    assert_perf "$_budget" 5 'crypto.hash.sha256.init st; crypto.hash.sha256.final st O' 'padding and one block'
}
