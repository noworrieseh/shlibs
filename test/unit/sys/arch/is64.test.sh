# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.arch.is64
# import: sys.arch.bits

# These tests reload SYS_ARCHINFO and plant values in it, so keep it writable (see
# __sys_arch_info_load); arch/info.test.sh tests the read-only data.map.
__sys_arch_info_rw=1

test_matches_sys_arch_bits() {
    if [ "$(sys.arch.bits)" = 64 ]; then
        assert_ok 'sys.arch.is64'
    else
        assert_rc 1 'sys.arch.is64'
    fi
}

test_true_for_64() {
    __sys_arch_info_load
    data.map.set SYS_ARCHINFO bits 64
    assert_ok 'sys.arch.is64'
}

test_false_for_32() {
    __sys_arch_info_load
    data.map.set SYS_ARCHINFO bits 32
    assert_rc 1 'sys.arch.is64'
}

test_false_when_unknown() {
    __sys_arch_info_load
    data.map.set SYS_ARCHINFO bits unknown
    assert_rc 1 'sys.arch.is64'
}

test_prints_nothing() {
    run 'sys.arch.is64'
    assert_empty "$OUT"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    __sys_arch_info_load
    case $TEST_SHELL in
        bash3|dash) _budget=300 ;;   # emulated data.map.get (lib/data/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.arch.is64'
}
