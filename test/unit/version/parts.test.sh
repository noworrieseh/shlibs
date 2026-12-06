# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version
# import: data.array

test_major_minor_patch() {
    version.major 4.3.2 R; assert_eq 4 "$R"
    version.minor 4.3.2 R; assert_eq 3 "$R"
    version.patch 4.3.2 R; assert_eq 2 "$R"
    version.minor v4 R;    assert_eq 0 "$R"
    version.patch 1.2 R;   assert_eq 0 "$R"
    version.major 007.1 R; assert_eq 7 "$R"
    version.patch 1.2.3-rc.1+b R; assert_eq 3 "$R"
    assert_eq 5 "$(version.major 5.3.15)"
}

test_prerelease_build() {
    version.prerelease 1.0.0-rc.1+b5 R; assert_eq rc.1 "$R"
    version.build 1.0.0-rc.1+b5 R;      assert_eq b5 "$R"
    version.prerelease 1.0.0-a-b R;     assert_eq a-b "$R"
    R=x
    assert_rc 1 'version.prerelease 1.0.0+b5 R'
    version.prerelease 1.0.0+b5 R;      assert_eq '' "$R"
    assert_rc 1 'version.build 1.0.0-rc'
    run 'version.build 1.0.0'
    assert_empty "$OUT"
}

test_core() {
    version.core v1.02.3-rc.1+b5 R; assert_eq 1.02.3 "$R"
    version.core 4 R;               assert_eq 4 "$R"
}

test_parts_array() {
    data.array.global A
    version.parts v4.03-rc A
    data.array.join A ' ' R;  assert_eq '4 3 0' "$R"
    version.parts 1.2.3.4 A
    data.array.join A ' ' R;  assert_eq '1 2 3 4' "$R"
}

test_parts_leaves_array_alone_on_error() {
    data.array.declare A x
    assert_rc 2 'version.parts 1.x A'
    data.array.join A ' ' R;  assert_eq x "$R"
}

test_not_a_version() {
    for f in major minor patch prerelease build core; do
        assert_rc 2 "version.$f 1.x"
    done
    assert_rc 2 'version.parts 1.x A'
}

test_wrong_arguments() {
    for f in major minor patch prerelease build core; do
        assert_rc 2 "version.$f"
        assert_rc 2 "version.$f 1 'bad name'"
    done
    assert_rc 2 'version.parts 1'
    assert_rc 2 "version.parts 1 'bad name'"
}

test_perf() {
    assert_perf 1000 200 'version.minor 4.3.2 R'
}
