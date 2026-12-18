#!/usr/bin/env bash
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Benchmark: the figures lib/io needs from each machine (IO.md, sections 4 and 10).
#
#   test/run.sh -b io              all shells in test/shells.conf
#   test/run.sh -b -s bash3 io     one shell
#   test/bench/io.bench.sh [-s SHELLS]   the same: run directly, it hands over to test/run.sh
#
# test_od_seek (M1)        od -j -N 8192 on a redirected 64 MB file at offset 0 and at its end, and
#                          through a pipe for contrast.  About the same time at both offsets means od
#                          seeks, so fs.stream's od -j default costs O(chunk).
# test_od_readahead (M2)   how much of 100 bytes in a pipe od -N 10 and dd bs=10 count=1 leave, with
#                          the bytes written at once and with half of them arriving a second later
#                          (the TLS case).  90 means only what was asked for was taken.
# test_crossover (M10)     net.tcp.recv (this shell's variant) against one dd | od plus str.words, from
#                          a regular file of random bytes (NULs included), at 5 to 16384 bytes.  T in
#                          IO.md is the size where dd | od starts to win.  sh's recv is already a dd
#                          loop, so T does not apply there.
#
# Figures are microseconds per call, best of 3 runs, with the descriptor open and close subtracted.
# They are reported, not judged; a test fails only when a read returns the wrong number of bytes.
# od and dd are the same binaries in every shell, so M1 and M2 need one shell's figures.  Record the
# results in IO.md section 4 and lib/io/DESIGN.md.
# import: net.tcp.recv
# import: io.fd
# import: str.words
# import: data.array

# Run directly (not sourced by the harness, which sets TEST_FILE): hand over to run.sh.
if [ -z "${TEST_FILE:-}" ]; then
    exec "${0%/*}/../run.sh" -b "$@" io
fi

bench_clock() {
    perf 1 : && return 0
    skip_on all "no microsecond clock (needs bash 5+, zsh or perl)"
    return 1
}

# bench_ddod FD COUNT NAME: one dd | od read and the conversion, what io.fd.read does above T
bench_ddod() {
    __bd_s=$(dd bs="$2" count=1 <&"$1" 2>/dev/null | od -An -v -tu1) || return 1
    str.words "$__bd_s" "$3"
}

bench_us() { awk -v c="$1" 'BEGIN { printf "%.2f", c / 100 }'; }

# bench_left WORDS: the byte count that wc -c printed (macOS pads it with spaces)
bench_left() { printf '%s' "$1" | tr -cd 0123456789; }

test_od_seek() {
    bench_clock || return 0
    dd if=/dev/urandom of=big bs=1048576 count=64 2>/dev/null || { fail "cannot make a 64 MB file"; return 0; }
    perf 5 'od -An -v -tu1 -j 0 -N 8192 <big'; __s_a=$PERF_CENTI __s_au=$PERF_US
    perf 1 'od -An -v -tu1 -j 67100672 -N 8192 <big'; __s_b=$PERF_CENTI __s_bu=$PERF_US
    perf 1 'cat big | od -An -v -tu1 -j 33554432 -N 8192'; __s_pu=$PERF_US
    note "od -j -N 8192 on a redirected file: offset 0 $__s_au us, offset 64 MB $__s_bu us"
    note "through a pipe at offset 32 MB (read and discarded): $__s_pu us"
    if [ "$__s_b" -le $(( __s_a * 2 )) ]; then note "M1: od -j seeks"; else note "M1: od -j does NOT seek"; fi
}

test_od_readahead() {
    __r_a=$(printf '%0100d' 0 | { od -An -v -tu1 -N 10 >/dev/null; wc -c; })
    __r_b=$(printf '%0100d' 0 | { dd bs=10 count=1 >/dev/null 2>&1; wc -c; })
    __r_c=$({ printf '%050d' 0; sleep 1; printf '%050d' 0; } | { od -An -v -tu1 -N 10 >/dev/null; wc -c; })
    __r_d=$({ printf '%050d' 0; sleep 1; printf '%050d' 0; } | { dd bs=10 count=1 >/dev/null 2>&1; wc -c; })
    __r_a=$(bench_left "$__r_a") __r_b=$(bench_left "$__r_b") __r_c=$(bench_left "$__r_c") __r_d=$(bench_left "$__r_d")
    note "bytes left of 100 (90 = nothing read ahead)"
    note "one write:              od -N $__r_a, dd $__r_b"
    note "two writes 1 s apart:   od -N $__r_c, dd $__r_d"
    if [ "$__r_a" = 90 ] && [ "$__r_c" = 90 ]; then note "M2: od -N does not read ahead"
    else note "M2: od -N READS AHEAD on a pipe"; fi
    [ "$__r_b" = 90 ] && [ "$__r_d" = 90 ] || fail "dd bs=10 count=1 took more than 10 bytes"
}

test_crossover() {
    bench_clock || return 0
    head -c 16384 /dev/urandom >in
    data.array.global B
    perf 20 'io.fd.open fd r in; io.fd.close "$fd"'; __x_open=$PERF_CENTI
    note "$(printf '%6s  %12s  %12s' bytes "recv (us)" "dd|od (us)")"
    __x_prev=1 __x_t=
    for __x_n in 5 64 256 512 1024 4096 16384; do
        case $__x_n in 5|64) __x_k=40 ;; 256|512) __x_k=15 ;; 16384) __x_k=1 ;; *) __x_k=4 ;; esac
        # called by name, not through a variable: aliases do not expand from a variable
        io.fd.open fd r in; net.tcp.recv "$fd" "$__x_n" B; io.fd.close "$fd"
        data.array.length B __x_len
        [ "$__x_len" = "$__x_n" ] || fail "net.tcp.recv $__x_n: got $__x_len bytes"
        io.fd.open fd r in; bench_ddod "$fd" "$__x_n" B; io.fd.close "$fd"
        data.array.length B __x_len
        [ "$__x_len" = "$__x_n" ] || fail "dd | od $__x_n: got $__x_len bytes"
        perf "$__x_k" 'io.fd.open fd r in; net.tcp.recv "$fd" '"$__x_n"' B; io.fd.close "$fd"'
        __x_r=$(( PERF_CENTI - __x_open ))
        perf "$__x_k" 'io.fd.open fd r in; bench_ddod "$fd" '"$__x_n"' B; io.fd.close "$fd"'
        __x_d=$(( PERF_CENTI - __x_open ))
        [ "$__x_r" -lt 0 ] && __x_r=0
        [ "$__x_d" -lt 0 ] && __x_d=0
        __x_ru=$(bench_us "$__x_r") __x_du=$(bench_us "$__x_d")
        note "$(printf '%6s  %12s  %12s' "$__x_n" "$__x_ru" "$__x_du")"
        if [ -z "$__x_t" ] && [ "$__x_d" -lt "$__x_r" ]; then __x_t="between $__x_prev and $__x_n bytes"; fi
        __x_prev=$__x_n
    done
    if [ "$SHLIBS_SHELL_INT" = dash ]; then note "sh: recv is a dd loop already; T does not apply"
    else note "T: dd | od first wins ${__x_t:-above 16384 bytes}"; fi
}
