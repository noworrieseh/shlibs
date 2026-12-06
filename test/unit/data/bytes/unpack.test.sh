# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.unpack
# import: data.bytes.pack
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

up() { data.array.isarray U || data.array.global U; want=$1; shift; data.bytes.unpack "$@"; rc=$?; assert_eq 0 "$rc" "unpack $*"; assert_eq "$want" "$(contents U)" "unpack $*"; }
test_integers() {
    data.array.declare A 1 2 0 255 255 255 255 120 86 52 18
    up "1|2|-1|305419896|" '<BHiI' A U
    up "-1|" 'b' A U 4
}
test_big_endian() { data.array.declare A 18 52 86 120; up "305419896|" '>I' A U; up "4660|" '!H' A U; }
test_signed_and_unsigned() {
    data.array.declare A 255 255 255 255 255 255 255 255
    up "-1|" '<q' A U
    up "18446744073709551615|" '<Q' A U
    up "65535|-1|" '<Hh' A U 4
}
test_offset_and_padding() { data.array.declare A 9 9 1 0 2; up "1|2|" '<BxB' A U 2; }
test_strings_stop_at_nul() { data.array.declare A 104 105 0 120 65 0; up "hi|A||" '4scc' A U; }
test_bools() { data.array.declare A 0 1 7; up "0|1|1|" '3?' A U; }
test_round_trip_with_pack() {
    data.array.global P
    data.bytes.pack '>bBhHiIqQ4s' P -5 200 -300 60000 -70000 4000000000 -9000000000 18000000000000000000 abc
    up "-5|200|-300|60000|-70000|4000000000|-9000000000|18000000000000000000|abc|" '>bBhHiIqQ4s' P U
}
test_too_short() { data.array.declare A 1 2 3; data.array.declare U keep; assert_rc 1 "data.bytes.unpack '<I' A U"; assert_rc 1 "data.bytes.unpack '<H' A U 2"; assert_eq "keep|" "$(contents U)"; }
test_bad_arguments() {
    data.array.declare A 1 2
    assert_rc 2 "data.bytes.unpack 'z' A U"
    assert_rc 2 "data.bytes.unpack 'B' A 'bad name'"
    assert_rc 2 "data.bytes.unpack 'B' A U x"
    data.array.declare X 1 999
    assert_rc 2 "data.bytes.unpack 'B' X U"
}

# ---- performance ------------------------------------------------------------

test_perf() { data.array.global U; data.array.declare A 1 0 2 0 0 0 3 0 0 0 0 0 0 0; assert_perf 2500 100 "data.bytes.unpack '<HIq' A U"; }
