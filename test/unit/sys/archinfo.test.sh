# import: sys.archinfo
# (sys.arch, sys.bits, sys.endian and sys.os are imported for the cross-checks)
# import: sys.arch
# import: sys.bits
# import: sys.endian
# import: sys.os

# Most tests reload SYS_ARCHINFO, so keep it writable (see __sys_archinfo_load). The read-only tests
# unset this first; each test runs in its own subshell, so nothing leaks between them.
__sys_archinfo_rw=1

test_fills_the_map() {
    sys.archinfo
    assert_eq 0 "$?"
    map.get SYS_ARCHINFO name _n;   assert_eq "$(sys.arch)" "$_n"
    map.get SYS_ARCHINFO bits _b;   assert_eq "$(sys.bits)" "$_b"
    map.get SYS_ARCHINFO endian _e; assert_eq "$(sys.endian)" "$_e"
    map.get SYS_ARCHINFO os _o;     assert_eq "$(sys.os)" "$_o"
}

test_has_exactly_four_keys() {
    sys.archinfo
    map.keys SYS_ARCHINFO _k
    _c=0; for _x in $_k; do _c=$((_c + 1)); done
    assert_eq 4 "$_c"
}

# ---- sys.archinfo KEY [OUTVAR] -----------------------------------------------

test_key_printed() {
    assert_out "$(sys.arch)" 'sys.archinfo name'
    assert_out "$(sys.bits)" 'sys.archinfo bits'
    assert_out "$(sys.endian)" 'sys.archinfo endian'
    assert_out "$(sys.os)" 'sys.archinfo os'
}

test_key_into_variable() {
    sys.archinfo bits _b
    assert_eq 0 "$?"
    map.get SYS_ARCHINFO bits _e
    assert_eq "$_e" "$_b"
}

test_unknown_key_value_is_status_1() {
    getconf() { return 1; }
    __sys_archinfo_load i86pc
    sys.archinfo bits _b
    assert_eq 1 "$?"
    assert_eq unknown "$_b"
    assert_rc 0 'sys.archinfo name'
}

test_key_bad_variable_is_status_2() {
    assert_rc 2 'sys.archinfo name 1bad'
    assert_rc 2 'sys.archinfo bits "a-b"'
}

# ---- sys.archinfo map MAPVAR -------------------------------------------------

test_copy_to_a_new_map() {
    sys.archinfo map info
    assert_eq 0 "$?"
    map.get info name _n;   assert_eq "$(sys.arch)" "$_n"
    map.get info bits _b;   assert_eq "$(sys.bits)" "$_b"
    map.get info endian _e; assert_eq "$(sys.endian)" "$_e"
    map.get info os _o;     assert_eq "$(sys.os)" "$_o"
}

test_the_copy_is_writable() {
    unset __sys_archinfo_rw
    sys.archinfo map info
    assert_ok 'map.set info name mine'
    map.get info name _n;          assert_eq mine "$_n"
    map.get SYS_ARCHINFO name _o;  assert_ne mine "$_o" "SYS_ARCHINFO untouched"
}

test_copy_to_a_taken_name_is_status_2() {
    map.declare info
    map.set info stale yes
    assert_rc 2 'sys.archinfo map info'
    map.get info stale _s
    assert_eq yes "$_s" "the existing map is untouched"
    _x=scalar
    assert_rc 2 'sys.archinfo map _x'
}

# any name will do now, keys included
test_copy_to_a_key_name() {
    assert_ok 'sys.archinfo map name'
    map.get name bits _b
    assert_eq "$(sys.bits)" "$_b"
}

test_copy_missing_or_bad_name_is_status_2() {
    assert_rc 2 'sys.archinfo map'
    assert_rc 2 'sys.archinfo map 1bad'
    assert_rc 2 'sys.archinfo map ""'
}

test_copy_unknown_is_status_1() {
    getconf() { return 1; }
    od() { cat >/dev/null; return 1; }
    __sys_archinfo_load ''
    assert_rc 1 'sys.archinfo map info'
}

test_bad_arguments_are_status_2() {
    assert_rc 2 'sys.archinfo name v extra'
    assert_rc 2 'sys.archinfo info'
    assert_rc 2 'sys.archinfo info v'
    assert_rc 2 'sys.archinfo "" v'
}

# whole rows, from raw uname -m strings
test_rows() {
    for _p in \
        x86_64:amd64:64:little aarch64:arm64:64:little arm64:arm64:64:little \
        i686:386:32:little armv7l:armv7:32:little \
        "Power Macintosh:ppc:32:big" ppc64:ppc64:64:big ppc64le:ppc64le:64:little \
        riscv64:riscv64:64:little s390x:s390x:64:big sparc64:sparc64:64:big \
        aarch64_be:aarch64_be:64:big mips:mips:32:big mipsel:mipsel:32:little
    do
        _raw=${_p%%:*} _r=${_p#*:}
        __sys_archinfo_load "$_raw"
        map.get SYS_ARCHINFO name _n; map.get SYS_ARCHINFO bits _b; map.get SYS_ARCHINFO endian _e
        assert_eq "$_r" "$_n:$_b:$_e" "'$_raw'"
    done
}

test_unknown_is_status_1() {
    getconf() { return 1; }
    od() { cat >/dev/null; return 1; }
    __sys_archinfo_load ''
    assert_rc 1 'sys.archinfo'
    map.get SYS_ARCHINFO name _n; map.get SYS_ARCHINFO bits _b; map.get SYS_ARCHINFO endian _e
    assert_eq unknown:unknown:unknown "$_n:$_b:$_e"
}

test_unknown_os_is_status_1() {
    __sys_archinfo_load x86_64 AIX
    assert_rc 1 'sys.archinfo'
    assert_rc 1 'sys.archinfo os'
    assert_rc 0 'sys.archinfo name'
    assert_out unknown 'sys.archinfo os'
}

test_partly_unknown_is_status_1() {
    getconf() { echo 64; }
    od() { cat >/dev/null; return 1; }
    __sys_archinfo_load i86pc
    assert_rc 1 'sys.archinfo'
    map.get SYS_ARCHINFO bits _b
    assert_eq 64 "$_b"
}

test_loads_once() {
    sys.archinfo
    map.set SYS_ARCHINFO name sentinel
    sys.archinfo
    map.get SYS_ARCHINFO name _n
    assert_eq sentinel "$_n"
}

# ---- read-only (the default) ------------------------------------------------

test_read_only() {
    unset __sys_archinfo_rw
    sys.archinfo
    map.get SYS_ARCHINFO name _n
    assert_rc 1 'map.set SYS_ARCHINFO name x'
    assert_rc 1 'map.set SYS_ARCHINFO extra x'
    assert_rc 1 'map.delete SYS_ARCHINFO bits'
    assert_rc 1 'map.clear SYS_ARCHINFO'
    assert_rc 1 'map.undeclare SYS_ARCHINFO'
    map.get SYS_ARCHINFO name _m
    assert_eq "$_n" "$_m" "unchanged"
    assert_ok 'map.has SYS_ARCHINFO bits'
}

test_read_only_functions_still_work() {
    unset __sys_archinfo_rw
    sys.archinfo
    run 'sys.arch';   assert_eq 0 "$RC"; assert_nonempty "$OUTL"
    sys.bits _b;      assert_match "$_b" '^(32|64)$'
    sys.endian _e;    assert_match "$_e" '^(little|big)$'
    assert_ok 'sys.archinfo'
}

test_map_aliases() {
    sys.archinfo
    # SYS_ARCHINFO.get exists only for code parsed after the map is declared, hence the eval
    eval 'SYS_ARCHINFO.get name _n'
    assert_eq "$(sys.arch)" "$_n"
}

# ---- performance ------------------------------------------------------------

# Loaded: an early return.
test_perf() {
    sys.archinfo
    assert_perf 50 50 'sys.archinfo'
}

test_perf_key() {
    sys.archinfo
    case $TEST_SHELL in
        bash3|sh) _budget=300 ;;   # emulated map.get (lib/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.archinfo bits _v' 'sys.archinfo KEY OUTVAR'
}

test_perf_copy() {
    sys.archinfo
    case $TEST_SHELL in
        bash3|sh) _budget=2000 ;;  # emulated maps: declare, 3 gets, 3 sets, undeclare
        *)        _budget=400 ;;
    esac
    assert_perf "$_budget" 20 'sys.archinfo map info; map.undeclare info' 'sys.archinfo map MAPVAR + map.undeclare'
}

# The first call runs uname(1) and fills the map.
test_perf_first_call() {
    assert_perf 10000 10 'unset __sys_archinfo_ok; sys.archinfo'
}

