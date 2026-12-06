# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha1.init
# import: crypto.hash.sha1.final
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_empty_message() {
    data.array.local O
    crypto.hash.sha1.init st; assert_eq 0 $?
    crypto.hash.sha1.final st O
    assert_eq da39a3ee5e6b4b0d3255bfef95601890afd80709 "$(hx O)" "init then final: the empty message"
}
test_state_is_text() {
    crypto.hash.sha1.init st
    assert_eq '1732584193 4023233417 2562383102 271733878 3285377520 0' "$st" "the FIPS 180-4 initial words, TOTAL 0"
}
test_bad() {
    assert_rc 2 "crypto.hash.sha1.init 'bad name'"
    assert_rc 2 'crypto.hash.sha1.init'
    assert_rc 2 'crypto.hash.sha1.init a b'
}
test_perf() { assert_perf 100 200 'crypto.hash.sha1.init st'; }
