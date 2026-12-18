# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.parts
# import: data.array.length
# import: data.array.get
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_parts_of_a_known_epoch() {
    data.array.global P
    export TZ=UTC0
    time.parts 1700000000 P
    assert_eq '2023|11|14|22|13|20|2|318|' "$(contents P)"
}

test_epoch_zero() {
    data.array.global P
    export TZ=UTC0
    time.parts 0 P
    assert_eq '1970|1|1|0|0|0|4|1|' "$(contents P)"
}

test_negative_epoch() {
    data.array.global P
    export TZ=UTC0
    time.parts -1 P
    assert_eq '1969|12|31|23|59|59|3|365|' "$(contents P)"
}

test_bad_epoch() {
    assert_rc 2 'time.parts tomorrow P'
}

test_bad_array_name() {
    assert_rc 2 'time.parts 0 1bad'
}

test_missing_arguments() {
    assert_rc 2 'time.parts 0'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global P
    case $TEST_SHELL in
        bash3|dash) _budget=50000 ;;  # portable format runs perl
        *) _budget=5000 ;;
    esac
    assert_perf "$_budget" 50 'time.parts 1700000000 P'
}
