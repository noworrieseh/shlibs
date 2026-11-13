# import: array

setup() { array.declare T; }

test_set_then_get() {
    array.set T color blue
    array.get T color r
    assert_eq blue "$r"
}

test_set_overwrites() {
    array.set T color blue
    array.set T color red
    array.get T color r
    assert_eq red "$r"
    array.keys T K
    set -- $K
    assert_eq 1 "$#" "still one key"
}

test_empty_value() {
    array.set T e ""
    array.get T e r
    assert_eq "" "$r"
    assert_ok 'array.has T e' "key with empty value exists"
    array.set T e ""
    array.keys T K
    set -- $K
    assert_eq 1 "$#" "empty value set twice keeps one key"
}

test_value_with_spaces_quotes_and_globs() {
    array.set T v "a b  'c' \"d\" * \$HOME"
    array.get T v r
    assert_eq "a b  'c' \"d\" * \$HOME" "$r"
}

test_key_with_space() {
    array.set T 'a b' 1
    array.get T 'a b' r
    assert_eq 1 "$r"
}

test_key_with_dashes_and_punctuation() {
    array.set T '--speed' 1
    array.set T '<file>,0' 2
    array.set T '-' 3
    array.get T '--speed' a
    array.get T '<file>,0' b
    array.get T '-' c
    assert_eq "1 2 3" "$a $b $c"
}

test_key_with_dollar_is_stored_literally() {
    array.set T '$HOME' 1
    array.get T '$HOME' r
    assert_eq 1 "$r"
}

test_key_is_never_executed() {
    array.set T '$(touch injected)' 1 2>/dev/null
    array.set T 'x;touch injected2' 1 2>/dev/null
    assert_no_file injected
    assert_no_file injected2
}

# Every key below must be stored, found, read back and removed exactly as given, in every
# shell, and none of them may be executed.
HOSTILE_KEYS=( '$HOME' '$(touch cmdsub)' '`touch backtick`' 'a b' "it's" 'say "hi"' 'back\slash'
               'x]y' 'x[y' '-' '--' '<c>,0' '${PATH}' '~' '!' '#' '*' '@' 'a;touch semi' '(i)x' )

test_hostile_keys_round_trip() {
    array.declare T
    local k got
    for k in "${HOSTILE_KEYS[@]}"; do
        array.set T "$k" "v:$k"
        array.get T "$k" got
        assert_eq "v:$k" "$got" "get [$k]"
        array.has T "$k" || fail "has [$k]"
    done
    for k in "${HOSTILE_KEYS[@]}"; do
        array.delete T "$k"
        array.has T "$k" && fail "[$k] is still there after delete"
    done
    assert_no_file cmdsub
    assert_no_file backtick
    assert_no_file semi
    return 0
}
