# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.valid
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_byte_arrays() { data.array.declare A 0 1 255 72; assert_ok "data.bytes.valid A"; data.bytes.valid A l; assert_eq "0 1 255 72" "$l"; }
test_empty_array() { data.array.declare E; assert_ok "data.bytes.valid E"; }
test_not_an_array_is_status_2() { assert_rc 2 "data.bytes.valid NONE"; _s=1; assert_rc 2 "data.bytes.valid _s"; }
test_not_bytes() {
    for v in 256 999 1000 -1 01 00 x '' ' 1' '1 2' '$(x)' '1|2' '1,2' 0x10 +5 99999999999999999999; do
        data.array.undeclare B 2>/dev/null; data.array.declare B 1 "$v"
        assert_fails "data.bytes.valid B" "[$v]"
    done
}
test_bad_name() { assert_rc 2 "data.bytes.valid 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 160-210 us: data.array.join, data.array.length, the patterns
    data.array.declare A 1 2 3 4 5 6 7 8
    assert_perf 1000 500 "data.bytes.valid A l"
}
