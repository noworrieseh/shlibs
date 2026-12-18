# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.arch.little
# import: sys.arch.endian

# These tests reload SYS_ARCHINFO and plant values in it, so keep it writable (see
# __sys_arch_info_load); arch/info.test.sh tests the read-only data.map.
__sys_arch_info_rw=1

test_matches_sys_arch_endian() {
    if [ "$(sys.arch.endian)" = little ]; then
        assert_ok 'sys.arch.little'
    else
        assert_rc 1 'sys.arch.little'
    fi
}

test_true_for_little() {
    __sys_arch_info_load
    data.map.set SYS_ARCHINFO endian little
    assert_ok 'sys.arch.little'
}

test_false_for_big() {
    __sys_arch_info_load
    data.map.set SYS_ARCHINFO endian big
    assert_rc 1 'sys.arch.little'
}

test_false_when_unknown() {
    __sys_arch_info_load
    data.map.set SYS_ARCHINFO endian unknown
    assert_rc 1 'sys.arch.little'
}

test_prints_nothing() {
    run 'sys.arch.little'
    assert_empty "$OUT"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    __sys_arch_info_load
    case $TEST_SHELL in
        bash3|dash) _budget=300 ;;   # emulated data.map.get (lib/data/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.arch.little'
}
