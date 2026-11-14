# import: version
# import: array

test_sort() {
    array.declare A 1.10 1.9 1.0.0 1.0.0-rc.1 0.9 2 v1.5
    version.sort A
    array.join A ' ' R
    assert_eq '0.9 1.0.0-rc.1 1.0.0 v1.5 1.9 1.10 2' "$R"
}

test_reverse() {
    array.declare A 1.10 1.9 2 0.9
    version.sort -r A
    array.join A ' ' R
    assert_eq '2 1.10 1.9 0.9' "$R"
}

test_equal_versions_keep_their_order() {
    array.declare A 1.0.0 2 1.0 1
    version.sort A
    array.join A ' ' R
    assert_eq '1.0.0 1.0 1 2' "$R"
}

test_empty_and_one() {
    array.declare E
    assert_ok 'version.sort E'
    array.declare O 3.1
    version.sort O
    array.get O 0 R; assert_eq 3.1 "$R"
}

test_bad_element_changes_nothing() {
    array.declare A 2 1 bogus
    assert_rc 2 'version.sort A'
    array.join A ' ' R
    assert_eq '2 1 bogus' "$R"
}

test_wrong_arguments() {
    assert_rc 2 'version.sort'
    assert_rc 2 "version.sort 'bad name'"
    assert_rc 2 'version.sort -r'
}

test_max_min() {
    array.declare A 1.10 1.9 2.0.0-rc.1 0.9 1.10.0
    version.max A R; assert_eq 2.0.0-rc.1 "$R"
    version.min A R; assert_eq 0.9 "$R"
    array.declare B 1.0 1 1.0.0
    version.max B R; assert_eq 1.0 "$R"
    version.min B R; assert_eq 1.0 "$R"
    assert_eq 2.0.0-rc.1 "$(version.max A)"
}

test_max_min_errors() {
    array.declare E
    R=x
    assert_rc 1 'version.max E R'
    version.max E R; assert_eq '' "$R"
    array.declare A 1 x
    assert_rc 2 'version.min A'
    assert_rc 2 'version.max'
    assert_rc 2 "version.max A 'bad name'"
}

test_perf() {
    array.declare P 1.10 1.9 2 0.9 1.0.0-rc.1 3.4.5
    assert_perf 25000 20 'array.copy P Q; version.sort Q; array.undeclare Q'
}
