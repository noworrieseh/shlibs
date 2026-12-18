# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.arch.endian

# These tests reload SYS_ARCHINFO and plant values in it, so keep it writable (see
# __sys_arch_info_load); arch/info.test.sh tests the read-only data.map.
__sys_arch_info_rw=1

# _no_endian_tool: every tool ext.sys.endian may ask (od, hexdump, perl, python3) fails
_no_endian_tool() {
    od() { cat >/dev/null; return 1; }
    hexdump() { cat >/dev/null; return 1; }
    perl() { return 1; }
    python3() { return 1; }
}

test_is_little_or_big() {
    run 'sys.arch.endian'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^(little|big)$'
}

# od reads two bytes in native order: an independent check of the table
test_agrees_with_od() {
    case $(printf '\001\000' | od -An -tx2) in
        *0001*) _e=little ;;
        *0100*) _e=big ;;
        *)      return 0 ;;
    esac
    assert_out "$_e" 'sys.arch.endian'
}

test_into_variable() {
    sys.arch.endian _v
    assert_eq 0 "$?"
    assert_eq "$(sys.arch.endian)" "$_v"
}

# sys.arch.name values, including the pass-through ones
test_classifies() {
    for _p in \
        amd64:little 386:little arm64:little armv7:little armv6l:little armv8l:little \
        armel:little arm:little ppc64le:little mipsel:little mips64el:little \
        riscv64:little riscv32:little loongarch64:little alpha:little ia64:little sh4:little \
        ppc:big powerpc:big ppc64:big powerpc64:big s390:big s390x:big sparc:big sparc64:big \
        mips:big mips64:big m68k:big hppa:big parisc64:big \
        aarch64_be:big armeb:big armv7b:big mipseb:big sh4eb:big \
        i86pc: sun4u: unknown:
    do
        __sys_endian_norm "${_p%%:*}"
        assert_eq "${_p#*:}" "$__sys_endian_n" "'${_p%%:*}'"
    done
}

# An arch name it does not know asks od.
test_unknown_arch_uses_od() {
    _e=$(sys.arch.endian)
    __sys_arch_info_load i86pc
    sys.arch.endian _v
    assert_eq 0 "$?"
    assert_eq "$_e" "$_v"
}

test_od_big() {
    od() { cat >/dev/null; echo ' 0100'; }
    __sys_arch_info_load sun4u
    sys.arch.endian _v
    assert_eq big "$_v"
}

test_unknown_is_status_1() {
    _no_endian_tool
    __sys_arch_info_load ''
    sys.arch.endian _v
    assert_eq 1 "$?"
    assert_eq unknown "$_v"
}

test_reads_the_archinfo_cache() {
    sys.arch.endian _a
    data.map.set SYS_ARCHINFO endian sentinel
    sys.arch.endian _b
    assert_eq sentinel "$_b"
}

test_bad_variable_name() {
    assert_rc 2 'sys.arch.endian 1bad'
    assert_rc 2 'sys.arch.endian "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    sys.arch.endian _v
    case $TEST_SHELL in
        bash3|dash) _budget=300 ;;   # emulated data.map.get (lib/data/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.arch.endian _v'
}
