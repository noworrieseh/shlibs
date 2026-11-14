# import: map

setup() { map.declare T; }

test_set_then_get() {
    map.set T color blue
    map.get T color r
    assert_eq blue "$r"
}

test_set_overwrites() {
    map.set T color blue
    map.set T color red
    map.get T color r
    assert_eq red "$r"
    map.keys T K
    set -- $K
    assert_eq 1 "$#" "still one key"
}

test_empty_value() {
    map.set T e ""
    map.get T e r
    assert_eq "" "$r"
    assert_ok 'map.has T e' "key with empty value exists"
    map.set T e ""
    map.keys T K
    set -- $K
    assert_eq 1 "$#" "empty value set twice keeps one key"
}

test_value_with_spaces_quotes_and_globs() {
    map.set T v "a b  'c' \"d\" * \$HOME"
    map.get T v r
    assert_eq "a b  'c' \"d\" * \$HOME" "$r"
}

test_key_with_space() {
    map.set T 'a b' 1
    map.get T 'a b' r
    assert_eq 1 "$r"
}

test_key_with_dashes_and_punctuation() {
    map.set T '--speed' 1
    map.set T '<file>,0' 2
    map.set T '-' 3
    map.get T '--speed' a
    map.get T '<file>,0' b
    map.get T '-' c
    assert_eq "1 2 3" "$a $b $c"
}

test_key_with_dollar_is_stored_literally() {
    map.set T '$HOME' 1
    map.get T '$HOME' r
    assert_eq 1 "$r"
}

test_key_is_never_executed() {
    map.set T '$(touch injected)' 1 2>/dev/null
    map.set T 'x;touch injected2' 1 2>/dev/null
    assert_no_file injected
    assert_no_file injected2
}

# Every key below must be stored, found, read back and removed exactly as given, in every
# shell, and none of them may be executed.
HOSTILE_KEYS=( '$HOME' '$(touch cmdsub)' '`touch backtick`' 'a b' "it's" 'say "hi"' 'back\slash'
               'x]y' 'x[y' '-' '--' '<c>,0' '${PATH}' '~' '!' '#' '*' '@' 'a;touch semi' '(i)x' )

test_hostile_keys_round_trip() {
    map.declare T
    local k got
    for k in "${HOSTILE_KEYS[@]}"; do
        map.set T "$k" "v:$k"
        map.get T "$k" got
        assert_eq "v:$k" "$got" "get [$k]"
        map.has T "$k" || fail "has [$k]"
    done
    for k in "${HOSTILE_KEYS[@]}"; do
        map.delete T "$k"
        map.has T "$k" && fail "[$k] is still there after delete"
    done
    assert_no_file cmdsub
    assert_no_file backtick
    assert_no_file semi
    return 0
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=100 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'map.set T color blue'
}
