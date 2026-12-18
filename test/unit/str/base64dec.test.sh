# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.base64dec
# import: str.base64enc

test_vectors() { for p in ':' 'f:Zg==' 'fo:Zm8=' 'foo:Zm9v' 'foobar:Zm9vYmFy'; do str.base64dec "${p#*:}" v; assert_eq "${p%%:*}" "$v" "[$p]"; done; }
test_round_trip() { s='line one
line two *'; str.base64enc "$s" e; str.base64dec "$e" v; assert_eq "$s" "$v"; }
test_invalid_or_nul() { assert_rc 1 "str.base64dec 'Zg' v"; assert_rc 1 "str.base64dec AA== v" "a NUL byte"; }
test_bad_output_variable_name() { assert_rc 2 "str.base64dec Zg== 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=5000 ;;   # the shell-code shlibs.printf
        *) _budget=5000 ;;   # about 1 ms: b64dec, then tostr
    esac
    assert_perf "$_budget" 200 "str.base64dec aGVsbG8gd29ybGQ= v"
}
