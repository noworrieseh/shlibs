# (not a test) helpers for the crypto tests.
#   pure_crypto             status 0 in the shells with the pure-shell crypto (lib/crypto and
#                           lib/crypto/x509): bash 3.2 and 4.3+ (.bash files and defaults), zsh (.zsh
#                           files), and sh (defaults).  lib/net/tls needs a newer bash; its session
#                           tests narrow this in test/unit/net/tls/_helpers.sh.
#   only_pure || return 0   skip the rest of a test elsewhere, after checking the status-2 stub
#   h HEX NAME              data.bytes.fromhex;   hx NAME   print data.bytes.tohex
#   xh HEX NAME             h, plus a native array NAME: the internal functions of the portable defaults
#                           (crypto.sig, crypto.x509) work on native arrays, and data.bytes in sh makes proxies
pure_crypto() { case $TEST_SHELL in bash|bash3|zsh|sh) return 0 ;; *) return 1 ;; esac; }
only_pure() {
    pure_crypto && return 0
    skip_on "$TEST_SHELL" "pure-shell crypto needs bash 4.3+ or zsh (the default reports status 2)"
    return 1
}
h() { data.bytes.fromhex "$1" "$2"; }
hx() { data.bytes.tohex "$1"; }
xh() {
    h "$1" "$2" || return
    local __xh_n __xh_i __xh_v __xh_s=
    eval "__xh_n=\${${2}__a_n:-}"
    [ -n "$__xh_n" ] || return 0
    for ((__xh_i=0; __xh_i<__xh_n; __xh_i++)); do
        eval "__xh_v=\${${2}__a_$__xh_i}"
        __xh_s="${__xh_s:+$__xh_s }$__xh_v"
    done
    eval "$2=($__xh_s)"
}
