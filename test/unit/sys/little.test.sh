# import: sys.little
# import: sys.endian

# These tests reload SYS_ARCHINFO and plant values in it, so keep it writable (see
# __sys_archinfo_load); archinfo.test.sh tests the read-only map.
__sys_archinfo_rw=1

test_matches_sys_endian() {
    if [ "$(sys.endian)" = little ]; then
        assert_ok 'sys.little'
    else
        assert_rc 1 'sys.little'
    fi
}

test_true_for_little() {
    __sys_archinfo_load
    map.set SYS_ARCHINFO endian little
    assert_ok 'sys.little'
}

test_false_for_big() {
    __sys_archinfo_load
    map.set SYS_ARCHINFO endian big
    assert_rc 1 'sys.little'
}

test_false_when_unknown() {
    __sys_archinfo_load
    map.set SYS_ARCHINFO endian unknown
    assert_rc 1 'sys.little'
}

test_prints_nothing() {
    run 'sys.little'
    assert_empty "$OUT"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    __sys_archinfo_load
    case $TEST_SHELL in
        bash3|sh) _budget=300 ;;   # emulated map.get (lib/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.little'
}
