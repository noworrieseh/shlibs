# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.arch.bits

# These tests reload SYS_ARCHINFO and plant values in it, so keep it writable (see
# __sys_arch_info_load); arch/info.test.sh tests the read-only data.map.
__sys_arch_info_rw=1

test_is_32_or_64() {
    run 'sys.arch.bits'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^(32|64)$'
}

test_agrees_with_getconf() {
    _e=$(getconf LONG_BIT 2>/dev/null)
    case $_e in 32|64) ;; *) return 0 ;; esac
    case "$(uname -s)/$(uname -m)" in
        Darwin/Power*) return 0 ;;   # 64-bit G5 kernel reports a 32-bit name; see DESIGN.md
    esac
    assert_out "$_e" 'sys.arch.bits'
}

test_into_variable() {
    sys.arch.bits _v
    assert_eq 0 "$?"
    assert_eq "$(sys.arch.bits)" "$_v"
}

# sys.arch.name values, including the pass-through ones
test_classifies() {
    for _p in \
        amd64:64 arm64:64 ppc64:64 ppc64le:64 riscv64:64 s390x:64 sparc64:64 mips64:64 \
        mips64el:64 loongarch64:64 ia64:64 alpha:64 aarch64_be:64 parisc64:64 \
        386:32 armv7:32 armv6l:32 armv8l:32 armel:32 arm:32 ppc:32 mips:32 mipsel:32 \
        s390:32 sparc:32 riscv32:32 m68k:32 sh4:32 hppa:32 \
        i86pc: sun4u: unknown:
    do
        __sys_bits_norm "${_p%%:*}"
        assert_eq "${_p#*:}" "$__sys_bits_n" "'${_p%%:*}'"
    done
}

# An arch name it does not know asks getconf.
test_unknown_arch_uses_getconf() {
    getconf() { [ "$1" = LONG_BIT ] && echo 64; }
    __sys_arch_info_load i86pc
    sys.arch.bits _v
    assert_eq 0 "$?"
    assert_eq 64 "$_v"
}

test_unknown_is_status_1() {
    local SHLIBS_CFG_ext_sys_long_bit=getconf   # no python3 fallback: it can answer LONG_BIT on Linux
    getconf() { return 1; }
    __sys_arch_info_load ''
    sys.arch.bits _v
    assert_eq 1 "$?"
    assert_eq unknown "$_v"
}

test_reads_the_archinfo_cache() {
    sys.arch.bits _a
    data.map.set SYS_ARCHINFO bits sentinel
    sys.arch.bits _b
    assert_eq sentinel "$_b"
}

test_bad_variable_name() {
    assert_rc 2 'sys.arch.bits 1bad'
    assert_rc 2 'sys.arch.bits "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    sys.arch.bits _v
    case $TEST_SHELL in
        bash3|dash) _budget=300 ;;   # emulated data.map.get (lib/data/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.arch.bits _v'
}
