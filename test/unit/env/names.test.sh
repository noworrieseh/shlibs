# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.names
# import: data.array.join
# import: data.array.length
# import: data.array

test_exported_only() {
    data.array.global N
    export SHLIBS_TEST_EXPORTED=1
    SHLIBS_TEST_PLAIN=1
    env.names N
    data.array.join N ' ' all
    case " $all " in *' SHLIBS_TEST_EXPORTED '*) ;; *) fail "exported name missing" ;; esac
    case " $all " in *' SHLIBS_TEST_PLAIN '*) fail "unexported name listed" ;; esac
    case " $all " in *' PATH '*) ;; *) fail "PATH missing" ;; esac
}

test_bad_name() {
    assert_rc 2 "env.names 'bad name'"
}

# ---- no OUT: the names are printed, one per line -----------------------------------------------------

test_prints_exported_names_one_per_line() {
    export SHLIBS_TEST_EXPORTED=1
    SHLIBS_TEST_PLAIN=1
    local out nl='
'
    out=$(env.names)
    case "$nl$out$nl" in *"${nl}SHLIBS_TEST_EXPORTED$nl"*) ;; *) fail "exported name missing" ;; esac
    case "$nl$out$nl" in *"${nl}SHLIBS_TEST_PLAIN$nl"*) fail "unexported name listed" ;; esac
    case "$nl$out$nl" in *"${nl}PATH$nl"*) ;; *) fail "PATH missing" ;; esac
}

# what is printed is what OUT would hold, in the same order
test_printed_names_are_the_array_names() {
    data.array.global N
    export SHLIBS_TEST_EXPORTED=1
    env.names N
    data.array.join N '
' joined
    assert_eq "$joined" "$(env.names)"
}

test_every_printed_line_is_a_name() {
    local line bad=
    while IFS= read -r line; do
        shlibs.isvarname "$line" || bad="$bad [$line]"
    done <<EOF
$(env.names)
EOF
    assert_eq "" "$bad" "lines that are not variable names"
}

test_out_form_prints_nothing() {
    data.array.global N
    assert_eq "" "$(env.names N)"
}

test_array_is_emptied_first() {
    data.array.global N stale1 stale2
    env.names N
    data.array.join N ' ' all
    case " $all " in *' stale1 '*) fail "old element kept" ;; esac
}

test_argument_count() {
    data.array.global N
    assert_rc 2 'env.names N extra'
    assert_rc 2 "env.names ''" "an empty name is a bad OUT, not no OUT"
    assert_rc 2 'env.names NoSuchArray' "not an array"
    S=hello
    assert_rc 2 'env.names S' "a scalar"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global N
    case $TEST_SHELL in zsh) _b=500 ;; *) _b=10000 ;; esac
    assert_perf "$_b" 20 'env.names N'
}

test_perf_print() {
    case $TEST_SHELL in zsh) _b=500 ;; *) _b=10000 ;; esac
    assert_perf "$_b" 20 'env.names >/dev/null'
}
