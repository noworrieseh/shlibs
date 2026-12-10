# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.sleep
# import: time.now
# import: ext.proc.watchdog
# import: io.fd.closefrom

# _waited_at_least US CMD: run CMD (a string: time.sleep is an alias, which "$@" would not expand), then fail unless
# it took US microseconds or more (a wait may run long, never short)
_waited_at_least() {
    local _w_us=$1 _w_a _w_b
    shift
    time.now _w_a
    eval "$1"; _w_rc=$?
    time.now _w_b
    [ $(( _w_b - _w_a )) -ge "$_w_us" ] || fail "$1 took $(( _w_b - _w_a )) us, less than $_w_us"
}

# _no_process: true where time.sleep starts no process (bash 4.1+, zsh, ksh93)
_no_process() {
    case $TEST_SHELL in bash|zsh|ksh) return 0 ;; esac
    return 1
}

test_zero_is_allowed() {
    assert_ok 'time.sleep 0'
    assert_ok 'time.sleep 0.000'
}

test_fraction_is_allowed() {
    assert_ok 'time.sleep 0.01'
}

test_waits_the_time_asked() {
    _waited_at_least 200000 'time.sleep 0.2'
    assert_eq 0 "$_w_rc"
    _waited_at_least 1000 'time.sleep 0.001'
    _waited_at_least 1000000 'time.sleep 1.000'
}

# a trapped signal runs its trap and time.sleep returns 0.  The wait runs its full time where the shell waits for a sleep
# program (sh, bash 3.2) or reads on (bash); zsh's read -t and ksh93's builtin sleep end early, which is allowed.  The
# watchdog's -p sends USR2 to this shell, the test's subshell, which $$ would not name.
test_a_trapped_signal_runs_its_trap() {
    _hit=0
    trap '_hit=1' USR2
    ( ext.proc.watchdog -s USR2 -p 0.1 "$TEST_DIR/flag" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    case $TEST_SHELL in
        zsh|ksh) time.sleep 0.4; _w_rc=$? ;;
        *) _waited_at_least 400000 'time.sleep 0.4' ;;
    esac
    wait "$_wd" 2>/dev/null
    trap - USR2
    assert_eq 0 "$_w_rc"
    assert_eq 1 "$_hit" "the trap ran"
}

# ksh93's builtin sleep reads the locale's decimal sign: `0.1` is a bad number under de_DE
test_a_fraction_under_a_comma_locale() {
    case $(locale -a 2>/dev/null) in
        *de_DE.UTF-8*) ;;
        *) skip_on "$TEST_SHELL" "no de_DE.UTF-8 locale" && return 0 ;;
    esac
    _o=$( LC_ALL=de_DE.UTF-8; export LC_ALL; _waited_at_least 50000 'time.sleep 0.05'; echo "rc=$_w_rc" ) 2>&1
    assert_eq rc=0 "$_o"
}

# bash keeps a descriptor to wait on: a subshell that closed it (io.fd.closefrom) gets another, with nothing on stderr
test_a_closed_descriptor_is_replaced() {
    time.sleep 0.01
    _o=$( io.fd.closefrom 3; _waited_at_least 100000 'time.sleep 0.1'; echo "rc=$_w_rc" ) 2>&1
    assert_eq rc=0 "$_o"
}

# bash and zsh wait on a descriptor of their own: once a subshell has closed it, a file that other code opens on the
# same number is not read from (bash moved the FIFO to a high number; zsh checks its inode)
test_a_file_on_its_old_number_is_not_read() {
    case $TEST_SHELL in bash|zsh) ;; *) skip_on "$TEST_SHELL" "no descriptor of its own" && return 0 ;; esac
    time.sleep 0.01
    printf 'line one\nline two\n' >"$TEST_DIR/data"
    _o=$(
        _n=$__time_sleep_fd
        io.fd.closefrom 3
        # take descriptors (lowest free first) until the old number is the file's
        _i=0
        while [ "$_i" -lt 300 ]; do
            exec {_x}<"$TEST_DIR/data"
            [ "$_x" = "$_n" ] && break
            _i=$((_i + 1))
        done
        [ "$_x" = "$_n" ] || { echo "could not take $_n"; exit; }
        _waited_at_least 50000 'time.sleep 0.05'
        IFS= read -r _l <&"$_x"
        echo "rc=$_w_rc $_l"
    ) 2>&1
    assert_eq 'rc=0 line one' "$_o"
}

# a line someone wrote to the FIFO ends the read at once: the wait still runs its full time (ext.proc.sleep; a new
# FIFO next time)
test_data_on_its_descriptor_does_not_cut_it_short() {
    case $TEST_SHELL in bash|zsh) ;; *) skip_on "$TEST_SHELL" "no descriptor of its own" && return 0 ;; esac
    time.sleep 0.01
    printf 'x\n' >&"$__time_sleep_fd"
    _waited_at_least 50000 'time.sleep 0.05'
    assert_eq 0 "$_w_rc"
}

# no process where the shell can wait itself; one sleep process elsewhere.  The stubs leave a mark when started and
# return at once.  The first call is made before, with the real PATH: bash opens its descriptor then (mkfifo, rm).
test_a_process_only_where_the_shell_cannot_wait() {
    time.sleep 0.01
    mkdir -p "$TEST_DIR/bin"
    for _t in sleep perl python3; do
        printf '#!/bin/sh\necho started >"$0.ran"\n' >"$TEST_DIR/bin/$_t"
        chmod +x "$TEST_DIR/bin/$_t"
    done
    _p=$PATH; PATH=$TEST_DIR/bin
    time.sleep 0.05; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    if _no_process; then
        [ ! -e "$TEST_DIR/bin/sleep.ran" ] || fail "a sleep process was started"
    else
        [ -e "$TEST_DIR/bin/sleep.ran" ] || fail "no sleep process: this shell should need one"
    fi
    [ ! -e "$TEST_DIR/bin/perl.ran" ] && [ ! -e "$TEST_DIR/bin/python3.ran" ] || fail "perl or python3 was started"
}

test_bad_numbers() {
    assert_rc 2 'time.sleep -1'
    assert_rc 2 'time.sleep 1.2.3'
    assert_rc 2 'time.sleep .5'
    assert_rc 2 'time.sleep 5.'
    assert_rc 2 'time.sleep 1,5'
    assert_rc 2 'time.sleep'
    assert_rc 2 'time.sleep 1 2'
}

# ---- performance ------------------------------------------------------------

# time.sleep 0 waits for nothing in every shell; 0.001 is the cost of a short wait: 1 to 2 ms in bash, zsh and ksh93 (no
# process), a sleep process (2 to 5 ms) in sh and bash 3.2
test_perf() {
    time.sleep 0.001
    assert_perf 100 200 'time.sleep 0'
    case $TEST_SHELL in
        bash|zsh|ksh) _budget=4000 ;;
        *) _budget=20000 ;;
    esac
    assert_perf "$_budget" 20 'time.sleep 0.001'
}
