# import: map

setup() { map.declare S; map.set S color blue; map.set S 'a b' 2; map.set S e ''; }

_n_keys() { map.keys "$1" _k; _c=0; for _x in $_k; do _c=$((_c + 1)); done; }

test_copies_every_key_and_value() {
    assert_ok 'map.copy S D'
    map.get D color r;  assert_eq blue "$r"
    map.get D 'a b' r;  assert_eq 2 "$r"
    assert_ok 'map.has D e' "an empty value is copied too"
    map.get D e r;      assert_eq '' "$r"
}

test_copy_is_independent() {
    map.copy S D
    map.set D color red
    map.set D new 1
    map.delete D 'a b'
    map.get S color r;  assert_eq blue "$r" "source unchanged"
    assert_rc 1 'map.has S new'
    assert_ok "map.has S 'a b'"
    map.set S color green
    map.get D color r;  assert_eq red "$r" "copy unchanged"
}

test_copy_has_aliases() {
    map.copy S D
    eval 'D.get color r'   # an alias made at run time: eval, see map/DESIGN.md
    assert_eq blue "$r"
}

test_empty_map() {
    map.declare E
    assert_ok 'map.copy E D'
    map.keys D K
    assert_empty "$K"
    assert_ok 'map.set D k v'
}

# Keys that must survive every shell's copy as they are, and never be executed
test_hostile_keys() {
    map.declare H
    set -- '$HOME' '$(touch cmdsub)' '`touch backtick`' 'a b' "it's" 'say "hi"' 'back\slash' \
           'x]y' 'x[y' '-' '--' '${PATH}' '~' '!' '#' '*' '@' 'a;touch semi' '(i)x'
    for _k in "$@"; do map.set H "$_k" "v:$_k"; done
    assert_ok 'map.copy H D'
    for _k in "$@"; do
        map.get D "$_k" r
        assert_eq "v:$_k" "$r" "[$_k]"
    done
    # map.keys output splits on white space (the map contract), so compare like with like
    _n_keys H; _cs=$_c
    _n_keys D
    assert_eq "$_cs" "$_c" "key count"
    assert_no_file cmdsub; assert_no_file backtick; assert_no_file semi
}

test_read_only_source_gives_a_writable_copy() {
    map.readonly S
    assert_ok 'map.copy S D'
    assert_ok 'map.set D color red'
    assert_rc 1 'map.set S color red'
}

test_taken_destination_is_status_1() {
    map.declare D; map.set D keep 1
    assert_rc 1 'map.copy S D'
    map.get D keep r;   assert_eq 1 "$r" "destination untouched"
    assert_rc 1 'map.has D color'
    _x=scalar
    assert_rc 1 'map.copy S _x'
    assert_rc 1 'map.copy S S' "onto itself"
}

test_missing_source_is_status_2() {
    assert_rc 2 'map.copy NOPE D'
    assert_ok 'map.declare D' "nothing was declared"
}

test_bad_names_are_status_2() {
    assert_rc 2 'map.copy 1bad D'
    assert_rc 2 'map.copy S 1bad'
    assert_rc 2 'map.copy "" D'
    assert_rc 2 'map.copy S ""'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _i=0
    while [ "$_i" -lt 10 ]; do map.set S "k$_i" "v$_i"; _i=$((_i + 1)); done
    case $TEST_SHELL in
        bash3|sh) _budget=1000 ;;  # emulated: 13 value variables copied one by one
        *)        _budget=200 ;;
    esac
    _i=0
    assert_perf "$_budget" 20 'map.copy S "D$_i"; _i=$((_i + 1))' 'map.copy (13 keys)'
}
