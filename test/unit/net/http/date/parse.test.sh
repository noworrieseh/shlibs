# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.date.parse
# import: net.http.date.format

test_three_forms() {
    net.http.date.parse 'Sun, 06 Nov 1994 08:49:37 GMT' v; assert_eq 784111777 "$v" "IMF-fixdate"
    net.http.date.parse 'Sunday, 06-Nov-94 08:49:37 GMT' v; assert_eq 784111777 "$v" "RFC 850"
    net.http.date.parse 'Sun Nov  6 08:49:37 1994' v; assert_eq 784111777 "$v" "asctime"
    net.http.date.parse 'Thu, 29 Feb 2024 23:59:59 GMT' v; assert_eq 1709251199 "$v"
    net.http.date.parse 'Wed, 09-Aug-08 09:08:07 GMT' v; assert_eq 1218272887 "$v" "08 and 09 are not octal"
    assert_out 784111777 "net.http.date.parse 'Sun, 06 Nov 1994 08:49:37 GMT'"
}
test_roundtrip() { net.http.date.format 1763170000 d; net.http.date.parse "$d" v; assert_eq 1763170000 "$v"; }
test_not_a_date() {
    assert_rc 1 "net.http.date.parse 'yesterday' v"
    assert_rc 1 "net.http.date.parse 'Sun, 06 Foo 1994 08:49:37 GMT' v"
    assert_rc 1 "net.http.date.parse 'Sun, 06 Nov 1994 8:49 GMT' v"
    assert_rc 2 "net.http.date.parse x 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 2500 200 "net.http.date.parse 'Sun, 06 Nov 1994 08:49:37 GMT' v"; }