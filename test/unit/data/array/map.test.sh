# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: m.abs
# import: str.upper
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

double() { eval "$2=\$(( \$1 * 2 ))"; }
failodd() { [ $(( $1 % 2 )) -eq 0 ] || return 1; eval "$2=\$1"; }
nested() { data.array.isarray INNER || data.array.global INNER; data.array.map INNER double "$1" "$1"; data.array.join INNER + "$2"; }

test_maps() { data.array.global R; data.array.map R double 1 2 3; assert_eq "2|4|6|" "$(contents R)"; }
test_public_dotted_name() {
    data.array.global R
    data.array.map R m.abs -3 4 -2.5
    assert_eq "3|4|2.5|" "$(contents R)"
}
test_any_value() {
    data.array.global R
    data.array.map R str.upper 'a b*' '' '$(x)' '-n'
    assert_eq "A B*||\$(X)|-N|" "$(contents R)"
    data.array.length R n; assert_eq 4 "$n"
}
test_no_values_gives_an_empty_array() { data.array.declare R x; data.array.map R double; data.array.length R n; assert_eq 0 "$n"; }
test_replaces_an_existing_array() { data.array.declare R a b c d; data.array.map R double 5; assert_eq "10|" "$(contents R)"; }
test_failure_leaves_name_alone() {
    data.array.declare R keep
    assert_rc 1 "data.array.map R failodd 2 3 4"
    assert_eq "keep|" "$(contents R)"
}
test_func_that_maps() { data.array.global R; data.array.map R nested 1 2; assert_eq "2+2|4+4|" "$(contents R)"; }
test_from_an_array() { data.array.global R; data.array.declare A 4 5; data.array.get A 0 a; data.array.get A 1 b; data.array.map R double "$a" "$b"; assert_eq "8|10|" "$(contents R)"; }
test_bad_arguments() {
    assert_rc 2 "data.array.map R"
    assert_rc 2 "data.array.map 'bad name' double 1"
    for f in '' '.x' 'x.' 'a..b' '1f' 'f;ls' 'a b'; do assert_rc 2 "data.array.map R '$f' 1" "[$f]"; done
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=2500 ;;
        *) _budget=1000 ;;
    esac
    assert_perf "$_budget" 200 "data.array.map R double 1 2 3 4"
}

# only data.array.global and data.array.local make arrays
test_a_name_that_is_not_an_array_is_status_2() {
    assert_rc 2 'data.array.map mp_new double 1' "unset"
    assert_rc 1 'data.array.isarray mp_new' "not created"
}
