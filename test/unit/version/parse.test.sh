# import: version
# import: map

g() { map.get "$1" "$2" R; assert_eq "$3" "$R" "$2"; }

test_all_parts() {
    version.parse v1.02.3-rc.1+b5 P
    g P major 1; g P minor 2; g P patch 3
    g P core 1.02.3; g P prerelease rc.1; g P build b5; g P prefix v
}

test_plain_and_short() {
    version.parse 4.3 P
    g P major 4; g P minor 3; g P patch 0
    g P core 4.3; g P prerelease ''; g P build ''; g P prefix ''
    assert_ok 'map.has P prerelease'
}

test_more_numbers() {
    version.parse 1.2.3.4 P
    g P patch 3; g P core 1.2.3.4
}

test_existing_map_is_emptied() {
    map.declare P
    map.set P other x
    version.parse 2.0.0-beta P
    assert_rc 1 'map.has P other'
    g P major 2; g P prerelease beta
    version.parse 3 P
    g P major 3; g P prerelease ''
}

test_bad_version_leaves_map_alone() {
    map.declare P
    map.set P major 7
    assert_rc 2 'version.parse 1.x P'
    g P major 7
    assert_rc 2 'version.parse 1.x Q'
    assert_rc 1 'map.has Q major'
}

test_readonly_map() {
    map.declare P
    map.readonly P
    assert_rc 2 'version.parse 1.2.3 P'
}

test_wrong_arguments() {
    assert_rc 2 'version.parse 1.2.3'
    assert_rc 2 "version.parse 1.2.3 'bad name'"
    assert_rc 2 'version.parse 1.2.3 P extra'
}

test_perf() {
    map.declare P
    assert_perf 5000 200 'version.parse v1.02.3-rc.1+b5 P'
}
