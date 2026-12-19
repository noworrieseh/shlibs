# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.source

# shlibs.source FILE [ARG...] runs FILE in the current shell as `.` does.  In bash, zsh and dash it is
# `.`; in ksh93 the file is rewritten as it is read (lib/shlibs/source.ksh): `local` is emulated and the
# file runs one top-level command at a time.  These tests hold in every shell: they are what the
# rewrite must preserve.

_src() { printf '%s\n' "$@" > "$TEST_DIR/f.sh"; }

test_runs_in_the_current_shell() {
    _src 'SRC_V=set' '__src_f() { echo defined; }'
    shlibs.source "$TEST_DIR/f.sh"
    assert_eq set "${SRC_V-}"
    assert_out defined '__src_f'
}

test_status_is_the_last_command_or_a_return() {
    _src 'true' 'false'
    assert_rc 1 'shlibs.source "$TEST_DIR/f.sh"'
    _src 'SRC_R=1' 'return 7' 'SRC_R=2'
    assert_rc 7 'shlibs.source "$TEST_DIR/f.sh"'
    assert_eq 1 "$SRC_R" "nothing after the return ran"
}

# $? goes on from one top-level command to the next (ksh runs them one eval at a time), and the first
# sees the caller's: `cmd; exit $?` at the end of a script must exit with cmd's status
test_the_status_goes_on_between_commands() {
    _src 'false' 'SRC_S1=$?' '(exit 4)' 'SRC_S2=$?'
    shlibs.source "$TEST_DIR/f.sh"
    assert_eq 1 "$SRC_S1"
    assert_eq 4 "$SRC_S2"
    _src 'SRC_S0=$?'
    (exit 3); shlibs.source "$TEST_DIR/f.sh"
    assert_eq 3 "$SRC_S0" "the first command sees the caller's status"
    : > "$TEST_DIR/f.sh"
    assert_rc 0 '(exit 5); shlibs.source "$TEST_DIR/f.sh"' "an empty file is 0"
}

test_arguments_are_the_positional_parameters() {
    _src 'SRC_A="$#:$1:$2"'
    shlibs.source "$TEST_DIR/f.sh" one "two words"
    assert_eq "2:one:two words" "$SRC_A"
}

test_no_file_is_status_2() {
    assert_rc 2 'shlibs.source'
}

# the reason ksh needs the rewrite: an alias made at the top of the file reaches the functions below it
test_an_alias_made_in_the_file_reaches_its_functions() {
    _src 'alias __src_al="echo aliased"' '__src_g() { __src_al here; }'
    shlibs.source "$TEST_DIR/f.sh"
    assert_out 'aliased here' '__src_g'
}

# `local`, as bash has it: the callee sees and assigns its caller's local, the caller's variable comes
# back when the function returns, recursion keeps each level's own value
test_local_is_dynamic_and_comes_back() {
    _src '__src_out() { eval "$1=\$2"; }' \
         '__src_in() { local __src_t=inner; __src_out "$1" "$__src_t:$__src_seen"; }' \
         '__src_mid() { local __src_seen=mid __src_r=; __src_in __src_r; SRC_GOT=$__src_r; }' \
         '__src_depth() {' \
         '    local __src_n=$1' \
         '    if [ "$__src_n" -gt 0 ]; then __src_depth $((__src_n - 1)); fi' \
         '    SRC_TRAIL="$SRC_TRAIL$__src_n"' \
         '}'
    shlibs.source "$TEST_DIR/f.sh"
    __src_t=outer __src_seen=top
    __src_mid
    assert_eq "inner:mid" "$SRC_GOT" "the result reached the caller's local"
    assert_eq outer "$__src_t"
    assert_eq top "$__src_seen"
    assert_eq '' "${__src_r-}" "a local that was not set is unset again"
    SRC_TRAIL=
    __src_depth 3
    assert_eq 0123 "$SRC_TRAIL"
}

test_a_local_reads_the_status_before_it() {
    _src '__src_rc() { local __src_s=$?; echo "$__src_s"; }' \
         '__src_rc2() {' '    false' '    local __src_s=$? __src_x=1' '    echo "$__src_s"' '}'
    shlibs.source "$TEST_DIR/f.sh"
    assert_out 3 '(exit 3); __src_rc'
    assert_out 1 '__src_rc2'
}

test_the_status_of_a_function_with_locals() {
    _src '__src_st() { local __src_x=1; return 5; }'
    shlibs.source "$TEST_DIR/f.sh"
    assert_rc 5 '__src_st'
}

test_words_of_a_local_line() {
    _src '__src_w() {' \
         '    local __src_a="a b" __src_b=$(echo "c d") __src_c=${1:-"e f"} __src_d='\''g;h'\'' # comment' \
         '    echo "$__src_a|$__src_b|$__src_c|$__src_d"' \
         '}'
    shlibs.source "$TEST_DIR/f.sh"
    assert_out 'a b|c d|e f|g;h' '__src_w'
}

# a local line continued with a backslash: every name on it is local (crypto.x509's parser has such lines)
test_a_local_line_continued_on_the_next() {
    _src '__src_c() {' \
         '    local __src_a=$1 __src_b \' \
         '        __src_c=3 __src_d' \
         '    echo "$__src_a|$__src_c"' \
         '}'
    shlibs.source "$TEST_DIR/f.sh"
    __src_a=outer __src_c=outerc
    assert_out 'one|3' '__src_c one'
    __src_c one >/dev/null
    assert_eq outer "$__src_a"
    assert_eq outerc "$__src_c" "a name on the continued line comes back too"
}

test_a_function_defined_inside_a_function() {
    _src '__src_outer() {' \
         '    local __src_o=1' \
         '    __src_inner() { local __src_i=2; echo "$__src_o$__src_i"; }' \
         '    local __src_p=3' \
         '    __src_inner' \
         '    echo "$__src_p"' \
         '}'
    shlibs.source "$TEST_DIR/f.sh"
    assert_out "12${__t_nl}3" '__src_outer'
    assert_eq '' "${__src_p-}${__src_o-}" "the outer function's locals are gone"
}

# a here-document is text: the rewrite leaves `local` and definitions in it alone
test_a_here_document_is_left_as_it_is() {
    _src '__src_h() {' \
         '    local __src_x=1' \
         '    cat <<EOT' \
         'local y' \
         '__z() { local q; }' \
         'EOT' \
         '}'
    shlibs.source "$TEST_DIR/f.sh"
    assert_out "local y${__t_nl}__z() { local q; }" '__src_h'
}

# ksh93 runs a `local` that is not at the start of a line (nor the first command of a one-line
# function) as typeset, which is not local in a POSIX function: the ported libraries must not have one
test_ported_libraries_start_every_local_on_its_line() {
    _bad=$(cd "$TEST_ROOT" && grep -rnE '([;{&|(]|(then|do|else)[[:space:]])[[:space:]]*local[[:space:]]' \
        lib/shlibs lib/data/array lib/data/map lib/str lib/var lib/log --exclude='*.bash' --exclude='*.zsh' \
        --exclude='*.ksh' --exclude=DESIGN.md | grep -vE ':[0-9]+:[[:space:]]*#' | grep -vE '^[^:]+:[0-9]+:[[:space:]]*[A-Za-z_][A-Za-z0-9_]*\(\)[[:space:]]*\{[[:space:]]*local[[:space:]]')
    assert_empty "$_bad" "a local in the middle of a line (start it on its own line)"
}

# ksh93 only (source.ksh): __shlibs_source_text reads code held in a variable as shlibs.source reads a file.  A
# standalone script made by `shlibs export` (lib/shlibs/_bundle) reads every library file this way.
test_source_text_reads_a_variable_as_a_file() {
    skip_on "bash bash3 zsh dash" "only ksh93 reads through source.ksh" && return 0
    SRC_X=outer
    _st=$(printf '%s\n' 'SRC_T=ran' '__src_tf() {' '    local SRC_X=inner' '    SRC_TL=$SRC_X' '}' \
        '__src_tf' '(exit 3)' 'SRC_TS=$?')
    __shlibs_source_text "$_st"
    assert_eq ran "$SRC_T"
    assert_eq inner "$SRC_TL" "the function has its local"
    assert_eq outer "$SRC_X" "and it came back"
    assert_eq 3 "$SRC_TS" "the status goes on between commands"
    assert_rc 7 '__shlibs_source_text "SRC_T=1; return 7; SRC_T=2"'
    assert_eq 1 "$SRC_T"
    (exit 5); __shlibs_source_text 'SRC_Q=$?'
    assert_eq 5 "$SRC_Q" "the first command sees the caller's status"
    assert_rc 0 '(exit 5); __shlibs_source_text ""' "an empty text is 0"
}

test_source_text_with_and_without_a_final_newline() {
    skip_on "bash bash3 zsh dash" "only ksh93 reads through source.ksh" && return 0
    _st=$(printf 'SRC_N=1\n'; printf x)
    __shlibs_source_text "${_st%x}"
    assert_eq 1 "$SRC_N"
    _st=$(printf 'false\n\n(exit 4)\n'; printf x)
    assert_rc 4 '__shlibs_source_text "${_st%x}"' "a blank line between commands"
    # a trailing comment is not a command: the status is the last command's
    _st=$(printf 'false\n# end\n'; printf x)
    assert_rc 1 '__shlibs_source_text "${_st%x}"'
}

test_perf() {
    _src 'SRC_P=1' '__src_p3() {' '    local __src_a=$1 __src_b=$2 __src_c' '    __src_c=$__src_a$__src_b' '}'
    case $TEST_SHELL in
        ksh) _budget=10000 ;;  # the rewrite: about 2 ms for this file
        *) _budget=500 ;;      # `.`: 60-150 us
    esac
    assert_perf "$_budget" 20 'shlibs.source "$TEST_DIR/f.sh"' 'shlibs.source a small file'
    shlibs.source "$TEST_DIR/f.sh"
    # a call of a function with three locals; in ksh the frame and the saves: about 12 us
    assert_perf 50 500 '__src_p3 a b' 'a function with three locals'
}
