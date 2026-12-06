# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.check
# import: data.map

test_kills() {
    data.map.global C
    sleep 30 & p=$!
    : >r
    data.map.set C jobs "$p $TEST_DIR/r
"
    net.tls.check.kill C; assert_eq 0 $?
    assert_rc 1 "kill -0 $p 2>/dev/null"
    assert_rc 1 'net.tls.check.pending C'
    assert_rc 1 '[ -e r ]' "its result file is removed"
}
test_bad() { assert_rc 2 'net.tls.check.kill nomap'; }

test_perf() { data.map.global C; assert_perf 1000 50 'net.tls.check.kill C' 'nothing pending'; }
