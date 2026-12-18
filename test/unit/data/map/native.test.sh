# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

# OUT is the caller's own native associative array, declared the shell's way and read with the shell's
# own syntax; that syntax is kept in eval text so that dash and bash 3.2 can read this file (their tests
# never run it).  bash 3.2 and dash have no native maps.
__nm_none="bash3 dash"
__nm_native="bash zsh ksh"
case $TEST_SHELL in
    ksh) __nm_decl='typeset -A' ;;
    *)   __nm_decl='local -A' ;;
esac

# nget NAME KEY: the value of KEY in the native associative array NAME, or <unset>
nget() {
    eval '[ "${'"$1"'[$2]+x}" ] && printf %s "${'"$1"'[$2]}" || printf "<unset>"'
}

# ncount NAME: the native number of keys
ncount() {
    eval 'printf %s "${#'"$1"'[@]}"'
}

# convert MAP KEY...: in a function, declare the native map nm_out holding the key "old", run
# data.map.native MAP nm_out, then print the native count and each KEY's value: "2 v1|v2|"
convert() {
    eval "$__nm_decl nm_out"
    eval 'nm_out[old]=1'
    local __cv_map=$1 __cv_s=
    shift
    data.map.native "$__cv_map" nm_out || return
    for __cv_k in "$@"; do __cv_s="$__cv_s$(nget nm_out "$__cv_k")|"; done
    printf '%s %s' "$(ncount nm_out)" "$__cv_s"
}

test_copies_into_a_native_map() {
    skip_on "$__nm_none" "no native associative arrays" && return 0
    data.map.global M; data.map.set M a 1 'x y' 'two words' e ''
    assert_eq "3 1|two words||<unset>|" "$(convert M a 'x y' e old)"
    data.map.get M a v; assert_eq 1 "$v" "MAP unchanged"
}

test_empty_map() {
    skip_on "$__nm_none" "no native associative arrays" && return 0
    data.map.global M
    assert_eq "0 <unset>|" "$(convert M old)"
}

test_hostile_keys_and_values() {
    skip_on "$__nm_none" "no native associative arrays" && return 0
    data.map.global M
    data.map.set M '$(touch k1)' '$(touch v1)' 'a]b' '`touch v2`' '*' star '@' at '-x' dash "it's" 'q"q' \
        'x[$(touch k2)]' 'back\slash' nl "n
l"
    assert_eq "8 \$(touch v1)|\`touch v2\`|star|at|dash|q\"q|back\\slash|n
l|" \
        "$(convert M '$(touch k1)' 'a]b' '*' '@' '-x' "it's" 'x[$(touch k2)]' nl)"
    assert_no_file k1; assert_no_file k2; assert_no_file v1; assert_no_file v2
}

test_onto_itself() {
    skip_on "$__nm_none" "no native associative arrays" && return 0
    data.map.global M; data.map.set M a 1 b 2
    assert_ok 'data.map.native M M'
    assert_eq "2 1 2" "$(ncount M) $(nget M a) $(nget M b)"
}

# OUT must be a native associative array: anything else is refused before a key is written (in bash an
# indexed array's subscript is arithmetic, and would run the $(...) in this key)
test_out_not_an_associative_array_is_status_2() {
    skip_on "$__nm_none" "no native associative arrays" && return 0
    data.map.global M; data.map.set M 'x[$(touch inj)]' v
    _f() {
        local nm_s=keep
        eval 'local -a nm_ia 2>/dev/null || typeset -a nm_ia; nm_ia=(keep)'
        data.map.native M nm_s; printf '%s ' $?
        data.map.native M nm_ia; printf '%s ' $?
        data.map.native M nm_unset; printf '%s ' $?
        printf '%s %s' "$nm_s" "$(eval 'printf %s "${nm_ia[*]}"')"
    }
    assert_eq "2 2 2 keep keep" "$(_f)"
    assert_no_file inj
}

test_no_native_maps_is_status_1() {
    skip_on "$__nm_native" "this shell has native associative arrays" && return 0
    data.map.global M; data.map.set M a 1
    nm_x=keep
    assert_rc 1 'data.map.native M nm_x'
    assert_eq keep "$nm_x" "OUT left alone"
}

test_map_not_a_map_is_status_2() {
    nm_s=keep; data.array.isarray nm_a || data.array.global nm_a 1
    assert_rc 2 'data.map.native nm_s nm_o' "scalar MAP"
    assert_rc 2 'data.map.native nm_a nm_o' "array MAP"
    assert_rc 2 'data.map.native nm_unset nm_o' "unset MAP"
}

test_bad_names_are_status_2() {
    data.map.global M
    assert_rc 2 'data.map.native 1bad nm_o'
    assert_rc 2 'data.map.native M 1bad'
    assert_rc 2 'data.map.native "" nm_o'
    assert_rc 2 'data.map.native M ""'
    assert_rc 2 "data.map.native M 'x[\$(touch inj)]'"
    assert_rc 2 "data.map.native M 'x;touch inj2'"
    assert_no_file inj; assert_no_file inj2
}

test_argument_count() {
    data.map.global M
    assert_rc 2 'data.map.native' "none"
    assert_rc 2 'data.map.native M' "too few"
    assert_rc 2 'data.map.native M nm_o x' "too many"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.map.global M; data.map.set M a 1 b 2 c 3 d 4 e 5 f 6 g 7 h 8 i 9 j 10
    case $TEST_SHELL in
        bash3|dash) _budget=60 ;;    # the checks only (status 1)
        *) _budget=150 ;;          # key by key in bash and ksh93 (data.map.copy: 200)
    esac
    case " $__nm_native " in *" $TEST_SHELL "*) eval "$__nm_decl nm_p" ;; esac
    assert_perf "$_budget" 100 'data.map.native M nm_p' 'data.map.native (10 keys)'
}
