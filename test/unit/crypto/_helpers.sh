# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# (not a test) helpers for the crypto tests.
#   pure_crypto             status 0 in the shells with the pure-shell crypto (lib/crypto and
#                           lib/crypto/x509): bash 3.2 and 4.3+ (.bash files and defaults), zsh (.zsh
#                           files), and sh (defaults and .sh files).  lib/net/tls needs a newer bash;
#                           its session tests narrow this in test/unit/net/tls/_helpers.sh.
#   only_pure || return 0   skip the rest of a test elsewhere, after checking the status-2 stub
#   h HEX NAME              data.bytes.fromhex (NAME is made with data.array.global if needed);   hx NAME   print data.bytes.tohex
#   xh HEX NAME             h, plus a native array NAME for the shells with native arrays: the internal
#                           bash 3.2 to 4.2 functions of crypto.sig and crypto.x509 work on native
#                           arrays; under sh data.bytes.fromhex already leaves a data.array.* proxy and
#                           there is no native array to build.
pure_crypto() { case $TEST_SHELL in bash|bash3|zsh|dash|ksh) return 0 ;; *) return 1 ;; esac; }
only_pure() {
    pure_crypto && return 0
    skip_on "$TEST_SHELL" "pure-shell crypto needs bash 4.3+ or zsh (the default reports status 2)"
    return 1
}
h() { data.array.isarray "$2" || data.array.global "$2"; data.bytes.fromhex "$1" "$2"; }   # NAME is made here: a test fixture
hx() { data.bytes.tohex "$1"; }
# pat NAME COUNT MUL ADD: NAME (made here) holds COUNT bytes, byte i being (i*MUL+ADD) % 256: input of any
# length without a hex literal.  The test file imports str.words.
pat() {
    local _pt_n=$1 _pt_i=0 _pt_w=
    while [ "$_pt_i" -lt "$2" ]; do _pt_w="$_pt_w $(( (_pt_i * $3 + $4) % 256 ))"; _pt_i=$((_pt_i + 1)); done
    data.array.isarray "$_pt_n" || data.array.global "$_pt_n"
    str.words "${_pt_w# }" "$_pt_n"       # not set -- $_pt_w: zsh does not split an unquoted variable
}
xh() {
    h "$1" "$2" || return
    [ "$TEST_SHELL" = dash ] && return 0
    local __xh_n __xh_i=0 __xh_v __xh_s=
    eval "__xh_n=\${${2}__a_n:-}"
    [ -n "$__xh_n" ] || return 0
    while [ $__xh_i -lt $__xh_n ]; do
        eval "__xh_v=\${${2}__a_$__xh_i}"
        __xh_s="${__xh_s:+$__xh_s }$__xh_v"
        __xh_i=$((__xh_i + 1))
    done
    eval "$2=($__xh_s)"
}
