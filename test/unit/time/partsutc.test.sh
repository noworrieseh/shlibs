# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.partsutc
# import: data.array.length
# import: data.array.get
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_parts_of_a_known_epoch() {
    data.array.global P
    time.partsutc 1700000000 P
    assert_eq '2023|11|14|22|13|20|2|318|' "$(contents P)"
}

test_epoch_zero() {
    data.array.global P
    time.partsutc 0 P
    assert_eq '1970|1|1|0|0|0|4|1|' "$(contents P)"
}

test_negative_epoch() {
    data.array.global P
    time.partsutc -1 P
    assert_eq '1969|12|31|23|59|59|3|365|' "$(contents P)"
}

test_leap_day() {
    data.array.global P
    time.partsutc 1709208000 P
    assert_eq '2024|2|29|12|0|0|4|60|' "$(contents P)"
}

test_bad_epoch() {
    assert_rc 2 'time.partsutc tomorrow P'
}

test_bad_array_name() {
    assert_rc 2 'time.partsutc 0 1bad'
}

test_missing_arguments() {
    assert_rc 2 'time.partsutc 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global P
    case $TEST_SHELL in
        dash) _budget=2500 ;;  # portable array emulation
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 500 'time.partsutc 1700000000 P'
}
