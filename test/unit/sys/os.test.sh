# import: sys.os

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
    unset __sys_os_v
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
    __sys_os_v=unknown __sys_os_rc=1
    assert_rc 1 'sys.os'
}

test_cached() {
    sys.os _a
    __sys_os_v=sentinel
    sys.os _b
    assert_eq sentinel "$_b"
}

test_bad_variable_name() {
    assert_rc 2 'sys.os 1bad'
    assert_rc 2 'sys.os "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 50 'sys.os _v'       # cached: no process
}

# The first call: $OSTYPE in bash and zsh, so still no process.
test_perf_first_call() {
    assert_perf 200 20 'unset __sys_os_v; sys.os _v'
}
