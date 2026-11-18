# import: crypto.hash.sha384
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_vectors() {
    data.array.clear I; crypto.hash.sha384 I O
    assert_eq 38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b "$(hx O)"
    h 616263 I; crypto.hash.sha384 I O
    assert_eq cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 "$(hx O)"
    # FIPS 180-4 two-block message: 112 bytes, so the padding spills into a second block
    h 61626364656667686263646566676869636465666768696a6465666768696a6b65666768696a6b6c666768696a6b6c6d6768696a6b6c6d6e68696a6b6c6d6e6f696a6b6c6d6e6f706a6b6c6d6e6f70716b6c6d6e6f7071726c6d6e6f707172736d6e6f70717273746e6f707172737475 I; crypto.hash.sha384 I O
    assert_eq 09330c33f71147e83d192fc782cd1b4753111b173b3b05d22fa08086e3b0f712fcc7c71a557e2db966c3e9fa91746039 "$(hx O)"
    # 111 bytes: the longest message whose padding still fits in one block
    h 61626364656667686263646566676869636465666768696a6465666768696a6b65666768696a6b6c666768696a6b6c6d6768696a6b6c6d6e68696a6b6c6d6e6f696a6b6c6d6e6f706a6b6c6d6e6f70716b6c6d6e6f7071726c6d6e6f707172736d6e6f70717273746e6f7071727374 I; crypto.hash.sha384 I O
    assert_eq 3f019199e040b6fafc102a7f935852885f32bc70f8bf276f8a069ffe143d11493225bbd501d3e652f0c0513e2392920b "$(hx O)"
    # IN and OUT may be the same array
    h 616263 I; crypto.hash.sha384 I I
    assert_eq cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 "$(hx I)"
}
test_bad_arguments() { assert_rc 2 "crypto.hash.sha384 I"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    h 616263 I
    case $TEST_SHELL in
        bash) _budget=15000 ;;    # pure bash: 80 rounds, one arithmetic command each (~1.8 ms)
        zsh) _budget=5000 ;;      # pure zsh: one block, one arithmetic command (~0.6 ms)
        bash3|sh) _budget=25000 ;; # portable default: native arrays plus proxy copies (~3 ms)
    esac
    assert_perf "$_budget" 3 "crypto.hash.sha384 I O"
}
