# import: crypto.sha256
# import: bytes.fromhex
# import: bytes.tohex
# import: array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_vectors() {
    h 616263 I; crypto.sha256 I O; assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$(hx O)"
    array.clear I; crypto.sha256 I O; assert_eq e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 "$(hx O)"
}
test_block_boundaries() {
    for c in 55:9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318 \
             64:ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb \
             65:635361c48bb9eab14198e76ea8ab7f1a41685d6ad62aa9146d301d4f17eb0ae0; do
        array.repeat I "${c%%:*}" 97; crypto.sha256 I O; assert_eq "${c#*:}" "$(hx O)" "length ${c%%:*}"
    done
}
test_bad_arguments() { assert_rc 2 "crypto.sha256 I"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    h 616263 I
    case $TEST_SHELL in
        bash) _budget=12000 _n=5 ;;    # pure bash: one block
        *) _budget=50000 _n=5 ;;       # openssl
    esac
    assert_perf "$_budget" "$_n" "crypto.sha256 I O"
}
