# import: data.map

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
    data.map.keys T K
    set -- $K
    assert_eq 1 "$#" "still one key"
}

test_empty_value() {
    data.map.set T e ""
    data.map.get T e r
    assert_eq "" "$r"
    assert_ok 'data.map.has T e' "key with empty value exists"
    data.map.set T e ""
    data.map.keys T K
    set -- $K
    assert_eq 1 "$#" "empty value set twice keeps one key"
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
# shell, and none of them may be executed.
HOSTILE_KEYS=( '$HOME' '$(touch cmdsub)' '`touch backtick`' 'a b' "it's" 'say "hi"' 'back\slash'
               'x]y' 'x[y' '-' '--' '<c>,0' '${PATH}' '~' '!' '#' '*' '@' 'a;touch semi' '(i)x' )

test_hostile_keys_round_trip() {
    data.map.declare T
    local k got
    for k in "${HOSTILE_KEYS[@]}"; do
        data.map.set T "$k" "v:$k"
        data.map.get T "$k" got
        assert_eq "v:$k" "$got" "get [$k]"
        data.map.has T "$k" || fail "has [$k]"
    done
    for k in "${HOSTILE_KEYS[@]}"; do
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
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=100 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'data.map.set T color blue'
}
