# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.check
# import: data.map

test_nothing_pending() {
    data.map.global C
    net.tls.check.wait C e; assert_eq 0 $?; assert_eq '' "$e"
}
# a finished check is a result file: STATUS, then the reason
test_a_failed_result() {
    data.map.global C
    printf '1\nbad chain\n' >r; sleep 0 & p=$!
    data.map.set C jobs "$p $TEST_DIR/r
"
    data.map.set C chains '|ca|x|'
    net.tls.check.wait C e; assert_eq 1 $?
    assert_eq 'certificate check failed: bad chain' "$e"
    data.map.get C chains v; assert_eq '' "$v" "every chain forgotten"
    assert_rc 1 'net.tls.check.pending C'
}
test_bad() { assert_rc 2 'net.tls.check.wait nomap'; data.map.global C; assert_rc 2 "net.tls.check.wait C 'bad name'"; }

test_perf() { data.map.global C; assert_perf 2000 50 'net.tls.check.wait C' 'nothing pending'; }
