# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version

yes_() { for _r in "$@"; do assert_ok "version.satisfies '$V' '$_r'"; done; }
no_() { for _r in "$@"; do assert_rc 1 "version.satisfies '$V' '$_r'"; done; }

test_comparisons() {
    V=4.5.1
    yes_ '>=4.3' '>4.5.0' '<5' '<=4.5.1' '=4.5.1' '==4.5.1' '4.5.1' '!=4.5.0' 'v4.5.1' '>= 4.3' '< 5'
    no_  '<4.5.1' '>4.5.1' '=4.5.0' '!=4.5.1' '>=5' '<=4.5.0'
}

test_partial_comparisons() {
    V=4.3.9
    yes_ '<=4.3' '>=4.3' '<4.4' '>4.2'
    no_  '>4.3' '<4.3' '<=4.2'
    V=4.4.0
    yes_ '>4.3'
    no_ '<=4.3'
}

test_x_ranges() {
    V=4.5.1
    yes_ 4 4.x 4.X '4.*' 4.5 4.5.x '*' x '' 4.x.x
    no_ 5 5.x 4.6.x 4.4
    V=4.0.0; yes_ 4.x
    V=5.0.0-rc.1; no_ 4.x
}

test_tilde() {
    V=1.2.3; yes_ '~1.2.3' '~1.2' '~1' '~1.x'
    V=1.2.9; yes_ '~1.2.3'
    V=1.3.0; no_ '~1.2.3' '~1.2'; yes_ '~1'
    V=1.2.2; no_ '~1.2.3'
    V=1.3.0-beta; no_ '~1.2'
}

test_caret() {
    V=1.9.9; yes_ '^1.2.3' '^1' '^1.x'
    V=2.0.0; no_ '^1.2.3' '^1'
    V=2.0.0-rc.1; no_ '^1.2.3'
    V=0.2.9; yes_ '^0.2.3'
    V=0.3.0; no_ '^0.2.3'
    V=0.0.3; yes_ '^0.0.3'
    V=0.0.4; no_ '^0.0.3'
    V=0.0.9; yes_ '^0.0'
    V=0.1.0; no_ '^0.0'
    V=0.9.0; yes_ '^0' '^0.x'
    V=1.0.0; no_ '^0' '^0.x'
    V=0.0.0; yes_ '^0.0.0'
    V=0.0.1; no_ '^0.0.0'
}

test_hyphen() {
    V=4.3.0; yes_ '4.3 - 5.1'
    V=5.1.9; yes_ '4.3 - 5.1'
    V=5.2.0; no_ '4.3 - 5.1'
    V=5.1.0; yes_ '4.3.0 - 5.1.0'
    V=5.1.1; no_ '4.3.0 - 5.1.0'
    V=4.2.9; no_ '4.3 - 5.1'
}

test_and_or() {
    V=4.5.1
    yes_ '>=4.3 <5' '>=4.3, <5' '>=4.3,<5' '<4 || >=4.5' '^1 || ^2 || ^4' '^1||^4'
    no_ '>=4.3 <4.5' '<4 || >5' '^1 || ^2'
}

test_prerelease_versions() {
    V=1.0.0-rc.1
    yes_ '>=1.0.0-beta' '<1.0.0' '1.0.0-rc.1' '~1.0.0-rc.0'
    no_ '>=1.0.0' '^1.0.0'
    V=4.5.0-beta; yes_ '^4.2'
}

test_long_numbers() {
    V=123456789012345678901.2; yes_ '>=123456789012345678900' '^123456789012345678901'
    no_ '^123456789012345678902'
}

test_bad_range() {
    V=4.5.1
    for _r in bogus '>=' '4.x.1' '4.5.1 -' '>>4' '1.2.x-rc' '>=4 || bogus' '~>1.2'; do
        assert_rc 2 "version.satisfies '$V' '$_r'"
    done
}

test_bad_version() {
    assert_rc 2 "version.satisfies 4.x '>=4'"
    assert_rc 2 "version.satisfies '' '*'"
}

test_wrong_arguments() {
    assert_rc 2 'version.satisfies 1'
    assert_rc 2 'version.satisfies 1 2 3'
}

test_perf() {
    assert_perf 5000 100 "version.satisfies 4.5.1 '>=4.3 <5 || ^6'"
}
