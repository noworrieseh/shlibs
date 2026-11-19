# import: crypto.hash.md_pad
# import: data.array
# import: data.bytes.fromhex
# import: data.bytes.tohex
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

native_a() {
    local __na_i __na_v=${3:-97}
    eval "$1=()"
    for ((__na_i = 0; __na_i < $2; __na_i++)); do
        eval "$1+=(\$__na_v)"
    done
}

sync_proxy() {
    local __sp_n __sp_i __sp_v
    eval "__sp_n=\${#$1[@]}"
    eval "$1"__a_n=$__sp_n
    for ((__sp_i = 0; __sp_i < $__sp_n; __sp_i++)); do
        eval "__sp_v=\${$1[$__sp_i]}"
        eval "$1"__a_$__sp_i=\$__sp_v
    done
}

test_sha256_padding() {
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

test_bad_arguments() {
    assert_rc 2 "crypto.hash.md_pad M"
    assert_rc 2 "crypto.hash.md_pad M 64"
    assert_rc 2 "crypto.hash.md_pad 'bad name' 64 8"
    assert_rc 2 "crypto.hash.md_pad M 32 8"
    assert_rc 2 "crypto.hash.md_pad M 64 4"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    native_a M 3
    case $TEST_SHELL in
        bash) _budget=1000 ;;            # direct call on a native array
        zsh) _budget=250 ;;              # one zero-fill expansion
        bash3) _budget=2500 ;;           # eval loop on the portable default
        sh) _budget=2500 ;;              # eval loop on the portable default
    esac
    assert_perf "$_budget" 200 'native_a M 3; crypto.hash.md_pad M 64 8'
}
