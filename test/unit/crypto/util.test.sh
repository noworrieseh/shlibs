# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.util
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_loaded() {
    # only zsh has helpers here (util.zsh); every other shell runs the empty default
    if [ "$TEST_SHELL" = zsh ]; then assert_ok "crypto.util"; else assert_rc 2 "crypto.util"; fi
}
test_zsh_long_expressions() {
    # zsh evaluates only about 100 operands of a comma list in one arithmetic expression;
    # __crypto_zchunk cuts a longer one into pieces it evaluates in turn
    [ "$TEST_SHELL" = zsh ] || return 0
    local e= REPLY i=0 x=0
    while [ "$i" -lt 300 ]; do e="${e}x=x+$i,"; i=$((i + 1)); done
    __crypto_zchunk "${e}1" __crypto_test_zc
    ((REPLY)); assert_eq 44850 "$x"
    assert_eq "0+__crypto_test_zc_1,0+__crypto_test_zc_2,0+__crypto_test_zc_3,0+__crypto_test_zc_4,__crypto_test_zc_5" "$REPLY"
    unset __crypto_test_zc_1 __crypto_test_zc_2 __crypto_test_zc_3 __crypto_test_zc_4 __crypto_test_zc_5
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "crypto.util"; }
