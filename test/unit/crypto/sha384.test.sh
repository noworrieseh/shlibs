# import: crypto.sha384
# import: bytes.fromhex
# import: bytes.tohex
# import: array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_vectors() {
    array.clear I; crypto.sha384 I O
    assert_eq 38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b "$(hx O)"
    h 616263 I; crypto.sha384 I O
    assert_eq cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 "$(hx O)"
}
test_bad_arguments() { assert_rc 2 "crypto.sha384 I"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    h 616263 I
    case $TEST_SHELL in
        bash) _budget=120000 ;;   # pure bash: 80 rounds of 64-bit pairs
        *) _budget=50000 ;;       # openssl
    esac
    assert_perf "$_budget" 3 "crypto.sha384 I O"
}
