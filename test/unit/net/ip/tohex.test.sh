# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.ip.tohex

test_ipv4() {
    net.ip.tohex 127.0.0.1 r; assert_eq 0 $?; assert_eq 7f000001 "$r"
    net.ip.tohex 255.255.255.255 r; assert_eq ffffffff "$r"
    net.ip.tohex 010.0.0.001 r; assert_eq 0a000001 "$r" "leading zeros are decimal"
    assert_out 0a000001 'net.ip.tohex 10.0.0.1'
}
test_ipv6() {
    net.ip.tohex ::1 r; assert_eq 00000000000000000000000000000001 "$r"
    net.ip.tohex :: r; assert_eq 00000000000000000000000000000000 "$r"
    net.ip.tohex 2001:DB8::1 r; assert_eq 20010db8000000000000000000000001 "$r"
    net.ip.tohex 1:2:3:4:5:6:7:8 r; assert_eq 00010002000300040005000600070008 "$r"
    net.ip.tohex 1:2:3:4:5:6:7:: r; assert_eq 00010002000300040005000600070000 "$r"
    net.ip.tohex fe80::abcd:1 r; assert_eq fe8000000000000000000000abcd0001 "$r"
    net.ip.tohex 0:0:0:0:0:0:0:1 r; assert_eq 00000000000000000000000000000001 "$r"
}
test_ipv4_in_ipv6() {
    net.ip.tohex ::ffff:1.2.3.4 r; assert_eq 00000000000000000000ffff01020304 "$r"
    net.ip.tohex 64:ff9b::192.0.2.33 r; assert_eq 0064ff9b0000000000000000c0000221 "$r"
    net.ip.tohex 1:2:3:4:5:6:1.2.3.4 r; assert_eq 00010002000300040005000601020304 "$r"
}
test_invalid() {
    local a
    for a in '' 1.2.3 1.2.3.4.5 256.0.0.1 1..2.3 .1.2.3 1.2.3. 1.2.3.x 1000.0.0.1 \
             1:2:3:4:5:6:7 1:2:3:4:5:6:7:8:9 1::2::3 ':::' 1:::2 ::1:2:3:4:5:6:7:8 12345::1 \
             fe80::1%en0 '[::1]' ::g 1.2::3 ::1.2.3 :1::; do
        r=keep
        net.ip.tohex "$a" r && fail "accepted '$a'"
        assert_eq keep "$r" "'$a' leaves OUTVAR alone"
    done
}
test_bad_arguments() {
    assert_rc 2 'net.ip.tohex'
    assert_rc 2 "net.ip.tohex ::1 'a b'"
    assert_rc 2 'net.ip.tohex ::1 r x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 200 'net.ip.tohex 192.168.1.20 r' 'IPv4'
    assert_perf 1000 200 'net.ip.tohex 2001:db8::ffff:1.2.3.4 r' 'IPv6'
}
