# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

setup() { data.map.declare S; data.map.set S color blue; data.map.set S 'a b' 2; data.map.set S e ''; }

_n_keys() {
    data.array.local _k
    data.map.keys "$1" _k || return $?
    data.array.length _k _c
}

test_copies_every_key_and_value() {
    assert_ok 'data.map.copy S D'
    data.map.get D color r;  assert_eq blue "$r"
    data.map.get D 'a b' r;  assert_eq 2 "$r"
    assert_ok 'data.map.has D e' "an empty value is copied too"
    data.map.get D e r;      assert_eq '' "$r"
}

test_copy_is_independent() {
    data.map.copy S D
    data.map.set D color red
    data.map.set D new 1
    data.map.delete D 'a b'
    data.map.get S color r;  assert_eq blue "$r" "source unchanged"
    assert_rc 1 'data.map.has S new'
    assert_ok "data.map.has S 'a b'"
    data.map.set S color green
    data.map.get D color r;  assert_eq red "$r" "copy unchanged"
}


test_empty_map() {
    data.map.declare E
    assert_ok 'data.map.copy E D'
    data.array.local K
    local n
    data.map.keys D K
    data.array.length K n
    assert_eq 0 "$n"
    assert_ok 'data.map.set D k v'
}

# Keys that must survive every shell's copy as they are, and never be executed
test_hostile_keys() {
    data.map.declare H
    set -- '$HOME' '$(touch cmdsub)' '`touch backtick`' 'a b' "it's" 'say "hi"' 'back\slash' \
           'x]y' 'x[y' '-' '--' '${PATH}' '~' '!' '#' '*' '@' 'a;touch semi' '(i)x'
    for _k in "$@"; do data.map.set H "$_k" "v:$_k"; done
    assert_ok 'data.map.copy H D'
    for _k in "$@"; do
        data.map.get D "$_k" r
        assert_eq "v:$_k" "$r" "[$_k]"
    done
    # data.map.keys fills a data.array, so the count is exact even for hostile keys
    _n_keys H; _cs=$_c
    _n_keys D
    assert_eq "$_cs" "$_c" "key count"
    assert_no_file cmdsub; assert_no_file backtick; assert_no_file semi
}

test_read_only_source_gives_a_writable_copy() {
    data.map.readonly S
    assert_ok 'data.map.copy S D'
    assert_ok 'data.map.set D color red'
    assert_rc 1 'data.map.set S color red'
}

test_taken_destination_is_status_1() {
    data.map.declare D; data.map.set D keep 1
    assert_rc 1 'data.map.copy S D'
    data.map.get D keep r;   assert_eq 1 "$r" "destination untouched"
    assert_rc 1 'data.map.has D color'
    _x=scalar
    assert_rc 1 'data.map.copy S _x'
    assert_rc 1 'data.map.copy S S' "onto itself"
}

test_missing_source_is_status_2() {
    assert_rc 2 'data.map.copy NOPE D'
    assert_ok 'data.map.declare D' "nothing was declared"
}

test_bad_names_are_status_2() {
    assert_rc 2 'data.map.copy 1bad D'
    assert_rc 2 'data.map.copy S 1bad'
    assert_rc 2 'data.map.copy "" D'
    assert_rc 2 'data.map.copy S ""'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _i=0
    while [ "$_i" -lt 10 ]; do data.map.set S "k$_i" "v$_i"; _i=$((_i + 1)); done
    case $TEST_SHELL in
        bash3|dash) _budget=1000 ;;  # emulated: 13 value variables copied one by one
        *)        _budget=200 ;;
    esac
    _i=0
    assert_perf "$_budget" 20 'data.map.copy S "D$_i"; _i=$((_i + 1))' 'data.map.copy (13 keys)'
}
