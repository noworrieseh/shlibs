# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.arch.info
# import: data.array
# (sys.arch.name, sys.arch.bits, sys.arch.endian, sys.os and sys.distro are imported for the cross-checks)
# import: sys.arch.name
# import: sys.arch.bits
# import: sys.arch.endian
# import: sys.os
# import: sys.distro

# Most tests reload SYS_ARCHINFO, so keep it writable (see __sys_arch_info_load). The read-only tests
# unset this first; each test runs in its own subshell, so nothing leaks between them.
__sys_arch_info_rw=1

# _no_endian_tool: every tool ext.sys.endian may ask (od, hexdump, perl, python3) fails
_no_endian_tool() {
    od() { cat >/dev/null; return 1; }
    hexdump() { cat >/dev/null; return 1; }
    perl() { return 1; }
    python3() { return 1; }
}

test_fills_the_map() {
    sys.arch.info
    assert_eq 0 "$?"
    data.map.get SYS_ARCHINFO name _n;   assert_eq "$(sys.arch.name)" "$_n"
    data.map.get SYS_ARCHINFO bits _b;   assert_eq "$(sys.arch.bits)" "$_b"
    data.map.get SYS_ARCHINFO endian _e; assert_eq "$(sys.arch.endian)" "$_e"
    data.map.get SYS_ARCHINFO os _o;     assert_eq "$(sys.os)" "$_o"
}

test_has_exactly_five_keys() {
    sys.arch.info
    data.array.local _k
    data.map.keys SYS_ARCHINFO _k
    data.array.length _k _c
    assert_eq 5 "$_c"
}

# ---- sys.arch.info KEY [OUTVAR] -----------------------------------------------

test_key_printed() {
    assert_out "$(sys.arch.name)" 'sys.arch.info name'
    assert_out "$(sys.arch.bits)" 'sys.arch.info bits'
    assert_out "$(sys.arch.endian)" 'sys.arch.info endian'
    assert_out "$(sys.os)" 'sys.arch.info os'
    assert_out "$(sys.distro)" 'sys.arch.info distro'
}

test_key_into_variable() {
    sys.arch.info bits _b
    assert_eq 0 "$?"
    data.map.get SYS_ARCHINFO bits _e
    assert_eq "$_e" "$_b"
}

test_unknown_key_value_is_status_1() {
    local SHLIBS_CFG_ext_sys_long_bit=getconf   # no python3 fallback: it can answer LONG_BIT on Linux
    getconf() { return 1; }
    __sys_arch_info_load i86pc
    sys.arch.info bits _b
    assert_eq 1 "$?"
    assert_eq unknown "$_b"
    assert_rc 0 'sys.arch.info name'
}

test_key_bad_variable_is_status_2() {
    assert_rc 2 'sys.arch.info name 1bad'
    assert_rc 2 'sys.arch.info bits "a-b"'
}

# ---- sys.arch.info map MAPVAR -------------------------------------------------

test_copy_to_a_new_map() {
    sys.arch.info map info
    assert_eq 0 "$?"
    data.map.get info name _n;   assert_eq "$(sys.arch.name)" "$_n"
    data.map.get info bits _b;   assert_eq "$(sys.arch.bits)" "$_b"
    data.map.get info endian _e; assert_eq "$(sys.arch.endian)" "$_e"
    data.map.get info os _o;     assert_eq "$(sys.os)" "$_o"
}

test_the_copy_is_writable() {
    unset __sys_arch_info_rw
    sys.arch.info map info
    assert_ok 'data.map.set info name mine'
    data.map.get info name _n;          assert_eq mine "$_n"
    data.map.get SYS_ARCHINFO name _o;  assert_ne mine "$_o" "SYS_ARCHINFO untouched"
}

test_copy_to_a_taken_name_is_status_2() {
    data.map.declare info
    data.map.set info stale yes
    assert_rc 2 'sys.arch.info map info'
    data.map.get info stale _s
    assert_eq yes "$_s" "the existing map is untouched"
    _x=scalar
    assert_rc 2 'sys.arch.info map _x'
}

# any name will do now, keys included
test_copy_to_a_key_name() {
    assert_ok 'sys.arch.info map name'
    data.map.get name bits _b
    assert_eq "$(sys.arch.bits)" "$_b"
}

test_copy_missing_or_bad_name_is_status_2() {
    assert_rc 2 'sys.arch.info map'
    assert_rc 2 'sys.arch.info map 1bad'
    assert_rc 2 'sys.arch.info map ""'
}

test_copy_unknown_is_status_1() {
    getconf() { return 1; }
    _no_endian_tool
    __sys_arch_info_load ''
    assert_rc 1 'sys.arch.info map info'
}

test_bad_arguments_are_status_2() {
    assert_rc 2 'sys.arch.info name v extra'
    assert_rc 2 'sys.arch.info info'
    assert_rc 2 'sys.arch.info info v'
    assert_rc 2 'sys.arch.info "" v'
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
        __sys_arch_info_load "$_raw"
        data.map.get SYS_ARCHINFO name _n; data.map.get SYS_ARCHINFO bits _b; data.map.get SYS_ARCHINFO endian _e
        assert_eq "$_r" "$_n:$_b:$_e" "'$_raw'"
    done
}

test_unknown_is_status_1() {
    local SHLIBS_CFG_ext_sys_long_bit=getconf   # no python3 fallback: it can answer LONG_BIT on Linux
    getconf() { return 1; }
    _no_endian_tool
    __sys_arch_info_load ''
    assert_rc 1 'sys.arch.info'
    data.map.get SYS_ARCHINFO name _n; data.map.get SYS_ARCHINFO bits _b; data.map.get SYS_ARCHINFO endian _e
    assert_eq unknown:unknown:unknown "$_n:$_b:$_e"
}

test_unknown_os_is_status_1() {
    __sys_arch_info_load x86_64 AIX
    assert_rc 1 'sys.arch.info'
    assert_rc 1 'sys.arch.info os'
    assert_rc 0 'sys.arch.info name'
    assert_out unknown 'sys.arch.info os'
}

test_partly_unknown_is_status_1() {
    getconf() { echo 64; }
    _no_endian_tool
    __sys_arch_info_load i86pc
    assert_rc 1 'sys.arch.info'
    data.map.get SYS_ARCHINFO bits _b
    assert_eq 64 "$_b"
}

test_loads_once() {
    sys.arch.info
    data.map.set SYS_ARCHINFO name sentinel
    sys.arch.info
    data.map.get SYS_ARCHINFO name _n
    assert_eq sentinel "$_n"
}

# ---- read-only (the default) ------------------------------------------------

test_read_only() {
    unset __sys_arch_info_rw
    sys.arch.info
    data.map.get SYS_ARCHINFO name _n
    assert_rc 1 'data.map.set SYS_ARCHINFO name x'
    assert_rc 1 'data.map.set SYS_ARCHINFO extra x'
    assert_rc 1 'data.map.delete SYS_ARCHINFO bits'
    assert_rc 1 'data.map.clear SYS_ARCHINFO'
    assert_rc 1 'data.map.undeclare SYS_ARCHINFO'
    data.map.get SYS_ARCHINFO name _m
    assert_eq "$_n" "$_m" "unchanged"
    assert_ok 'data.map.has SYS_ARCHINFO bits'
}

test_read_only_functions_still_work() {
    unset __sys_arch_info_rw
    sys.arch.info
    run 'sys.arch.name';   assert_eq 0 "$RC"; assert_nonempty "$OUTL"
    sys.arch.bits _b;      assert_match "$_b" '^(32|64)$'
    sys.arch.endian _e;    assert_match "$_e" '^(little|big)$'
    assert_ok 'sys.arch.info'
}


# ---- performance ------------------------------------------------------------

# Loaded: an early return.
test_perf() {
    sys.arch.info
    assert_perf 50 50 'sys.arch.info'
}

test_perf_key() {
    sys.arch.info
    case $TEST_SHELL in
        bash3|dash) _budget=300 ;;   # emulated data.map.get (lib/data/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.arch.info bits _v' 'sys.arch.info KEY OUTVAR'
}

test_perf_copy() {
    sys.arch.info
    case $TEST_SHELL in
        bash3|dash) _budget=2000 ;;  # emulated maps: declare, 3 gets, 3 sets, undeclare
        *)        _budget=400 ;;
    esac
    assert_perf "$_budget" 20 'sys.arch.info map info; data.map.undeclare info' 'sys.arch.info map MAPVAR + data.map.undeclare'
}

# The first call runs uname(1) and fills the data.map.
test_perf_first_call() {
    assert_perf 10000 10 'unset __sys_arch_info_ok; sys.arch.info'
}
