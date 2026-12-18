# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

setup() { data.map.declare T; }

test_set_then_get() {
    data.map.set T color blue
    data.map.get T color r
    assert_eq blue "$r"
}

test_set_overwrites() {
    data.map.set T color blue
    data.map.set T color red
    data.map.get T color r
    assert_eq red "$r"
    data.array.local K
    local n
    data.map.keys T K
    data.array.length K n
    assert_eq 1 "$n" "still one key"
}

test_empty_value() {
    data.map.set T e ""
    data.map.get T e r
    assert_eq "" "$r"
    assert_ok 'data.map.has T e' "key with empty value exists"
    data.map.set T e ""
    data.array.local K
    local n
    data.map.keys T K
    data.array.length K n
    assert_eq 1 "$n" "empty value set twice keeps one key"
}

test_value_with_spaces_quotes_and_globs() {
    data.map.set T v "a b  'c' \"d\" * \$HOME"
    data.map.get T v r
    assert_eq "a b  'c' \"d\" * \$HOME" "$r"
}

test_key_with_space() {
    data.map.set T 'a b' 1
    data.map.get T 'a b' r
    assert_eq 1 "$r"
}

test_key_with_dashes_and_punctuation() {
    data.map.set T '--speed' 1
    data.map.set T '<file>,0' 2
    data.map.set T '-' 3
    data.map.get T '--speed' a
    data.map.get T '<file>,0' b
    data.map.get T '-' c
    assert_eq "1 2 3" "$a $b $c"
}

test_key_with_dollar_is_stored_literally() {
    data.map.set T '$HOME' 1
    data.map.get T '$HOME' r
    assert_eq 1 "$r"
}

test_key_is_never_executed() {
    data.map.set T '$(touch injected)' 1 2>/dev/null
    data.map.set T 'x;touch injected2' 1 2>/dev/null
    assert_no_file injected
    assert_no_file injected2
}

# Every key below must be stored, found, read back and removed exactly as given, in every
# shell, and none of them may be executed.  Use positional parameters, not a native array: dash
# cannot parse `HOSTILE_KEYS=(...)`.
test_hostile_keys_round_trip() {
    data.map.declare T
    local k got
    set -- '$HOME' '$(touch cmdsub)' '`touch backtick`' 'a b' "it's" 'say "hi"' 'back\slash' \
           'x]y' 'x[y' '-' '--' '<c>,0' '${PATH}' '~' '!' '#' '*' '@' 'a;touch semi' '(i)x'
    for k in "$@"; do
        data.map.set T "$k" "v:$k"
        data.map.get T "$k" got
        assert_eq "v:$k" "$got" "get [$k]"
        data.map.has T "$k" || fail "has [$k]"
    done
    for k in "$@"; do
        data.map.delete T "$k"
        data.map.has T "$k" && fail "[$k] is still there after delete"
    done
    assert_no_file cmdsub
    assert_no_file backtick
    assert_no_file semi
    return 0
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_keys_with_the_emulation_separators() {
    # RS, US and GS separate and escape the portable emulation's key tables: such keys used to break
    # the table (and data.map.clear then ran text from the key).  They are ordinary keys now.
    rs=$(printf '\036'); us=$(printf '\037'); gs=$(printf '\035')
    for k in "a${rs}b" "a${us}b" "a${gs}b" "a${gs}Rb" "${us}\$(touch x1)${rs}" "x${us}item0" "$rs" "$gs"; do
        data.map.set T "$k" "v:$k"
    done
    for k in "a${rs}b" "a${us}b" "a${gs}b" "a${gs}Rb" "${us}\$(touch x1)${rs}" "x${us}item0" "$rs" "$gs"; do
        data.map.get T "$k" v
        assert_eq "v:$k" "$v"
    done
    data.map.delete T "a${us}b"
    assert_rc 1 "data.map.has T 'a${us}b'"
    data.map.get T "a${rs}b" v
    assert_eq "v:a${rs}b" "$v"
    data.array.local K
    local keys
    data.map.keys T K
    data.array.join K ' ' keys
    assert_contains "$keys" "x${us}item0"
    data.map.clear T
    data.map.undeclare T
    assert_no_file x1
    data.map.declare T
}

test_many_keys() {
    i=0
    while [ $i -lt 1000 ]; do data.map.set T "k$i" "v$i"; i=$((i + 1)); done
    data.map.get T k0 v;   assert_eq v0 "$v"
    data.map.get T k999 v; assert_eq v999 "$v"
    data.map.get T k500 v; assert_eq v500 "$v"
    data.array.local K
    local first last
    data.map.keys T K
    data.array.get K 0 first
    data.array.get K -1 last
    case $first$last in k0k999) ;; *) case $TEST_SHELL in bash3|dash) fail "the emulation lists keys in the order they were added" ;; esac ;; esac
}

# several KEY VALUE pairs in one call, in order
test_several_pairs() {
    data.map.global T
    data.map.set T a 1 b '2 two' c ''; assert_eq 0 $?
    data.map.get T a v; assert_eq 1 "$v"
    data.map.get T b v; assert_eq '2 two' "$v"
    assert_ok 'data.map.has T c' 'an empty value is stored'
    data.map.set T a x a y; data.map.get T a v; assert_eq y "$v" 'a key given twice keeps its last value'
}
test_a_key_without_a_value_stores_nothing() {
    data.map.global T
    assert_rc 2 'data.map.set T k'
    assert_rc 2 'data.map.set T a 1 b'
    assert_rc 1 'data.map.has T a' 'the count is checked before anything is stored'
    assert_rc 2 'data.map.set T'
}
test_several_pairs_on_a_readonly_map() {
    data.map.global R; data.map.set R a 1; data.map.readonly R
    assert_rc 1 'data.map.set R a 2 b 3'
    data.map.get R a v; assert_eq 1 "$v"; assert_rc 1 'data.map.has R b'
}
test_perf_several_pairs() {
    data.map.global T
    case $TEST_SHELL in bash3|dash) _budget=1000 ;; *) _budget=200 ;; esac
    assert_perf "$_budget" 300 'data.map.set T a 1 b 2 c 3 d 4 e 5' 'five pairs'
}
test_perf_many_keys() {
    # the portable emulation hashes a key to one of 61 small tables: a lookup costs about the same at
    # 1000 keys as at 10 (bash 3.2: 13 ms a get+set at 500 keys with one table, 0.13 ms now)
    i=0
    while [ $i -lt 1000 ]; do data.map.set T "12.key$i" "v$i"; i=$((i + 1)); done
    case $TEST_SHELL in
        bash3|dash) assert_perf 500 200 'data.map.set T 12.key500 x' 'set at 1000 keys' ;;     # 125 us
        *) assert_perf 500 200 'data.map.set T 12.key500 x' 'set at 1000 keys' ;;         # zsh 16 us; bash 5's own maps 98 us
    esac
}

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;     # the emulation: 85 us (the bucket hash and the escape test)
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'data.map.set T color blue'
}
