# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.stream.open
# import: fs.stream.read
# import: fs.stream.close
# import: data.array

test_close_empties_the_handle() {
    printf abc >f
    fs.stream.open h f
    assert_nonempty "$h"
    fs.stream.close h; assert_eq 0 $?
    assert_eq "" "$h"
}

test_closing_twice_is_fine() {
    printf abc >f
    fs.stream.open h f
    fs.stream.close h; assert_eq 0 $?
    fs.stream.close h; assert_eq 0 $?
}

test_read_after_close_is_a_usage_error() {
    data.array.global A
    printf abc >f
    fs.stream.open h f
    fs.stream.close h
    assert_rc 2 "fs.stream.read h 4 A"
}

test_bad_arguments() {
    assert_rc 2 "fs.stream.close 'bad name'"
    assert_rc 2 'fs.stream.close'
    assert_rc 2 'fs.stream.close h extra'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 200 'h=x; fs.stream.close h'
}
