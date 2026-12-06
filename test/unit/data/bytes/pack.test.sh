# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.pack
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

pk() { data.array.isarray P || data.array.global P; want=$1; shift; data.bytes.pack "$@"; rc=$?; assert_eq 0 "$rc" "pack $*"; assert_eq "$want" "$(contents P)" "pack $*"; }
test_integers_little_endian() {
    pk "1|2|0|" '<BH' P 1 2
    pk "255|255|255|255|" '<i' P -1
    pk "120|86|52|18|" '<I' P 305419896
    pk "254|" 'b' P -2
}
test_big_endian() { pk "18|52|86|120|" '>I' P 305419896; pk "1|2|" '!H' P 258; pk "0|0|0|0|0|0|1|0|" '>q' P 256; }
test_64_bit_limits() {
    pk "255|255|255|255|255|255|255|127|" '<q' P 9223372036854775807
    pk "0|0|0|0|0|0|0|128|" '<q' P -9223372036854775808
    pk "255|255|255|255|255|255|255|255|" '<Q' P 18446744073709551615
    pk "0|0|0|0|0|0|0|128|" '<Q' P 9223372036854775808
}
test_counts_and_padding() { pk "1|2|3|0|0|" '3B2x' P 1 2 3; }
test_strings() {
    pk "104|105|0|0|" '4s' P hi
    pk "104|101|108|" '3s' P hello
    pk "" '0s' P anything
    pk "195|169|" '2s' P é
}
test_char_and_bool() { pk "65|1|0|0|" 'c???' P A yes 0 ''; }
test_out_of_range() {
    for c in 'B 256' 'B -1' 'b 128' 'b -129' 'H 65536' 'h -32769' 'I 4294967296' 'i 2147483648'              'q 9223372036854775808' 'q -9223372036854775809' 'Q 18446744073709551616' 'Q -1' 'B x' 'B 1.5'; do
        assert_rc 2 "data.bytes.pack '${c% *}' P '${c#* }'" "[$c]"
    done
}
test_wrong_number_of_values() { assert_rc 2 "data.bytes.pack 'BB' P 1"; assert_rc 2 "data.bytes.pack 'B' P 1 2"; assert_rc 2 "data.bytes.pack 'c' P ab"; assert_rc 2 "data.bytes.pack 's' P"; }
test_bad_arguments() { assert_rc 2 "data.bytes.pack 'z' P 1"; assert_rc 2 "data.bytes.pack 'B' 'bad name' 1"; assert_rc 2 "data.bytes.pack B"; }

# ---- performance ------------------------------------------------------------

test_perf() { data.array.global P; assert_perf 2500 100 "data.bytes.pack '<HIq' P 1 2 -3"; }
