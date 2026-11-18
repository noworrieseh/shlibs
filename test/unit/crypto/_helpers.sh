# (not a test) helpers for the crypto tests.
#   pure_crypto             status 0 in the shells with the pure-shell crypto (lib/crypto, lib/crypto/x509,
#                           lib/net/tls): bash 4.3+ (.bash files) and zsh (.zsh files)
#   only_pure || return 0   skip the rest of a test elsewhere, after checking the status-2 stub
#   h HEX NAME              data.bytes.fromhex;   hx NAME   print data.bytes.tohex
pure_crypto() { [ "$TEST_SHELL" = bash ] || [ "$TEST_SHELL" = zsh ]; }
only_pure() {
    pure_crypto && return 0
    skip_on "$TEST_SHELL" "pure-shell crypto needs bash 4.3+ or zsh (the default reports status 2)"
    return 1
}
h() { data.bytes.fromhex "$1" "$2"; }
hx() { data.bytes.tohex "$1"; }
