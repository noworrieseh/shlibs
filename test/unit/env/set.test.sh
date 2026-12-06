# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.set

test_set() {
    env.set X 'a "b" $c `d`'
    assert_eq 'a "b" $c `d`' "$X"
}

test_value_is_never_evaluated() {
    env.set X '$(touch pwned)'
    assert_fails "[ -e pwned ]"
    assert_eq '$(touch pwned)' "$X"
}

test_specials_refused() {
    for n in UID EUID PPID RANDOM OPTIND SHLIBS_LIB __private; do
        assert_rc 2 "env.set $n 1"
    done
}

test_bad_arguments() {
    assert_rc 2 "env.set 'bad name' 1"
    assert_rc 2 "env.set 'x;y' 1"
    assert_rc 2 "env.set X"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'env.set X value'
}
