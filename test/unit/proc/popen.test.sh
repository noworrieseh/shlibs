# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.popen
# import: proc.wait
# import: io.fd.open
# import: io.fd.close
# import: fs.file.tmpdir
# import: str.isdigit

test_the_output_and_the_status() {
    proc.popen fd h sh -c 'printf "one\ntwo\n"; exit 3'; _rc=$?
    assert_eq 0 "$_rc"
    IFS= read -r _a <&"$fd"
    IFS= read -r _b <&"$fd"
    IFS= read -r _c <&"$fd"; _eof=$?
    io.fd.close "$fd"
    proc.wait "$h" st
    assert_eq 'one two' "$_a $_b"
    assert_eq 1 "$_eof" "end of the output"
    assert_eq 3 "$st"
}

# The case the latch is for: a CMD that ends at once, with no output.  Its side does not exit before this shell's open
# has returned, so the open never waits for a writer that is gone.  Many times, as a race shows only sometimes.
test_a_cmd_that_ends_at_once_never_hangs_the_open() {
    _i=0; _bad=
    while [ "$_i" -lt 20 ]; do
        proc.popen fd h true || _bad="$_bad open$_i"
        IFS= read -r _x <&"$fd" && _bad="$_bad data$_i"
        io.fd.close "$fd"
        proc.wait "$h" st
        [ "$st" = 0 ] || _bad="$_bad st$_i=$st"
        _i=$((_i + 1))
    done
    assert_eq '' "$_bad"
}

test_a_function_and_a_public_dotted_name() {
    _f() { printf '%s\n' "f $1"; return 4; }
    proc.popen fd h _f arg
    IFS= read -r _a <&"$fd"; io.fd.close "$fd"; proc.wait "$h" st
    proc.popen fd h2 str.isdigit x1; io.fd.close "$fd"; proc.wait "$h2" st2
    assert_eq 'f arg 4 1' "$_a $st $st2"
}

test_the_fifo_is_gone_once_both_ends_are_open() {
    proc.popen fd h printf 'x\n'
    fs.file.tmpdir shlibs-proc _d
    _left=$(ls "$_d" | grep popen)
    io.fd.close "$fd"; proc.wait "$h" st
    assert_eq '' "$_left"
}

test_no_descriptor_above_2_reaches_cmd() {
    : >"$TEST_DIR/f"
    io.fd.open w w "$TEST_DIR/f"
    proc.popen fd h sh -c 'if [ -e "/dev/fd/$1" ]; then echo open; else echo closed; fi' x "$w"
    IFS= read -r _a <&"$fd"; io.fd.close "$fd"; proc.wait "$h" st
    io.fd.close "$w"
    assert_eq closed "$_a"
}

test_status_2_and_nothing_started_for_bad_arguments() {
    proc.popen; _a=$?
    proc.popen fd h; _b=$?
    proc.popen 1bad h true; _c=$?
    proc.popen fd 1bad true; _d=$?
    proc.popen fd h no_such_command_shlibs_xyz; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # mkfifo, the fork, the latch, the opens, one rm, the wait
    assert_perf 40000 10 'proc.popen fd h true; io.fd.close "$fd"; proc.wait "$h" st'
}
