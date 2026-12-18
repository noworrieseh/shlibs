# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.md_pad
# import: data.array
# import: data.bytes.fromhex
# import: data.bytes.tohex
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# sh has no native arrays: md_pad.sh edits a data.array.* proxy in place, so native_a makes a proxy
# and sync_proxy has nothing to copy.  The other shells keep the native array and its bridge.
native_a() {
    local __na_i=0 __na_v=${3:-97}
    if [ "$TEST_SHELL" = dash ] || [ "$TEST_SHELL" = ksh ]; then
        data.array.clear "$1"
        while [ $__na_i -lt $2 ]; do
            data.array.append "$1" "$__na_v"
            __na_i=$((__na_i + 1))
        done
        return 0
    fi
    eval "$1=()"
    while [ $__na_i -lt $2 ]; do
        eval "$1+=(\$__na_v)"
        __na_i=$((__na_i + 1))
    done
}

sync_proxy() {
    local __sp_n __sp_i=0 __sp_v
    case $TEST_SHELL in dash|ksh) return 0 ;; esac
    eval "__sp_n=\${#$1[@]}"
    eval "$1"__a_n=$__sp_n
    while [ $__sp_i -lt $__sp_n ]; do
        eval "__sp_v=\${$1[$__sp_i]}"
        eval "$1"__a_$__sp_i=\$__sp_v
        __sp_i=$((__sp_i + 1))
    done
}

test_sha256_padding() {
    data.array.local M P
    native_a M 3
    crypto.hash.md_pad M 64 8
    sync_proxy M
    data.array.length M n; assert_eq 64 "$n"
    data.array.slice M 3 61 P
    assert_eq 80000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000018 "$(hx P)"

    native_a M 55
    crypto.hash.md_pad M 64 8
    sync_proxy M
    data.array.length M n; assert_eq 64 "$n"
    data.array.slice M 55 9 P
    assert_eq 8000000000000001b8 "$(hx P)"

    native_a M 56
    crypto.hash.md_pad M 64 8
    sync_proxy M
    data.array.length M n; assert_eq 128 "$n"
    data.array.slice M 56 72 P
    assert_eq 8000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001c0 "$(hx P)"

    native_a M 64
    crypto.hash.md_pad M 64 8
    sync_proxy M
    data.array.length M n; assert_eq 128 "$n"
    data.array.slice M 64 64 P
    assert_eq 80000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000200 "$(hx P)"
}

test_sha384_padding() {
    data.array.local M P
    native_a M 0
    crypto.hash.md_pad M 128 16
    sync_proxy M
    data.array.length M n; assert_eq 128 "$n"
    data.array.slice M 0 1 P; assert_eq 80 "$(hx P)"
    data.array.slice M -8 8 P; assert_eq 0000000000000000 "$(hx P)"

    native_a M 111
    crypto.hash.md_pad M 128 16
    sync_proxy M
    data.array.length M n; assert_eq 128 "$n"
    data.array.slice M 111 17 P
    assert_eq 8000000000000000000000000000000378 "$(hx P)"

    native_a M 112
    crypto.hash.md_pad M 128 16
    sync_proxy M
    data.array.length M n; assert_eq 256 "$n"
    data.array.slice M 112 144 P
    assert_eq 800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000380 "$(hx P)"
}

# TOTALBYTES: the array holds the last partial block of a longer message (crypto.hash.sha256.final).
# The zeros fill the array's own block; only the length field says the whole length.
test_total_bytes() {
    data.array.local M P
    native_a M 3
    crypto.hash.md_pad M 64 8 67
    sync_proxy M
    data.array.length M n; assert_eq 64 "$n" "one block, as for 3 bytes"
    data.array.slice M 56 8 P; assert_eq 0000000000000218 "$(hx P)" "67 bytes: 536 bits"
    native_a M 0
    crypto.hash.md_pad M 64 8 0128
    sync_proxy M
    data.array.slice M 56 8 P; assert_eq 0000000000000400 "$(hx P)" "leading zeros: decimal 128, not octal"
}

test_bad_arguments() {
    assert_rc 2 "crypto.hash.md_pad M 64 8 x"
    assert_rc 2 "crypto.hash.md_pad M 64 8 1 2"
    assert_rc 2 "crypto.hash.md_pad M"
    assert_rc 2 "crypto.hash.md_pad M 64"
    assert_rc 2 "crypto.hash.md_pad 'bad name' 64 8"
    assert_rc 2 "crypto.hash.md_pad M 32 8"
    assert_rc 2 "crypto.hash.md_pad M 64 4"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global M
    native_a M 3
    case $TEST_SHELL in
        bash) _budget=1000 ;;            # direct call on a native array
        zsh) _budget=250 ;;              # one zero-fill expansion
        bash3) _budget=2500 ;;           # eval loop of the bash 3.2 version in md_pad.bash
        dash|ksh) _budget=2500 ;;              # data.array.append proxies: one call, not one per zero byte
    esac
    assert_perf "$_budget" 200 'native_a M 3; crypto.hash.md_pad M 64 8'
}
