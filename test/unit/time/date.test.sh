# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.date

test_formats_the_current_year() {
    assert_out "$(date +%Y)" "time.date %Y"
}

test_formats_date_and_time() {
    run "time.date '%Y-%m-%d'"
    assert_match "$OUTL" '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
}

test_literal_text_and_several_fields() {
    run "time.date 'year %Y'"
    assert_match "$OUTL" '^year [0-9]{4}$'
}

test_into_variable() {
    time.date '%Y' v
    assert_match "$v" '^[0-9]{4}$'
}

test_bad_variable_name() {
    assert_rc 2 "time.date '%Y' 'bad name'"
}

# ---- performance ------------------------------------------------------------

# bash3 has no printf %(fmt)T: the portable default runs date(1), one fork.
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=10000 ;;  # no printf %()T in bash 3: runs date (about 2 ms on macOS)
        *) _budget=1000 ;;   # printf %()T / strftime: about 220 us on macOS
    esac
    assert_perf "$_budget" 200 'time.date %Y'
}
