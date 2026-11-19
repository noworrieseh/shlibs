# import: json

setup() { json.parse D '{"o":{"a":1,"b":2},"a":[1,2,3],"s":"héllo","e":"","z":null,"n":5,"t":true}'; }
teardown() { json.free D 2>/dev/null; }

test_sizes() {
    assert_out 7 'json.length D .'
    assert_out 2 'json.length D .o'
    assert_out 3 'json.length D .a'
    assert_out 0 'json.length D .e'
    assert_out 0 'json.length D .z'
}

test_a_string_counts_characters() {
    json.length D .s v
    case $v in
        5) ;;
        6) skip_on "$TEST_SHELL" "the locale counts bytes" && return 0 ;;
        *) fail "length of héllo: $v" ;;
    esac
}

test_no_length() {
    assert_rc 2 'json.length D .n'
    assert_rc 2 'json.length D .t'
    v=stale
    assert_rc 1 'json.length D .x v'
    assert_empty "$v"
}

test_perf() { assert_perf 1000 200 'json.length D .a v'; }      # 140-245 us
