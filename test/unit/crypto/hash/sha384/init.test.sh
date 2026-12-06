# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha384.init
# import: crypto.hash.sha384.final
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_empty_message() {
    data.array.local O
    crypto.hash.sha384.init st; assert_eq 0 $?
    crypto.hash.sha384.final st O
    assert_eq 38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b "$(hx O)" "init then final: the empty message"
}
test_bad() {
    assert_rc 2 "crypto.hash.sha384.init 'bad name'"
    assert_rc 2 'crypto.hash.sha384.init'
}
test_perf() { assert_perf 100 200 'crypto.hash.sha384.init st'; }
