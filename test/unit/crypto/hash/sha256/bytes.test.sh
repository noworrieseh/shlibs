# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha256.bytes
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_vectors() {
    data.array.local O I
    h 616263 I; crypto.hash.sha256.bytes I O; assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$(hx O)"
    data.array.clear I; crypto.hash.sha256.bytes I O; assert_eq e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 "$(hx O)"
}
test_block_boundaries() {
    data.array.local I O
    for c in 55:9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318 \
             56:b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a \
             64:ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb \
             65:635361c48bb9eab14198e76ea8ab7f1a41685d6ad62aa9146d301d4f17eb0ae0; do
        data.array.repeat I "${c%%:*}" 97; crypto.hash.sha256.bytes I O; assert_eq "${c#*:}" "$(hx O)" "length ${c%%:*}"
    done
}
test_same_array() {
    data.array.global I
    h 616263 I; crypto.hash.sha256.bytes I I; assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$(hx I)"
}
test_bad_arguments() { assert_rc 2 "crypto.hash.sha256.bytes I"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    h 616263 I
    case $TEST_SHELL in
        bash) _budget=6000 _n=5 ;;     # pure bash: one block, one arithmetic command per round (~1.2 ms)
        zsh) _budget=2500 _n=5 ;;      # pure zsh: one block, one arithmetic command (~0.4 ms)
        bash3|dash|ksh) _budget=10000 _n=5 ;; # portable default: native arrays plus proxy copies (~2.1 ms)
    esac
    assert_perf "$_budget" "$_n" "crypto.hash.sha256.bytes I O"
}
