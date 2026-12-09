# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd

# is descriptor N open in this shell: a copy of it onto 9 for one simple command, with no other
# redirection (the callers run it with stderr already sent to /dev/null).  Not { printf x >&N; }
# 2>/dev/null: ksh93 puts the 2 it saves for that redirection on the lowest free descriptor from 10 up,
# which is N when N was just closed; and not [ -e /dev/fd/N ], which ksh93 answers yes for a closed N.
_isopen() { true 9>&"$1"; }

# a subshell that calls it holds none of the caller's descriptors from FD up; the caller keeps them all
test_closes_in_the_subshell_only() {
    : >a; : >b
    io.fd.open _fa w a
    io.fd.open _fb w b
    ( io.fd.closefrom 3
      for _n in "$_fa" "$_fb"; do
          if _isopen "$_n"; then echo "open $_n"; fi
      done
      echo done ) >out 2>/dev/null
    assert_eq done "$(cat out)" "the subshell holds neither"
    assert_ok "printf y >&$_fa" "the caller's first descriptor"
    assert_ok "printf y >&$_fb" "the caller's second descriptor"
    io.fd.close "$_fa"; io.fd.close "$_fb"
}
# the point of it: a program the subshell execs inherits none of them
test_an_execed_program_inherits_none() {
    : >a
    io.fd.open _fa w a
    ( exec sh -c '[ -e "/dev/fd/$1" ] && echo open || echo closed' sh "$_fa" ) >before 2>/dev/null
    ( io.fd.closefrom 3; exec sh -c '[ -e "/dev/fd/$1" ] && echo open || echo closed' sh "$_fa" ) >after 2>/dev/null
    io.fd.close "$_fa"
    case $TEST_SHELL in
        # ksh93 makes the descriptors above 2 that exec opens close-on-exec: never inherited
        ksh) assert_eq closed "$(cat before)" "ksh93 does not pass it on" ;;
        *) assert_eq open "$(cat before)" "without it the program inherits the descriptor" ;;
    esac
    assert_eq closed "$(cat after)"
}
# descriptors below FD stay open in the subshell
test_from_fd_up_only() {
    : >a; : >b
    io.fd.open _fa w a
    io.fd.open _fb w b
    if [ "$_fa" -lt "$_fb" ]; then _lo=$_fa _hi=$_fb; else _lo=$_fb _hi=$_fa; fi
    ( io.fd.closefrom "$_hi"
      _isopen "$_lo" && echo lo-open
      _isopen "$_hi" && echo hi-open
      : ) >out 2>/dev/null
    assert_eq lo-open "$(cat out)"
    io.fd.close "$_fa"; io.fd.close "$_fb"
}
# noglob in the caller does not stop it, and is still set after it
test_with_noglob() {
    : >a
    io.fd.open _fa w a
    set -f
    ( io.fd.closefrom 3; _isopen "$_fa" && echo open; case $- in *f*) echo noglob ;; esac ) >out 2>/dev/null
    set +f
    assert_eq noglob "$(cat out)"
    io.fd.close "$_fa"
}
test_bad() { assert_rc 2 'io.fd.closefrom'; assert_rc 2 'io.fd.closefrom 2'; assert_rc 2 'io.fd.closefrom x'; assert_rc 2 'io.fd.closefrom 3 4'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # in a subshell, as it is used: the subshell is most of the cost
    assert_perf 5000 30 '( io.fd.closefrom 3 )' 'in a subshell'
}
