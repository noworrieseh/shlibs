# (not a test) helpers for the crypto tests.
#   pure_bash               status 0 in the shells with the pure-bash modules (bash 4.3+)
#   only_bash || return 0   skip the rest of a test elsewhere, after checking the status-2 stub
#   h HEX NAME              data.bytes.fromhex;   hx NAME   print data.bytes.tohex
pure_bash() { [ "$TEST_SHELL" = bash ]; }
only_bash() {
    pure_bash && return 0
    skip_on "$TEST_SHELL" "pure-bash crypto needs bash 4.3+ (the default reports status 2)"
    return 1
}
h() { data.bytes.fromhex "$1" "$2"; }
hx() { data.bytes.tohex "$1"; }
