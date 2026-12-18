# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.os

# Some tests reload SYS_ARCHINFO, so keep it writable (see __sys_arch_info_load in lib/sys/arch/info).
__sys_arch_info_rw=1

test_matches_uname() {
    case "$(uname -s)" in
        Darwin)              _e=macos ;;
        Linux)               _e=linux ;;
        *BSD|DragonFly)      _e=bsd ;;
        SunOS)               _e=solaris ;;
        Haiku)               _e=haiku ;;
        MSYS*|CYGWIN*|MINGW*) _e=windows ;;
        *)                   _e=unknown ;;
    esac
    assert_out "$_e" 'sys.os'
}

test_into_variable() {
    sys.os _v
    assert_eq 0 "$?"
    assert_eq "$(sys.os)" "$_v"
}

test_without_ostype_uses_uname() {
    _e=$(sys.os)
    unset __sys_arch_info_ok
    OSTYPE= sys.os _v
    assert_eq "$_e" "$_v"
}

# uname -s and $OSTYPE spellings seen in the wild
test_normalises() {
    for _p in \
        Linux:linux linux-gnu:linux linux-android:linux linux-musl:linux \
        Darwin:macos darwin26:macos darwin9.8.0:macos darwin25.4.0:macos \
        MSYS_NT-10.0-19045:windows msys:windows CYGWIN_NT-10.0:windows cygwin:windows \
        MINGW64_NT-10.0-19045:windows mingw32:windows Windows_NT:windows \
        FreeBSD:bsd freebsd14.0:bsd OpenBSD:bsd openbsd7.5:bsd NetBSD:bsd netbsd:bsd \
        DragonFly:bsd dragonfly6.4:bsd \
        SunOS:solaris solaris2.11:solaris Haiku:haiku haiku:haiku \
        AIX:unknown :unknown
    do
        __sys_os_norm "${_p%%:*}"
        assert_eq "${_p#*:}" "$__sys_os_n" "'${_p%%:*}'"
    done
}

test_unknown_is_status_1() {
    __sys_os_norm AIX
    assert_eq 1 "$?"
    __sys_arch_info_load x86_64 AIX
    assert_rc 1 'sys.os'
    assert_out unknown 'sys.os'
}

test_cached() {
    sys.os _a
    data.map.set SYS_ARCHINFO os sentinel
    sys.os _b
    assert_eq sentinel "$_b"
}

test_bad_variable_name() {
    assert_rc 2 'sys.os 1bad'
    assert_rc 2 'sys.os "a-b"'
}

# ---- performance ------------------------------------------------------------

# Loaded: sys.arch.info os, a data.map.get.
test_perf() {
    sys.os _v
    case $TEST_SHELL in
        bash3|dash) _budget=300 ;;   # emulated data.map.get (lib/data/map)
        *)        _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'sys.os _v'
}

# The first call loads SYS_ARCHINFO: uname -m (and uname -s in dash, which has no $OSTYPE).
test_perf_first_call() {
    assert_perf 10000 10 'unset __sys_arch_info_ok; sys.os _v'
}
