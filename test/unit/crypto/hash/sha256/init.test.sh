# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha256.init
# import: crypto.hash.sha256.final
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_empty_message() {
    data.array.local O
    crypto.hash.sha256.init st; assert_eq 0 $?
    crypto.hash.sha256.final st O
    assert_eq e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 "$(hx O)" "init then final: the empty message"
}
test_bad() {
    assert_rc 2 "crypto.hash.sha256.init 'bad name'"
    assert_rc 2 'crypto.hash.sha256.init'
}
test_perf() { assert_perf 100 200 'crypto.hash.sha256.init st'; }
