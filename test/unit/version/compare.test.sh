# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version

c() { version.compare "$1" "$2" R; assert_eq "$3" "$R" "$1 vs $2"; }

test_numbers() {
    c 1 2 -1; c 2 1 1; c 1 1 0
    c 4.3.2 5.0.0 -1; c 5.0.0 4.3.2 1
    c 4.10 4.9 1; c 4.9 4.10 -1
    c 1.2.3 1.2.4 -1; c 1.3 1.2.9 1
}

test_missing_numbers_are_zero() {
    c 4.3 4.3.0 0; c 4 4.0.0.0 0; c 4.3.0.1 4.3 1; c 4.3 4.3.0.1 -1
}

test_leading_zeros_and_v() {
    c 010 10 0; c 08 8 0; c 4.03 4.3 0; c v1.2.3 1.2.3 0; c V2 2.0 0
}

test_long_numbers() {
    c 123456789012345678901 123456789012345678902 -1
    c 1234567890123456789012345 999999999999999999999999 1
    c 99999999999999999999 99999999999999999999 0
    c 100000000000000000000000000001 100000000000000000000000000000 1
}

test_semver_prerelease_order() {
    set -- 1.0.0-alpha 1.0.0-alpha.1 1.0.0-alpha.beta 1.0.0-beta 1.0.0-beta.2 1.0.0-beta.11 \
           1.0.0-rc.1 1.0.0
    while [ $# -gt 1 ]; do
        c "$1" "$2" -1
        c "$2" "$1" 1
        shift
    done
}

test_prerelease_details() {
    c 1.0.0-1 1.0.0-a -1          # numbers before words
    c 1.0.0-2 1.0.0-10 -1         # numerically
    c 1.0.0-B 1.0.0-a -1          # ASCII: upper case first
    c 1.0.0-a-b 1.0.0-a 1         # "a" is a prefix of "a-b"
    c 1.0.0-rc.1 1.0.0-rc.1 0
    c 1.0-rc 1.0.0-rc 0
}

test_build_is_ignored() {
    c 1.0.0+a 1.0.0+b 0; c 1.0.0+a 1.0.0 0; c 1.0.0-rc+a 1.0.0-rc+b 0
}

test_printed() {
    assert_eq -1 "$(version.compare 4.3.2 5.0.0)"
    assert_eq 0 "$(version.compare 1 1.0)"
}

test_not_a_version() {
    R=x
    assert_rc 2 'version.compare 1.x 2'
    version.compare 1.x 2 R
    assert_eq '' "$R"
    run 'version.compare 1 bogus'
    assert_empty "$OUT"
}

test_wrong_arguments() {
    assert_rc 2 'version.compare 1'
    assert_rc 2 "version.compare 1 2 'bad name'"
}

test_perf() {
    assert_perf 1000 200 'version.compare 4.3.2 5.0.0 R'
}
