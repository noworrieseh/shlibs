# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.check
# import: data.map

test_pending() {
    data.map.global C
    assert_rc 1 'net.tls.check.pending C'
    data.map.set C jobs '1 f
'
    assert_rc 0 'net.tls.check.pending C'
}
test_bad() { assert_rc 2 'net.tls.check.pending nomap'; }

test_perf() { data.map.global C; assert_perf 1000 50 'net.tls.check.pending C'; }
