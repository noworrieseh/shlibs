# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha1.init
# import: crypto.hash.sha1.update
# import: crypto.hash.sha1.final
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_abc_and_spent() {
    data.array.local A O
    h 616263 A
    crypto.hash.sha1.init st; crypto.hash.sha1.update st A
    crypto.hash.sha1.final st O; assert_eq 0 $?
    assert_eq a9993e364706816aba3e25717850c26c9cd0d89d "$(hx O)"
    assert_eq 20 "$(data.array.length O)" "a SHA-1 digest is 20 bytes"
    assert_empty "$st" "the state is spent"
    assert_rc 2 'crypto.hash.sha1.final st O' "a spent state cannot be finished again"
    assert_rc 2 'crypto.hash.sha1.update st A' "nor fed"
}
test_bad() {
    crypto.hash.sha1.init st
    assert_rc 2 'crypto.hash.sha1.final st notarray'
    assert_rc 2 'crypto.hash.sha1.final st'
    st='x'; data.array.local O; assert_rc 2 'crypto.hash.sha1.final st O'
}
test_perf() {
    data.array.local O
    case $TEST_SHELL in
        bash) _budget=10000 ;; zsh) _budget=6000 ;; bash3) _budget=15000 ;; dash|ksh) _budget=15000 ;;   # about 4 times 2.0, 1.3, 3.7 and 3.0 ms: padding and one block
    esac
    assert_perf "$_budget" 5 'crypto.hash.sha1.init st; crypto.hash.sha1.final st O' 'padding and one block'
}
