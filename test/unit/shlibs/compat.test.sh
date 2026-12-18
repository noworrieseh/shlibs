# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.compat
# import: data.map
# import: str.words
# import: data.array

# Inside shlibs.compat the code runs with bash-style semantics in every shell.

if [ "$TEST_SHELL" = dash ]; then
    test_arrays_are_zero_based() { skip_on dash "dash has no native arrays inside shlibs.compat" && return 0; }
else
    # bash array syntax must stay in a string: dash parses function bodies when it reads them
    eval 'test_arrays_are_zero_based() {
    f() { local -a a=(x y z); echo "${a[0]}${a[2]}"; }
    assert_out "xz" "shlibs.compat f"
}'
fi

test_unquoted_expansion_is_split_into_words() {
    f() { local s="a b c" n=0 w; for w in $s; do n=$((n+1)); done; echo $n; }
    assert_out 3 'shlibs.compat f'
}

if [ "$TEST_SHELL" = dash ]; then
    test_unquoted_array_name_is_the_first_element() { skip_on dash "dash has no native arrays inside shlibs.compat" && return 0; }
else
    eval 'test_unquoted_array_name_is_the_first_element() {
    # $a is element 0, as in bash; ${a[@]} is every element
    f() { local -a a=(x y z); echo "$a ${#a[@]}"; }
    assert_out "x 3" "shlibs.compat f"
}'
fi

test_declaring_a_local_twice_is_silent() {
    f() { local i; i=1; local i; local i; echo done; }
    assert_out "done" 'shlibs.compat f'
}

test_arguments_and_status_are_passed_through() {
    f() { echo "$1|$2"; return 7; }
    run "shlibs.compat f 'a b' c"
    assert_eq "a b|c" "$OUTL"
    assert_eq 7 "$RC"
}

test_caller_options_are_restored() {
    skip_on "bash bash3 dash" "only zsh changes options" && return 0
    f() { :; }
    setopt localoptions noksharrays nosh_word_split
    shlibs.compat f
    [[ -o ksh_arrays ]] && fail "ksh_arrays leaked out of shlibs.compat"
    [[ -o sh_word_split ]] && fail "sh_word_split leaked out of shlibs.compat"
    return 0
}

test_array_functions_work_inside() {
    data.array.local keys keys2
    f() {
        local n1 n2
        data.map.declare T; data.map.set T a 1; data.map.set T b 2
        # The printed form is newline-separated in every shell; ${K[*]} needs K to be a native array.
        str.words "$(data.map.keys T)" keys
        data.map.clear T
        str.words "$(data.map.keys T)" keys2
        # data.array.length, not ${#keys[@]}: str.words makes data.array.* arrays, native only in some shells
        data.array.length keys n1; data.array.length keys2 n2
        echo "$n1 $n2"
    }
    assert_out "2 0" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    f() { :
    }
    assert_perf 50 500 'shlibs.compat f'
}
