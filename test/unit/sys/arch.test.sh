# import: sys.arch

# These tests reload SYS_ARCHINFO and plant values in it, so keep it writable (see
# __sys_archinfo_load); archinfo.test.sh tests the read-only map.
__sys_archinfo_rw=1

test_matches_uname() {
    case "$(uname -m)" in
        x86_64|amd64)  _e=amd64 ;;
        aarch64|arm64) _e=arm64 ;;
        i?86|x86)      _e=386 ;;
        armv7*)        _e=armv7 ;;
        Power*|ppc|powerpc) _e=ppc ;;
        *)             _e=$(uname -m) ;;
    esac
    assert_out "$_e" 'sys.arch'
}

test_into_variable() {
    sys.arch _v
    assert_eq 0 "$?"
    assert_eq "$(sys.arch)" "$_v"
    assert_nonempty "$_v"
}

# uname -m spellings seen in the wild
test_normalises() {
    for _p in \
        x86_64:amd64 amd64:amd64 aarch64:arm64 arm64:arm64 \
        i386:386 i486:386 i586:386 i686:386 x86:386 \
        armv7l:armv7 armv7:armv7 \
        "Power Macintosh:ppc" ppc:ppc powerpc:ppc \
        ppc64:ppc64 powerpc64:ppc64 ppc64le:ppc64le powerpc64le:ppc64le \
        riscv64:riscv64 s390x:s390x armv6l:armv6l :unknown
    do
        __sys_arch_norm "${_p%%:*}"
        assert_eq "${_p#*:}" "$__sys_arch_n" "'${_p%%:*}'"
    done
}

test_unknown_is_status_1() {
    __sys_archinfo_load ''
    assert_rc 1 'sys.arch'
    assert_out unknown 'sys.arch'
    __sys_archinfo_load riscv64
    assert_rc 0 'sys.arch'
}

test_reads_the_archinfo_cache() {
    sys.arch _a
    map.set SYS_ARCHINFO name sentinel
    sys.arch _b
    assert_eq sentinel "$_b"
}

test_bad_variable_name() {
    assert_rc 2 'sys.arch 1bad'
    assert_rc 2 'sys.arch "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    sys.arch _v
    case $TEST_SHELL in
        bash3|sh) _budget=300 ;;   # emulated map.get (lib/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.arch _v'
}

# The first call runs uname(1) and fills the archinfo map.
test_perf_first_call() {
    assert_perf 10000 10 'unset __sys_archinfo_ok; sys.arch _v'
}
