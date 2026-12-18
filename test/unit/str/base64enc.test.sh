# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.base64enc

test_vectors() { for p in ':' 'f:Zg==' 'fo:Zm8=' 'foo:Zm9v' 'foobar:Zm9vYmFy'; do str.base64enc "${p%%:*}" v; assert_eq "${p#*:}" "$v" "[$p]"; done; }
test_utf8() { LC_ALL=en_US.UTF-8; str.base64enc 'é' v; unset LC_ALL; assert_eq w6k= "$v"; }
test_matches_base64() { s='Hello, World! *?$'; want=$(printf '%s' "$s" | base64 | tr -d '\n'); str.base64enc "$s" v; assert_eq "$want" "$v"; }
test_prints() { assert_out Zm9v "str.base64enc foo"; }
test_bad_output_variable_name() { assert_rc 2 "str.base64enc a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash|ksh) _budget=10000 _n=20 ;;   # data.bytes.fromstr runs od
        bash3) _budget=2500 _n=200 ;;   # about 900 us: bash 3.2 is slower at the printf -v per byte
        *) _budget=1000 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "str.base64enc 'hello world' v"
}
