# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version

test_eq_ne() {
    assert_ok 'version.eq 1.0 1.0.0'; assert_rc 1 'version.eq 1.0 1.0.1'
    assert_ok 'version.eq 1.0.0+a 1.0.0+b'
    assert_ok 'version.ne 1.0 1.0.1'; assert_rc 1 'version.ne 1 1.0'
}

test_lt_le() {
    assert_ok 'version.lt 4.3.2 5.0.0'; assert_rc 1 'version.lt 5.0.0 4.3.2'; assert_rc 1 'version.lt 5 5.0'
    assert_ok 'version.le 5 5.0'; assert_ok 'version.le 4.9 4.10'; assert_rc 1 'version.le 4.10 4.9'
}

test_gt_ge() {
    assert_ok 'version.gt 4.10 4.9'; assert_rc 1 'version.gt 4.9 4.10'; assert_rc 1 'version.gt 1 1.0'
    assert_ok 'version.ge 1 1.0'; assert_ok 'version.ge 1.0.0 1.0.0-rc.1'; assert_rc 1 'version.ge 1.0.0-rc.1 1.0.0'
}

test_atleast() {
    assert_rc 1 'version.atleast 4.3.2 5.0.0'
    assert_ok 'version.atleast 5.0.0 4.3.2'
    assert_ok 'version.atleast 5.0 5.0.0'
    assert_ok 'version.atleast v5.3.15 4.3'
}

test_between() {
    assert_ok 'version.between 4.5 4.0 5.0'
    assert_ok 'version.between 4.0 4.0 5.0'
    assert_rc 1 'version.between 5.0 4.0 5.0'
    assert_rc 1 'version.between 3.9 4.0 5.0'
    assert_ok 'version.between 5.0.0-rc.1 4.0 5.0'
}

test_not_a_version() {
    for f in eq ne lt le gt ge atleast; do
        assert_rc 2 "version.$f 1.x 2"
        assert_rc 2 "version.$f 2 ''"
    done
    assert_rc 2 'version.between 4 x 5'
}

test_wrong_arguments() {
    for f in eq ne lt le gt ge atleast; do
        assert_rc 2 "version.$f 1"
        assert_rc 2 "version.$f 1 2 3"
    done
    assert_rc 2 'version.between 1 2'
}

test_perf() {
    assert_perf 1000 200 'version.atleast 4.3.2 5.0.0'
}
