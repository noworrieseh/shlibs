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
test_a_source_may_be_repeated_and_the_destination_a_source_twice() {
    data.array.global C; data.array.clear C
    data.array.concat C A B A; assert_eq "a|b|c|d e|a|b|" "$(contents C)"
    data.array.concat A A A; assert_eq "a|b|a|b|a|b|a|b|" "$(contents A)" "NAME's length is read again for each source"
}
test_empty_sources_among_others() {
    data.array.global C; data.array.declare E; data.array.clear C
    data.array.concat C E A E B E; assert_eq "a|b|c|d e|" "$(contents C)"
}
# every source is checked before anything is copied: a bad one leaves the destination as it was, in every shell
test_a_bad_later_source_changes_nothing() {
    data.array.declare C x
    assert_rc 2 'data.array.concat C A NOPE'
    assert_eq "x|" "$(contents C)"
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
        bash3) _budget=500 ;; # about 250 us
        *) _budget=250 ;;     # about 190 us in bash, 100 us in zsh, 54 us in dash (one assignment per element)
    esac
    data.array.clear C
    assert_perf "$_budget" 200 'data.array.concat C A B'
}

# The cost grows with the number of elements, not with its square: two arrays of 4096 took about 2 s in the
# portable default (one function call per element, each slower as the array grew), about 0.3 s now (measured
# on a busy host).
test_perf_long() {
    data.array.global C; data.array.global L; data.array.global M
    data.array.repeat L 4096 x
    data.array.repeat M 4096 y
    assert_perf 700000 2 'data.array.clear C; data.array.concat C L M'
}
