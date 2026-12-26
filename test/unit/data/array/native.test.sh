# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

# OUT is the caller's own native array, declared the shell's way; the native syntax is kept in eval text
# so that dash can read this file (the sh tests never run it).
case $TEST_SHELL in
    ksh) __nt_decl='typeset -a' ;;
    *)   __nt_decl='local -a' ;;
esac

# native_contents NAME: the elements of the native array NAME read with the shell's own "${NAME[@]}",
# each followed by |
native_contents() {
    local __nc_v __nc_out=
    eval 'for __nc_v in "${'"$1"'[@]}"; do __nc_out="$__nc_out$__nc_v|"; done'
    printf '%s' "$__nc_out"
}

# convert SRC [OLD...]: in a function, declare the native array nt_out, fill it with OLD..., run
# data.array.native SRC nt_out and print native_contents nt_out and the native count, "a|b| 2"
convert() {
    eval "$__nt_decl nt_out"
    local __cv_src=$1 __cv_n
    shift
    eval 'nt_out=("$@")'
    data.array.native "$__cv_src" nt_out || return
    eval '__cv_n=${#nt_out[@]}'
    printf '%s %s' "$(native_contents nt_out)" "$__cv_n"
}

test_converts_into_a_native_array() {
    skip_on dash "no native arrays" && return 0
    data.array.global s x 'b c' '' z
    assert_eq "x|b c||z| 4" "$(convert s)"
    assert_eq "x|b c||z|" "$(contents s)" "source unchanged"
}

test_replaces_what_out_held() {
    skip_on dash "no native arrays" && return 0
    data.array.global s a b
    assert_eq "a|b| 2" "$(convert s old1 old2 old3)"
}

test_native_index_0_is_the_first() {
    skip_on dash "no native arrays" && return 0
    data.array.global s first second
    _f() {
        eval "$__nt_decl nt_o"
        data.array.native s nt_o || return
        eval 'printf %s "${nt_o[@]:0:1}"'
    }
    assert_eq first "$(_f)"
}

test_empty_array() {
    skip_on dash "no native arrays" && return 0
    data.array.global s
    assert_eq " 0" "$(convert s keep)"
}

test_scalar_out_becomes_an_array() {
    skip_on dash "no native arrays" && return 0
    data.array.global s a 'b c'
    _f() {
        local nt_sc=text
        data.array.native s nt_sc || return
        native_contents nt_sc
    }
    assert_eq "a|b c|" "$(_f)"
}

test_onto_itself() {
    skip_on dash "no native arrays" && return 0
    data.array.global s a 'b c'
    assert_ok 'data.array.native s s'
    assert_eq "a|b c|" "$(native_contents s)"
}

test_hostile_elements() {
    skip_on dash "no native arrays" && return 0
    data.array.global s '$HOME' '$(touch cmdsub)' '`touch bt`' "it's" 'say "hi"' 'back\slash' '*' '@' '-b' "x
y"
    assert_eq "$(contents s) 10" "$(convert s)"
    assert_no_file cmdsub; assert_no_file bt
}

test_dash_has_no_native_format() {
    skip_on "bash bash3 zsh ksh" "dash only: the other shells have native arrays" && return 0
    data.array.global s a b
    nt_x=keep
    assert_rc 1 'data.array.native s nt_x'
    assert_eq keep "$nt_x" "OUT left alone"
}

# ARRAY must be a data.array; OUT is not checked as one (it is a native variable), only its name
test_array_not_a_data_array_is_status_2() {
    nt_x=keep; data.map.ismap nt_m || data.map.global nt_m; data.map.set nt_m 0 zero
    nt_o=keep
    assert_rc 2 'data.array.native nt_x nt_o' "scalar ARRAY"
    assert_rc 2 'data.array.native nt_m nt_o' "map ARRAY"
    assert_rc 2 'data.array.native nt_unset nt_o' "unset ARRAY"
    assert_eq keep "$nt_o" "OUT unchanged"
}

test_bad_names_are_status_2() {
    data.array.global bn_s 1
    assert_rc 2 'data.array.native 1bad bn_o'
    assert_rc 2 'data.array.native bn_s 1bad'
    assert_rc 2 'data.array.native "" bn_o'
    assert_rc 2 'data.array.native bn_s ""'
    assert_rc 2 "data.array.native bn_s 'x[\$(touch inj)]'"
    assert_rc 2 "data.array.native bn_s 'x;touch inj2'"
    assert_no_file inj; assert_no_file inj2
}

test_argument_count() {
    data.array.global ac_A a b
    assert_rc 2 'data.array.native ac_A' "too few"
    assert_rc 2 'data.array.native ac_A ac_D x' "too many"
    assert_rc 2 'data.array.native' "none"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global s a b c d e f g h i j
    case $TEST_SHELL in
        bash3) _budget=150 ;;   # bash 3.2 is slower here
        *)  _budget=60 ;;       # sh: the checks only
    esac
    assert_perf "$_budget" 100 'data.array.native s nt_p' 'data.array.native (10 elements)'
}
