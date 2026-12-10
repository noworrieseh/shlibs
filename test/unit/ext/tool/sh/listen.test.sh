# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sh.listen
# import: io.fd.open
# import: io.fd.close
# import: proc.stop
# import: proc.wait

# The relays here are sh scripts that say what a relay says, then wait on a latch the test holds, so each is still
# running when the port is read (as a real relay is).
_relay() {  # BODY: a script in $TEST_DIR/relay that runs BODY, then waits for $TEST_DIR/go
    printf '#!/bin/sh\n%s\nread -r _ <"%s/go"\n' "$1" "$TEST_DIR" >"$TEST_DIR/relay"
    chmod +x "$TEST_DIR/relay"
    mkfifo "$TEST_DIR/go"
    exec 9<>"$TEST_DIR/go"
}
_end() { [ -z "${pid:-}" ] || { printf '\n' >&9; proc.wait "$pid"; }; exec 9>&-; }

test_the_port_from_stderr() {
    _relay 'printf "starting\n2026/12/09 socat[1] N listening on LEN=16 AF=2 127.0.0.1:41234\n" >&2'
    __ext_tool_sh_listen ' 127.0.0.1:' err 10 pid port "$TEST_DIR/relay"; assert_eq 0 $?
    assert_eq 41234 "$port"
    assert_ok "kill -0 $pid" "the relay runs"
    _end
}

test_the_port_from_stdout_as_a_line_of_digits() {
    _relay 'printf "54321\n"'
    __ext_tool_sh_listen '' out 10 pid port "$TEST_DIR/relay"; assert_eq 0 $?
    assert_eq 54321 "$port"
    _end
}

# A relay that ends without saying it listens: status 3 at once (the reader sees the end of its output), nothing set
test_a_relay_that_ends_without_a_port_is_status_3() {
    printf '#!/bin/sh\necho "bind: address in use" >&2\nexit 1\n' >"$TEST_DIR/relay"; chmod +x "$TEST_DIR/relay"
    pid=x port=x
    __ext_tool_sh_listen ' 127.0.0.1:' err 10 pid port "$TEST_DIR/relay"; assert_eq 3 $?
    assert_eq '' "$pid$port"
}

# A relay that says nothing and does not end: the watchdog ends the wait at SECONDS and stops the relay
test_a_relay_that_says_nothing_is_stopped_at_the_time_limit() {
    printf '#!/bin/sh\nexec sleep 30\n' >"$TEST_DIR/relay"; chmod +x "$TEST_DIR/relay"
    __ext_tool_sh_listen ' 127.0.0.1:' err 0.3 pid port "$TEST_DIR/relay"; assert_eq 3 $?
    assert_eq '' "$pid"
}

# After the port, a relay goes on writing (socat -d -d logs each connection): the reader keeps reading, so a relay that
# writes far more than a pipe holds is not blocked
test_the_relay_is_not_blocked_by_what_it_writes_later() {
    _relay 'printf "127.0.0.1:4444\n" >&2; read -r _ <"'"$TEST_DIR"'/go"; i=0; while [ $i -lt 3000 ]; do echo "a log line of some fifty characters, more or less" >&2; i=$((i+1)); done'
    __ext_tool_sh_listen '127.0.0.1:' err 10 pid port "$TEST_DIR/relay"; assert_eq 0 $?
    printf '\n\n' >&9     # one to start the writing, one for the wait every relay here ends with
    proc.wait "$pid" st; assert_eq 0 "$st" "it wrote 150 KB and ended"
    pid=; exec 9>&-
}

test_the_relay_holds_none_of_the_callers_descriptors() {
    : >"$TEST_DIR/f"; io.fd.open w w "$TEST_DIR/f"
    _relay "if [ -e /dev/fd/$w ]; then echo 127.0.0.1:1 >&2; else echo 127.0.0.1:2 >&2; fi"
    __ext_tool_sh_listen '127.0.0.1:' err 10 pid port "$TEST_DIR/relay"
    io.fd.close "$w"
    assert_eq 2 "$port" "descriptor $w closed in the relay"
    _end
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf '#!/bin/sh\necho 127.0.0.1:5 >&2\nexit 0\n' >"$TEST_DIR/r"; chmod +x "$TEST_DIR/r"
    # two FIFOs, the reader, the relay, the watchdog and its stop
    assert_perf 60000 5 '__ext_tool_sh_listen 127.0.0.1: err 10 p n "$TEST_DIR/r"; wait "$p" 2>/dev/null'
}
