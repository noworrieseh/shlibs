# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.save
# import: env.load

test_roundtrip() {
    A='plain'; B='q"uo\te $x'; C='multi
line	tab'; D=''
    env.save .env A B C D
    unset A B C D
    env.load .env
    assert_eq plain "$A"
    assert_eq 'q"uo\te $x' "$B"
    assert_eq 'multi
line	tab' "$C"
    assert_eq '' "$D"
}

test_file_format() {
    A='a"b'
    env.save .env A
    assert_eq 'A="a\"b"' "$(cat .env)"
}

test_unset_left_out() {
    A=1; unset U
    run "env.save .env A U"
    assert_eq 1 "$RC"
    assert_eq 'A="1"' "$(cat .env)"
}

test_bad_arguments() {
    assert_rc 2 "env.save .env"
    assert_rc 2 "env.save .env 'bad name'"
    A=1
    assert_rc 1 "env.save /nonexistent/dir/f A"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    A=short; B='a longer value with "quotes"'
    assert_perf 2500 100 'env.save .env A B'
}
