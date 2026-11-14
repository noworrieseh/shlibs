# import: bytes.valid
# import: array
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_byte_arrays() { array.declare A 0 1 255 72; assert_ok "bytes.valid A"; bytes.valid A l; assert_eq "0 1 255 72" "$l"; }
test_empty_and_absent_arrays() { array.declare E; assert_ok "bytes.valid E"; assert_ok "bytes.valid NONE"; }
test_not_bytes() {
    for v in 256 999 1000 -1 01 00 x '' ' 1' '1 2' '$(x)'; do
        array.undeclare B 2>/dev/null; array.declare B 1 "$v"
        assert_fails "bytes.valid B" "[$v]"
    done
}
test_bad_name() { assert_rc 2 "bytes.valid 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 160-210 us: array.join, array.length, the patterns
    array.declare A 1 2 3 4 5 6 7 8
    assert_perf 1000 500 "bytes.valid A l"
}
