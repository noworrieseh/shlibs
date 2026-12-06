# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version

b() { version.bump "$1" "$2" R; assert_eq "$3" "$R" "$1 $2"; }

test_bump() {
    b 4.3.2 major 5.0.0; b 4.3.2 minor 4.4.0; b 4.3.2 patch 4.3.3
    b 1.9.9 patch 1.9.10; b 1.9 minor 1.10.0; b 99 major 100.0.0; b 4 minor 4.1.0
}

test_prefix_and_extra_numbers() {
    b v1.2.3 patch v1.2.4
    b 1.2.3.4 minor 1.3.0.0
    b 1.2.3.4 patch 1.2.4.0
    b 01.02.03 patch 1.2.4
}

test_prerelease_and_build() {
    b 2.0.0-rc.1 major 2.0.0
    b 2.1.0-rc.1 major 3.0.0
    b 1.3.0-beta minor 1.3.0
    b 1.3.1-beta minor 1.4.0
    b 1.2.3-beta patch 1.2.3
    b 1.2.3+b5 patch 1.2.4
}

test_long_number() {
    b 99999999999999999999.1 major 100000000000000000000.0.0
}

test_printed() { assert_eq 5.0.0 "$(version.bump 4.3.2 major)"; }

test_errors() {
    assert_rc 2 'version.bump 1.x major'
    assert_rc 2 'version.bump 1.2.3 build'
    assert_rc 2 'version.bump 1.2.3'
    assert_rc 2 "version.bump 1.2.3 major 'bad name'"
}

test_perf() {
    assert_perf 2500 200 'version.bump 4.3.2 minor R'
}
