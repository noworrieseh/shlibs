# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; }
teardown() { SHLIBS_LOG=; }

test_targets() {
    SHLIBS_LOG="@f=file:/tmp/a%20b%25.log @d=fd:9"
    assert_out console 'log.target stderr'
    log.target f v; assert_eq "file:/tmp/a b%.log" "$v"
    log.target d v; assert_eq "fd:9" "$v"
}

test_redefinition_changes_the_target() {
    SHLIBS_LOG="@f=fd:8 info @f=fd:9 debug"
    log.target f v
    assert_eq fd:9 "$v"
    log.config f v
    assert_eq "info debug" "$v"
}

test_unknown_and_usage() {
    assert_rc 1 'log.target nope'
    assert_rc 2 'log.target'
    assert_rc 2 'log.target stderr 1bad'
}

test_perf() {
    SHLIBS_LOG="@a=fd:9 @b=file:/tmp/x.log"
    assert_perf 100 500 'log.target b v' 'last of three'
}
