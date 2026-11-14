# import: path.parts
# import: array.get
# import: array.length
# import: array.join

parts_are() {
    path.parts "$1" P
    array.join P '|' r
    assert_eq "$2" "$r" "parts $1"
}

test_parts() {
    parts_are /a//b/ '/|a|b'
    parts_are a/./../c 'a|..|c'
    parts_are 'x y/z w' 'x y|z w'
    parts_are / '/'
    parts_are '*/b' '*|b'
}

test_dot_gives_an_empty_array() {
    path.parts . P
    array.length P n
    assert_eq 0 "$n"
}

test_existing_array_is_replaced() {
    path.parts /a/b/c P
    path.parts x P
    array.length P n
    assert_eq 1 "$n"
    array.get P 0 r
    assert_eq x "$r"
}

test_bad_arguments() {
    assert_rc 1 "path.parts '' P"
    assert_rc 2 "path.parts a 'bad name'"
    assert_rc 2 "path.parts a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 500 'path.parts /usr/local/share P'
}
