# import: sys.bit32
# import: sys.bits

# These tests reload SYS_ARCHINFO and plant values in it, so keep it writable (see
# __sys_archinfo_load); archinfo.test.sh tests the read-only map.
__sys_archinfo_rw=1

test_matches_sys_bits() {
    if [ "$(sys.bits)" = 32 ]; then
        assert_ok 'sys.bit32'
    else
        assert_rc 1 'sys.bit32'
    fi
}

test_true_for_32() {
    __sys_archinfo_load
    map.set SYS_ARCHINFO bits 32
    assert_ok 'sys.bit32'
}

test_false_for_64() {
    __sys_archinfo_load
    map.set SYS_ARCHINFO bits 64
    assert_rc 1 'sys.bit32'
}

test_false_when_unknown() {
    __sys_archinfo_load
    map.set SYS_ARCHINFO bits unknown
    assert_rc 1 'sys.bit32'
}

test_prints_nothing() {
    run 'sys.bit32'
    assert_empty "$OUT"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    __sys_archinfo_load
    case $TEST_SHELL in
        bash3|sh) _budget=300 ;;   # emulated map.get (lib/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.bit32'
}
