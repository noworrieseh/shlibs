# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version

n() { version.normalize "$1" R; assert_eq "$2" "$R" "$1"; }

test_normalize() {
    n v4.03 4.3.0
    n 4 4.0.0
    n 1.2.3.4 1.2.3.4
    n 007.000.010 7.0.10
    n 1.0-rc.1+b5 1.0.0-rc.1+b5
    n V2+build 2.0.0+build
    assert_eq 4.3.0 "$(version.normalize 4.3)"
}

test_errors() {
    assert_rc 2 'version.normalize 1.x'
    assert_rc 2 'version.normalize'
    assert_rc 2 "version.normalize 1 'bad name'"
}

test_perf() {
    assert_perf 1000 200 'version.normalize v4.03 R'
}
