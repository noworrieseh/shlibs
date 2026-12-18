# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shell.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

setup() { data.array.declare A a b; data.array.declare B c 'd e'; }

test_appends_in_order() { data.array.global C; data.array.clear C; data.array.concat C A B; assert_eq "a|b|c|d e|" "$(contents C)"; }
test_keeps_existing_destination() { data.array.declare C x; data.array.concat C A; assert_eq "x|a|b|" "$(contents C)"; }
test_source_may_be_destination() { data.array.concat A A; assert_eq "a|b|a|b|" "$(contents A)"; }
test_empty_source_leaves_destination_empty() { data.array.global C; data.array.declare E; data.array.clear C; data.array.concat C E; data.array.length C n; assert_eq 0 "$n"; }
test_absent_destination_is_status_2() { data.array.undeclare C 2>/dev/null; assert_rc 2 'data.array.concat C A'; assert_rc 1 'data.array.isarray C' "not created"; }
test_elements_keep_any_text() {
    data.array.global C
    data.array.declare S 'a b' '*' '' '$(x)'
    data.array.clear C
    data.array.concat C S
    assert_eq "a b|*||\$(x)|" "$(contents C)"
}
test_missing_source_is_status_2() { data.array.global C; data.array.clear C; assert_rc 2 'data.array.concat C NOPE'; }
test_bad_arguments() {
    assert_rc 2 'data.array.concat C'
    assert_rc 2 "data.array.concat 'bad name' A"
    assert_rc 2 "data.array.concat C 'bad name'"
}
test_works_under_shell_compat() { data.array.global C; f() { data.array.clear C; data.array.concat C A B; data.array.get C 2 r; echo "$r"; }; assert_out c 'shell.compat f'; }

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.concat naa_s naa_src' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.concat naa_m naa_src' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.concat naa_unset naa_src' "unset"
    data.array.clear naa_dst
    assert_rc 2 'data.array.concat naa_dst naa_s' "scalar source"
    assert_rc 2 'data.array.concat naa_dst naa_m' "map source"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global C
    case $TEST_SHELL in
        dash) _budget=2500 ;;   # one call per element in the portable emulation: about 1000 us
        bash3) _budget=500 ;; # about 250 us
        *) _budget=250 ;;     # about 190 us in bash, 100 us in zsh
    esac
    data.array.clear C
    assert_perf "$_budget" 200 'data.array.concat C A B'
}
